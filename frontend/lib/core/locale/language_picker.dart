import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import 'app_languages.dart';
import 'locale_controller.dart';

const _promptSeenKey = 'language_prompt_seen';

/// Asks for the app language once per install - on the first screen someone
/// sees, guest or signed in - so a user who doesn't read English finds their
/// language without hunting for Settings. Skipped for anyone who has already
/// picked one. Dismissing it keeps the phone's language.
Future<void> askLanguageOnce(BuildContext context, WidgetRef ref) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_promptSeenKey) ?? false) return;
    await prefs.setBool(_promptSeenKey, true);
    final alreadyChosen = (await ref.read(localeControllerProvider.future)) != null;
    if (alreadyChosen || !context.mounted) return;
    await showLanguagePicker(context, ref, firstRun: true);
  } catch (e) {
    debugPrint('[language] first-run prompt skipped: $e');
  }
}

/// Bottom sheet listing every app language by its own name (so people can
/// find theirs without reading English), plus "follow the phone's language".
Future<void> showLanguagePicker(BuildContext context, WidgetRef ref, {bool firstRun = false}) async {
  final current = ref.read(localeControllerProvider).value;
  final supported = AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet();
  final languages = appLanguages.where((l) => supported.contains(l.code)).toList();

  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, scrollController) => ListView(
        controller: scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sheetContext.l10n.chooseLanguage,
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                // Readable before any language is chosen: "choose language"
                // in the most widely read scripts.
                if (firstRun)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'भाषा चुनें · ভাষা বেছে নিন · భాష ఎంచుకోండి · மொழியைத் தேர்ந்தெடுக்கவும் · ಭಾಷೆ ಆಯ್ಕೆಮಾಡಿ', // l10n-ignore
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.phone_android),
            title: Text(sheetContext.l10n.languageFollowDevice),
            trailing: current == null ? const Icon(Icons.check_circle, color: Colors.green) : null,
            onTap: () => Navigator.of(sheetContext).pop(const _Choice(null)),
          ),
          const Divider(height: 1),
          for (final language in languages)
            ListTile(
              title: Text(language.nativeName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
              subtitle: language.code == 'en' ? null : Text(language.englishName),
              trailing: current?.languageCode == language.code
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(_Choice(language.locale)),
            ),
        ],
      ),
    ),
  );
  if (choice == null || choice.locale == current) return;
  await ref.read(localeControllerProvider.notifier).setLocale(choice.locale);
}

/// Wraps the picked value so "follow the phone" (null) is distinguishable
/// from dismissing the sheet.
class _Choice {
  final Locale? locale;
  const _Choice(this.locale);
}

/// Compact app-bar button that opens [showLanguagePicker] - for screens a
/// brand-new user sees before signing in.
class LanguageButton extends ConsumerWidget {
  final Color? color;

  const LanguageButton({super.key, this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: context.l10n.chooseLanguage,
      icon: Icon(Icons.translate, color: color),
      onPressed: () => showLanguagePicker(context, ref),
    );
  }
}

/// Name of the language the app is showing right now, in that language.
String currentLanguageName(BuildContext context) {
  final code = Localizations.localeOf(context).languageCode;
  return appLanguageFor(code)?.nativeName ?? code;
}
