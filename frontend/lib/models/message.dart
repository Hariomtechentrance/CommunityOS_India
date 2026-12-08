import 'user.dart';

enum MessageKind { text, sticker }

MessageKind messageKindFromJson(String? value) =>
    value == 'STICKER' ? MessageKind.sticker : MessageKind.text;

String messageKindToJson(MessageKind kind) =>
    kind == MessageKind.sticker ? 'STICKER' : 'TEXT';

class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;

  /// The text to show. For an end-to-end encrypted message this is filled in
  /// on the phone after decrypting (see E2eService.open) - the server only
  /// ever has [e2e].
  final String body;
  final MessageKind kind;
  final DateTime createdAt;

  /// The encrypted envelope, or null for a message sent without encryption.
  final Map<String, dynamic>? e2e;

  /// Encrypted, but this phone has no key for it (e.g. it was sent before
  /// the user signed in here).
  final bool unreadable;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.body,
    this.kind = MessageKind.text,
    required this.createdAt,
    this.e2e,
    this.unreadable = false,
  });

  bool get encrypted => e2e != null;

  /// This message with its decrypted [text], or marked unreadable when null.
  ChatMessage opened(String? text) => ChatMessage(
        id: id,
        senderId: senderId,
        receiverId: receiverId,
        body: text ?? '',
        kind: kind,
        createdAt: createdAt,
        e2e: e2e,
        unreadable: text == null,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        senderId: json['senderId'] as String,
        receiverId: json['receiverId'] as String,
        body: json['body'] as String? ?? '',
        kind: messageKindFromJson(json['kind'] as String?),
        createdAt: DateTime.parse(json['createdAt'].toString()),
        e2e: json['e2e'] is Map ? Map<String, dynamic>.from(json['e2e'] as Map) : null,
      );
}

class ChatThread {
  final AppUser otherUser;
  final ChatMessage lastMessage;

  ChatThread({required this.otherUser, required this.lastMessage});

  factory ChatThread.fromJson(Map<String, dynamic> json) => ChatThread(
        otherUser: AppUser.fromJson(json['otherUser'] as Map<String, dynamic>),
        lastMessage: ChatMessage.fromJson(json['lastMessage'] as Map<String, dynamic>),
      );
}
