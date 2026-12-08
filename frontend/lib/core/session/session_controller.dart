import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/auth_repository.dart';
import '../../features/auth/google_auth.dart';
import '../../features/membership/membership_repository.dart';
import '../../features/societies/society_repository.dart';
import '../../features/users/user_repository.dart';
import '../../models/membership.dart';
import '../../models/society.dart';
import '../../models/user.dart';
import '../api_client.dart';
import '../e2e/e2e_service.dart';
import 'session_storage.dart';

class SessionState {
  final String? token;
  final AppUser? user;
  final Society? society;
  final Membership? membership;

  const SessionState({this.token, this.user, this.society, this.membership});

  bool get isAuthenticated => token != null && user != null;
  bool get isSuperAdmin => user?.isSuperAdmin ?? false;
  bool get hasLocationProfile => user?.hasLocationProfile ?? false;
  bool get hasSociety => society != null;
  bool get isApproved => membership?.status == MembershipStatus.approved;
  bool get isPending => membership?.status == MembershipStatus.pending;

  SessionState copyWith({
    String? token,
    AppUser? user,
    Society? society,
    Membership? membership,
    bool clearSociety = false,
    bool clearMembership = false,
  }) {
    return SessionState(
      token: token ?? this.token,
      user: user ?? this.user,
      society: clearSociety ? null : (society ?? this.society),
      membership: clearMembership ? null : (membership ?? this.membership),
    );
  }
}

class SessionController extends AsyncNotifier<SessionState> {
  final _storage = SessionStorage();

  @override
  Future<SessionState> build() async {
    final token = await _storage.readToken();
    if (token == null) return const SessionState();

    ref.read(apiClientProvider).token = token;

    // Prefer a fresh /users/me (picks up location profile changes made
    // elsewhere); fall back to the cached copy for anything short of a
    // definite "this token is invalid" (401/403). A Render cold start, a
    // network blip, or a dropped connection must never look the same as a
    // real logout - previously any failure here wiped the stored token
    // outright, forcing a brand new OTP login even though nothing was
    // actually wrong with the session.
    AppUser? user;
    var tokenDefinitelyInvalid = false;
    try {
      user = await ref.read(userRepositoryProvider).getMe();
      await _storage.writeUser(user.toJson());
    } catch (e) {
      tokenDefinitelyInvalid = _isAuthError(e);
      try {
        final userJson = await _storage.readUser();
        user = userJson != null ? AppUser.fromJson(userJson) : null;
      } catch (_) {
        // Cached copy doesn't parse (e.g. shape changed since it was
        // written) - fall through with user still null rather than letting
        // this escape and crash the whole session build.
      }
    }

    var state = SessionState(token: token, user: user);

    if (tokenDefinitelyInvalid) {
      // Typically the token expired after 30+ days without opening the app.
      // Firebase still remembers who signed in on this phone, so get a new
      // session from that instead of sending them back through login.
      final reauthed = await _silentReauth();
      if (reauthed == null) {
        await _storage.clear();
        return const SessionState();
      }
      state = reauthed;
    } else if (user == null) {
      // No cached copy to fall back on, and /users/me failed for a non-auth
      // reason - stay logged out for *this* load, but deliberately leave
      // the token in storage untouched so the next launch/reload can retry
      // once the transient issue clears, instead of demanding a fresh login.
      return const SessionState();
    } else {
      unawaited(_slideToken());
    }

    final societyId = await _storage.readSocietyId();
    if (societyId == null) return state;

    try {
      final society = await ref.read(societyRepositoryProvider).getById(societyId);
      final membership = await ref.read(membershipRepositoryProvider).findMine(societyId);
      state = state.copyWith(society: society, membership: membership);
    } catch (_) {
      await _storage.writeSocietyId(null);
    }

    return state;
  }

  /// Swaps the token for a fresh 30-day one on every launch, so anyone who
  /// opens the app at least once a month is never asked to log in again.
  /// Best-effort: on failure the current token simply stays in use.
  Future<void> _slideToken() async {
    try {
      final fresh = await ref.read(authRepositoryProvider).refreshToken();
      ref.read(apiClientProvider).token = fresh;
      await _storage.writeToken(fresh);
      final current = state.value;
      if (current != null && current.isAuthenticated) {
        state = AsyncData(current.copyWith(token: fresh));
      }
    } catch (e) {
      debugPrint('[session] token refresh failed: $e');
    }
  }

