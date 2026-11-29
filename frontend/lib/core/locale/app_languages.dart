import 'package:flutter/widgets.dart';

/// One language the app can be shown in.
class AppLanguage {
  /// ISO 639 code - also the suffix of its lib/l10n/app_<code>.arb file.
  final String code;
  final String englishName;

  /// The language's name written in itself - what the picker shows, since
  /// someone looking for their language may not read English.
  final String nativeName;

  /// Flutter's built-in Material/Cupertino strings (OK, Cancel, date
  /// pickers...) don't exist for every Indian language. For those, this is
  /// the supported language to borrow them from - same script where possible.
  /// Null when Flutter supports [code] itself.
  final String? builtInStringsFrom;

  const AppLanguage(this.code, this.englishName, this.nativeName, {this.builtInStringsFrom});

  Locale get locale => Locale(code);
}

/// English plus all 22 languages of the Eighth Schedule of the Constitution,
/// roughly by number of speakers.
///
/// To add a language: add an entry here and an empty
/// lib/l10n/app_<code>.arb containing {"@@locale": "<code>"}, then run
/// `dart run tool/l10n/translate.dart` - see lib/l10n/README.md.
const appLanguages = <AppLanguage>[
  AppLanguage('en', 'English', 'English'),
  AppLanguage('hi', 'Hindi', 'हिन्दी'),
  AppLanguage('bn', 'Bengali', 'বাংলা'),
  AppLanguage('mr', 'Marathi', 'मराठी'),
  AppLanguage('te', 'Telugu', 'తెలుగు'),
  AppLanguage('ta', 'Tamil', 'தமிழ்'),
  AppLanguage('gu', 'Gujarati', 'ગુજરાતી'),
  AppLanguage('ur', 'Urdu', 'اردو'),
  AppLanguage('kn', 'Kannada', 'ಕನ್ನಡ'),
  AppLanguage('or', 'Odia', 'ଓଡ଼ିଆ'),
  AppLanguage('ml', 'Malayalam', 'മലയാളം'),
  AppLanguage('pa', 'Punjabi', 'ਪੰਜਾਬੀ'),
  AppLanguage('as', 'Assamese', 'অসমীয়া'),
  AppLanguage('mai', 'Maithili', 'मैथिली', builtInStringsFrom: 'hi'),
  AppLanguage('sat', 'Santali', 'ᱥᱟᱱᱛᱟᱲᱤ', builtInStringsFrom: 'hi'),
  AppLanguage('ks', 'Kashmiri', 'کٲشُر', builtInStringsFrom: 'ur'),
  AppLanguage('ne', 'Nepali', 'नेपाली'),
  AppLanguage('sd', 'Sindhi', 'سنڌي', builtInStringsFrom: 'ur'),
  AppLanguage('kok', 'Konkani', 'कोंकणी', builtInStringsFrom: 'mr'),
  AppLanguage('doi', 'Dogri', 'डोगरी', builtInStringsFrom: 'hi'),
  AppLanguage('mni', 'Manipuri', 'ꯃꯩꯇꯩꯂꯣꯟ', builtInStringsFrom: 'en'),
  AppLanguage('brx', 'Bodo', 'बड़ो', builtInStringsFrom: 'hi'),
  AppLanguage('sa', 'Sanskrit', 'संस्कृतम्', builtInStringsFrom: 'hi'),
];

AppLanguage? appLanguageFor(String code) {
  for (final language in appLanguages) {
    if (language.code == code) return language;
  }
  return null;
}
