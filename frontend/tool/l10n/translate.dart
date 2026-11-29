// Fills every lib/l10n/app_<lang>.arb from app_en.arb using Gemini.
//
//   dart run tool/l10n/translate.dart                 # translate what's missing/changed
//   dart run tool/l10n/translate.dart --only=hi,mr    # just some languages
//   dart run tool/l10n/translate.dart --dry-run       # show what would be sent
//
// Only keys that are missing in a language, or whose English text changed
// since they were last machine-translated, are sent. Existing translations
// nobody machine-translated (e.g. hand-written Hindi) are kept as they are.
//
// One request covers a chunk of texts in *every* language that needs them,
// so adding a screen typically costs a single request - important because
// Gemini's free tier allows only ~20 requests per model per day.
//
// Needs GEMINI_API_KEY (falls back to ../backend/.env for local runs).
// Models: GEMINI_TRANSLATE_MODELS, a comma-separated list tried in order -
// when one hits its daily quota the run moves on to the next.
//
// Every answer is checked before it's written: placeholders like {name}
// must survive unchanged, and the text must actually be in the target
// language's script. Anything that fails twice is left out, so the app shows
// English for it instead of something wrong - see the summary at the end.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _defaultModels = 'gemini-flash-latest,gemini-flash-lite-latest,gemini-3.1-flash-lite,gemini-3.5-flash-lite';

/// Texts per request, across all languages that need them. ~20 keys x 22
/// languages keeps each reply comfortably inside the output limit.
const _keysPerRequest = 20;
const _maxConcurrent = 6;

/// Script each language is written in, plus a Unicode range that proves a
/// reply really is in it (catches the model answering in English or the
/// wrong script).
final _scripts = <String, (String, RegExp)>{
  'hi': ('Devanagari', _deva),
  'mr': ('Devanagari', _deva),
  'ne': ('Devanagari', _deva),
  'mai': ('Devanagari', _deva),
  'kok': ('Devanagari', _deva),
  'doi': ('Devanagari', _deva),
  'brx': ('Devanagari', _deva),
  'sa': ('Devanagari', _deva),
  'bn': ('Bengali', _beng),
  'as': ('Assamese (Bengali-Assamese script)', _beng),
  'te': ('Telugu', _telu),
  'ta': ('Tamil', _taml),
  'gu': ('Gujarati', _gujr),
  'kn': ('Kannada', _knda),
  'ml': ('Malayalam', _mlym),
  'or': ('Odia', _orya),
  'pa': ('Gurmukhi', _guru),
  'ur': ('Urdu (Perso-Arabic, Nastaliq)', _arab),
  'ks': ('Kashmiri Perso-Arabic', _arab),
  'sd': ('Sindhi Perso-Arabic', _arab),
  'sat': ('Ol Chiki', _olck),
  'mni': ('Meetei Mayek', _mtei),
};
final _deva = RegExp('[ऀ-ॿ]');
final _beng = RegExp('[ঀ-৿]');
final _telu = RegExp('[ఀ-౿]');
final _taml = RegExp('[஀-௿]');
final _gujr = RegExp('[઀-૿]');
final _knda = RegExp('[ಀ-೿]');
final _mlym = RegExp('[ഀ-ൿ]');
final _orya = RegExp('[଀-୿]');
final _guru = RegExp('[਀-੿]');
final _arab = RegExp('[؀-ۿݐ-ݿﭐ-﷿ﹰ-﻿]');
final _olck = RegExp('[᱐-᱿]');
final _mtei = RegExp('[ꯀ-꯿ꫠ-꫿]');

final _placeholder = RegExp(r'\{(\w+)\}');
final _root = File(Platform.script.toFilePath()).parent.parent.parent; // frontend/
final _l10nDir = Directory('${_root.path}/lib/l10n');
final _cacheFile = File('${_root.path}/tool/l10n/translated_from.json');

late final Map<String, String> _english;
late final Map<String, String> _descriptions;
late final Map<String, String> _names;
late final _Models _models;
late final String _apiKey;

