import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/locale/locale_controller.dart';
import 'core/session/session_controller.dart';
import 'core/settings/text_scale_controller.dart';
import 'core/theme.dart';
import 'features/calls/call_overlay.dart';
import 'features/emergency/emergency_alert_overlay.dart';
import 'features/users/location_visit_service.dart';
import 'features/users/user_repository.dart';
import 'l10n/generated/app_localizations.dart';
import 'models/user.dart';
import 'router.dart';

/// For app-wide messages that aren't tied to one screen (e.g. "Location
/// updated").
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class CommunityOsApp extends ConsumerWidget {
  const CommunityOsApp({super.key});

  /// Automatic location: runs once per signed-in user per launch. Skipped
  /// until onboarding is done - that screen detects the location itself,
  /// and two simultaneous permission prompts would race.
  void _syncLocation(WidgetRef ref, AppUser? user) {
    if (user == null || !user.hasLocationProfile || user.isSuperAdmin) return;
    syncLocationOncePerLogin(
      user.id,
      ref.read(userRepositoryProvider),
      onMoved: (updated) {
        ref.read(sessionControllerProvider.notifier).applyUser(updated);
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('📍 Location updated to ${updated.area}')),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeControllerProvider).value;
    final textScale = ref.watch(textScaleControllerProvider).value ?? TextScaleController.defaultScale;

    // Reactive on purpose, not a one-time initState read - see the identical
    // fix in emergency_alert_overlay.dart for why that distinction matters.
    ref.listen(sessionControllerProvider, (previous, next) => _syncLocation(ref, next.value?.user));
    _syncLocation(ref, ref.read(sessionControllerProvider).value?.user);

    return MaterialApp.router(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      title: 'NIKAT',
      debugShowCheckedModeBanner: false,
      theme: nikatTheme,
      routerConfig: router,
      locale: locale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: EmergencyAlertOverlay(
          child: CallOverlay(child: child),
        ),
      ),
    );
  }
}
