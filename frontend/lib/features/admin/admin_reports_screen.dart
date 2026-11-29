import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/relative_time.dart';
import '../../core/widgets/max_width_box.dart';
import 'admin_repository.dart';

/// Moderation queue: everything users reported (accounts, posts, reels,
/// stories, comments), with the actions a moderator needs - take the content
/// down, suspend the person behind it, or close the report.
class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  String? _status = 'OPEN';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref.read(adminRepositoryProvider).listReports(status: _status);
      setState(() {
        _items = (page['items'] as List).cast<Map<String, dynamic>>();
        _total = page['total'] as int;
      });
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _act(Future<void> Function() action, String done) async {
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<bool> _confirm(String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Confirm')),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reports ($_total)')),
      body: MaxWidthBox(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (value, label) in const [
                    ('OPEN', 'Open'),
                    ('REVIEWED', 'Actioned'),
                    ('DISMISSED', 'Dismissed'),
                    (null, 'All'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _status == value,
                      onSelected: (_) {
                        setState(() => _status = value);
                        _load();
                      },
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text(_error!))])
                    : _items.isEmpty
                    ? ListView(
                        children: const [
                          Padding(padding: EdgeInsets.all(24), child: Text('Nothing here - all caught up.')),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: _items.length,
                        itemBuilder: (context, i) => _reportCard(_items[i]),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reportCard(Map<String, dynamic> r) {
    final target = _Target.of(r);
    final reporter = r['reporter'] as Map<String, dynamic>?;
    final open = r['status'] == 'OPEN';
    final repo = ref.read(adminRepositoryProvider);
    final serious = r['reason'] == 'CHILD_SAFETY' || r['reason'] == 'VIOLENCE';

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      shape: serious
          ? RoundedRectangleBorder(
              side: const BorderSide(color: Colors.red, width: 2),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(_reasonLabel(r['reason'] as String)),
                  backgroundColor: serious ? Colors.red.shade50 : null,
                ),
                const SizedBox(width: 8),
                Text(target.kind, style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                Text(
                  relativeTime(DateTime.parse(r['createdAt'] as String)),
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (target.gone)
              const Text('The reported content has already been removed.', style: TextStyle(color: Colors.black54))
            else ...[
              if (target.owner != null)
                Text('By ${_who(target.owner!)}', style: const TextStyle(fontWeight: FontWeight.w600)),
              if (target.text != null && target.text!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(target.text!, maxLines: 6, overflow: TextOverflow.ellipsis),
                ),
              if (target.imageUrl != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(imageUrl: target.imageUrl!, height: 160, fit: BoxFit.cover),
                  ),
                ),
            ],
            if ((r['details'] as String?)?.isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Reporter says: ${r['details']}', style: const TextStyle(fontStyle: FontStyle.italic)),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Reported by ${reporter == null ? 'unknown' : _who(reporter)} · ${r['status']}',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (open && target.isContent && !target.gone)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Remove content'),
                    onPressed: () async {
                      if (!await _confirm('Remove this ${target.kind.toLowerCase()}?', 'It is deleted for everyone and cannot be restored.')) return;
                      await _act(() => repo.removeReportedContent(r['id'] as String), 'Content removed');
                    },
                  ),
                if (target.owner != null)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.block, size: 18),
                    label: const Text('Suspend author'),
                    onPressed: () async {
                      if (!await _confirm('Suspend ${_who(target.owner!)}?', 'They are signed out and cannot use NIKAT until unsuspended (Users screen).')) return;
                      await _act(() async {
                        await repo.setSuspended(target.owner!['id'] as String, true);
                        if (open) await repo.setReportStatus(r['id'] as String, 'REVIEWED');
                      }, 'Account suspended');
                    },
                  ),
                if (target.owner != null)
                  TextButton(
                    onPressed: () => context.push('/admin/users/${target.owner!['id']}'),
                    child: const Text('View account'),
                  ),
                if (open)
                  TextButton(
                    onPressed: () => _act(() => repo.setReportStatus(r['id'] as String, 'DISMISSED'), 'Report dismissed'),
                    child: const Text('Dismiss'),
                  ),
                if (open)
                  TextButton(
                    onPressed: () => _act(() => repo.setReportStatus(r['id'] as String, 'REVIEWED'), 'Marked as handled'),
                    child: const Text('Mark handled'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _who(Map<String, dynamic> u) {
    final name = (u['name'] as String?)?.trim();
    final handle = u['username'] as String?;
    if (name != null && name.isNotEmpty) return handle == null ? name : '$name (@$handle)';
    return handle == null ? 'unnamed user' : '@$handle';
  }

  String _reasonLabel(String reason) => switch (reason) {
    'SPAM' => 'Spam',
    'HARASSMENT' => 'Harassment',
    'HATE_SPEECH' => 'Hate speech',
    'VIOLENCE' => 'Violence / threats',
    'INAPPROPRIATE_CONTENT' => 'Inappropriate',
    'CHILD_SAFETY' => 'CHILD SAFETY',
    'SCAM' => 'Scam',
    'IMPERSONATION' => 'Impersonation',
    'FAKE_ACCOUNT' => 'Fake account',
    _ => 'Other',
  };
}

/// What a report points at, flattened for display.
class _Target {
  final String kind;
  final bool isContent;
  final bool gone;
  final Map<String, dynamic>? owner;
  final String? text;
  final String? imageUrl;

  const _Target(this.kind, {this.isContent = true, this.gone = false, this.owner, this.text, this.imageUrl});

  factory _Target.of(Map<String, dynamic> r) {
    Map<String, dynamic>? m(String k) => r[k] as Map<String, dynamic>?;
    if (r['reportedUserId'] != null) {
      return _Target('Account', isContent: false, owner: m('reportedUser'), gone: m('reportedUser') == null);
    }
    if (r['reportedPostId'] != null || m('reportedPost') != null) {
      final p = m('reportedPost');
      if (p == null) return const _Target('Post', gone: true);
      final images = (p['imageUrls'] as List?)?.cast<String>() ?? const [];
      return _Target(
        'Post',
        owner: p['user'] as Map<String, dynamic>?,
        text: '${p['title']}\n${p['description']}',
        imageUrl: images.isNotEmpty ? images.first : null,
      );
    }
    if (r['reportedReelId'] != null) {
      final p = m('reportedReel');
      if (p == null) return const _Target('Reel', gone: true);
      final video = p['videoUrl'] as String?;
      return _Target(
        'Reel',
        owner: p['user'] as Map<String, dynamic>?,
        text: p['caption'] as String?,
        imageUrl: video == null ? null : '${video.substring(0, video.lastIndexOf('.'))}.jpg',
      );
    }
    if (r['reportedStoryId'] != null) {
      final p = m('reportedStory');
      if (p == null) return const _Target('Story', gone: true);
      final media = p['mediaUrl'] as String;
      final isVideo = p['mediaType'] == 'VIDEO';
      return _Target(
        'Story',
        owner: p['user'] as Map<String, dynamic>?,
        imageUrl: isVideo ? '${media.substring(0, media.lastIndexOf('.'))}.jpg' : media,
      );
    }
    for (final key in ['reportedComment', 'reportedReelComment']) {
      if (r['${key}Id'] != null) {
        final c = m(key);
        if (c == null) return const _Target('Comment', gone: true);
        return _Target('Comment', owner: c['author'] as Map<String, dynamic>?, text: c['body'] as String?);
      }
    }
    return const _Target('Unknown', isContent: false, gone: true);
  }
}
