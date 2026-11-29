import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/session/session_controller.dart';
import '../reports/report_sheet.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/reel.dart';
import 'reels_repository.dart';

import 'package:frontend/l10n/l10n.dart';

class ReelCommentsSheet extends ConsumerStatefulWidget {
  final String reelId;

  /// Owners can delete any comment on their reel.
  final bool isMyReel;

  const ReelCommentsSheet({super.key, required this.reelId, this.isMyReel = false});

  @override
  ConsumerState<ReelCommentsSheet> createState() => _ReelCommentsSheetState();
}

class _ReelCommentsSheetState extends ConsumerState<ReelCommentsSheet> {
  String? get _myId => ref.read(sessionControllerProvider).value?.user?.id;

  Future<void> _delete(String commentId) async {
    try {
      await ref.read(reelsRepositoryProvider).deleteComment(widget.reelId, commentId);
      setState(() => _comments = _comments.where((c) => c.id != commentId).toList());
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  final _controller = TextEditingController();
  bool _loading = true;
  bool _posting = false;
  String? _error;
  List<ReelComment> _comments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final comments = await ref.read(reelsRepositoryProvider).listComments(widget.reelId);
      if (!mounted) return;
      setState(() => _comments = comments);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _post() async {
    final body = _controller.text.trim();
    if (body.isEmpty) return;
    setState(() => _posting = true);
    try {
      final comment = await ref.read(reelsRepositoryProvider).addComment(widget.reelId, body);
      if (!mounted) return;
      setState(() => _comments = [..._comments, comment]);
      _controller.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                context.l10n.comments2,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text(_error!))
                  : _comments.isEmpty
                  ? Center(child: Text(context.l10n.noCommentsYet))
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: _comments.length,
                      itemBuilder: (context, index) {
                        final c = _comments[index];
                        final mine = c.author?.id != null && c.author?.id == _myId;
                        return ListTile(
                          leading: UserAvatar(avatarUrl: c.author?.avatarUrl),
                          title: Text(c.author?.name ?? context.l10n.someone),
                          subtitle: Text(c.body),
                          trailing: _myId == null
                              ? null
                              : PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, size: 20),
                                  onSelected: (value) => value == 'report'
                                      ? showReportSheet(context, ref, reelCommentId: c.id)
                                      : _delete(c.id),
                                  itemBuilder: (context) => [
                                    if (mine || widget.isMyReel)
                                      PopupMenuItem(value: 'delete', child: Text(context.l10n.actionDelete)),
                                    if (!mine) PopupMenuItem(value: 'report', child: Text(context.l10n.report)),
                                  ],
                                ),
                        );
                      },
                    ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: InputDecoration(
                          hintText: context.l10n.addAComment,
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _posting ? null : _post,
                      icon: _posting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
