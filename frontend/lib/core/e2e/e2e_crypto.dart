// End-to-end encryption for 1:1 chats. Pure Dart (no Flutter imports), so it
// can be unit-tested and used from command-line tools.
//
// Every app install ("device") has an X25519 key pair; the private key never
// leaves the phone. To send, a fresh random 256-bit message key encrypts the
// text (AES-256-GCM), and that message key is then wrapped once for every
// device that should read it - each of the recipient's devices and each of
// the sender's own - with a key derived (HKDF-SHA256) from
// X25519(sender device, that device). The server stores the result and can't
// open it. Format and server checks: backend/src/messages/e2e.ts.
import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'package:frontend/l10n/l10n.dart';

const e2eVersion = 1;
const _label = 'nikat-e2e-v1';

/// This device's identity: its id and key pair.
class E2eIdentity {
  final String deviceId;
  final SimpleKeyPair keyPair;
  final String publicKey;

  E2eIdentity({required this.deviceId, required this.keyPair, required this.publicKey});
}

/// Another device's public key, as the server's key directory returns it.
class DeviceKey {
  final String deviceId;
  final String userId;
  final String publicKey;

  DeviceKey({required this.deviceId, required this.userId, required this.publicKey});

  factory DeviceKey.fromJson(Map<String, dynamic> json) => DeviceKey(
    deviceId: json['deviceId'] as String,
    userId: json['userId'] as String,
    publicKey: json['publicKey'] as String,
  );
}

class E2eCrypto {
  static final _x25519 = X25519();
  static final _aes = AesGcm.with256bits();
  static final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  /// Wrap keys only depend on the pair of devices, so they're derived once.
  final _wrapKeys = <String, Future<SecretKey>>{};

  /// A new identity for this device. Store [privateKey] securely; publish
  /// only [publicKey].
  static Future<({String deviceId, String privateKey, String publicKey})> newIdentity() async {
    final keyPair = await _x25519.newKeyPair();
    final privateBytes = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();
    final idBytes = SecretKeyData.random(length: 18).bytes;
    return (
      deviceId: base64Url.encode(idBytes).replaceAll('=', ''),
      privateKey: base64.encode(privateBytes),
      publicKey: base64.encode(publicKey.bytes),
    );
  }

  static E2eIdentity identityFrom({
    required String deviceId,
    required String privateKey,
    required String publicKey,
  }) {
    final keyPair = SimpleKeyPairData(
      base64.decode(privateKey),
      publicKey: SimplePublicKey(base64.decode(publicKey), type: KeyPairType.x25519),
      type: KeyPairType.x25519,
    );
    return E2eIdentity(deviceId: deviceId, keyPair: keyPair, publicKey: publicKey);
  }

  Future<SecretKey> _wrapKey(
    E2eIdentity me,
    String otherPublicKey,
    String senderDeviceId,
    String recipientDeviceId,
  ) {
    final cacheKey = '$senderDeviceId>$recipientDeviceId>$otherPublicKey';
    return _wrapKeys[cacheKey] ??= () async {
      final shared = await _x25519.sharedSecretKey(
        keyPair: me.keyPair,
        remotePublicKey: SimplePublicKey(base64.decode(otherPublicKey), type: KeyPairType.x25519),
      );
      return _hkdf.deriveKey(
        secretKey: shared,
        nonce: utf8.encode(_label),
        info: utf8.encode('$_label/wrap/$senderDeviceId/$recipientDeviceId'),
      );
    }();
  }

  static List<int> _messageAad(String senderUserId, String receiverUserId) =>
      utf8.encode('$_label/msg/$senderUserId/$receiverUserId');

  static List<int> _keyAad(String senderDeviceId, String recipientDeviceId) =>
      utf8.encode('$_label/key/$senderDeviceId/$recipientDeviceId');

  static String _joined(SecretBox box) =>
      base64.encode(Uint8List.fromList([...box.cipherText, ...box.mac.bytes]));

