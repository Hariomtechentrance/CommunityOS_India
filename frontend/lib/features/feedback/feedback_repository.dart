import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';

import 'package:frontend/l10n/l10n.dart';

enum FeedbackCategory { bug, suggestion, review, other }

extension FeedbackCategoryApi on FeedbackCategory {
  /// Matches the backend's FeedbackCategory enum (prisma/schema.prisma) exactly.
  String get apiValue => switch (this) {
    FeedbackCategory.bug => 'BUG',
    FeedbackCategory.suggestion => 'SUGGESTION',
    FeedbackCategory.review => 'REVIEW',
    FeedbackCategory.other => 'OTHER',
  };

  String get label => switch (this) {
    FeedbackCategory.bug => l10n.reportABug,
    FeedbackCategory.suggestion => l10n.suggestAFeature,
    FeedbackCategory.review => l10n.leaveAReview,
    FeedbackCategory.other => l10n.somethingElse,
  };
}

class FeedbackRepository {
  final ApiClient _client;

  FeedbackRepository(this._client);

  Future<void> submit(FeedbackCategory category, String message, {int? rating}) async {
    await _client.dio.post(
      '/feedback',
      data: {'category': category.apiValue, 'message': message, 'rating': ?rating},
    );
  }
}

final feedbackRepositoryProvider = Provider<FeedbackRepository>(
  (ref) => FeedbackRepository(ref.read(apiClientProvider)),
);
