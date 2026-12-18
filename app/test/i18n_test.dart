import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidekick/core/errors.dart';
import 'package:sidekick/core/i18n.dart';
import 'package:sidekick/platform/language.dart';

/// Sidekick in other languages: the tables are complete enough to be safe
/// (every {placeholder} kept, every plural form there), and the system's
/// language is picked the way people expect.
void main() {
  final dir = Directory('assets/l10n');
  final tables = {
    for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
      f.uri.pathSegments.last.replaceAll('.json', ''): (jsonDecode(f.readAsStringSync()) as Map)
          .cast<String, Object?>(),
  };
  final slot = RegExp(r'\{(\w+)\}');
  Set<String> slots(String s) => {for (final m in slot.allMatches(s)) m[1]!};

  test('every table is listed, and every listed language has a table', () {
    expect(tables.keys.toSet(), Language.available);
  });

  test('every translation keeps its placeholders and has its plural forms', () {
    for (final MapEntry(key: lang, value: table) in tables.entries) {
      final language = lang.split('_').first;
      for (final MapEntry(key: en, value: t) in table.entries) {
        if (t is String) {
          expect(slots(t), slots(en), reason: '$lang: "$t" for "$en"');
        } else {
          expect(t, isA<Map>(), reason: '$lang: "$en"');
          final forms = (t as Map).cast<String, String>();
          for (final n in [0, 1, 2, 3, 5, 11, 12, 21, 22, 25, 101, 111]) {
            expect(
              forms[pluralCategory(language, n)] ?? forms['other'],
              isNotNull,
              reason: '$lang: no form for $n in "$en"',
            );
          }
          for (final f in forms.values) {
            expect(slots(f).difference({...slots(en), 'n'}), isEmpty, reason: '$lang: "$f" for "$en"');
          }
        }
      }
    }
  });

  test('every key is still in the code', () {
    final code = StringBuffer();
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('.dart')) code.write(f.readAsStringSync());
    }
    final source = code.toString();
    String literal(String s) =>
        s.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$').replaceAll('\n', r'\n');
    for (final MapEntry(key: lang, value: table) in tables.entries) {
      final stale = [
        for (final en in table.keys)
          if (!source.contains("'${literal(en)}'")) en,
      ];
      expect(stale, isEmpty, reason: '$lang has texts the app no longer uses (python3 tool/i18n.py --prune)');
    }
  });

  group('picking the language', () {
    final available = {'pl', 'pt', 'zh', 'zh_Hant', 'nb', 'he', 'de'};
    test('the first one Sidekick speaks', () {
      expect(pickLanguage(['pl-PL'], available), 'pl');
      expect(pickLanguage(['xx-XX', 'de-AT'], available), 'de');
      expect(pickLanguage(['xx'], available), 'en');
      expect(pickLanguage([], available), 'en');
    });
    test('English first means English, even with others after it', () {
      expect(pickLanguage(['en-GB', 'pl-PL'], available), 'en');
    });
    test('regions and scripts', () {
      expect(pickLanguage(['pt-BR'], available), 'pt');
      expect(pickLanguage(['zh-Hans-CN'], available), 'zh');
      expect(pickLanguage(['zh-Hant-TW'], available), 'zh_Hant');
      expect(pickLanguage(['zh-TW'], available), 'zh_Hant');
      expect(pickLanguage(['zh-HK'], available), 'zh_Hant');
      expect(pickLanguage(['zh-CN'], available), 'zh');
      expect(pickLanguage(['zh_Hant_HK'], available), 'zh_Hant');
    });
    test("old and alternative codes", () {
      expect(pickLanguage(['iw-IL'], available), 'he');
      expect(pickLanguage(['no-NO'], available), 'nb');
      expect(pickLanguage(['nn-NO'], available), 'nb');
    });
  });

  group('plurals', () {
    test('Polish', () {
      expect(
        [
          for (final n in [1, 2, 4, 5, 12, 21, 22, 25, 112]) pluralCategory('pl', n),
        ],
        [
          'one', 'few', 'few', 'many', 'many', 'many', 'few', 'many', 'many', //
        ],
      );
    });
    test('Russian', () {
      expect(
        [
          for (final n in [1, 2, 5, 11, 21, 22]) pluralCategory('ru', n),
        ],
        [
          'one', 'few', 'many', 'many', 'one', 'few', //
        ],
      );
    });
    test('Arabic', () {
      expect(
        [
          for (final n in [0, 1, 2, 3, 11, 100]) pluralCategory('ar', n),
        ],
        [
          'zero', 'one', 'two', 'few', 'many', 'other', //
        ],
      );
    });
    test('French counts 0 as one; Japanese has one form', () {
      expect(pluralCategory('fr', 0), 'one');
      expect(pluralCategory('ja', 1), 'other');
    });
  });

  group('tr and trn', () {
    tearDown(() => I18n.use('en', const {}));

    test('English when nothing is loaded', () {
      expect(tr('Send to {name}', {'name': 'Pixel 9'}), 'Send to Pixel 9');
      expect(trn(1, '{n} file', '{n} files'), '1 file');
      expect(trn(3, '{n} file', '{n} files'), '3 files');
    });

    test('a loaded table, with English for what it lacks', () {
      I18n.use('pl', {
        'Send to {name}': 'Wyślij na {name}',
        '{n} files': {'one': '{n} plik', 'few': '{n} pliki', 'many': '{n} plików'},
      });
      expect(tr('Send to {name}', {'name': 'Pixel 9'}), 'Wyślij na Pixel 9');
      expect(tr('Settings'), 'Settings');
      expect(
        [
          for (final n in [1, 3, 5, 22]) trn(n, '{n} file', '{n} files'),
        ],
        [
          '1 plik', '3 pliki', '5 plików', '22 pliki', //
        ],
      );
    });

    test('errors come out in the language too', () {
      I18n.use('pl', (jsonDecode(File('assets/l10n/pl.json').readAsStringSync()) as Map).cast());
      final p = explainError(const SocketException('Connection refused'), device: 'Pixel 9');
      expect(p.title, 'Nie można połączyć się z Pixel 9');
      expect(p.action?.label, 'Spróbuj ponownie');
    });

    test('right to left', () {
      I18n.use('ar', const {});
      expect(I18n.rtl, isTrue);
      I18n.use('pl', const {});
      expect(I18n.rtl, isFalse);
    });
  });
}
