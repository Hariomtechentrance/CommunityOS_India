import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_controller.dart';
import 'auth_repository.dart';

import 'package:frontend/l10n/l10n.dart';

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
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(context.l10n.mobileNumberAddedToYourAccount)));
  context.go('/home/settings');
}

String phoneAuthErrorMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'credential-already-in-use':
    case 'account-exists-with-different-credential':
      return l10n.thisNumberAlreadyBelongsToAnother;
    case 'provider-already-linked':
      return l10n.aMobileNumberIsAlreadyLinked;
    case 'invalid-phone-number':
      return l10n.thatPhoneNumberLooksWrongInclude;
    case 'invalid-verification-code':
      return l10n.thatCodeIsnTRightCheck;
    case 'session-expired':
      return l10n.theCodeExpiredGoBackAnd;
    case 'too-many-requests':
      return l10n.tooManyAttemptsPleaseWaitA;
    default:
      return e.message ?? l10n.verificationFailedPleaseTryAgain;
  }
}
