import 'package:flutter/material.dart';

import 'package:frontend/l10n/l10n.dart';

/// Experimental, informational-only indicator - never a verified fact.
/// Shown when our best-effort AI detection flags a post's text as likely
/// AI-written. Tapping it explains the caveat so users don't treat it as
/// a moderation verdict.
class AiGeneratedBadge extends StatelessWidget {
  const AiGeneratedBadge({super.key, this.confidence});

  final int? confidence;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.l10n.ourAiDetectorThinksThisText,
      child: Chip(
        avatar: const Icon(Icons.smart_toy_outlined, size: 16),
        label: Text(
          confidence != null
              ? context.l10n.possiblyAiWritten('$confidence')
              : context.l10n.possiblyAiWritten2,
        ),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
