import 'dart:async';
import 'dart:io';

import 'client.dart';
import 'host.dart';
import 'i18n.dart';

/// A button that can fix the problem, next to Close in the error pop-up.
enum ProblemAction {
  /// Do the same thing again (the caller says how).
  tryAgain,

  /// The pairing no longer works on one side: pair the two again.
  pairAgain,

  /// Bluetooth is off in Sidekick or on the device.
  turnOnBluetooth,

  /// A permission is missing: the system's settings for Sidekick.
  openSettings;

  String get label => switch (this) {
    tryAgain => tr('Try again'),
    pairAgain => tr('Pair again'),
    turnOnBluetooth => tr('Turn on Bluetooth'),
    openSettings => tr('Open Settings'),
  };
}

/// What went wrong, for people: a title ("Couldn't send to Pixel 9"), why,
/// and one to three things to try. Shown by `showError` (ui/widgets.dart).
class Problem {
  const Problem({required this.title, required this.reason, this.steps = const [], this.action});

  final String title;
  final String reason;
  final List<String> steps;
  final ProblemAction? action;

  Problem withTitle(String? title) =>
      title == null ? this : Problem(title: title, reason: reason, steps: steps, action: action);
}

/// What went wrong, in one sentence for people: never a stack of exception
/// text ("SocketException: OS Error…", "Invalid argument(s): No host…").
String describeError(Object error) => explainError(error).reason;

/// What went wrong, why, and what to try. [device] names the other device
/// when there is one ("Can't reach Pixel 9"); [title] replaces the usual
/// title ("Couldn't send to Pixel 9").
Problem explainError(Object error, {String? device, String? title}) =>
    _explain(error, device ?? tr('the other device')).withTitle(title);

Problem _explain(Object error, String device) {
  final other = device;
  final cap = other[0].toUpperCase() + other.substring(1);
  switch (error) {
    case SidekickException(identityChanged: true):
      return Problem(
        title: tr('Pair again'),
        reason: tr('{device} was reset or reinstalled, so the old pairing no longer works.', {'device': cap}),
        steps: [tr('Pair the two devices again. It takes a few seconds.')],
        action: ProblemAction.pairAgain,
      );
    case SidekickException(connectionLost: true):
      return _dropped(cap);
    case SidekickException(:final message, :final status):
      return _fromMessage(message, other, status: status) ??
          Problem(title: tr('Something went wrong'), reason: message);
    case SocketException() || HttpException() || HandshakeException():
      return _unreachable(other);
    case TimeoutException():
      return Problem(
        title: tr('Can\'t reach {name}', {'name': _name(other)}),
        reason: tr('{device} took too long to answer.', {'device': cap}),
        steps: _reachSteps(other),
        action: ProblemAction.tryAgain,
      );
    case FileSystemException(:final path, :final osError):
      final what = path == null || path.isEmpty ? tr('a file') : '"${path.split(RegExp(r'[/\\]')).last}"';
      final why = osError?.message.trim() ?? '';
      if (osError?.errorCode == 28 || osError?.errorCode == 112 || why.toLowerCase().contains('space')) {
        return Problem(
          title: tr('Not enough space'),
          reason: tr('There isn\'t enough space here.'),
          steps: [
            tr('Delete files you don\'t need, then try again.'),
            tr('Or pick another place in Settings → Save received files to.'),
          ],
          action: ProblemAction.tryAgain,
        );
      }
      if (why.toLowerCase().contains('permission') || osError?.errorCode == 13 || osError?.errorCode == 5) {
        return Problem(
          title: tr('Sidekick can\'t use that'),
          reason: tr('Sidekick isn\'t allowed to use {what}.', {'what': what}),
          steps: [
            tr('Pick another folder in Settings → Save received files to.'),
            tr('Or give Sidekick access to that folder in your system settings.'),
          ],
        );
      }
      if (osError?.errorCode == 2 || why.toLowerCase().contains('no such file')) {
        return Problem(
          title: tr('Can\'t find {what}', {'what': what}),
          reason: tr('{what} isn\'t there anymore: it may have been moved or deleted.', {'what': what}),
          steps: [tr('Pick it again from where it is now.')],
        );
      }
      return Problem(
        title: tr('Couldn\'t use {what}', {'what': what}),
        reason: why.isEmpty
            ? tr('Couldn\'t use {what}.', {'what': what})
            : tr('Couldn\'t use {what} ({why}).', {'what': what, 'why': why}),
        steps: [tr('Check that it is still there and not open in another app, then try again.')],
        action: ProblemAction.tryAgain,
      );
    default:
      // Flutter's PlatformException (not imported here: core stays
      // platform-independent): "PlatformException(code, message, …)".
      final platform = RegExp(r'^PlatformException\([^,]*, ([^,]+),').firstMatch('$error');
      final text = platform != null && platform.group(1) != 'null'
          ? platform.group(1)!.trim()
          : '$error'
                .replaceFirst(RegExp(r'^(Exception|Bad state|Invalid argument\(s\)|FormatException|StateError): ?'), '')
                .trim();
      // Programmer-speak (a URI, a type name) helps nobody: say something useful.
      if (text.isEmpty || RegExp(r'https?://|Instance of|Null check|type .* is not a subtype').hasMatch(text)) {
        return _unknown;
      }
      return _fromMessage(text, other) ?? Problem(title: tr('Something went wrong'), reason: text);
  }
}