  Future<SessionState?> _silentReauth() async {
    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) return null;
      final idToken = await firebaseUser.getIdToken(true);
      if (idToken == null) return null;
      ref.read(apiClientProvider).token = null;
      final result = await ref.read(authRepositoryProvider).verifyFirebaseToken(idToken);
      ref.read(apiClientProvider).token = result.accessToken;
      await _storage.writeToken(result.accessToken);
      await _storage.writeUser(result.user.toJson());
      return SessionState(token: result.accessToken, user: result.user);
    } catch (e) {
      debugPrint('[session] silent re-auth failed: $e');
      return null;
    }
  }

  /// For server responses that already carry the updated user (e.g. the
  /// automatic location sync), saving a /users/me round-trip.
  Future<void> applyUser(AppUser user) async {
    await _storage.writeUser(user.toJson());
    final current = state.value ?? const SessionState();
    state = AsyncData(current.copyWith(user: user));
  }

  Future<void> loginWith(String token, AppUser user) async {
    ref.read(apiClientProvider).token = token;
    await _storage.writeToken(token);
    await _storage.writeUser(user.toJson());
    // Re-verifying the same account (e.g. after linking a phone number)
    // keeps the selected society; a different account starts fresh.
    final current = state.value;
    state = AsyncData(
      current != null && current.user?.id == user.id
          ? current.copyWith(token: token, user: user)
          : SessionState(token: token, user: user),
    );
  }

  /// Logs into the shared, pre-seeded Demo Society as a fresh Committee Admin
  /// in one step - no login/Firebase required. Reuses [loginWith] + the same
  /// storage as a real session, so every guard/screen treats it identically.
  Future<void> loginAsDemo() async {
    final result = await ref.read(authRepositoryProvider).loginAsDemo();
    await loginWith(result.accessToken, result.user);
    await _storage.writeSocietyId(result.society.id);
    final current = state.value ?? const SessionState();
    state = AsyncData(current.copyWith(society: result.society, membership: result.membership));
  }

  /// Called after the location-onboarding form is submitted.
  Future<void> refreshUser() async {
    final user = await ref.read(userRepositoryProvider).getMe();
    await _storage.writeUser(user.toJson());
    final current = state.value ?? const SessionState();
    state = AsyncData(current.copyWith(user: user));
  }

  Future<void> selectSociety(Society society, Membership? membership) async {
    await _storage.writeSocietyId(society.id);
    final current = state.value ?? const SessionState();
    state = AsyncData(
      current.copyWith(
        society: society,
        membership: membership,
        clearMembership: membership == null,
      ),
    );
  }

  Future<void> refreshMembership() async {
    final current = state.value;
    if (current?.society == null) return;
    final membership =
        await ref.read(membershipRepositoryProvider).findMine(current!.society!.id);
    state = AsyncData(
      current.copyWith(membership: membership, clearMembership: membership == null),
    );
  }

  Future<void> leaveSociety() async {
    await _storage.writeSocietyId(null);
    final current = state.value ?? const SessionState();
    state = AsyncData(
      SessionState(token: current.token, user: current.user, society: null, membership: null),
    );
  }

  Future<void> logout() async {
    // While still signed in: stop others encrypting new chats to this phone.
    await ref.read(e2eServiceProvider)?.signOut();
    ref.read(apiClientProvider).token = null;
    await _storage.clear();
    state = const AsyncData(SessionState());
    // Firebase keeps its own sign-in on the device; without this, the
    // silent re-auth above could sign a logged-out user straight back in.
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('[session] Firebase sign-out failed: $e');
    }
    await GoogleAuth.signOut();
  }

  /// Only an explicit 401/403 means the token itself is invalid - anything
  /// else (timeout, connection error, 5xx from a cold-starting backend) is
  /// "couldn't check right now", not "logged out".
  bool _isAuthError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      return status == 401 || status == 403;
    }
    return false;
  }
}

final sessionControllerProvider = AsyncNotifierProvider<SessionController, SessionState>(
  SessionController.new,
);
