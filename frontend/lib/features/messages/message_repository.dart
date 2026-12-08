import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/e2e/e2e_service.dart';
import '../../models/message.dart';

class MessageRepository {
  final ApiClient _client;
  final E2eService? _e2e;

  MessageRepository(this._client, this._e2e);

  Future<List<ChatThread>> listThreads() async {
    final res = await _client.dio.get('/messages/threads');
    final threads = (res.data as List)
        .map((e) => ChatThread.fromJson(e as Map<String, dynamic>))
        .toList();
    final e2e = _e2e;
    if (e2e == null) return threads;
    final previews = await e2e.openAll(threads.map((t) => t.lastMessage).toList());
    return [
      for (var i = 0; i < threads.length; i++)
        ChatThread(otherUser: threads[i].otherUser, lastMessage: previews[i]),
    ];
  }

  Future<List<ChatMessage>> getThread(String otherUserId) async {
    final res = await _client.dio.get('/messages/with/$otherUserId');
    final messages = (res.data as List)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
    return _e2e?.openAll(messages) ?? messages;
  }

  /// Sends [body] end-to-end encrypted when [toUserId]'s app supports it,
  /// otherwise as plain text (the chat screen says which).
  Future<ChatMessage> send(String toUserId, String body, {MessageKind kind = MessageKind.text}) async {
    final e2e = _e2e;
    for (var attempt = 0; ; attempt++) {
      final envelope = await e2e?.encryptFor(toUserId, body);
      try {
        final res = await _client.dio.post(
          '/messages',
          data: {
            'toUserId': toUserId,
            'kind': messageKindToJson(kind),
            if (envelope != null) 'e2e': envelope else 'body': body,
          },
        );
        final message = ChatMessage.fromJson(res.data as Map<String, dynamic>);
        if (envelope == null) return message;
        e2e!.remember(message.id, body);
        return message.opened(body);
      } on DioException catch (e) {
        // 409: someone signed in or out on a phone in between; 426: they
        // just updated to an app with encryption. Fetch keys again, once.
        final status = e.response?.statusCode;
        if (attempt == 0 && e2e != null && (status == 409 || status == 426)) continue;
        rethrow;
      }
    }
  }
}

final messageRepositoryProvider = Provider<MessageRepository>(
  (ref) => MessageRepository(ref.read(apiClientProvider), ref.watch(e2eServiceProvider)),
);