Problem get _unknown => Problem(
  title: tr('Something went wrong'),
  reason: tr('Something went wrong. Try again.'),
  steps: [tr('Try again.'), tr('If it keeps happening, quit Sidekick and open it again.')],
  action: ProblemAction.tryAgain,
);

String _name(String device) => device == 'the other device' ? tr('the other device') : device;

List<String> _reachSteps(String other) => [
  tr('Check that Sidekick is open on {device}.', {'device': other}),
  tr('Put both devices on the same Wi-Fi.'),
  if (Host.isWindows)
    tr('Still nothing? Allow Sidekick through Windows Firewall (Windows Security → Firewall → Allow an app).')
  else
    tr('No shared Wi-Fi? Turn on Bluetooth in Settings on both, then tap Find nearby.'),
];

Problem _unreachable(String other) => Problem(
  title: tr('Can\'t reach {name}', {'name': _name(other)}),
  reason: tr('Couldn\'t reach {device}. Make sure Sidekick is open on it and both are on the same Wi-Fi.', {
    'device': other,
  }),
  steps: _reachSteps(other),
  action: ProblemAction.tryAgain,
);

Problem _dropped(String other) => Problem(
  title: tr('The connection dropped'),
  reason: tr('{device} stopped answering part-way.', {'device': other}),
  steps: [tr('Keep the devices close and on the same Wi-Fi.'), tr('Send again: Sidekick carries on where it stopped.')],
  action: ProblemAction.tryAgain,
);

