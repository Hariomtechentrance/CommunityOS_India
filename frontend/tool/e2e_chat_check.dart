// Acts as a second phone for checking end-to-end encrypted chat against a
// LOCAL backend (it signs in through the dev-only demo login).
//
//   dart run tool/e2e_chat_check.dart --as tut_priya --with <userId> --send "Hello!"
//   dart run tool/e2e_chat_check.dart --as tut_priya --with <userId> --read
//   dart run tool/e2e_chat_check.dart --as tut_priya --with <userId> --code
//
// The "phone's" private key is kept in ~/.nikat-e2e-check/<user>.json so
// repeated runs behave like the same device. Uses the app's own crypto code
// (lib/core/e2e/e2e_crypto.dart), so it checks the real thing.
import 'dart:convert';
import 'dart:io';

import 'package:frontend/core/e2e/e2e_crypto.dart';

const api = 'http://localhost:3000';

Future<dynamic> _call(String method, String path, {String? token, Object? body}) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl(method, Uri.parse('$api$path'));
    req.headers.contentType = ContentType.json;
    if (token != null) req.headers.set('Authorization', 'Bearer $token');
    if (body != null) req.write(jsonEncode(body));
    final res = await req.close();
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode >= 400) throw HttpException('$method $path -> ${res.statusCode}: $text');
    return text.isEmpty ? null : jsonDecode(text);
  } finally {
    client.close();
  }
}

Future<E2eIdentity> _phone(String user) async {
  final file = File('${Platform.environment['HOME']}/.nikat-e2e-check/$user.json');
  if (!file.existsSync()) {
    final fresh = await E2eCrypto.newIdentity();
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode({
      'deviceId': fresh.deviceId,
      'privateKey': fresh.privateKey,
      'publicKey': fresh.publicKey,
    }));
  }
  final j = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return E2eCrypto.identityFrom(
    deviceId: j['deviceId'] as String,
    privateKey: j['privateKey'] as String,
    publicKey: j['publicKey'] as String,
  );
}

List<DeviceKey> _keys(dynamic list) =>
    (list as List).map((e) => DeviceKey.fromJson(e as Map<String, dynamic>)).toList();

Future<void> main(List<String> args) async {
  String arg(String name) {
    final i = args.indexOf(name);
    if (i < 0 || i + 1 >= args.length) throw ArgumentError('missing $name');
    return args[i + 1];
  }

  final me = arg('--as');
  final other = arg('--with');
  final login = await _call('POST', '/auth/demo-login/$me') as Map<String, dynamic>;
  final token = login['accessToken'] as String;
  final phone = await _phone(me);
  await _call('POST', '/e2e/devices', token: token, body: {'deviceId': phone.deviceId, 'publicKey': phone.publicKey});
  final crypto = E2eCrypto();

  if (args.contains('--send')) {
    final text = arg('--send');
    final theirs = _keys(await _call('GET', '/e2e/users/$other/devices', token: token));
    final mine = _keys(await _call('GET', '/e2e/users/$me/devices', token: token));
    if (theirs.isEmpty) {
      stdout.writeln('$other has no encryption key yet - nothing sent.');
      return;
    }
    final envelope = await crypto.encrypt(
      plaintext: text,
      senderUserId: me,
      receiverUserId: other,
      me: phone,
      readers: {for (final d in [...theirs, ...mine]) d.deviceId: d}.values.toList(),
    );
    final sent = await _call('POST', '/messages', token: token, body: {'toUserId': other, 'e2e': envelope});
    stdout.writeln('sent ${sent['id']} encrypted for ${(envelope['k'] as Map).length} device(s); '
        'server stored body="${sent['body']}"');
  }

  if (args.contains('--code')) {
    final mine = _keys(await _call('GET', '/e2e/users/$me/devices', token: token));
    final theirs = _keys(await _call('GET', '/e2e/users/$other/devices', token: token));
    stdout.writeln('security code: ${await E2eCrypto.securityCode(
      userA: me,
      keysA: mine.map((d) => d.publicKey).toList(),
      userB: other,
      keysB: theirs.map((d) => d.publicKey).toList(),
    )}');
  }

  if (args.contains('--read')) {
    final messages = await _call('GET', '/messages/with/$other', token: token) as List;
    final senders = {
      for (final m in messages)
        if ((m as Map)['e2e'] != null) (m['e2e'] as Map)['sd'] as String,
    };
    final devices = senders.isEmpty
        ? <String, DeviceKey>{}
        : {
            for (final d in _keys(await _call('GET', '/e2e/devices?ids=${senders.join(',')}', token: token)))
              d.deviceId: d,
          };
    for (final m in messages.cast<Map<String, dynamic>>().reversed.take(6).toList().reversed) {
      final from = m['senderId'] == me ? 'me' : 'them';
      if (m['e2e'] == null) {
        stdout.writeln('[plain]     $from: ${m['body']}');
        continue;
      }
      final env = Map<String, dynamic>.from(m['e2e'] as Map);
      final sender = devices[env['sd']];
      final text = sender == null
          ? null
          : await crypto.decrypt(
              envelope: env,
              senderUserId: m['senderId'] as String,
              receiverUserId: m['receiverId'] as String,
              me: phone,
              senderDevicePublicKey: sender.publicKey,
            );
      stdout.writeln('[encrypted] $from: ${text ?? '(no key on this device)'}');
    }
  }
}
