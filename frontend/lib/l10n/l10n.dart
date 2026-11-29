import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

/// `context.l10n.someText` - the app's translated strings for the active
/// language. Every piece of UI text goes through this (or [l10n] below);
/// see lib/l10n/README.md for how new text gets translated automatically.
extension AppL10nContext on BuildContext {
  AppLocalizations get l10n => Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _current;
}

AppLocalizations _current = lookupAppLocalizations(const Locale('en'));

/// Same strings for code that has no BuildContext (models, label helpers,
/// services). Kept in sync with the app's active language by
/// [syncCurrentL10n], which the app root calls whenever it changes.
AppLocalizations get l10n => _current;

/// Returns true if the language actually changed.
bool syncCurrentL10n(Locale locale) {
  if (_current.localeName == locale.languageCode) return false;
  final supported = AppLocalizations.supportedLocales
      .any((l) => l.languageCode == locale.languageCode);
  _current = lookupAppLocalizations(supported ? Locale(locale.languageCode) : const Locale('en'));
  return true;
}
