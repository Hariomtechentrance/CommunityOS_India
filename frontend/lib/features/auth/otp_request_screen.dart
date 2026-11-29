import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/google_signin_button.dart' as gsi_button;
import '../../core/locale/language_picker.dart';
import '../../core/theme.dart';
import 'google_auth.dart';
import 'phone_verification.dart';

import 'package:frontend/l10n/l10n.dart';
import '../../core/legal.dart';

/// Login screen. "Continue with Google" is the main path - one tap, no OTP,
/// no phone number required. Signing in with a phone number (OTP) is still
/// offered for people without a Google account and for older phone-only
/// accounts.
///
/// With [linkPhone] it's the optional "Add mobile number" flow from
/// Settings instead: only the phone field, and the verified number is
/// linked to the account the user is already signed into.
class OtpRequestScreen extends ConsumerStatefulWidget {
  final bool linkPhone;

  const OtpRequestScreen({super.key, this.linkPhone = false});

  @override
  ConsumerState<OtpRequestScreen> createState() => _OtpRequestScreenState();
}

class _OtpRequestScreenState extends ConsumerState<OtpRequestScreen> {
  final _phoneController = TextEditingController(text: '+91');
  bool _loading = false;
  String? _error;
  late bool _showPhone = widget.linkPhone;

  // Web renders Google's own button, which can only be drawn once
  // GoogleSignIn.initialize() has resolved, and reports its result through
  // authenticationEvents. Mobile just awaits GoogleAuth.signIn().
  bool _googleReady = !kIsWeb;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _webGoogleSub;

  @override
  void initState() {
    super.initState();
    if (kIsWeb && !widget.linkPhone) _initWebGoogleButton();
  }

  Future<void> _initWebGoogleButton() async {
    try {
      await GoogleAuth.ensureInitialized();
      _webGoogleSub = GoogleSignIn.instance.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          _runGoogle(() => GoogleAuth.completeWithIdToken(ref, event.user.authentication.idToken));
        }
      }, onError: (Object e) => setState(() => _error = googleSignInErrorMessage(e)));
      if (mounted) setState(() => _googleReady = true);
    } catch (e) {
      if (mounted) setState(() => _error = l10n.googleSignInUnavailable(e));
    }
  }

  Future<void> _runGoogle(Future<void> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await action();
      // Router redirect takes it from here once the session updates.
    } catch (e) {
      if (mounted) setState(() => _error = googleSignInErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    final isLinking = widget.linkPhone;
    final verifyRoute = isLinking ? '/home/settings/add-phone/verify' : '/login/verify';
    if (isLinking && FirebaseAuth.instance.currentUser == null) {
      setState(() => _error = l10n.pleaseLogOutAndSignIn);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (kIsWeb) {
        final confirmation = isLinking
            ? await FirebaseAuth.instance.currentUser!.linkWithPhoneNumber(phone)
            : await FirebaseAuth.instance.signInWithPhoneNumber(phone);
        if (!mounted) return;
        context.push(
          verifyRoute,
          extra: PhoneVerificationPending.web(confirmation, isLinking: isLinking),
        );
      } else {
        // Android/iOS have no ConfirmationResult - verifyPhoneNumber reports
        // back via callbacks instead, with codeSent carrying the id needed
        // to confirm the code on the next screen.
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phone,
          verificationCompleted: (PhoneAuthCredential credential) async {
            try {
              final userCredential = isLinking
                  ? await FirebaseAuth.instance.currentUser!.linkWithCredential(credential)
                  : await FirebaseAuth.instance.signInWithCredential(credential);
              if (userCredential.user == null) return;
              await completeFirebaseSignIn(ref, userCredential.user!);
              if (isLinking && mounted) finishPhoneLink(context);
            } on FirebaseAuthException catch (e) {
              if (mounted) setState(() => _error = phoneAuthErrorMessage(e));
            }
          },
          verificationFailed: (FirebaseAuthException e) {
            if (mounted) setState(() => _error = phoneAuthErrorMessage(e));
          },
          codeSent: (String verificationId, int? resendToken) {
            if (!mounted) return;
            context.push(
              verifyRoute,
              extra: PhoneVerificationPending.native(verificationId, isLinking: isLinking),
            );
          },
          codeAutoRetrievalTimeout: (String verificationId) {},
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = phoneAuthErrorMessage(e));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _webGoogleSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final linking = widget.linkPhone;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: nikatHeroGradient),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: nikatNavyDark.withValues(alpha: 0.3),
                            blurRadius: 40,
                            offset: const Offset(0, 20),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                'assets/images/nikat_logo.jpg',
                                height: 72,
                                width: 72,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            linking
                                ? context.l10n.addYourMobileNumber
                                : context.l10n.welcomeToNikat,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: nikatNavy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            linking
                                ? context.l10n.optionalLetsNeighboursAndShopsReach
                                : context.l10n.signInToPostChatAnd,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 24),
                          if (!linking) ...[
                            if (kIsWeb)
                              Center(
                                child: _googleReady
                                    ? gsi_button.renderButton()
                                    : const SizedBox(
                                        height: 44,
                                        child: Center(child: CircularProgressIndicator()),
                                      ),
                              )
                            else
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  backgroundColor: nikatNavy,
                                ),
                                onPressed: _loading
                                    ? null
                                    : () => _runGoogle(() => GoogleAuth.signIn(ref)),
                                icon: _loading && !_showPhone
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const GoogleMark(),
                                label: Text(
                                  context.l10n.continueWithGoogle,
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(child: Divider()),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    context.l10n.or,
                                    style: TextStyle(color: Colors.black45),
                                  ),
                                ),
                                Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (!_showPhone)
                            TextButton.icon(
                              onPressed: _loading ? null : () => setState(() => _showPhone = true),
                              icon: const Icon(Icons.phone_outlined),
                              label: Text(context.l10n.usePhoneNumberInstead),
                            )
                          else ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              autofocus: !linking,
                              decoration: InputDecoration(
                                labelText: l10n.phoneNumberLabel,
                                hintText: '+919876543210',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: _loading ? null : _sendOtp,
                              child: _loading && _showPhone
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Text(l10n.sendOtp),
                            ),
                          ],
                          if (!linking) ...[
                            const SizedBox(height: 16),
                            const LegalConsentNote(),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Theme.of(context).colorScheme.error),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(top: 4, right: 4, child: LanguageButton(color: Colors.white)),
              if (context.canPop())
                Positioned(
                  top: 4,
                  left: 4,
                  child: IconButton(
                    tooltip: linking ? context.l10n.back : context.l10n.browseWithoutSigningIn,
                    icon: Icon(linking ? Icons.arrow_back : Icons.close, color: Colors.white),
                    onPressed: () => context.pop(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