Future<void> main(List<String> args) async {
  final only = args
      .where((a) => a.startsWith('--only='))
      .expand((a) => a.substring(7).split(','))
      .where((c) => c.isNotEmpty)
      .toSet();
  final dryRun = args.contains('--dry-run');

  final template = _readArb(File('${_l10nDir.path}/app_en.arb'));
  _english = {
    for (final e in template.entries)
      if (!e.key.startsWith('@') && e.value is String) e.key: e.value as String,
  };
  _descriptions = {
    for (final k in _english.keys)
      if (template['@$k'] is Map && (template['@$k'] as Map)['description'] is String)
        k: (template['@$k'] as Map)['description'] as String,
  };
  _names = _languageNames();
  // cache[lang][key] = the English text that key was machine-translated from
  final cache = _cacheFile.existsSync()
      ? (jsonDecode(_cacheFile.readAsStringSync()) as Map).map(
          (k, v) => MapEntry(k as String, Map<String, String>.from(v as Map)))
      : <String, Map<String, String>>{};

  final langs = _names.keys.where((c) => c != 'en' && (only.isEmpty || only.contains(c))).toList();
  final arbs = <String, Map<String, dynamic>>{};
  // key -> languages that need it
  final needs = <String, List<String>>{};
  for (final lang in langs) {
    final file = File('${_l10nDir.path}/app_$lang.arb');
    final arb = file.existsSync() ? _readArb(file) : <String, dynamic>{'@@locale': lang};
    arbs[lang] = arb;
    final langCache = cache.putIfAbsent(lang, () => {});
    // Hand-written translations (no cache entry) are trusted as-is.
    for (final k in _english.keys) {
      if (arb[k] is String && !langCache.containsKey(k)) langCache[k] = _english[k]!;
    }
    // Machine translations saved by an earlier run are re-checked against
    // the current rules, so tightening a rule fixes old output too.
    for (final k in _english.keys) {
      if (arb[k] is String && langCache[k] == _english[k] && !_ok(lang, _english[k]!, arb[k] as String)) {
        arb.remove(k);
      }
    }
    for (final k in _english.keys) {
      if (arb[k] is! String || langCache[k] != _english[k]) needs.putIfAbsent(k, () => []).add(lang);
    }
  }

  final total = needs.values.fold<int>(0, (a, l) => a + l.length);
  if (dryRun) {
    final perLang = <String, int>{};
    for (final l in needs.values.expand((x) => x)) {
      perLang[l] = (perLang[l] ?? 0) + 1;
    }
    perLang.forEach((l, n) => stdout.writeln('$l: $n'));
    stdout.writeln('$total translation(s) in ~${(needs.length / _keysPerRequest).ceil()} request(s)');
    return;
  }
  if (total == 0) {
    stdout.writeln('Everything is already translated.');
    return;
  }

  _apiKey = _readApiKey();
  _models = _Models((Platform.environment['GEMINI_TRANSLATE_MODELS'] ?? _defaultModels)
      .split(',')
      .map((m) => m.trim())
      .where((m) => m.isNotEmpty)
      .toList());

  void save(String lang) {
    _writeArb(File('${_l10nDir.path}/app_$lang.arb'), lang, arbs[lang]!, _english.keys);
    _cacheFile.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(_sorted(cache)));
  }

  Future<Map<String, List<String>>> runPass(Map<String, List<String>> work, String label) async {
    final keys = work.keys.toList();
    final chunks = [
      for (var i = 0; i < keys.length; i += _keysPerRequest)
        keys.sublist(i, (i + _keysPerRequest).clamp(0, keys.length)),
    ];
    final pool = _Pool(_maxConcurrent);
    final failed = <String, List<String>>{};
    var done = 0;
    await Future.wait(chunks.map((chunk) async {
      final request = {for (final k in chunk) k: work[k]!};
      Map<String, Map<String, String>> result;
      try {
        result = await pool.run(() => _translate(request));
      } on _OutOfQuota {
        result = {};
      }
      final touched = <String>{};
      for (final k in chunk) {
        for (final lang in request[k]!) {
          final out = result[lang]?[k];
          if (_ok(lang, _english[k]!, out)) {
            arbs[lang]![k] = out;
            cache[lang]![k] = _english[k]!;
            touched.add(lang);
          } else {
            failed.putIfAbsent(k, () => []).add(lang);
          }
        }
      }
      touched.forEach(save); // save as we go, so an interrupted run keeps its progress
      done++;
      final widest = request.values.map((l) => l.length).fold<int>(0, (a, b) => a > b ? a : b);
      stdout.writeln('$label [$done/${chunks.length}] ${chunk.length} text(s) x $widest language(s)');
    }));
    return failed;
  }

  var failed = await runPass(needs, 'translate');
  if (failed.isNotEmpty && !_models.exhausted) {
    failed = await runPass(failed, 'retry');
  }

  stdout.writeln('\nDone - ${_models.requests} request(s) (${_models.used.join(', ')}).');
  if (failed.isNotEmpty) {
    final byLang = <String, List<String>>{};
    failed.forEach((k, ls) {
      for (final l in ls) {
        byLang.putIfAbsent(l, () => []).add(k);
      }
    });
    stdout.writeln(_models.exhausted
        ? 'Daily Gemini quota used up - ${failed.length} text(s) still in English. Run again tomorrow (or with a paid key) to finish:'
        : 'Left in English after two attempts:');
    byLang.forEach((l, ks) => stdout.writeln('  $l: ${ks.length}'));
    exitCode = _models.exhausted ? 3 : 0;
  }
}