/// Messages from Sidekick itself, this device's or the other one's (older
/// devices send the same words, so they're recognised, not changed).
Problem? _fromMessage(String message, String other, {int? status}) {
  final m = message.toLowerCase();
  final cap = other[0].toUpperCase() + other.substring(1);
  bool has(String s) => m.contains(s);

  if (has('not this one') || has('different wi-fi')) {
    return Problem(
      title: tr('On different Wi-Fi'),
      reason: message,
      steps: [
        tr('Connect both devices to the same Wi-Fi.'),
        tr('Or tap Find nearby: Sidekick links them directly, no router needed.'),
      ],
      action: ProblemAction.tryAgain,
    );
  }
  if (has('pairing keys don') || has('pair again') || has('pair your devices again') || has('pair it again')) {
    return Problem(
      title: tr('Pair again'),
      reason: message,
      steps: [tr('Pair the two devices again. It takes a few seconds.')],
      action: ProblemAction.pairAgain,
    );
  }
  // Bluetooth answers a damaged message with 401 too: not a pairing problem.
  if (has('failed authentication') || has('damaged')) {
    return Problem(
      title: tr('Something got damaged on the way'),
      reason: tr('A piece of it arrived damaged, so Sidekick threw it away.'),
      steps: [tr('Try again. Over Bluetooth, keeping the devices close helps.')],
      action: ProblemAction.tryAgain,
    );
  }
  if (status == 401 || m == 'not paired' || has('not paired with')) {
    return Problem(
      title: tr('Not paired anymore'),
      reason: tr('{device} doesn\'t know this device anymore: it was unpaired or reset there.', {'device': cap}),
      steps: [tr('Pair the two devices again. It takes a few seconds.')],
      action: ProblemAction.pairAgain,
    );
  }
  if (m == 'wrong code' || has('not the code') || has('wrong one')) {
    return Problem(
      title: tr('That code isn\'t right'),
      reason: m == 'wrong code' ? tr('That isn\'t the code {device} is showing.', {'device': other}) : message,
      steps: [
        tr('Check the 6 digits on the other device and type them again.'),
        tr('Each pairing gets a new code: use the one showing now.'),
      ],
    );
  }
  if (has('no open pairing request') || has('expired') || has('stopped pairing') || has('start pairing again')) {
    return Problem(
      title: tr('The code ran out'),
      reason: m.startsWith('no open pairing') ? tr('That code is no longer open.') : message,
      steps: [tr('Codes work once, for 5 minutes. Start pairing again to get a new one.')],
    );
  }
  if (has('too many pairing')) {
    return Problem(title: tr('Too many tries'), reason: message, steps: [tr('Wait a minute, then pair again.')]);
  }
  if (has('already being pinged')) {
    return Problem(
      title: tr('Already ringing'),
      reason: message,
      steps: [tr('Wait until someone taps Found It! on it, then ping again.')],
    );
  }
  if (has('declined')) {
    return Problem(
      title: tr('Declined'),
      reason: message,
      steps: [
        tr('Ask whoever has {device} to tap Accept, then send again.', {'device': other}),
      ],
      action: ProblemAction.tryAgain,
    );
  }
  if (has('no answer')) {
    return Problem(
      title: tr('No answer'),
      reason: message,
      steps: [
        tr('Ask whoever has {device} to tap Accept, then send again.', {'device': other}),
      ],
      action: ProblemAction.tryAgain,
    );
  }
  if (has('update sidekick') || has('older sidekick') || has('needs version') || has('runs an older')) {
    return Problem(
      title: tr('Update Sidekick'),
      reason: message,
      steps: [tr('Install the newest Sidekick on both devices (getsidekick.app), then try again.')],
    );
  }
  if (has('doesn\'t share that folder') || has('doesn\'t put hidden files')) {
    return Problem(
      title: tr('Kept private on {name}', {'name': _name(other)}),
      reason: has('hidden files')
          ? tr('Sidekick doesn\'t put hidden files on another device: they can run by themselves.')
          : tr('That folder holds keys, passwords or files that start programs, so Sidekick keeps it private.'),
      steps: [tr('Pick another folder, like Documents or Downloads.')],
    );
  }
  if (has('turned that feature off') || has('hasn\'t allowed') || has('doesn\'t allow')) {
    return Problem(
      title: tr('Turned off on {name}', {'name': _name(other)}),
      reason: m == 'this device has turned that feature off'
          ? tr('{device} has that turned off.', {'device': cap})
          : message,
      steps: [
        tr('On {device}, open Sidekick → Settings → What paired devices can do here, and turn it on.', {
          'device': other,
        }),
      ],
      action: ProblemAction.tryAgain,
    );
  }
  if (has('bluetooth is off') || has('turn on bluetooth')) {
    return Problem(
      title: tr('Bluetooth is off'),
      reason: message,
      steps: [tr('Turn on Bluetooth, on this device and in Sidekick → Settings → Bluetooth.')],
      action: ProblemAction.turnOnBluetooth,
    );
  }
  for (final (word, what) in [
    ('camera', tr('the camera')),
    ('bluetooth', tr('Bluetooth')),
    ('local network', tr('the local network')),
    ('photos', tr('your photos')),
    ('accessibility', tr('Accessibility')),
    ('notification access', tr('Notification access')),
  ]) {
    if (has(word) && (has('allow') || has('permission') || has('needs access') || has('needs the'))) {
      return Problem(
        title: tr('Sidekick needs permission'),
        reason: message,
        steps: [
          tr('Open your settings, find Sidekick and allow {what}.', {'what': what}),
          tr('Then come back and try again.'),
        ],
        action: ProblemAction.openSettings,
      );
    }
  }
  if (has('firewall')) {
    return Problem(
      title: tr('Blocked by a firewall'),
      reason: message,
      steps: [
        tr('On a Windows PC: Windows Security → Firewall → Allow an app → tick Sidekick for Private networks.'),
        tr('Then try again.'),
      ],
      action: ProblemAction.tryAgain,
    );
  }
  if (has('couldn\'t reach') || has('can\'t reach') || has('out of reach') || has('connection lost')) {
    return Problem(
      title: tr('Can\'t reach {name}', {'name': _name(other)}),
      reason: message,
      steps: _reachSteps(other),
      action: ProblemAction.tryAgain,
    );
  }
  if (has('interrupted') || has('cut off')) {
    return _dropped(cap).withTitle(tr('The transfer stopped'));
  }
  if (has('too large') || has('too big') || has('too long')) {
    return Problem(
      title: tr('Too big to send this way'),
      reason: message,
      steps: [tr('Put both devices on the same Wi-Fi: big files go fast there.')],
    );
  }
  if (has('folder not found') || has('file not found')) {
    return Problem(
      title: m.startsWith('folder') ? tr('That folder is gone') : tr('That file is gone'),
      reason: m.startsWith('folder')
          ? tr('That folder isn\'t there anymore: it was moved or deleted.')
          : tr('That file isn\'t there anymore: it was moved or deleted.'),
      steps: [tr('Go back and open the folder again.')],
    );
  }
  if (has('missing ') || has('bad ') || has('expected a json') || has('request failed')) {
    return Problem(
      title: tr('The devices didn\'t understand each other'),
      reason: tr('{device} answered in a way this Sidekick didn\'t expect.', {'device': cap}),
      steps: [tr('Install the newest Sidekick on both devices (getsidekick.app), then try again.')],
      action: ProblemAction.tryAgain,
    );
  }
  return null;
}
