import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/e2e/e2e_crypto.dart';

Future<E2eIdentity> _device() async {
  final id = await E2eCrypto.newIdentity();
  return E2eCrypto.identityFrom(
    deviceId: id.deviceId,
    privateKey: id.privateKey,
    publicKey: id.publicKey,
  );
}

DeviceKey _key(E2eIdentity d, String userId) =>
    DeviceKey(deviceId: d.deviceId, userId: userId, publicKey: d.publicKey);

void main() {
  late E2eIdentity alicePhone, aliceTablet, bobPhone, eve;

  setUp(() async {
    alicePhone = await _device();
    aliceTablet = await _device();
    bobPhone = await _device();
    eve = await _device();
  });

  Future<Map<String, dynamic>> send(String text) => E2eCrypto().encrypt(
        plaintext: text,
        senderUserId: 'alice',
        receiverUserId: 'bob',
        me: alicePhone,
        readers: [_key(bobPhone, 'bob'), _key(alicePhone, 'alice'), _key(aliceTablet, 'alice')],
      );

  Future<String?> open(Map<String, dynamic> env, E2eIdentity me,
          {String sender = 'alice', String receiver = 'bob'}) =>
      E2eCrypto().decrypt(
        envelope: env,
        senderUserId: sender,
        receiverUserId: receiver,
        me: me,
        senderDevicePublicKey: alicePhone.publicKey,
      );

  test('device ids match what the server accepts', () {
    expect(RegExp(r'^[A-Za-z0-9_-]{16,64}$').hasMatch(alicePhone.deviceId), isTrue);
  });

  test('the recipient and all of the sender\'s devices can read it', () async {
    final env = await send('Is the 2BHK still available? 🏠');
    expect(await open(env, bobPhone), 'Is the 2BHK still available? 🏠');
    expect(await open(env, alicePhone), 'Is the 2BHK still available? 🏠');
    expect(await open(env, aliceTablet), 'Is the 2BHK still available? 🏠');
  });

  test('the envelope holds no readable text', () async {
    final env = await send('meet at gate 3');
    expect(jsonEncode(env).contains('gate'), isFalse);
  });

  test('a device that was not given a key cannot read it', () async {
    final env = await send('secret');
    expect(await open(env, eve), isNull);
  });

  test('a changed byte is detected, not shown', () async {
    final env = await send('pay 500');
    final bytes = base64.decode(env['c'] as String);
    bytes[0] ^= 1;
    env['c'] = base64.encode(bytes);
    expect(await open(env, bobPhone), isNull);
  });

  test('a message moved into a different conversation is rejected', () async {
    final env = await send('hello bob');
    expect(await open(env, bobPhone, receiver: 'carol'), isNull);
  });

  test('a key wrapped for one device cannot be reused for another', () async {
    final env = await send('hi');
    final keys = env['k'] as Map<String, Map<String, String>>;
    keys[eve.deviceId] = keys[bobPhone.deviceId]!;
    expect(await open(env, eve), isNull);
  });

  test('both people see the same security code', () async {
    final a = await E2eCrypto.securityCode(
        userA: 'alice', keysA: [alicePhone.publicKey, aliceTablet.publicKey],
        userB: 'bob', keysB: [bobPhone.publicKey]);
    final b = await E2eCrypto.securityCode(
        userA: 'bob', keysA: [bobPhone.publicKey],
        userB: 'alice', keysB: [aliceTablet.publicKey, alicePhone.publicKey]);
    expect(a, b);
    expect(RegExp(r'^(\d{5} ){11}\d{5}$').hasMatch(a), isTrue);
    final changed = await E2eCrypto.securityCode(
        userA: 'alice', keysA: [alicePhone.publicKey],
        userB: 'bob', keysB: [eve.publicKey]);
    expect(changed, isNot(a));
  });
}
