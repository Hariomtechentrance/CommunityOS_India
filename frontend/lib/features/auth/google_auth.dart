import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/google_signin_config.dart';
import 'phone_verification.dart';

import 'package:frontend/l10n/l10n.dart';

/// "Continue with Google" - the primary way into the app. No OTP and no
/// phone number needed: Google has already verified the account, and a
/// phone can be added later from Settings if the user wants.
///
/// Shared by the login screen and the guest "sign in to continue" sheet.
class GoogleAuth {
  GoogleAuth._();

  // GoogleSignIn.initialize() may only be called once per app run - the
  // login screen used to call it on every visit, so a second visit failed.
  static Future<void>? _initialized;

  static Future<void> ensureInitialized() => _initialized ??= _initialize();

  static Future<void> _initialize() async {
    final signIn = GoogleSignIn.instance;
    // Web's Google Identity Services widget needs its own OAuth client id.
    // Android/iOS instead pass the same web client as serverClientId, so
    // native sign-in returns a Firebase-compatible ID token.
    if (kIsWeb) {
      await signIn.initialize(clientId: googleSignInWebClientId);
    } else {
      await signIn.initialize(serverClientId: googleSignInWebClientId);
    }
  }

  /// Mobile only (web renders Google's own button - see the login screen).
  /// Shows the Google account picker; returns false if the user backed out.
  static Future<bool> signIn(WidgetRef ref) async {
    await ensureInitialized();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
    await completeWithIdToken(ref, account.authentication.idToken);
    return true;
  }

  static Future<void> completeWithIdToken(WidgetRef ref, String? googleIdToken) async {
    final credential = GoogleAuthProvider.credential(idToken: googleIdToken);
    final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
    await completeFirebaseSignIn(ref, userCredential.user!);
  }

  /// Best-effort: so the next "Continue with Google" shows the account
  /// picker again instead of silently reusing the old account.
  static Future<void> signOut() async {
    try {
      await ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Google sign-out failed: $e');
    }
  }
}

/// Human-readable text for sign-in failures shown on the login screen and
/// the guest sign-in sheet.
String googleSignInErrorMessage(Object e) {
  if (e is GoogleSignInException) {
    return e.description ?? l10n.googleSignInFailedPleaseTry;
  }
  if (e is FirebaseAuthException) {
    return e.message ?? l10n.googleSignInFailedPleaseTry;
  }
  return e.toString();
}

/// Google's "G" without bundling an image asset.
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: const Text(
        'G', // l10n-ignore - Google logo letter
        style: TextStyle(color: Color(0xFF4285F4), fontWeight: FontWeight.w800, fontSize: 16),
      ),
    );
  }
}