  static SecretBox _split(String joined, String nonce) {
    final bytes = base64.decode(joined);
    if (bytes.length < 16) throw const FormatException('ciphertext too short');
    return SecretBox(
      bytes.sublist(0, bytes.length - 16),
      nonce: base64.decode(nonce),
      mac: Mac(bytes.sublist(bytes.length - 16)),
    );
  }

  /// Encrypts [plaintext] so that exactly [readers] (devices) can open it.
  Future<Map<String, dynamic>> encrypt({
    required String plaintext,
    required String senderUserId,
    required String receiverUserId,
    required E2eIdentity me,
    required List<DeviceKey> readers,
  }) async {
    final messageKey = await _aes.newSecretKey();
    final messageKeyBytes = await messageKey.extractBytes();
    final box = await _aes.encrypt(
      utf8.encode(plaintext),
      secretKey: messageKey,
      nonce: _aes.newNonce(),
      aad: _messageAad(senderUserId, receiverUserId),
    );

    final keys = <String, Map<String, String>>{};
    for (final reader in readers) {
      final wrapKey = await _wrapKey(me, reader.publicKey, me.deviceId, reader.deviceId);
      final wrapped = await _aes.encrypt(
        messageKeyBytes,
        secretKey: wrapKey,
        nonce: _aes.newNonce(),
        aad: _keyAad(me.deviceId, reader.deviceId),
      );
      keys[reader.deviceId] = {'n': base64.encode(wrapped.nonce), 'k': _joined(wrapped)};
    }

    return {
      'v': e2eVersion,
      'sd': me.deviceId,
      'n': base64.encode(box.nonce),
      'c': _joined(box),
      'k': keys,
    };
  }

  /// Opens a message, or returns null when this device holds no key for it
  /// (sent before this phone signed in) or it was tampered with.
  Future<String?> decrypt({
    required Map<String, dynamic> envelope,
    required String senderUserId,
    required String receiverUserId,
    required E2eIdentity me,
    required String senderDevicePublicKey,
  }) async {
    try {
      if (envelope['v'] != e2eVersion) return null;
      final senderDeviceId = envelope['sd'] as String;
      final entry = (envelope['k'] as Map?)?[me.deviceId] as Map?;
      if (entry == null) return null;

      final wrapKey = await _wrapKey(me, senderDevicePublicKey, senderDeviceId, me.deviceId);
      final messageKeyBytes = await _aes.decrypt(
        _split(entry['k'] as String, entry['n'] as String),
        secretKey: wrapKey,
        aad: _keyAad(senderDeviceId, me.deviceId),
      );
      final clear = await _aes.decrypt(
        _split(envelope['c'] as String, envelope['n'] as String),
        secretKey: SecretKey(messageKeyBytes),
        aad: _messageAad(senderUserId, receiverUserId),
      );
      return utf8.decode(clear);
    } on SecretBoxAuthenticationError {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// A 60-digit code two people can compare (in person or on a call) to
  /// confirm nobody - not even the server - swapped in a key. Both phones
  /// show the same code; it changes when either person signs in on a new
  /// phone. Shown as 12 groups of 5 digits.
  static Future<String> securityCode({
    required String userA,
    required List<String> keysA,
    required String userB,
    required List<String> keysB,
  }) async {
    Future<String> half(String user, List<String> keys) async {
      final sorted = [...keys]..sort();
      final hash = await Sha256().hash(utf8.encode('$_label/code/$user/${sorted.join(',')}'));
      final digits = StringBuffer();
      for (var i = 0; i < 6; i++) {
        final chunk = hash.bytes.sublist(i * 5, i * 5 + 5);
        // Multiply, not shift: on the web, bit shifts truncate to 32 bits.
        final value = chunk.fold<int>(0, (acc, b) => acc * 256 + b) % 100000;
        digits.write(value.toString().padLeft(5, '0'));
      }
      return digits.toString();
    }

    final a = await half(userA, keysA);
    final b = await half(userB, keysB);
    final joined = userA.compareTo(userB) < 0 ? '$a$b' : '$b$a';
    final groups = <String>[];
    for (var i = 0; i < joined.length; i += 5) {
      groups.add(joined.substring(i, i + 5));
    }
    return groups.join(' ');
  }
}
