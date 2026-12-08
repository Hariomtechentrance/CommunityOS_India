import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/message.dart';
import '../api_client.dart';
import '../session/session_controller.dart';
import 'e2e_crypto.dart';

/// End-to-end encryption for chats, for the signed-in user on this phone.
///
/// The private key is kept in the phone's secure storage (Android Keystore /
/// iOS Keychain) and never sent anywhere. The server only gets the public
/// key, so it can tell other people's apps which keys to encrypt for.
class E2eService {
  E2eService(this._api, {required this.userId});

  final String userId;
  final ApiClient _api;
  static const _storage = FlutterSecureStorage();
  final _crypto = E2eCrypto();

  Future<E2eIdentity>? _identity;
  Future<void>? _registered;
  final _devices = <String, DeviceKey>{};
  final _opened = <String, String?>{};

  String get _storageKey => 'nikat_e2e_v1_$userId';

  Future<E2eIdentity> identity() => _identity ??= _loadIdentity();

  Future<E2eIdentity> _loadIdentity() async {
    final saved = await _storage.read(key: _storageKey);
    if (saved != null) {
      try {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        return E2eCrypto.identityFrom(
          deviceId: json['deviceId'] as String,
          privateKey: json['privateKey'] as String,
          publicKey: json['publicKey'] as String,
        );
      } catch (e) {
        debugPrint('[e2e] stored key unreadable, creating a new one: $e');
      }
    }
    return _createIdentity();
  }

  Future<E2eIdentity> _createIdentity() async {
    final fresh = await E2eCrypto.newIdentity();
    await _storage.write(
      key: _storageKey,
      value: jsonEncode({
        'deviceId': fresh.deviceId,
        'privateKey': fresh.privateKey,
        'publicKey': fresh.publicKey,
      }),
    );
    return E2eCrypto.identityFrom(
      deviceId: fresh.deviceId,
      privateKey: fresh.privateKey,
      publicKey: fresh.publicKey,
    );
  }

  /// Tells the server this phone can read this user's chats. Done once per
  /// app start; a failure (e.g. offline) is retried on the next call.
  Future<void> ensureRegistered() {
    return _registered ??= () async {
      try {
        var me = await identity();
        try {
          await _postDevice(me);
        } on DioException catch (e) {
          if (e.response?.statusCode != 409) rethrow;
          // The id is taken (practically impossible) - start over with a new key.
          _identity = _createIdentity();
          me = await _identity!;
          await _postDevice(me);
        }
        _devices[me.deviceId] = DeviceKey(deviceId: me.deviceId, userId: userId, publicKey: me.publicKey);
      } catch (e) {
        _registered = null;
        rethrow;
      }
    }();
  }

  Future<void> _postDevice(E2eIdentity me) =>
      _api.dio.post('/e2e/devices', data: {'deviceId': me.deviceId, 'publicKey': me.publicKey});

  /// The phones a message to [otherUserId] has to be encrypted for. Empty
  /// when they're on an app version without encryption.
  Future<List<DeviceKey>> devicesOf(String otherUserId) async {
    final res = await _api.dio.get('/e2e/users/$otherUserId/devices');
    final devices = (res.data as List)
        .map((e) => DeviceKey.fromJson(e as Map<String, dynamic>))
        .toList();
    for (final d in devices) {
      _devices[d.deviceId] = d;
    }
    return devices;
  }

  /// Encrypts [text] for every phone of [toUserId] and every phone of this
  /// user. Returns null when [toUserId] can't receive encrypted messages yet.
  Future<Map<String, dynamic>?> encryptFor(String toUserId, String text) async {
    await ensureRegistered();
    final me = await identity();
    final theirs = await devicesOf(toUserId);
    if (theirs.isEmpty) return null;
    final mine = await devicesOf(userId);
    final readers = <String, DeviceKey>{
      for (final d in [...theirs, ...mine]) d.deviceId: d,
      me.deviceId: DeviceKey(deviceId: me.deviceId, userId: userId, publicKey: me.publicKey),
    };
    return _crypto.encrypt(
      plaintext: text,
      senderUserId: userId,
      receiverUserId: toUserId,
      me: me,
      readers: readers.values.toList(),
    );
  }

