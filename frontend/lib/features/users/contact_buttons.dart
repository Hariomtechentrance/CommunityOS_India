import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_controller.dart';
import '../calls/call_service.dart';
import 'package:frontend/l10n/l10n.dart';

/// "Message" and "Call" buttons for getting in touch with another user
/// without either side seeing a phone number. Used wherever the app used to
/// show someone's number (marketplace sellers, society posts, join requests,
/// job applicants). Renders nothing for your own account.
class ContactButtons extends ConsumerWidget {
  final String userId;
  final String? name;

  const ContactButtons({super.key, required this.userId, this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionControllerProvider).value?.user;
    if (me == null || me.id == userId) return const SizedBox.shrink();
    final callService = ref.watch(callServiceProvider);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.chat_bubble_outline),
          tooltip: context.l10n.message,
          onPressed: () => context.push('/home/messages/$userId', extra: name),
        ),
        IconButton(
          icon: const Icon(Icons.call_outlined),
          tooltip: context.l10n.callNoNumberShared,
          onPressed: callService == null
              ? null
              : () => callService.call(userId, me.name ?? context.l10n.someone),
        ),
      ],
    );
  }
}
