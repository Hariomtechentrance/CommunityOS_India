import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_languages.dart';

/// Flutter's own Material/Cupertino/Widgets strings and text direction exist
/// for most - but not all - Indian languages. For the rest (see
/// [AppLanguage.builtInStringsFrom]) these delegates borrow them from a
/// related supported language, which also gives Kashmiri and Sindhi the
/// right-to-left layout of Urdu. Listed after the Global* delegates, so they
/// only ever answer for languages those don't support.
Locale? _borrowedLocale(Locale locale) {
  final from = appLanguageFor(locale.languageCode)?.builtInStringsFrom;
  return from == null ? null : Locale(from);
}

class _FallbackDelegate<T> extends LocalizationsDelegate<T> {
  final LocalizationsDelegate<T> _inner;
  const _FallbackDelegate(this._inner);

  @override
  bool isSupported(Locale locale) => _borrowedLocale(locale) != null;

  @override
  Future<T> load(Locale locale) => _inner.load(_borrowedLocale(locale)!);

  @override
  bool shouldReload(covariant LocalizationsDelegate<T> old) => false;
}

const fallbackLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  _FallbackDelegate<MaterialLocalizations>(GlobalMaterialLocalizations.delegate),
  _FallbackDelegate<CupertinoLocalizations>(GlobalCupertinoLocalizations.delegate),
  _FallbackDelegate<WidgetsLocalizations>(GlobalWidgetsLocalizations.delegate),
];
