import 'dart:async';
import 'dart:ui';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'core/i18n.dart';
import 'platform/autoload.dart';
import 'platform/desktop_window.dart';
import 'platform/language.dart';
import 'platform/sound.dart';
import 'ui/app_theme.dart';
import 'ui/corner_popup.dart';
import 'ui/notices.dart';
import 'ui/shell.dart';
import 'ui/startup.dart';
import 'ui/tray_panel.dart';
import 'ui/welcome.dart';

Future<void> main([List<String> args = const []]) async {
  AutoLoad.args = args;
  WidgetsFlutterBinding.ensureInitialized();
  _catchErrors();
  try {
    // The system's language, before anything says a word (the tray's menu
    // included).
    await Language.load();
    // Windows and Mac: closing the window keeps Sidekick in the tray.
    if (DesktopWindow.supported) {
      try {
        await DesktopWindow.instance.init(startHidden: AutoLoad.launchedHidden);
      } catch (e) {
        debugPrint('Sidekick: no tray: $e');
      }
    }
    // Started at login (Auto-load): quietly, in the tray.
    final quiet = AutoLoad.launchedHidden;
    if (!quiet) await _showLoading();
    final state = await AppState.load();
    await state.start();
    // The intro plays once, before setup; after that the app just opens.
    runApp(SidekickApp(state: state, splash: !quiet && !state.welcomed));
    // Its own call, not part of the animation: with "Reduce motion" on
    // there's no animation, but the chime still plays.
    if (state.sound && !quiet) unawaited(playStartupSound());
  } catch (error) {
    // Never a blank window: say what went wrong and offer to try again.
    runApp(_StartupFailed(error: error, retry: main));
  }
}

/// The loading screen, until the app is ready. Only the theme's color and
/// light/dark are read for it; everything else loads behind it.
Future<void> _showLoading() async {
  var seed = themeColors['purple']!.$2;
  var mode = ThemeMode.system;
  var nothing = false;
  try {
    final prefs = await SharedPreferences.getInstance();
    seed = themeColors[prefs.getString('themeColor')]?.$2 ?? seed;
    mode = ThemeMode.values.asNameMap()[prefs.getString('themeMode')] ?? mode;
    nothing = prefs.getString('look') == 'nothing';
  } catch (_) {}
  runApp(LoadingApp(seed: seed, themeMode: mode, nothing: nothing));
}

/// Errors nothing else caught are logged instead of taking the app down,
/// and a widget that fails to build shows a quiet note, not a red screen.
void _catchErrors() {
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Sidekick: unexpected error: $error\n$stack');
    return true;
  };
  if (kReleaseMode) {
    ErrorWidget.builder = (details) => Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          tr('Something went wrong showing this part. Switch tabs and back to retry.'),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(color: Color(0xFF888888), fontSize: 13),
        ),
      ),
    );
  }
}

