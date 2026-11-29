import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum LocationUnavailable { servicesOff, denied, deniedForever, noFix }

class DeviceLocation {
  final Position? position;
  final LocationUnavailable? reason;

  const DeviceLocation._(this.position, this.reason);

  bool get available => position != null;
}

/// Best-effort current position. Never throws - [DeviceLocation.reason]
/// says why there's no position, so callers can offer the right fix (turn
/// on location vs. open app settings).
///
/// [requestPermission] shows the OS permission prompt if the user hasn't
/// answered it yet; pass false for background checks that must stay silent.
Future<DeviceLocation> getDeviceLocation({
  bool requestPermission = true,
  LocationAccuracy accuracy = LocationAccuracy.medium,
  Duration timeLimit = const Duration(seconds: 10),
}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const DeviceLocation._(null, LocationUnavailable.servicesOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestPermission) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return const DeviceLocation._(null, LocationUnavailable.deniedForever);
    }
    if (permission == LocationPermission.denied) {
      return const DeviceLocation._(null, LocationUnavailable.denied);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: accuracy, timeLimit: timeLimit),
      );
      return DeviceLocation._(position, null);
    } on TimeoutException {
      // Indoors / weak GPS: the phone's last fix is good enough to find
      // the right locality.
      final last = kIsWeb ? null : await Geolocator.getLastKnownPosition();
      return DeviceLocation._(last, last == null ? LocationUnavailable.noFix : null);
    }
  } catch (e) {
    debugPrint('[location] unavailable: $e');
    return const DeviceLocation._(null, LocationUnavailable.noFix);
  }
}
