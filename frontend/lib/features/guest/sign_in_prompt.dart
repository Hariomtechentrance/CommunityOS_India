import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme.dart';
import '../auth/google_auth.dart';

import 'package:frontend/l10n/l10n.dart';
import '../../core/legal.dart';

/// True while nobody is signed in - the app is showing read-only guest
/// content (see GuestHomeScreen).
bool isGuest(WidgetRef ref) =>
    !(ref.read(sessionControllerProvider).value?.isAuthenticated ?? false);

/// Shown when a logged-out visitor tries to do something that needs an
/// account (like, comment, post, chat...). One tap on Google signs them in
/// right here; the router then takes them on to the full app (or the
/// one-time location step for brand-new accounts).
Future<void> showSignInPrompt(BuildContext context, {required String reason}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _SignInSheet(reason: reason),
  );
}

class _SignInSheet extends ConsumerStatefulWidget {
  final String reason;

  const _SignInSheet({required this.reason});

  @override
  ConsumerState<_SignInSheet> createState() => _SignInSheetState();
}

class _SignInSheetState extends ConsumerState<_SignInSheet> {
  bool _loading = false;
  String? _error;

  Future<void> _google() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final signedIn = await GoogleAuth.signIn(ref);
      if (signedIn && mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = googleSignInErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openLoginScreen() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/login');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/images/nikat_logo.jpg', height: 56, width: 56),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.joinNikat,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: nikatNavy),
            ),
            const SizedBox(height: 6),
            Text(
              widget.reason,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 20),
            if (kIsWeb)
              // Google's web sign-in button only renders on the login page.
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: _openLoginScreen,
                child: Text(context.l10n.signIn),
              )
            else
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: nikatNavy,
                ),
                onPressed: _loading ? null : _google,
                icon: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const GoogleMark(),
                label: Text(context.l10n.continueWithGoogle, style: TextStyle(fontSize: 16)),
              ),
            TextButton(
              onPressed: _loading ? null : _openLoginScreen,
              child: Text(context.l10n.usePhoneNumberInstead),
            ),
            const SizedBox(height: 8),
            const LegalConsentNote(),
            if (_error != null)
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
