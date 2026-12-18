import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/server.dart';
import '../ui/widgets.dart';
import '../core/host.dart';
import '../core/i18n.dart';

/// Phones: a request that arrives while Sidekick isn't on screen shows a
/// notification with Accept and Decline (`notifyOffer` on `sidekick/ios`
/// and `sidekick/android`; the buttons come back as `offerAction`). On
/// Android it then shows the progress, and a foreground service keeps a
/// small "Ready to receive" notification while Sidekick runs in the
/// background.
abstract final class OfferNotifications {
  static bool get supported => Host.isIOS || Host.isAndroid;

  static final _channel = MethodChannel(Host.isIOS ? 'sidekick/ios' : 'sidekick/android');

  /// Requests with a notification up, by id.
  static final _shown = <String, TransferOffer>{};

  /// Asks for permission to notify, answers the buttons, and on Android
  /// starts the "Ready to receive" service. Call once, on start.
  static Future<void> init() async {
    if (!supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'offerAction') return null;
      final args = (call.arguments as Map).cast<String, Object?>();
      final offer = _shown[args['id']];
      if (offer == null || !offer.isOpen) return null;
      switch (args['action']) {
        case 'accept':
          offer.accept();
        case 'decline':
          offer.decline();
      }
      return null;
    });
    try {
      await _channel.invokeMethod('requestNotifications');
    } catch (e) {
      debugPrint('Sidekick: notifications: $e');
    }
  }

  /// Shows [offer] as a notification if Sidekick isn't on screen.
  static void show(TransferOffer offer) {
    if (!supported || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) return;
    final files = offer.files;
    final what = files.length == 1 ? files.first.name : trn(files.length, '{n} file', '{n} files');
    final size = offer.totalBytes;
    _shown[offer.id] = offer;
    _call('notifyOffer', {
      'id': offer.id,
      'title': tr('{name} wants to send you {what}', {'name': offer.from.name, 'what': what}),
      'body': size > 0 ? '${trn(files.length, '{n} file', '{n} files')} · ${formatBytes(size)}' : what,
      'timeout': SidekickServer.offerTimeout.inMilliseconds,
    });
    unawaited(
      offer.answer.then((answer) {
        if (answer != OfferAnswer.accepted) {
          _shown.remove(offer.id);
          _call('cancelOffer', {'id': offer.id});
          return;
        }
        // Android shows the progress (at most twice a second), then "Received".
        var last = DateTime(0);
        offer.progress.listen(
          (bytes) {
            final now = DateTime.now();
            if (!Host.isAndroid || now.difference(last).inMilliseconds < 500) return;
            last = now;
            _call('offerProgress', {
              'id': offer.id,
              'title': tr('Receiving {what} from {name}', {'what': what, 'name': offer.from.name}),
              'done': bytes,
              'total': size,
            });
          },
          onDone: () {
            _shown.remove(offer.id);
            _call('offerDone', {
              'id': offer.id,
              'title': tr('Received {what}', {'what': what}),
              'body': tr('From {name}', {'name': offer.from.name}),
            });
          },
        );
      }),
    );
  }

  /// [from] pinged this phone while Sidekick isn't on screen.
  static void showPing(String from) {
    if (!supported || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) return;
    _call('offerDone', {
      'id': 'ping',
      'title': tr('Ping from {from}', {'from': from}),
      'body': tr('Open Sidekick to stop the sound'),
    });
  }

  /// [from] sent text or a link while Sidekick isn't on screen; the card
  /// asking Copy / Open waits in the app.
  static void showText(String from, String text, {required bool link}) {
    if (!supported || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) return;
    final body = text.length > 200 ? '${text.substring(0, 200)}…' : text;
    // Like a chat app: the sender as the title, what they sent below.
    _call('offerDone', {'id': 'text', 'title': from, 'body': body});
  }

  static void _call(String method, Map<String, Object?> args) =>
      unawaited(_channel.invokeMethod(method, args).catchError((Object e) => debugPrint('Sidekick: $method: $e')));
}
