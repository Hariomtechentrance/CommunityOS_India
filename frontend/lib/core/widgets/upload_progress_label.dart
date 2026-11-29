import 'package:flutter/material.dart';
import '../media_upload_service.dart';

import 'package:frontend/l10n/l10n.dart';

/// Busy-state content for a submit button while media uploads. On-device
/// video compression can take tens of seconds, so once progress is known it
/// shows a determinate ring (and, unless [compact], the stage and percent)
/// rather than a spinner that looks frozen.
class UploadProgressLabel extends StatelessWidget {
  final UploadStage? stage;
  final double fraction;
  final bool compact;

  const UploadProgressLabel({super.key, this.stage, this.fraction = 0, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final ring = SizedBox(
      height: 20,
      width: 20,
      child: CircularProgressIndicator(strokeWidth: 2, value: stage == null ? null : fraction),
    );
    if (stage == null || compact) return ring;
    final percent = (fraction * 100).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ring,
        const SizedBox(width: 10),
        Text(
          stage == UploadStage.compressing
              ? context.l10n.compressingVideo(percent)
              : context.l10n.uploading(percent),
        ),
      ],
    );
  }
}
