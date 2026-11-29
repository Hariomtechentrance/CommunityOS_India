import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  _reportCrashes();
  // Incoming-call pushes ring the phone via a native Android
  // ConnectionService, intercepted before Dart ever runs - see
  // android/.../CallFirebaseMessagingService.kt. No Dart-side background
  // message handler is needed for that; nothing else currently needs one.
  runApp(const ProviderScope(child: CommunityOsApp()));
}

/// Sends crashes and uncaught errors from release builds to Firebase
/// Crashlytics (Android only - it has no web support). Debug runs stay out
/// of the dashboard so it only shows what real users hit.
void _reportCrashes() {
  if (kIsWeb) return;
  final crashlytics = FirebaseCrashlytics.instance;
  crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
  FlutterError.onError = crashlytics.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };
}
