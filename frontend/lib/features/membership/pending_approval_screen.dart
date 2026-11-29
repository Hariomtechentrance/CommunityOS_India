import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/session/session_controller.dart';

import 'package:frontend/l10n/l10n.dart';

class PendingApprovalScreen extends ConsumerWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider).value;
    final societyName = session?.society?.name ?? 'your society';

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.hourglass_top, size: 48),
                const SizedBox(height: 16),
                Text(
                  context.l10n.waitingForApproval,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.yourRequestToJoinIsPending(societyName),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => ref.read(sessionControllerProvider.notifier).refreshMembership(),
                  child: Text(context.l10n.checkAgain),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.read(sessionControllerProvider.notifier).leaveSociety(),
                  child: Text(context.l10n.chooseADifferentSociety),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
