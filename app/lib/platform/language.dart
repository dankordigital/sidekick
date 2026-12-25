import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/host.dart';
import '../core/i18n.dart';

/// Loads the system language's table and follows the system when it
/// changes. Languages are `assets/l10n/<code>.json` (see core/i18n.dart).
abstract final class Language {
  /// Every language with a table, besides English. Kept in step with
  /// `assets/l10n/` by `test/i18n_test.dart`.
  static const available = {
    'ar',
    'cs',
    'de',
    'es',
    'fr',
    'hi',
    'id',
    'it',
    'ja',
    'ko',
    'nl',
    'pl',
    'pt',
    'ru',
    'sv',
    'tr',
    'uk',
    'vi',
    'zh',
    'zh_Hant',
  };

  /// Each language in its own words, for Settings → Language.
  static const names = {
    'en': 'English',
    'ar': 'العربية',
    'cs': 'Čeština',
    'de': 'Deutsch',
    'es': 'Español',
    'fr': 'Français',
    'hi': 'हिन्दी',
    'id': 'Bahasa Indonesia',
    'it': 'Italiano',
    'ja': '日本語',
    'ko': '한국어',
    'nl': 'Nederlands',
    'pl': 'Polski',
    'pt': 'Português',
    'ru': 'Русский',
    'sv': 'Svenska',
    'tr': 'Türkçe',
    'uk': 'Українська',
    'vi': 'Tiếng Việt',
    'zh': '简体中文',
    'zh_Hant': '繁體中文',
  };

  /// Settings → Language: a code from [names], or '' to follow the system
  /// (pref `language`).
  static String chosen = '';

  /// What the system's languages pick, whatever [chosen] says.
  static String get systemLanguage =>
      pickLanguage([for (final l in PlatformDispatcher.instance.locales) l.toLanguageTag()], available);

  /// Settings → Language: [code] from [names], or '' for the system's.
  static Future<void> choose(String code) async {
    chosen = names.containsKey(code) ? code : '';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', chosen);
    } catch (e) {
      debugPrint('Sidekick: saving the language: $e');
    }
    await load();
  }

  /// Changes when the language does (the app is built again in it).
  static final changed = ValueNotifier<String>('en');

  static _Watcher? _watcher;

  /// Loads the table for the language chosen in Settings, else for the
  /// system's languages. Safe to call again (a change of either).
  static Future<void> load() async {
    if (_watcher == null) {
      _watcher = _Watcher()..attach();
      try {
        final saved = (await SharedPreferences.getInstance()).getString('language') ?? '';
        chosen = names.containsKey(saved) ? saved : '';
      } catch (_) {}
    }
    final code = chosen.isNotEmpty ? chosen : systemLanguage;
    if (code == I18n.code && changed.value == code) return;
    var table = const <String, Object?>{};
    if (code != 'en') {
      try {
        table = (jsonDecode(await rootBundle.loadString('assets/l10n/$code.json')) as Map).cast<String, Object?>();
      } catch (e) {
        debugPrint('Sidekick: no $code table: $e');
      }
    }
    I18n.use(table.isEmpty ? 'en' : code, table);
    changed.value = I18n.code;
    await _shareWithNative();
  }

  /// The few words the phones' own code shows (notification buttons and
  /// channels), kept where it reads them: `l10n.*` in the app's preferences
  /// (Android's FlutterSharedPreferences, the iPhone's UserDefaults).
  static Future<void> _shareWithNative() async {
    if (!Host.isAndroid && !Host.isIOS) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final words = {
        'accept': tr('Accept'),
        'decline': tr('Decline'),
        'readyToReceive': tr('Ready to receive'),
        'readyBody': tr('Ready to receive from your devices'),
        'statusChannel': tr('Shown while Sidekick runs in the background.'),
        'requests': tr('File requests'),
        'requestsChannel': tr('A device wants to send you files.'),
      };
      for (final MapEntry(:key, :value) in words.entries) {
        await prefs.setString('l10n.$key', value);
      }
    } catch (e) {
      debugPrint('Sidekick: language for notifications: $e');
    }
  }

  /// The locale the app runs in, for MaterialApp.
  static Locale get locale {
    final parts = I18n.code.split('_');
    return parts.length > 1 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(parts[0]);
  }

  static List<Locale> get supportedLocales => [
    const Locale('en'),
    for (final c in available)
      if (c.contains('_'))
        Locale.fromSubtags(languageCode: c.split('_')[0], scriptCode: c.split('_')[1])
      else
        Locale(c),
  ];

  /// Text direction and Material's / Cupertino's own words (Copy, Paste,
  /// Back…) for every language.
  static const delegates = <LocalizationsDelegate<dynamic>>[
    _WidgetsDelegate(),
    _MaterialDelegate(),
    _CupertinoDelegate(),
  ];
}

class _Watcher with WidgetsBindingObserver {
  void attach() => WidgetsBinding.instance.addObserver(this);

  /// The device's language changed: follow it again, even if Settings →
  /// Language had picked one (the owner's call: the device's language
  /// always wins).
  /// Android sends the list again on every configuration change (turning
  /// the phone, too), so only a different pick counts.
  String _system = Language.systemLanguage;

  @override
  void didChangeLocales(List<Locale>? locales) {
    final now = Language.systemLanguage;
    if (now == _system) return;
    _system = now;
    if (Language.chosen.isEmpty) {
      Language.load();
    } else {
      Language.choose('');
    }
  }
}

class _WidgetsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const _WidgetsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<WidgetsLocalizations> load(Locale locale) => SynchronousFuture(_Widgets(I18n.rtl));
  @override
  bool shouldReload(_WidgetsDelegate old) => false;
}

class _Widgets extends DefaultWidgetsLocalizations {
  const _Widgets(this.rtl);
  final bool rtl;
  @override
  TextDirection get textDirection => rtl ? TextDirection.rtl : TextDirection.ltr;
}

class _CupertinoDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CupertinoDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<CupertinoLocalizations> load(Locale locale) => SynchronousFuture(const DefaultCupertinoLocalizations());
  @override
  bool shouldReload(_CupertinoDelegate old) => false;
}

class _MaterialDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _MaterialDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<MaterialLocalizations> load(Locale locale) => SynchronousFuture(const _Material());
  @override
  bool shouldReload(_MaterialDelegate old) => false;
}

/// Material's words people actually meet in Sidekick, in their language.
class _Material extends DefaultMaterialLocalizations {
  const _Material();
  @override
  String get copyButtonLabel => tr('Copy');
  @override
  String get cutButtonLabel => tr('Cut');
  @override
  String get pasteButtonLabel => tr('Paste');
  @override
  String get selectAllButtonLabel => tr('Select all');
  @override
  String get backButtonTooltip => tr('Back');
  @override
  String get closeButtonTooltip => tr('Close');
  @override
  String get closeButtonLabel => tr('Close');
  @override
  String get cancelButtonLabel => tr('Cancel');
  @override
  String get okButtonLabel => tr('OK');
  @override
  String get searchFieldLabel => tr('Search');
  @override
  String get moreButtonTooltip => tr('More');
  @override
  String get deleteButtonTooltip => tr('Delete');
  @override
  String get modalBarrierDismissLabel => tr('Dismiss');
  @override
  String get lookUpButtonLabel => tr('Look Up');
  @override
  String get shareButtonLabel => tr('Share');
}
