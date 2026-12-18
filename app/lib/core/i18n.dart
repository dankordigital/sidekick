/// Sidekick in the system's language.
///
/// Every text people see is written in English in the code, wrapped in
/// [tr] (or [trn] when it counts something). The English text, with its
/// `{placeholders}`, is the key into the current language's table
/// (`assets/l10n/<code>.json`, loaded by `platform/language.dart`); a text
/// that isn't translated yet stays English. Pure Dart, so core code and
/// tests use it too (no table loaded = English).
library;

/// The language in use and its table.
abstract final class I18n {
  /// The language's code: `en`, `pl`, `pt`, `zh_Hant`…
  static String code = 'en';

  static Map<String, Object?> _table = const {};

  /// Use [table] for [code] (an empty table: English).
  static void use(String code, Map<String, Object?> table) {
    I18n.code = code;
    _table = table;
  }

  /// The language part of [code] (`zh` for `zh_Hant`).
  static String get language => code.split('_').first;

  /// Written right to left (Arabic, Hebrew, Persian, Urdu…).
  static bool get rtl => rtlLanguages.contains(language);

  static const rtlLanguages = {'ar', 'he', 'fa', 'ur', 'ps', 'yi', 'sd', 'ug', 'dv', 'ckb'};

  static Object? lookUp(String en) => _table[en];
}

/// [en] in the current language, with `{name}` filled from [args].
String tr(String en, [Map<String, Object?> args = const {}]) {
  final t = I18n.lookUp(en);
  return fill(t is String && t.isNotEmpty ? t : en, args);
}

/// A text that counts: [one] when [count] is 1 in English, else [other]
/// (the key). `{n}` is the count. A language's table gives the forms it
/// needs by CLDR category (`one`, `few`, `many`, `other`…).
String trn(num count, String one, String other, [Map<String, Object?> args = const {}]) {
  final all = {'n': count, ...args};
  final t = I18n.lookUp(other);
  if (t is Map) {
    final form = t[pluralCategory(I18n.language, count)] ?? t['other'];
    if (form is String && form.isNotEmpty) return fill(form, all);
  } else if (t is String && t.isNotEmpty) {
    return fill(t, all);
  }
  return fill(count == 1 ? one : other, all);
}

/// [template] with every `{name}` replaced by `args[name]`.
String fill(String template, Map<String, Object?> args) {
  if (args.isEmpty || !template.contains('{')) return template;
  return template.replaceAllMapped(_slot, (m) {
    final key = m[1]!;
    return args.containsKey(key) ? '${args[key]}' : m[0]!;
  });
}

final _slot = RegExp(r'\{(\w+)\}');

/// The CLDR plural category of [n] in [language] (whole numbers; anything
/// else counts as `other`).
String pluralCategory(String language, num n) {
  if (n != n.truncate()) return 'other';
  final i = n.abs().toInt();
  final m10 = i % 10, m100 = i % 100;
  bool few24() => m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14);
  switch (language) {
    case 'ja' || 'zh' || 'ko' || 'vi' || 'th' || 'id' || 'ms' || 'lo' || 'my' || 'km':
      return 'other';
    case 'fr' || 'hi' || 'bn' || 'fa' || 'gu' || 'kn' || 'mr' || 'zu' || 'am' || 'pt':
      return i <= 1 ? 'one' : 'other';
    case 'pl':
      if (i == 1) return 'one';
      return few24() ? 'few' : 'many';
    case 'ru' || 'uk' || 'be':
      if (m10 == 1 && m100 != 11) return 'one';
      return few24() ? 'few' : 'many';
    case 'hr' || 'sr' || 'bs':
      if (m10 == 1 && m100 != 11) return 'one';
      return few24() ? 'few' : 'other';
    case 'cs' || 'sk':
      if (i == 1) return 'one';
      return i >= 2 && i <= 4 ? 'few' : 'other';
    case 'lt':
      if (m10 == 1 && (m100 < 11 || m100 > 19)) return 'one';
      if (m10 >= 2 && (m100 < 11 || m100 > 19)) return 'few';
      return 'other';
    case 'lv':
      if (m10 == 0 || (m100 >= 11 && m100 <= 19)) return 'zero';
      if (m10 == 1 && m100 != 11) return 'one';
      return 'other';
    case 'ro':
      if (i == 1) return 'one';
      if (i == 0 || (m100 >= 2 && m100 <= 19)) return 'few';
      return 'other';
    case 'sl':
      if (m100 == 1) return 'one';
      if (m100 == 2) return 'two';
      if (m100 == 3 || m100 == 4) return 'few';
      return 'other';
    case 'ar':
      if (i == 0) return 'zero';
      if (i == 1) return 'one';
      if (i == 2) return 'two';
      if (m100 >= 3 && m100 <= 10) return 'few';
      if (m100 >= 11) return 'many';
      return 'other';
    case 'he':
      if (i == 1) return 'one';
      if (i == 2) return 'two';
      return 'other';
    case 'ga':
      if (i == 1) return 'one';
      if (i == 2) return 'two';
      if (i >= 3 && i <= 6) return 'few';
      if (i >= 7 && i <= 10) return 'many';
      return 'other';
    case 'cy':
      return switch (i) {
        0 => 'zero',
        1 => 'one',
        2 => 'two',
        3 => 'few',
        6 => 'many',
        _ => 'other',
      };
    default:
      return i == 1 ? 'one' : 'other';
  }
}

/// Which of the [available] tables to use for the system's [preferred]
/// languages (`pl_PL`, `zh_Hant_TW`, `pt_BR`… first choice first): the
/// first one Sidekick speaks, English included, so someone who prefers
/// English before Polish gets English.
String pickLanguage(List<String> preferred, Set<String> available) {
  for (final tag in preferred) {
    final parts = tag.replaceAll('-', '_').split('_');
    var lang = parts.first.toLowerCase();
    lang = const {'iw': 'he', 'in': 'id', 'ji': 'yi', 'no': 'nb', 'nn': 'nb', 'fil': 'tl'}[lang] ?? lang;
    final rest = parts.skip(1).toList();
    final script = rest.where((p) => p.length == 4).map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase());
    final region = rest.where((p) => p.length == 2 || p.length == 3).map((p) => p.toUpperCase());
    final candidates = [
      for (final s in script) '${lang}_$s',
      for (final r in region) '${lang}_$r',
      // Chinese: Taiwan, Hong Kong and Macau write Traditional.
      if (lang == 'zh' && region.any(const {'TW', 'HK', 'MO'}.contains)) 'zh_Hant',
      lang,
    ];
    for (final c in candidates) {
      if (c == 'en' || available.contains(c)) return c;
    }
  }
  return 'en';
}