class _StartupFailed extends StatelessWidget {
  const _StartupFailed({required this.error, required this.retry});
  final Object error;
  final Future<void> Function() retry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sidekick',
    debugShowCheckedModeBanner: false,
    locale: Language.locale,
    supportedLocales: Language.supportedLocales,
    localizationsDelegates: Language.delegates,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4), useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4), brightness: Brightness.dark, useMaterial3: true),
    home: Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48),
                const SizedBox(height: 16),
                Text(tr('Sidekick couldn\'t start'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('$error', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: retry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(tr('Try again')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class SidekickApp extends StatelessWidget {
  const SidekickApp({super.key, required this.state, this.splash = false});

  final AppState state;

  /// Play the intro first (the first time Sidekick opens).
  final bool splash;

  /// Themes are built once per look: the app rebuilds on every change (up to
  /// ten times a second during a transfer), and building a palette from a
  /// seed color and a full theme each time made every rebuild re-theme the
  /// whole app.
  static final _themes = <Object, ThemeData>{};

  /// Sidekick 4.0: one look, dark (the owner's call). Made once.
  ThemeData _themeFor(ColorScheme? dynamic, Brightness brightness) =>
      _themes['4.0-${I18n.language}'] ??= sidekickTheme(sidekick4Scheme());

  /// Liquid Glass is gone with 4.0's one look.
  bool get _glass => false;

  @override
  Widget build(BuildContext context) {
    // On Windows, DynamicColorBuilder builds the palette from the user's
    // accent color (Settings → Personalization → Colors).
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => _RebuildOn(
        state: state,
        // What the app itself is made of. Not every change: during a
        // transfer the state changes ten times a second, and each screen
        // listens to it itself.
        look: () => (
          state.themeMode,
          state.themeColor,
          state.pureBlack,
          state.customLook,
          state.liquidGlass,
          state.nothingLook,
          state.welcomed,
          state.sound,
          Language.changed.value,
        ),
        builder: (context) => MaterialApp(
          // A new language builds every screen again, in it.
          key: ValueKey(Language.changed.value),
          title: 'Sidekick',
          debugShowCheckedModeBanner: false,
          locale: Language.locale,
          supportedLocales: Language.supportedLocales,
          localizationsDelegates: Language.delegates,
          // The 4.0 look is dark only; the older looks still follow the choice.
          themeMode: state.nothingLook || state.customLook || _glass ? state.themeMode : ThemeMode.dark,
          theme: _themeFor(lightDynamic, Brightness.light),
          darkTheme: _themeFor(darkDynamic, Brightness.dark),
          builder: (context, child) {
            // Short notices ("Sent …", "Paired with …") over every screen.
            child = NoticeArea(child: child ?? const SizedBox());
            // Text sits in the middle of its line (Inter rides high), so labels
            // line up with the icons and pills around them; and system text
            // sizes stay within reason, never too big or too small for the
            // design (the owner's call, 4.0.1).
            child = MediaQuery.withClampedTextScaling(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.3,
              child: DefaultTextHeightBehavior(
                textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
                child: child,
              ),
            );
            return DesktopWindow.supported ? _withCornerPopup(context, child) : child;
          },
          home: _maybeSplash(
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: state.welcomed ? Shell(state: state) : WelcomeFlow(state: state),
            ),
          ),
        ),
      ),
    );
  }

  Widget _maybeSplash(Widget app) => splash ? StartupSplash(child: app) : app;

  /// In the tray, a request shows only the small corner card; the rest of
  /// the app stays as it was, not drawn and not animating.
  Widget _withCornerPopup(BuildContext context, Widget? child) => ListenableBuilder(
    listenable: Listenable.merge([
      DesktopWindow.instance.popup,
      DesktopWindow.instance.hidden,
      DesktopWindow.instance.panel,
    ]),
    builder: (context, _) {
      final offer = DesktopWindow.instance.popup.value;
      final panel = DesktopWindow.instance.panel.value && offer == null;
      return Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: offer != null || panel,
            // In the tray nothing's on screen: no animations ticking away.
            child: TickerMode(
              enabled: offer == null && !panel && !DesktopWindow.instance.hidden.value,
              child: child ?? const SizedBox(),
            ),
          ),
          if (offer != null) CornerPopup(offer: offer, onDone: DesktopWindow.instance.popupDone, sounds: state.sound),
          // Its own navigator: tooltips and its dialogs need one.
          if (panel)
            Navigator(
              onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => TrayPanel(state: state),
                transitionDuration: Duration.zero,
              ),
            ),
        ],
      );
    },
  );
}

/// Builds [builder] again only when [look] changes (compared with ==), not
/// on every change of [state].
class _RebuildOn extends StatefulWidget {
  const _RebuildOn({required this.state, required this.look, required this.builder});
  final AppState state;
  final Object Function() look;
  final WidgetBuilder builder;

  @override
  State<_RebuildOn> createState() => _RebuildOnState();
}

class _RebuildOnState extends State<_RebuildOn> {
  late Object _look = widget.look();

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_changed);
    Language.changed.addListener(_changed);
  }

  @override
  void didUpdateWidget(_RebuildOn old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) {
      old.state.removeListener(_changed);
      widget.state.addListener(_changed);
    }
    _look = widget.look();
  }

  @override
  void dispose() {
    widget.state.removeListener(_changed);
    Language.changed.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final look = widget.look();
    if (look != _look) setState(() => _look = look);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
