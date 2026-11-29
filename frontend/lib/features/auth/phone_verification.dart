import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_controller.dart';
import 'auth_repository.dart';

/// Carries whatever Firebase gives back from starting phone verification -
/// a [ConfirmationResult] on web, or a raw verificationId on Android/iOS,
/// since `signInWithPhoneNumber`/`ConfirmationResult` are web-only APIs and
/// mobile instead uses the callback-based `verifyPhoneNumber`.
class PhoneVerificationPending {
  final ConfirmationResult? webConfirmation;
  final String? nativeVerificationId;
  final bool isLinking;

  const PhoneVerificationPending.web(ConfirmationResult confirmation, {this.isLinking = false})
      : webConfirmation = confirmation,
        nativeVerificationId = null;

  const PhoneVerificationPending.native(String verificationId, {required this.isLinking})
      : webConfirmation = null,
        nativeVerificationId = verificationId;
}

Future<void> completeFirebaseSignIn(WidgetRef ref, User firebaseUser) async {
  // Force a fresh token: right after linking a new credential (e.g. phone
  // linked onto a Google account), a cached token can still predate the
  // link and miss the phone_number claim the backend requires.
  final idToken = await firebaseUser.getIdToken(true);
  final result = await ref.read(authRepositoryProvider).verifyFirebaseToken(idToken!);
  await ref.read(sessionControllerProvider.notifier).loginWith(result.accessToken, result.user);
}

/// After a phone number is linked from Settings: back to Settings with a
/// confirmation, instead of leaving the user on the code screen.
void finishPhoneLink(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Mobile number added to your account')),
  );
  context.go('/home/settings');
}

String phoneAuthErrorMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'credential-already-in-use':
    case 'account-exists-with-different-credential':
      return 'This number already belongs to another NIKAT account. To use '
          'that account, log out and sign in with this phone number instead.';
    case 'provider-already-linked':
      return 'A mobile number is already linked to this account.';
    case 'invalid-phone-number':
      return 'That phone number looks wrong - include the country code, e.g. +919876543210.';
    case 'invalid-verification-code':
      return "That code isn't right. Check the SMS and try again.";
    case 'session-expired':
      return 'The code expired. Go back and request a new one.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a while and try again.';
    default:
      return e.message ?? 'Verification failed. Please try again.';
  }
}
