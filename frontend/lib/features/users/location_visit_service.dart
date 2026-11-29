import 'package:flutter/foundation.dart';

import '../../core/device_location.dart';
import '../../models/user.dart';
import 'user_repository.dart';

/// Keeps the user's location current without them ever editing it: on each
/// app launch (once per signed-in user per process), if location is on, the
/// phone's position goes to /users/me/sync-location. The backend records it
/// for the travel feed and, when the user is now in a different locality,
/// moves their profile there - [onMoved] receives the updated user.
///
/// Silent and best-effort: does nothing when location is off or refused,
/// or on any network failure.
String? _lastSyncedForUserId;

void syncLocationOncePerLogin(
  String userId,
  UserRepository userRepository, {
  required void Function(AppUser user) onMoved,
}) {
  if (_lastSyncedForUserId == userId) return;
  _lastSyncedForUserId = userId;
  _syncLocation(userRepository, onMoved);
}

Future<void> _syncLocation(UserRepository userRepository, void Function(AppUser) onMoved) async {
  final location = await getDeviceLocation();
  final position = location.position;
  if (position == null) return;
  try {
    final moved = await userRepository.syncLocation(lat: position.latitude, lng: position.longitude);
    if (moved != null) onMoved(moved);
  } catch (e) {
    debugPrint('[location-sync] failed: $e');
  }
}
