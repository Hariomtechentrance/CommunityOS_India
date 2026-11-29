import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';

import 'package:frontend/l10n/l10n.dart';

/// Order shown in the report sheet - the most serious harms first after the
/// common ones, so they're easy to find.
enum ReportReason {
  spam,
  harassment,
  hateSpeech,
  violence,
  inappropriateContent,
  childSafety,
  scam,
  impersonation,
  fakeAccount,
  other,
}

extension ReportReasonApi on ReportReason {
  /// Matches the backend's ReportReason enum (prisma/schema.prisma) exactly.
  String get apiValue => switch (this) {
    ReportReason.spam => 'SPAM',
    ReportReason.harassment => 'HARASSMENT',
    ReportReason.hateSpeech => 'HATE_SPEECH',
    ReportReason.violence => 'VIOLENCE',
    ReportReason.inappropriateContent => 'INAPPROPRIATE_CONTENT',
    ReportReason.childSafety => 'CHILD_SAFETY',
    ReportReason.scam => 'SCAM',
    ReportReason.impersonation => 'IMPERSONATION',
    ReportReason.fakeAccount => 'FAKE_ACCOUNT',
    ReportReason.other => 'OTHER',
  };

  String get label => switch (this) {
    ReportReason.spam => l10n.spam,
    ReportReason.harassment => l10n.harassmentOrBullying,
    ReportReason.hateSpeech => l10n.hateSpeech,
    ReportReason.violence => l10n.violenceOrThreats,
    ReportReason.inappropriateContent => l10n.inappropriateContent,
    ReportReason.childSafety => l10n.childSexualAbuseOrExploitation,
    ReportReason.scam => l10n.scamOrFraud,
    ReportReason.impersonation => l10n.pretendingToBeSomeoneElse,
    ReportReason.fakeAccount => l10n.fakeAccount,
    ReportReason.other => l10n.somethingElse,
  };
}

/// What is being reported - exactly one per report.
enum ReportTarget { user, post, reel, story, comment, reelComment }

extension on ReportTarget {
  String get field => switch (this) {
    ReportTarget.user => 'userId',
    ReportTarget.post => 'postId',
    ReportTarget.reel => 'reelId',
    ReportTarget.story => 'storyId',
    ReportTarget.comment => 'commentId',
    ReportTarget.reelComment => 'reelCommentId',
  };
}

class ReportsRepository {
  final ApiClient _client;

  ReportsRepository(this._client);

  Future<void> report(
    ReportTarget target,
    String id,
    ReportReason reason, {
    String? details,
  }) async {
    await _client.dio.post(
      '/reports',
      data: {
        target.field: id,
        'reason': reason.apiValue,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  }

  Future<void> reportUser(String userId, ReportReason reason, {String? details}) =>
      report(ReportTarget.user, userId, reason, details: details);

  Future<void> reportPost(String postId, ReportReason reason, {String? details}) =>
      report(ReportTarget.post, postId, reason, details: details);
}

final reportsRepositoryProvider = Provider<ReportsRepository>(
  (ref) => ReportsRepository(ref.read(apiClientProvider)),
);