class _OutOfQuota implements Exception {}

/// The ordered model list; a model that reports its *daily* quota is used
/// up is skipped for the rest of the run.
class _Models {
  final List<String> _all;
  final _dead = <String>{};
  final used = <String>{};
  int requests = 0;
  _Models(this._all);

  String? get current => _all.where((m) => !_dead.contains(m)).firstOrNull;
  bool get exhausted => current == null;
  void kill(String model) => _dead.add(model);
}

Future<Map<String, Map<String, String>>> _translate(Map<String, List<String>> request) async {
  final langs = {for (final ls in request.values) ...ls}.toList();
  final langLines = [
    for (final l in langs) '- "$l": ${_names[l]}, written in the ${_scripts[l]?.$1 ?? 'standard'} script',
  ].join('\n');
  final items = {
    for (final e in request.entries)
      e.key: {
        'text': _english[e.key],
        if (_descriptions[e.key] != null) 'where': _descriptions[e.key],
        'into': e.value,
      },
  };
  final prompt = '''
You translate the user interface of NIKAT, a hyperlocal community app for Indian neighbourhoods (local posts and updates, reels, chat, shops, jobs, events, emergency SOS).

Translate each item's "text" from English into every language listed in its "into". Languages:
$langLines

Rules:
- Use the simple, natural wording a typical smartphone user in India sees in popular apps - not formal, bookish or overly Sanskritised language. Common English tech words people actually use (e.g. app, post, reel, chat, online, OTP, link) may be written in the target script instead of forcing a rare native word.
- Keep every placeholder in curly braces, like {name} or {count}, exactly as written - never translate, rename or drop them.
- Keep these unchanged: NIKAT, Niikat, Google, WhatsApp, UPI, IFSC, OTP, SOS, Razorpay, emoji, numbers, ₹, and symbols such as · … % : / -.
- If "where" says a word must stay in English (e.g. DELETE, which users must type exactly), keep that word in English.
- Keep buttons and labels as short as the English. Keep the same punctuation style.
- "where" only tells you where the text appears; never include it in the answer.

Return ONLY a JSON object of the form {"<language code>": {"<item key>": "<translation>"}} covering every requested language and item.

Items:
${jsonEncode(items)}''';

  while (true) {
    final model = _models.current;
    if (model == null) throw _OutOfQuota();
    // Key in a header, not the URL, so it can never end up in an error
    // message or a CI log.
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        }
      ],
      'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.2},
    });

    var switchModel = false;
    for (var attempt = 1; !switchModel; attempt++) {
      final client = HttpClient();
      try {
        _models.requests++;
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        req.headers.set('x-goog-api-key', _apiKey);
        req.add(utf8.encode(body));
        final res = await req.close().timeout(const Duration(minutes: 8));
        final text = await res.transform(utf8.decoder).join();
        if ((res.statusCode == 429 && text.contains('PerDay')) || res.statusCode == 404) {
          stderr.writeln('$model: ${res.statusCode == 404 ? 'not available' : 'daily quota used up'} - switching model');
          _models.kill(model);
          switchModel = true;
          continue;
        }
        if (res.statusCode == 429 || res.statusCode >= 500) {
          if (attempt >= 6) {
            stderr.writeln('$model: HTTP ${res.statusCode} after $attempt tries');
            return {};
          }
          final wait = Duration(seconds: 10 * attempt * attempt);
          stderr.writeln('$model: HTTP ${res.statusCode}, retrying in ${wait.inSeconds}s');
          await Future<void>.delayed(wait);
          continue;
        }
        if (res.statusCode != 200) {
          stderr.writeln('$model: HTTP ${res.statusCode}: ${text.substring(0, text.length.clamp(0, 300))}');
          return {};
        }
        _models.used.add(model);
        final parts = (((jsonDecode(text) as Map)['candidates'] as List?)?.first?['content']?['parts'] as List?) ?? [];
        final raw = parts.where((p) => p['thought'] != true).map((p) => p['text'] ?? '').join();
        final decoded = jsonDecode(_stripFences(raw));
        if (decoded is! Map) return {};
        return {
          for (final e in decoded.entries)
            if (e.value is Map)
              e.key as String: {
                for (final t in (e.value as Map).entries)
                  if (t.value is String) t.key as String: (t.value as String).trim(),
              },
        };
      } on FormatException catch (e) {
        stderr.writeln('$model: unreadable reply ($e)');
        return {};
      } on TimeoutException {
        if (attempt >= 2) return {};
      } on IOException catch (e) {
        // Dropped connections, resets, DNS blips: retry, then give up on
        // this batch only (it's retried in the next pass/run).
        if (attempt >= 3) {
          stderr.writeln('$model: network error ${e.runtimeType}');
          return {};
        }
        await Future<void>.delayed(Duration(seconds: 10 * attempt));
      } finally {
        client.close(force: true);
      }
    }
  }
}

