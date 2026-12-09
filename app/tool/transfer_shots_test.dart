// Renders the send and receive screens in each phase to PNG:
//
//   flutter test tool/transfer_shots_test.dart
//
// Screenshots land in build/screenshots/.

// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sidekick/app_state.dart';
import 'package:sidekick/core/models.dart';
import 'package:sidekick/core/server.dart';
import 'package:sidekick/core/client.dart';
import 'package:sidekick/ui/app_theme.dart';
import 'package:sidekick/ui/corner_popup.dart';
import 'package:sidekick/ui/notices.dart';
import 'package:sidekick/ui/widgets.dart';
import 'package:sidekick/core/text_message.dart';
import 'package:sidekick/ui/text_messages.dart';
import 'package:sidekick/ui/transfer_screens.dart';

Future<void> _loadFonts() async {
  final fonts = p.join(
    Platform.environment['FLUTTER_ROOT'] ?? '/home/user/tools/flutter',
    'bin/cache/artifacts/material_fonts',
  );
  Future<ByteData> read(String name) async => ByteData.sublistView(await File(p.join(fonts, name)).readAsBytes());
  await (FontLoader('Roboto')
        ..addFont(read('Roboto-Regular.ttf'))
        ..addFont(read('Roboto-Medium.ttf'))
        ..addFont(read('Roboto-Bold.ttf')))
      .load();
  await (FontLoader('MaterialIcons')..addFont(read('MaterialIcons-Regular.otf'))).load();
  // Sidekick 4.0's typeface, bundled with the app.
  await (FontLoader('Inter')
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-Regular.otf').readAsBytesSync())))
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-Medium.otf').readAsBytesSync())))
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-SemiBold.otf').readAsBytesSync())))
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-Bold.otf').readAsBytesSync()))))
      .load();
  // The Nothing look's mono labels: any mono font here stands in.
  const mono = '/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf';
  if (File(mono).existsSync()) {
    await (FontLoader('monospace')..addFont(Future.value(ByteData.sublistView(File(mono).readAsBytesSync())))).load();
  }
}

void main() {
  testWidgets('transfer screens', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.runAsync(_loadFonts);
    final out = Directory('build/screenshots')..createSync(recursive: true);
    final key = GlobalKey();
    // The app's one look (4.0).
    final theme = sidekickTheme(sidekick4Scheme());

    Future<void> frame(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 0.75);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(out.path, '$name.png')).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> shot(String name) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(out.path, '$name.png')).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    final mac = PairedDevice(
      id: 'mac',
      name: 'Pixel 9',
      platform: DevicePlatform.android,
      token: 't',
      fingerprint: 'f',
      key: 'k',
    );
    // Every phase, then sending while the connection is back in a moment.
    for (final (phase, reconnecting) in [for (final p in SendPhase.values) (p, false), (SendPhase.sending, true)]) {
      final send =
          OutgoingSend(
              device: mac,
              names: ['IMG_2041.HEIC', 'IMG_2042.HEIC', 'Trip.mov'],
              total: 47100000,
              sizes: [8200000, 7800000, 31100000],
            )
            ..phase = phase
            ..done = 31000000
            ..current = 2
            ..reconnecting = reconnecting
            ..error = phase == SendPhase.failed ? "Can't reach Pixel 9." : null;
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: theme,
            debugShowCheckedModeBanner: false,
            home: SendingScreen(send: send),
          ),
        ),
      );
      await shot('send_${phase.name}${reconnecting ? '_reconnecting' : ''}');
    }

    // Also dark mode with the black-and-white theme: icons on the theme's
    // gradient must stay visible there.
    final monoDark = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF757575),
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ),
      fontFamily: 'Roboto',
    );
    for (final (t, suffix) in [(theme, ''), (monoDark, '_mono_dark')]) {
      final offer = TransferOffer(
        id: 'o',
        from: TrustedPeer(
          id: 'p',
          name: "Ana's iPhone",
          platform: DevicePlatform.ios,
          token: 't',
          fingerprint: 'f',
          key: 'k',
        ),
        files: const [
          OfferedFile('IMG_2041.HEIC', 3200000),
          OfferedFile('IMG_2042.HEIC', 2900000),
          OfferedFile('Trip.mov', 41000000),
        ],
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: t,
            debugShowCheckedModeBanner: false,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(onPressed: () => showIncomingOffer(context, offer), child: const Text('open')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      if (suffix.isEmpty) {
        // The card arriving, frame by frame (receive-anim-NN.png, 60 ms apart).
        for (var f = 0; f < 30; f++) {
          await tester.pump(Duration(milliseconds: f == 0 ? 0 : 60));
          await frame('receive-anim-${f.toString().padLeft(2, '0')}');
        }
      }
      await shot('receive_asking$suffix');
      await tester.tap(find.text('Accept'));
      if (suffix.isEmpty) {
        for (var f = 0; f < 12; f++) {
          await tester.pump(Duration(milliseconds: f == 0 ? 0 : 80));
          await frame('receive-accept-${f.toString().padLeft(2, '0')}');
        }
      }
      await shot('receive_receiving$suffix');
      await tester.pumpWidget(const SizedBox());
    }
    await tester.pumpWidget(const SizedBox());
  });

  // 5.0's motion, caught mid-move: the sending list blurring at its edges
  // and the percent rolling (motion_*.png).
  testWidgets('motion', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.runAsync(_loadFonts);
    final out = Directory('build/screenshots')..createSync(recursive: true);
    final key = GlobalKey();
    Future<void> grab(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(out.path, '$name.png')).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    final device = PairedDevice(
      id: 'mac',
      name: 'Pixel 9',
      platform: DevicePlatform.android,
      token: 't',
      fingerprint: 'f',
      key: 'k',
    );
    final names = [for (var i = 0; i < 12; i++) 'IMG_${2041 + i}.HEIC'];
    final send = OutgoingSend(device: device, names: names, total: 12 * 4000000, sizes: List.filled(12, 4000000))
      ..phase = SendPhase.sending
      ..done = 18 * 1000000
      ..current = 4;
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: sidekickTheme(sidekick4Scheme()),
          debugShowCheckedModeBanner: false,
          home: SendingScreen(send: send),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.drag(find.byType(ListView), const Offset(0, -180));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await grab('motion_list_blur');
    // The percent rolling from 37% to 41%.
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pump(const Duration(milliseconds: 600));
    send
      ..done = 20 * 1000000
      ..notifyListeners();
    await tester.pump();
    for (var f = 0; f < 16; f++) {
      await tester.pump(const Duration(milliseconds: 33));
      await grab('motion_percent_rolling_${f.toString().padLeft(2, '0')}');
    }
    // The list scrolling: rows come into focus at the bottom edge.
    for (var f = 0; f < 24; f++) {
      await tester.drag(find.byType(ListView), const Offset(0, -18));
      await tester.pump(const Duration(milliseconds: 33));
      await tester.pump();
      await grab('motion_scroll_${f.toString().padLeft(2, '0')}');
    }
    await tester.pumpWidget(const SizedBox());
  });

  // The small corner window on Windows and Mac, at its real size (2x).
  testWidgets('notices and problems', (tester) async {
    // notice*.png: two short notices over the tab bar, their bars part-way;
    // problem*.png: the error pop-up. In every look, on a phone and a computer.
    tester.view.devicePixelRatio = 1;
    await tester.runAsync(_loadFonts);
    final out = Directory('build/screenshots')..createSync(recursive: true);
    final key = GlobalKey();
    Future<void> save(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(out.path, '$name.png')).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    ThemeData base(Brightness b) =>
        sidekickTheme(ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4), brightness: b)).copyWith(
          textTheme: (b == Brightness.dark ? Typography.material2021().white : Typography.material2021().black).apply(
            fontFamily: 'Roboto',
          ),
        );
    final looks = [(base(Brightness.light), ''), (base(Brightness.dark), '_dark')];
    for (final (theme, look) in looks) {
      for (final (size, where) in [(const Size(390, 844), ''), (const Size(1000, 640), '_mac')]) {
        tester.view.physicalSize = size;
        NoticeCenter.instance.clear();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              theme: theme,
              debugShowCheckedModeBanner: false,
              builder: (context, child) => NoticeArea(child: child!),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => showError(
                        context,
                        SidekickException('x', connectionLost: true),
                        title: "Couldn't send to Pixel 9",
                        device: 'Pixel 9',
                        onRetry: () {},
                      ),
                      child: const Text('go'),
                    ),
                  ),
                  bottomNavigationBar: size.width < 700
                      ? NavigationBar(
                          destinations: const [
                            NavigationDestination(icon: Icon(Icons.devices_rounded), label: 'Devices'),
                            NavigationDestination(icon: Icon(Icons.folder_rounded), label: 'Files'),
                          ],
                        )
                      : null,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        showNotice(
          'Received IMG_2042.HEIC from Pixel 9',
          icon: Icons.download_done_rounded,
          actionLabel: 'Show in folder',
          onAction: () {},
        );
        await tester.pump(const Duration(seconds: 1));
        showNotice('Paired with Pixel 9');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1500));
        await save('notice$look$where');
        NoticeCenter.instance.clear();
        await tester.pump();
        await tester.tap(find.text('go'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await save('problem$look$where');
        await tester.tap(find.text('Close'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('received text', (tester) async {
    // Copy writes to the clipboard: answer it like a device would.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.runAsync(_loadFonts);
    final out = Directory('build/screenshots')..createSync(recursive: true);
    final key = GlobalKey();
    final from = TrustedPeer(
      id: 'p',
      name: 'Pixel 9',
      platform: DevicePlatform.android,
      token: 't',
      fingerprint: 'f',
      key: 'k',
    );
    Future<void> save(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(out.path, '$name.png')).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    // Sidekick 4.0's one look.
    final themes = [
      (
        sidekickTheme(sidekick4Scheme())
            .copyWith(textTheme: Typography.material2021().white.apply(fontFamily: 'Roboto')),
        '',
      ),
    ];
    // A computer's window too (the buttons sit side by side there).
    final runs = [
      for (final (theme, look) in themes) (theme, look, const Size(390, 844), ''),
      (themes[0].$1, '', const Size(1000, 640), '_mac'),
    ];
    for (final (theme, look, size, where) in runs) {
      tester.view.physicalSize = size;
      final suffix = '$look$where';
      for (final (text, name) in [
        ('https://www.bbcgoodfood.com/recipes/easy-pancakes', 'text_link'),
        ('Gate code is 4471#\nParking on level 2, spot 18.', 'text_note'),
        ('Dinner here at 7? https://maps.app.goo.gl/x1y2z3', 'text_note_link'),
      ]) {
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              theme: theme,
              debugShowCheckedModeBanner: false,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => showDialog<bool>(
                        context: context,
                        builder: (_) => ReceivedTextDialog(message: ReceivedText(from, text)),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        // The theme fades in (AnimatedTheme): let it finish.
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await save('$name$suffix');
        if (name == 'text_link') {
          // Copy: "Copied" on the button, then the card closes by itself.
          await tester.tap(find.text('Copy link'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('Copied'), findsOneWidget);
          await save('text_copied$suffix');
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(ReceivedTextDialog), findsNothing);
        }
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('corner popup', (tester) async {
    tester.view.physicalSize = const Size(760, 344);
    tester.view.devicePixelRatio = 2;
    await tester.runAsync(_loadFonts);
    final out = Directory('build/screenshots')..createSync(recursive: true);
    final key = GlobalKey();
    for (final dark in [false, true]) {
      final offer = TransferOffer(
        id: 'o',
        from: TrustedPeer(
          id: 'p',
          name: "Ana's iPhone",
          platform: DevicePlatform.ios,
          token: 't',
          fingerprint: 'f',
          key: 'k',
        ),
        files: const [OfferedFile('IMG_2041.HEIC', 3200000), OfferedFile('Trip.mov', 41000000)],
      );
      var done = false;
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorSchemeSeed: const Color(0xFF6750A4),
              brightness: dark ? Brightness.dark : Brightness.light,
              fontFamily: 'Roboto',
            ),
            home: CornerPopup(offer: offer, onDone: () => done = true),
          ),
        ),
      );
      Future<void> shot(String name) async {
        await tester.pump(const Duration(milliseconds: 100));
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(p.join(out.path, '$name${dark ? '-dark' : ''}.png')).writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }

      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot('corner_asking');
      await tester.tap(find.text('Accept'));
      offer.debugReceived(19000000);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot('corner_receiving');
      offer
        ..debugReceived(3200000, fileDone: true)
        ..debugReceived(41000000, fileDone: true);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot('corner_done');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(done, isTrue, reason: 'closes by itself once everything is in');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
