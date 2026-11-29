import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import 'reports_repository.dart';

import 'package:frontend/l10n/l10n.dart';

/// Reason-picker bottom sheet for reporting anything users can post - an
/// account, post, reel, story or comment. Pass exactly one id. Shows its own
/// success/error snackbar, so callers just fire-and-forget.
Future<void> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  String? userId,
  String? postId,
  String? reelId,
  String? storyId,
  String? commentId,
  String? reelCommentId,
}) async {
  final targets = <ReportTarget, String?>{
    ReportTarget.user: userId,
    ReportTarget.post: postId,
    ReportTarget.reel: reelId,
    ReportTarget.story: storyId,
    ReportTarget.comment: commentId,
    ReportTarget.reelComment: reelCommentId,
  }..removeWhere((_, id) => id == null);
  assert(targets.length == 1, 'Pass exactly one thing to report');
  final target = targets.entries.single;

  final reason = await showModalBottomSheet<ReportReason>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                context.l10n.report,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            for (final r in ReportReason.values)
              ListTile(title: Text(r.label), onTap: () => Navigator.of(context).pop(r)),
          ],
        ),
      ),
    ),
  );
  if (reason == null || !context.mounted) return;

  try {
    await ref.read(reportsRepositoryProvider).report(target.key, target.value!, reason);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.thanksForLettingUsKnowWe)));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
  }
}
