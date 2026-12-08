import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/curated_emoji.dart';
import '../../core/e2e/e2e_service.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/max_width_box.dart';
import '../../models/message.dart';
import 'message_repository.dart';
import 'message_service.dart';

import 'package:frontend/l10n/l10n.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String otherUserId;
  final String? otherUserName;

  const ChatScreen({super.key, required this.otherUserId, this.otherUserName});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _loading = true;
  String? _error;
  List<ChatMessage> _messages = [];
  MessageService? _messageService;
  bool _showEmojiPicker = false;

  /// Whether the other person's app can receive end-to-end encrypted
  /// messages (null while checking or if the check failed).
  bool? _encrypted;

  @override
  void initState() {
    super.initState();
    _load();
    _checkEncryption();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messageService = ref.read(messageServiceProvider);
      _messageService?.incoming.addListener(_onIncoming);
    });
  }

  Future<void> _checkEncryption() async {
    final e2e = ref.read(e2eServiceProvider);
    if (e2e == null) return;
    try {
      final devices = await e2e.devicesOf(widget.otherUserId);
      if (mounted) setState(() => _encrypted = devices.isNotEmpty);
    } catch (_) {
      // Leave the banner out rather than guess.
    }
  }

  Future<void> _onIncoming() async {
    final raw = _messageService?.incoming.value;
    if (raw == null) return;
    final isForThisThread =
        raw.senderId == widget.otherUserId || raw.receiverId == widget.otherUserId;
    if (!isForThisThread) return;
    if (_messages.any((m) => m.id == raw.id)) return;
    final message = await ref.read(e2eServiceProvider)?.open(raw) ?? raw;
    if (!mounted || _messages.any((m) => m.id == message.id)) return;
    // A message from them that's encrypted means their app now supports it.
    if (message.encrypted && message.senderId == widget.otherUserId) _encrypted = true;
    setState(() => _messages = [..._messages, message]);
    _scrollToBottom();
  }

  Future<void> _showSecurityCode() async {
    final e2e = ref.read(e2eServiceProvider);
    if (e2e == null) return;
    final name = widget.otherUserName ?? context.l10n.someone;
    String? code;
    try {
      code = await e2e.securityCodeWith(widget.otherUserId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_outline),
        title: Text(context.l10n.e2eSecurityCode),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (code != null)
              SelectableText(
                code,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 18,
                  letterSpacing: 1.5,
                  height: 1.6,
                ),
              )
            else
              Text(context.l10n.e2eOffBanner(name)),
            if (code != null) ...[
              const SizedBox(height: 16),
              Text(context.l10n.e2eSecurityCodeHelp(name)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    );
  }

  Widget _encryptionBanner(BuildContext context) {
    final encrypted = _encrypted;
    if (encrypted == null) return const SizedBox.shrink();
    final name = widget.otherUserName ?? context.l10n.someone;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: encrypted ? scheme.secondaryContainer.withValues(alpha: 0.5) : scheme.errorContainer,
      child: InkWell(
        onTap: encrypted ? _showSecurityCode : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(encrypted ? Icons.lock_outline : Icons.lock_open_outlined, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  encrypted ? context.l10n.e2eOnBanner(name) : context.l10n.e2eOffBanner(name),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final messages = await ref.read(messageRepositoryProvider).getThread(widget.otherUserId);
      setState(() => _messages = messages);
      _scrollToBottom();
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  Future<void> _send({String? overrideBody, MessageKind kind = MessageKind.text}) async {
    final body = overrideBody ?? _textController.text.trim();
    if (body.isEmpty) return;
    if (overrideBody == null) _textController.clear();
    try {
      final message = await ref
          .read(messageRepositoryProvider)
          .send(widget.otherUserId, body, kind: kind);
      // The live push of this same message can arrive first (it also goes
      // to the sender's other phones) - keep one copy.
      setState(() => _messages = [..._messages.where((m) => m.id != message.id), message]);
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  void _toggleEmojiPicker() {
    setState(() => _showEmojiPicker = !_showEmojiPicker);
  }

  Future<void> _showStickerPicker() async {
    final sticker = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 6,
        children: curatedEmoji
            .map(
              (sticker) => InkWell(
                onTap: () => Navigator.of(context).pop(sticker),
                child: Center(child: Text(sticker, style: const TextStyle(fontSize: 28))),
              ),
            )
            .toList(),
      ),
    );
    if (sticker != null) {
      await _send(overrideBody: sticker, kind: MessageKind.sticker);
    }
  }

  @override
  void dispose() {
    _messageService?.incoming.removeListener(_onIncoming);
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref.watch(sessionControllerProvider).value?.user?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.otherUserName ?? context.l10n.chat),
        actions: [
          if (_encrypted == true)
            IconButton(
              icon: const Icon(Icons.lock_outline),
              tooltip: context.l10n.e2eVerifyEncryption,
              onPressed: _showSecurityCode,
            ),
        ],
      ),
      body: MaxWidthBox(
        child: Column(
          children: [
            _encryptionBanner(context),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text(_error!))
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final isMine = message.senderId == myId;
                        final isSticker =
                            message.kind == MessageKind.sticker && !message.unreadable;
                        return Align(
                          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: isSticker
                                ? const EdgeInsets.all(4)
                                : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            constraints: const BoxConstraints(maxWidth: 420),
                            decoration: isSticker
                                ? null
                                : BoxDecoration(
                                    color: isMine
                                        ? Theme.of(context).colorScheme.primaryContainer
                                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                            child: message.unreadable
                                ? Text(
                                    context.l10n.e2eCantOpenHere,
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      color: Colors.black54,
                                    ),
                                  )
                                : Text(
                                    message.body,
                                    style: isSticker ? const TextStyle(fontSize: 48) : null,
                                  ),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.emoji_emotions_outlined),
                      tooltip: context.l10n.emoji,
                      onPressed: _toggleEmojiPicker,
                    ),
                    IconButton(
                      icon: const Icon(Icons.auto_awesome_outlined),
                      tooltip: context.l10n.stickers,
                      onPressed: _showStickerPicker,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        decoration: InputDecoration(
                          hintText: context.l10n.message,
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      // White icon on the navy filled background (the theme
                      // otherwise makes icon-button icons navy = invisible).
                      style: IconButton.styleFrom(foregroundColor: Colors.white),
                      tooltip: context.l10n.send,
                      icon: const Icon(Icons.send),
                      onPressed: () => _send(),
                    ),
                  ],
                ),
              ),
            ),
            if (_showEmojiPicker)
              SizedBox(
                height: 280,
                child: EmojiPicker(
                  onEmojiSelected: (category, emoji) {
                    _textController.text += emoji.emoji;
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