bool _ok(String lang, String source, String? out) {
  if (out == null || out.isEmpty) return false;
  Set<String> names(String s) => _placeholder.allMatches(s).map((m) => m.group(1)!).toSet();
  final src = names(source), dst = names(out);
  if (src.length != dst.length || !src.containsAll(dst)) return false;
  // No stray braces beyond the placeholders (they'd break the ICU format).
  if (out.replaceAll(_placeholder, '').contains(RegExp(r'[{}]'))) return false;
  // Text with real words must come back in the target script. Pure
  // brand/number strings (e.g. "UPI") may legitimately stay as they are.
  final scriptRe = _scripts[lang]?.$2;
  if (scriptRe == null) return true;
  final words = source
      .replaceAll(_placeholder, '')
      .replaceAll(RegExp(r'\b(NIKAT|Niikat|Google|WhatsApp|UPI|IFSC|OTP|SOS|Razorpay|DELETE)\b'), '');
  if (RegExp(r'[A-Za-z]{2,}').hasMatch(words) && !scriptRe.hasMatch(out)) return false;
  // Every letter/mark must be from the target script or plain Latin (brand
  // names, OTP...). Weaker models sometimes mix in letters from another
  // script mid-word - e.g. Kannada inside Kashmiri - which reads as garbage.
  for (final m in _letterOrMark.allMatches(out.replaceAll(_placeholder, ''))) {
    final ch = m.group(0)!;
    if (!_latin.hasMatch(ch) && !scriptRe.hasMatch(ch)) return false;
  }
  return true;
}

final _letterOrMark = RegExp(r'[\p{L}\p{M}]', unicode: true);
final _latin = RegExp(r'[A-Za-z\u00C0-\u024F]');

String _stripFences(String s) {
  final t = s.trim();
  if (!t.startsWith('```')) return t;
  return t.replaceFirst(RegExp(r'^```(json)?'), '').replaceFirst(RegExp(r'```$'), '').trim();
}

/// code -> "Hindi (हिन्दी)" from lib/core/locale/app_languages.dart, so a
/// language added there is picked up here automatically.
Map<String, String> _languageNames() {
  final src = File('${_root.path}/lib/core/locale/app_languages.dart').readAsStringSync();
  final re = RegExp(r"AppLanguage\('(\w+)',\s*'([^']+)',\s*'([^']+)'");
  final out = <String, String>{};
  for (final m in re.allMatches(src)) {
    out[m.group(1)!] = '${m.group(2)} (${m.group(3)})';
  }
  for (final f in _l10nDir.listSync().whereType<File>()) {
    final m = RegExp(r'app_(\w+)\.arb$').firstMatch(f.path);
    if (m != null) out.putIfAbsent(m.group(1)!, () => m.group(1)!);
  }
  return out;
}

String _readApiKey() {
  final fromEnv = Platform.environment['GEMINI_API_KEY'];
  if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
  final env = File('${_root.parent.path}/backend/.env');
  if (env.existsSync()) {
    for (final line in env.readAsLinesSync()) {
      final m = RegExp(r'^GEMINI_API_KEY="?([^"\s]+)"?').firstMatch(line);
      if (m != null) return m.group(1)!;
    }
  }
  stderr.writeln('GEMINI_API_KEY is not set (and not found in ../backend/.env).');
  exit(2);
}

Map<String, dynamic> _readArb(File f) => jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

void _writeArb(File f, String lang, Map<String, dynamic> arb, Iterable<String> order) {
  final out = <String, dynamic>{'@@locale': lang};
  for (final k in order) {
    if (arb[k] is String) out[k] = arb[k];
  }
  f.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(out)}\n');
}

Map<String, dynamic> _sorted(Map<String, Map<String, String>> cache) => {
      for (final lang in (cache.keys.toList()..sort()))
        lang: {for (final k in (cache[lang]!.keys.toList()..sort())) k: cache[lang]![k]},
    };

class _Pool {
  final int size;
  int _active = 0;
  final _waiting = <Completer<void>>[];
  _Pool(this.size);

  Future<T> run<T>(Future<T> Function() task) async {
    if (_active >= size) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    }
    _active++;
    try {
      return await task();
    } finally {
      _active--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }
}