  /// Remembers the text of a message this phone just sent, so it isn't
  /// decrypted again.
  void remember(String messageId, String text) => _opened[messageId] = text;

  /// The readable version of [message]: unchanged if it was never encrypted,
  /// decrypted if this phone holds a key for it, or marked unreadable.
  Future<ChatMessage> open(ChatMessage message) async {
    final envelope = message.e2e;
    if (envelope == null) return message;
    if (_opened.containsKey(message.id)) return message.opened(_opened[message.id]);

    String? text;
    try {
      final me = await identity();
      final senderDevice = await _device(envelope['sd'] as String?);
      // The sending device must belong to the person the message claims
      // to be from.
      if (senderDevice != null && senderDevice.userId == message.senderId) {
        text = await _crypto.decrypt(
          envelope: envelope,
          senderUserId: message.senderId,
          receiverUserId: message.receiverId,
          me: me,
          senderDevicePublicKey: senderDevice.publicKey,
        );
      }
    } catch (e) {
      debugPrint('[e2e] could not open message ${message.id}: $e');
      return message.opened(null); // not cached: may work once back online
    }
    _opened[message.id] = text;
    return message.opened(text);
  }

  Future<List<ChatMessage>> openAll(List<ChatMessage> messages) async {
    final unknown = {
      for (final m in messages)
        if (m.e2e?['sd'] case final String sd when !_devices.containsKey(sd)) sd,
    };
    if (unknown.isNotEmpty) await _fetchDevices(unknown.toList());
    return Future.wait(messages.map(open));
  }

  Future<DeviceKey?> _device(String? deviceId) async {
    if (deviceId == null) return null;
    if (!_devices.containsKey(deviceId)) await _fetchDevices([deviceId]);
    return _devices[deviceId];
  }

  Future<void> _fetchDevices(List<String> ids) async {
    for (var i = 0; i < ids.length; i += 100) {
      final chunk = ids.sublist(i, i + 100 > ids.length ? ids.length : i + 100);
      final res = await _api.dio.get('/e2e/devices', queryParameters: {'ids': chunk.join(',')});
      for (final e in res.data as List) {
        final d = DeviceKey.fromJson(e as Map<String, dynamic>);
        _devices[d.deviceId] = d;
      }
    }
  }

  /// The code both people can compare to confirm their chat is protected.
  /// Null when [otherUserId] can't receive encrypted messages yet.
  Future<String?> securityCodeWith(String otherUserId) async {
    await ensureRegistered();
    final theirs = await devicesOf(otherUserId);
    if (theirs.isEmpty) return null;
    final mine = await devicesOf(userId);
    return E2eCrypto.securityCode(
      userA: userId,
      keysA: mine.map((d) => d.publicKey).toList(),
      userB: otherUserId,
      keysB: theirs.map((d) => d.publicKey).toList(),
    );
  }

  /// On sign-out: stop others' apps encrypting new messages to this phone.
  /// The key stays on the phone, so signing back in restores the history it
  /// could already read.
  Future<void> signOut() async {
    try {
      final me = await identity();
      await _api.dio.delete('/e2e/devices/${me.deviceId}').timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('[e2e] could not revoke this device on sign-out: $e');
    }
  }
}

final e2eServiceProvider = Provider<E2eService?>((ref) {
  final userId = ref.watch(sessionControllerProvider.select((s) => s.value?.user?.id));
  if (userId == null) return null;
  final service = E2eService(ref.read(apiClientProvider), userId: userId);
  // Register straight away, so others can send this phone encrypted messages
  // even before this user opens a chat.
  service.ensureRegistered().catchError(
        (Object e) => debugPrint('[e2e] device registration failed (will retry): $e'),
      );
  return service;
});

/// Keeps [e2eServiceProvider] alive for the whole signed-in session, so the
/// phone registers its key at app start.
class E2eBootstrap extends ConsumerWidget {
  final Widget? child;

  const E2eBootstrap({super.key, this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(e2eServiceProvider);
    return child ?? const SizedBox.shrink();
  }
}
