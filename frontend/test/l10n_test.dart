import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart' show CupertinoLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/locale/app_languages.dart';
import 'package:frontend/core/locale/fallback_localizations.dart';
import 'package:frontend/l10n/l10n.dart';

final _placeholder = RegExp(r'\{(\w+)\}');

Map<String, dynamic> _arb(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('every app language has a translation file, and every file a language', () {
    final supported = AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet();
    expect(appLanguages.map((l) => l.code).toSet(), supported);
  });

  test("Flutter's built-in strings exist for every language", () {
    for (final language in appLanguages) {
      final locale = language.locale;
      bool covered(Type type, LocalizationsDelegate<dynamic> global) =>
          global.isSupported(locale) ||
          fallbackLocalizationsDelegates.any((d) => d.type == type && d.isSupported(locale));
      expect(covered(MaterialLocalizations, GlobalMaterialLocalizations.delegate), isTrue, reason: language.code);
      expect(covered(WidgetsLocalizations, GlobalWidgetsLocalizations.delegate), isTrue, reason: language.code);
      expect(covered(CupertinoLocalizations, GlobalCupertinoLocalizations.delegate), isTrue, reason: language.code);
    }
  });

  test('translations keep every placeholder of the English text', () {
    final en = _arb('lib/l10n/app_en.arb');
    final files = Directory('lib/l10n').listSync().whereType<File>().where((f) => f.path.endsWith('.arb'));
    for (final file in files) {
      final arb = _arb(file.path);
      for (final entry in arb.entries) {
        if (entry.key.startsWith('@') || en[entry.key] is! String) continue;
        Set<String?> names(String s) => _placeholder.allMatches(s).map((m) => m[1]).toSet();
        expect(names(entry.value as String), names(en[entry.key] as String), reason: '${file.path}: ${entry.key}');
      }
    }
  });

  testWidgets('Urdu, Kashmiri and Sindhi are laid out right-to-left', (tester) async {
    for (final code in ['ur', 'ks', 'sd']) {
      late TextDirection direction;
      await tester.pumpWidget(Localizations(
        locale: Locale(code),
        delegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          ...fallbackLocalizationsDelegates,
        ],
        child: Builder(builder: (context) {
          direction = Directionality.of(context);
          return const SizedBox();
        }),
      ));
      await tester.pumpAndSettle();
      expect(direction, TextDirection.rtl, reason: code);
    }
  });

  test('the context-free l10n follows the active language', () {
    expect(syncCurrentL10n(const Locale('hi')), isTrue);
    expect(l10n.localeName, 'hi');
    expect(syncCurrentL10n(const Locale('hi')), isFalse);
    syncCurrentL10n(const Locale('xx')); // unknown -> English
    expect(l10n.localeName, 'en');
  });
}
