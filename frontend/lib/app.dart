import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/e2e/e2e_service.dart';
import 'core/locale/fallback_localizations.dart';
import 'core/locale/locale_controller.dart';
import 'core/session/session_controller.dart';
import 'core/settings/text_scale_controller.dart';
import 'core/theme.dart';
import 'features/calls/call_overlay.dart';
import 'features/emergency/emergency_alert_overlay.dart';
import 'features/users/location_visit_service.dart';
import 'features/users/user_repository.dart';
import 'l10n/l10n.dart';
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
          SnackBar(content: Text(l10n.locationUpdatedTo('${updated.area}'))),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeControllerProvider).value;
    final textScale =
        ref.watch(textScaleControllerProvider).value ?? TextScaleController.defaultScale;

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
        // Indian languages Flutter has no built-in strings for.
        ...fallbackLocalizationsDelegates,
      ],
      builder: (context, child) {
        // Code without a BuildContext reads text via the global `l10n`. Keep
        // it on the active language, and when that changes, rebuild every
        // widget so text that doesn't depend on Localizations updates too.
        if (syncCurrentL10n(Localizations.localeOf(context))) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildEverything());
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: E2eBootstrap(child: EmergencyAlertOverlay(child: CallOverlay(child: child))),
        );
      },
    );
  }
}

void _rebuildEverything() {
  void rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(rebuild);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
}
