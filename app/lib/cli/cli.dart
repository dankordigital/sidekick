import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/client.dart';
import '../core/host.dart';
import '../core/input.dart';
import '../core/models.dart';
import '../core/server.dart';
import '../core/text_message.dart';
import '../core/trust.dart';
import '../platform/files.dart';
import 'network.dart';
import 'store.dart';
import 'version.dart';

const _usage = '''
Sidekick for the command line. Encrypted, straight between your devices.

Usage:
  sidekick pair [ADDRESS]              Pair with a phone or computer nearby
  sidekick devices [--json]            Your paired devices, and who's nearby
  sidekick send FILE... DEVICE         Send files ("-" sends what's piped in)
  sidekick text "TEXT" DEVICE          Send a note or a link ("-" reads a pipe)
  sidekick receive [--dir DIR]         Wait for files, notes, links and pairing
  sidekick ping DEVICE                 Make a device ring, to find it
  sidekick unpair DEVICE               Forget a device
  sidekick name [NEW NAME]             What other devices call this computer

Options:
  --to DEVICE      Instead of naming the device last
  --name NAME      send -: what to call the file
  --dir DIR        receive: where files go (Downloads/Sidekick)
  --yes            receive: take files from paired devices without asking
  --once           receive: stop after the first files or note
  --json           devices: for scripts
  --version, --help

DEVICE is a device's name or the start of it ("pix" for "Pixel 9"). With one
paired device you can leave it out. Sidekick must be running on it, on the
same network. The command line pairs by itself, separately from the app.

Exit codes: 0 done, 1 it didn't work, 2 the command makes no sense.
''';

class _Usage implements Exception {
  _Usage(this.message);
  final String message;
}

class _Failed implements Exception {
  _Failed(this.message);
  final String message;
}

/// Text from another device, safe to print: no control characters, which
/// could move the cursor, recolour or retitle the terminal, and none of the
/// marks that flip text direction. Line breaks stay only with [lines].
String printable(String text, {bool lines = false}) => text
    .replaceAll('\r\n', '\n')
    .replaceAll(RegExp(lines ? r'[\x00-\x08\x0B-\x1F\x7F-\x9F]' : r'[\x00-\x1F\x7F-\x9F]'), lines ? '' : ' ')
    .replaceAll(RegExp('[\u200E\u200F\u202A-\u202E\u2066-\u2069\u061C]'), '');

/// Files the command line shares: none. Paired devices can send here while
/// it's receiving, never look around.
class _NothingShared extends FileService {
  @override
  bool canRead(String path) => false;
  @override
  bool canWrite(String dir) => false;
  @override
  Future<List<RemoteEntry>> roots() async => const [];
}

/// `sidekick <command>`. Answers go to [out]; questions, progress and errors
/// to [err], so the output can be piped.
class Cli {
  Cli({
    required this.home,
    required this.out,
    required this.err,
    required this.input,
    this.interactive = false,
    this.liveProgress = false,
    this.port = cliPort,
  });

  final Directory home;
  final StringSink out;
  final StringSink err;

  /// Standard input, as bytes.
  final Stream<List<int>> input;

  /// Someone is at the keyboard to answer questions.
  final bool interactive;

  /// Progress can be redrawn on one line.
  final bool liveProgress;

  /// The port `receive` listens on (0 in tests: any).
  final int port;

  late final CliStore store = CliStore.open(home, defaultName: _hostName());

  /// Set while `receive` runs; [stop] ends it.
  final _stopped = Completer<void>();
  SidekickServer? server;

  /// What Ctrl+C has to tell another device before leaving.
  Future<void> Function()? _onInterrupt;

  /// Ctrl+C: ends `receive`, and withdraws what's being sent.
  Future<void> stop() async {
    if (!_stopped.isCompleted) _stopped.complete();
    try {
      await _onInterrupt?.call().timeout(const Duration(seconds: 2));
    } catch (_) {
      // The other device gives up by itself.
    }
  }

  static String _hostName() {
    final host = printable(Platform.localHostname.split('.').first).trim();
    final name = host.isEmpty || host == 'localhost' ? 'Computer' : host;
    return '${name.length > 30 ? name.substring(0, 30) : name} (terminal)';
  }

  static DevicePlatform get _platform => Host.isWindows
      ? DevicePlatform.windows
      : Host.isMacOS
      ? DevicePlatform.macos
      : DevicePlatform.linux;

  DeviceInfo _self() => DeviceInfo(
    id: store.id,
    name: store.name,
    platform: _platform,
    port: server?.port ?? cliPort,
    capabilities: const Capabilities(files: true),
    fingerprint: store.identity.fingerprint,
    app: cliVersion.isEmpty ? null : cliVersion,
  );

  // ------------------------------------------------------------ the command

  Future<int> run(List<String> args) async {
    try {
      final a = _Args.parse(args);
      if (a.has('version') || a.command == 'version') {
        out.writeln('sidekick ${cliVersion.isEmpty ? '(development)' : cliVersion}');
        return 0;
      }
      if (a.has('help') || a.command == null || a.command == 'help') {
        out.write(_usage);
        return 0;
      }
      switch (a.command) {
        case 'pair':
          a.only(const {});
          await _pair(a.rest);
        case 'devices':
          a.only(const {'json'});
          if (a.rest.isNotEmpty) throw _Usage('"devices" takes nothing after it.');
          await _devices(json: a.has('json'));
        case 'send':
          a.only(const {'to', 'name'});
          await _send(a);
        case 'text':
          a.only(const {'to'});
          await _text(a);
        case 'receive':
          a.only(const {'dir', 'yes', 'once'});
          if (a.rest.isNotEmpty) throw _Usage('To choose a folder: sidekick receive --dir "${a.rest.first}"');
          await _receive(dir: a['dir'], yes: a.has('yes'), once: a.has('once'));
        case 'ping':
          a.only(const {'to'});
          final d = _device(a['to'] ?? a.single);
          await (await _reach(d)).ping();
          out.writeln('${printable(d.name)} is ringing. Tap Found It! on it to stop.');
        case 'unpair':
          a.only(const {'to'});
          await _unpair(_device(a['to'] ?? a.single));
        case 'name':
          a.only(const {});
          if (a.rest.isNotEmpty) {
            final name = printable(a.rest.join(' ')).trim();
            if (name.isEmpty || name.length > 40) throw _Usage('A name has 1 to 40 characters.');
            store
              ..name = name
              ..save();
          }
          out.writeln(store.name);
        default:
          throw _Usage('There\'s no command "${a.command}".');
      }
      return 0;
    } on _Usage catch (e) {
      err.writeln('${e.message}\nTry: sidekick --help');
      return 2;
    } on _Failed catch (e) {
      err.writeln(e.message);
    } on StoreDamaged catch (e) {
      err.writeln(e);
    } on SidekickException catch (e) {
      err.writeln(printable(e.message));
    } on FileSystemException catch (e) {
      err.writeln('${e.message}${e.osError == null ? '' : ' (${e.osError!.message})'}: ${e.path ?? ''}');
    }
    return 1;
  }

  // ------------------------------------------------------------ input

  late final StreamIterator<String> _lines = StreamIterator(
    input.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter()),
  );

  /// Asks at the keyboard. Null: nobody there, or the input ended.
  Future<String?> _ask(String question) async {
    if (!interactive) return null;
    err.write(question);
    return await _lines.moveNext() ? _lines.current.trim() : null;
  }

  // ------------------------------------------------------------ devices

  /// The paired device called [query]: its name, or the start of it.
  PairedDevice? _match(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    final same = [
      for (final d in store.paired)
        if (d.name.toLowerCase() == q || d.id == q) d,
    ];
    final hits = same.isNotEmpty
        ? same
        : [
            for (final d in store.paired)
              if (d.name.toLowerCase().startsWith(q)) d,
          ];
    if (hits.length > 1) {
      throw _Failed(
        'More than one device is called "$query". Use its id instead:\n'
        '${hits.map((d) => '  ${d.id}  ${printable(d.name)}').join('\n')}',
      );
    }
    return hits.firstOrNull;
  }

  PairedDevice _device(String? query) {
    if (store.paired.isEmpty) throw _Failed('No paired devices yet. Start with: sidekick pair');
    if (query == null) {
      if (store.paired.length == 1) return store.paired.single;
      throw _Usage('Which device? You have ${_names()}.');
    }
    return _match(query) ?? (throw _Failed('No paired device is called "$query". You have ${_names()}.'));
  }

  String _names() => store.paired.map((d) => printable(d.name)).join(', ');

  PeerClient _client(PairedDevice d) => PeerClient.forDevice(d);

  /// Splits `THING... DEVICE`: the device can be left out with one paired.
  (List<String>, PairedDevice) _thingsAndDevice(_Args a, String what) {
    if (a['to'] != null) {
      if (a.rest.isEmpty) throw _Usage(what);
      return (a.rest, _device(a['to']));
    }
    if (a.rest.isEmpty) throw _Usage(what);
    if (a.rest.length > 1) {
      final last = _match(a.rest.last);
      if (last != null) return (a.rest.sublist(0, a.rest.length - 1), last);
    }
    final only = _device(null);
    return (a.rest, only);
  }

  /// Is [d] at its last address, with the key it paired with?
  Future<DeviceInfo?> _here(PairedDevice d, {Duration timeout = const Duration(seconds: 3)}) async {
    if (d.lastAddress == null) return null;
    try {
      final info = await _client(d).info(timeout: timeout);
      return info.id == d.id ? info : null;
    } on SidekickException {
      // Away, or another device has that address now.
      return null;
    }
  }

  /// A client for [d], looking for it on the network when it has moved.
  Future<PeerClient> _reach(PairedDevice d) async {
    final name = printable(d.name);
    if (await _here(d) == null) {
      if (liveProgress) err.writeln('Looking for $name…');
      final found = (await sweep(myId: store.id, until: (i) => i.id == d.id)).where((i) => i.id == d.id).firstOrNull;
      if (found == null) {
        throw _Failed("Can't reach $name. Is Sidekick running on it, and is it on the same network?");
      }
      d
        ..lastAddress = found.address
        ..lastPort = found.port
        ..name = found.name;
      // Whoever answers as it must also hold the key it paired with.
      if (await _here(d) == null) {
        throw _Failed('$name has a new security key (it was reset or reinstalled). Pair it again: sidekick pair');
      }
      store.save();
    }
    return _client(d);
  }

  Future<void> _devices({required bool json}) async {
    if (!json && liveProgress) err.writeln('Looking around…');
    final all = await sweep(myId: store.id);
    final paired = <(PairedDevice, bool)>[];
    for (final d in store.paired) {
      final seen = all.where((i) => i.id == d.id).firstOrNull;
      paired.add((d, seen != null || await _here(d) != null));
    }
    final nearby = [
      for (final i in all)
        if (!store.paired.any((d) => d.id == i.id)) i,
    ];
    if (json) {
      out.writeln(
        jsonEncode({
          'paired': [
            for (final (d, here) in paired)
              {'id': d.id, 'name': d.name, 'platform': d.platform.name, 'reachable': here, 'address': d.lastAddress},
          ],
          'nearby': [
            for (final i in nearby) {'id': i.id, 'name': i.name, 'platform': i.platform.name, 'address': i.address},
          ],
        }),
      );
      return;
    }
    if (paired.isEmpty) out.writeln('No paired devices yet. Start with: sidekick pair');
    for (final (d, here) in paired) {
      out.writeln('${here ? '●' : '○'} ${printable(d.name)}  ${here ? 'reachable' : 'not reachable'}');
    }
    for (final i in nearby) {
      out.writeln('+ ${printable(i.name)}  nearby, not paired (${i.address})');
    }
  }

  // ------------------------------------------------------------ pairing

  Future<void> _pair(List<String> rest) async {
    if (rest.length > 1) throw _Usage('One address at a time: sidekick pair 192.168.1.20');
    if (!interactive) throw _Failed('Pairing needs someone to type the 6 digits: run it in a terminal.');
    final DeviceInfo device;
    if (rest.isNotEmpty) {
      final uri = Uri.tryParse('https://${rest.single}');
      if (uri == null || uri.host.isEmpty) throw _Usage('"${rest.single}" isn\'t an address.');
      final ports = uri.hasPort ? [uri.port] : const [sidekickPort, cliPort];
      DeviceInfo? found;
      for (final port in ports) {
        try {
          found ??= await PeerClient(host: uri.host, port: port).info();
        } on SidekickException {
          // The other port, perhaps.
        }
      }
      if (found == null) throw _Failed('No Sidekick answers at ${rest.single}.');
      device = found;
    } else {
      err.writeln('Looking for devices on this network…');
      final nearby = [
        for (final i in await sweep(myId: store.id))
          if (!store.paired.any((d) => d.id == i.id)) i,
      ];
      if (nearby.isEmpty) {
        throw _Failed(
          'No new devices found. Open Sidekick on the other device, on the same network, and try again.\n'
          'Or give its address: sidekick pair 192.168.1.20',
        );
      }
      for (final (n, i) in nearby.indexed) {
        err.writeln('  ${n + 1}  ${printable(i.name)}  (${i.address})');
      }
      final answer = nearby.length == 1 ? await _ask('Pair with it? [Y/n] ') : await _ask('Which one? ');
      if (answer == null) throw _Failed('Not paired.');
      if (nearby.length == 1) {
        if (answer.isNotEmpty && !_yes(answer) && answer != '1') throw _Failed('Not paired.');
        device = nearby.single;
      } else {
        final n = int.tryParse(answer);
        if (n == null || n < 1 || n > nearby.length) throw _Failed('Not paired.');
        device = nearby[n - 1];
      }
    }
    final client = PeerClient(host: device.address!, port: device.port);
    final target = await client.requestPairing(_self(), myFingerprint: store.identity.fingerprint);
    final name = printable(target.device.name);
    for (var attempt = 1; ; attempt++) {
      final code = (await _ask('Type the 6 digits $name shows: '))?.replaceAll(RegExp(r'\s'), '');
      if (code == null || code.isEmpty) throw _Failed('Not paired.');
      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        err.writeln("That's not 6 digits.");
        continue;
      }
      try {
        final result = await client.confirmPairing(
          myId: store.id,
          myFingerprint: store.identity.fingerprint,
          target: target,
          pin: code,
        );
        store.trust.add(
          TrustedPeer(
            id: result.device.id,
            name: result.device.name,
            platform: result.device.platform,
            token: result.tokenForThem,
            fingerprint: result.device.fingerprint,
            key: result.key,
          ),
        );
        store.addPaired(result.device);
        out.writeln('Paired with $name.');
        return;
      } on SidekickException catch (e) {
        if (e.status != 403 || attempt >= PairingRequest.maxAttempts) rethrow;
        err.writeln('Wrong code.');
      }
    }
  }

  Future<void> _unpair(PairedDevice d) async {
    var told = false;
    if (await _here(d) != null) {
      try {
        await _client(d).unpair();
        told = true;
      } on SidekickException {
        // Forgotten here anyway.
      }
    }
    store.forget(d.id);
    out.writeln('Forgot ${printable(d.name)}.${told ? '' : " It couldn't be told: remove this computer on it too."}');
  }

  // ------------------------------------------------------------ sending

  Future<void> _send(_Args a) async {
    final (things, d) = _thingsAndDevice(a, 'Send what? sidekick send photo.jpg "Pixel 9"');
    Directory? piped;
    try {
      final files = <(File, String, int)>[];
      if (things.contains('-')) {
        if (things.length > 1) throw _Usage('"-" goes alone: sidekick send - --name backup.tar');
        piped = await Directory.systemTemp.createTemp('sidekick-');
        final file = File(p.join(piped.path, 'piped'));
        await file.openWrite().addStream(input).then((_) {});
        files.add((file, sanitizeFileName(a['name'] ?? 'piped.txt'), await file.length()));
      } else {
        if (a['name'] != null) throw _Usage('--name is for what\'s piped in (sidekick send -).');
        for (final path in things) {
          switch (FileSystemEntity.typeSync(path)) {
            case FileSystemEntityType.file:
              files.add((File(path), p.basename(path), await File(path).length()));
            case FileSystemEntityType.directory:
              throw _Failed(
                '"$path" is a folder. Pack it first: tar cz "$path" | sidekick send - --name folder.tar.gz',
              );
            default:
              throw _Failed(
                'There\'s no file "$path"${path == things.last && things.length > 1 ? ', and no paired device either' : ''}.',
              );
          }
        }
      }
      await _sendFiles(d, files);
    } finally {
      await piped?.delete(recursive: true);
    }
  }

  Future<void> _sendFiles(PairedDevice d, List<(File, String, int)> files) async {
    final name = printable(d.name);
    var client = await _reach(d);
    final version = (await client.info()).app;
    final resumes = version != null && compareVersions(version, '3.0.0') >= 0;
    final offerId = newToken();
    _onInterrupt = () => client.cancelOffer(offerId);
    err.writeln('Waiting for $name to accept…');
    final reply = await client.offerFiles(offerId, [for (final (_, n, size) in files) (n, size)]);
    if (!reply.accepted) {
      throw _Failed(reply.answer == 'timedOut' ? "$name didn't answer." : '$name declined.');
    }
    for (final (file, fileName, size) in files) {
      final line = _ProgressLine(liveProgress ? err : null, printable(fileName));
      final uploadId = resumes ? newToken().substring(0, 24) : null;
      for (var drops = 0; ; drops++) {
        try {
          await client.upload(file, name: fileName, ticket: reply.ticket, uploadId: uploadId, onProgress: line.update);
          break;
        } on SidekickException catch (e) {
          // Dropped: look for it again, and carry on where it stopped.
          if (!e.connectionLost || uploadId == null || drops >= 5) rethrow;
          line.note('reconnecting…');
          await Future<void>.delayed(const Duration(seconds: 2));
          try {
            client = await _reach(d);
          } on _Failed {
            if (drops >= 4) rethrow;
          }
        }
      }
      line.clear();
      out.writeln('Sent ${printable(fileName)} (${formatSize(size)}) to $name.');
    }
    _onInterrupt = null;
  }

  Future<void> _text(_Args a) async {
    var (things, d) = _thingsAndDevice(a, 'Send what? sidekick text "See you at 8" "Pixel 9"');
    var text = things.join(' ');
    if (text == '-') text = await input.transform(const Utf8Decoder(allowMalformed: true)).join();
    text = text.trimRight();
    if (text.trim().isEmpty) throw _Usage("There's no text to send.");
    if (text.length > maxTextMessage) {
      throw _Failed('Too long for a note ($maxTextMessage characters at most). Send it as a file.');
    }
    await (await _reach(d)).sendText(text);
    out.writeln('Sent to ${printable(d.name)}.');
  }

  // ------------------------------------------------------------ receiving

  static String _downloads() {
    final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? Directory.current.path;
    return p.join(home, 'Downloads', 'Sidekick');
  }

  Future<void> _receive({String? dir, required bool yes, required bool once}) async {
    final into = p.absolute(dir ?? _downloads());
    if (dir != null && !Directory(into).existsSync()) throw _Failed('There\'s no folder "$dir".');
    final s = SidekickServer(
      identity: store.identity,
      self: _self,
      trust: store.trust,
      files: _NothingShared(),
      input: UnsupportedInputInjector(),
      receiveDir: () async => into,
      permissions: () => const Permissions(input: false),
    );
    // One question at a time; the rest wait their turn.
    var asking = Future<void>.value();
    final events = s.events.listen((e) {
      switch (e) {
        case PairRequested(:final request):
          final pin = request.pin;
          err.writeln(
            '${printable(request.device.name)} wants to pair. '
            'Type this code on it: ${pin.substring(0, 3)} ${pin.substring(3)}',
          );
        case Paired(:final device):
          store.addPaired(device);
          out.writeln('Paired with ${printable(device.name)}.');
        case Unpaired(:final peerId):
          final d = store.paired.where((d) => d.id == peerId).firstOrNull;
          store.forget(peerId);
          if (d != null) out.writeln('${printable(d.name)} unpaired.');
        case TransferOffered(:final offer):
          if (yes) {
            _accept(offer, once: once);
          } else {
            asking = asking.then((_) => _answer(offer, once: once)).catchError((Object _) => offer.decline());
          }
        case FileReceived(:final from, :final file, :final size):
          out.writeln('Received ${printable(file.path)} (${formatSize(size)}) from ${printable(from.name)}.');
        case TextReceived(:final from, :final text):
          err.writeln('${printable(from.name)} sent:');
          out.writeln(printable(text, lines: true));
          if (once) unawaited(_endSoon());
        case PhoneNotification(:final from, :final app, :final code):
          if (code != null) out.writeln('Code from ${printable(app)} on ${printable(from.name)}: $code');
        case Pinged(:final from):
          err.writeln('\x07${printable(from.name)} is pinging this computer.');
        default:
          break;
      }
    });
    try {
      await s.start(port: port);
    } on SocketException {
      await events.cancel();
      throw _Failed('Port $port is taken: "sidekick receive" is probably already running.');
    }
    server = s;
    final announcer = Announcer(self: _self, known: () => [for (final d in store.paired) ?d.lastAddress]);
    await announcer.start();
    err.writeln('Ready to receive as "${store.name}", into $into. Ctrl+C stops.');
    if (!yes && !interactive) err.writeln('Nobody can answer here: files are declined. Use --yes to take them.');
    await _stopped.future;
    announcer.stop();
    await s.stop();
    await events.cancel();
  }

  /// Takes what [offer] has. `--once` ends when all of it is in, or the
  /// sender stopped.
  void _accept(TransferOffer offer, {required bool once}) {
    if (once) offer.progress.listen(null, onDone: () => unawaited(_endSoon()));
    offer.accept();
  }

  /// Lets the answer reach the sender first.
  Future<void> _endSoon() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await stop();
  }

  Future<void> _answer(TransferOffer offer, {required bool once}) async {
    if (!offer.isOpen) return;
    final n = offer.files.length;
    final what = n == 1 ? printable(offer.files.single.name) : '$n files';
    final answer = await _ask(
      '${printable(offer.from.name)} wants to send $what (${formatSize(offer.totalBytes)}). Accept? [y/N] ',
    );
    if (!offer.isOpen) {
      err.writeln('Too late: it gave up waiting.');
    } else if (answer != null && _yes(answer)) {
      _accept(offer, once: once);
    } else {
      offer.decline();
      err.writeln('Declined $what from ${printable(offer.from.name)}.');
    }
  }

  static bool _yes(String answer) => const {'y', 'yes'}.contains(answer.toLowerCase());
}

/// "3.4 MB".
String formatSize(int bytes) {
  if (bytes < 1000) return '$bytes B';
  var v = bytes / 1000;
  for (final unit in const ['KB', 'MB', 'GB']) {
    if (v < 1000) return '${v < 10 ? v.toStringAsFixed(1) : v.round()} $unit';
    v /= 1000;
  }
  return '${v.toStringAsFixed(1)} TB';
}

/// One line that redraws itself while a file goes out.
class _ProgressLine {
  _ProgressLine(this._to, this._name);
  final StringSink? _to;
  final String _name;
  final _clock = Stopwatch()..start();
  int _last = -1000;

  void update(int done, int total) {
    if (_clock.elapsedMilliseconds - _last < 100 && done < total) return;
    _last = _clock.elapsedMilliseconds;
    note('${total == 0 ? 100 : done * 100 ~/ total}%');
  }

  void note(String text) => _to?.write('\r\x1B[K$_name  $text');
  void clear() => _to?.write('\r\x1B[K');
}

/// `command thing thing --option value --flag`; after `--` everything is a
/// thing.
class _Args {
  _Args(this.command, this.rest, this._options);

  final String? command;
  final List<String> rest;
  final Map<String, String?> _options;

  static const _flags = {'yes', 'once', 'json', 'help', 'version'};
  static const _values = {'to', 'name', 'dir'};
  static const _short = {'-h': 'help', '-v': 'version', '-y': 'yes', '-t': 'to', '-d': 'dir'};

  static _Args parse(List<String> args) {
    final rest = <String>[];
    final options = <String, String?>{};
    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      if (a == '--') {
        rest.addAll(args.sublist(i + 1));
        break;
      }
      if (a == '-' || !a.startsWith('-')) {
        rest.add(a);
        continue;
      }
      final eq = a.startsWith('--') ? a.indexOf('=') : -1;
      final key = _short[a] ?? (a.startsWith('--') ? a.substring(2, eq < 0 ? null : eq) : '');
      if (_flags.contains(key) && eq < 0) {
        options[key] = null;
      } else if (_values.contains(key)) {
        if (eq < 0 && i + 1 >= args.length) throw _Usage('$a needs something after it.');
        options[key] = eq < 0 ? args[++i] : a.substring(eq + 1);
      } else {
        throw _Usage('There\'s no option "$a".');
      }
    }
    return _Args(rest.isEmpty ? null : rest.removeAt(0), rest, options);
  }

  bool has(String option) => _options.containsKey(option);
  String? operator [](String option) => _options[option];

  /// Refuses options this command doesn't have.
  void only(Set<String> allowed) {
    for (final o in _options.keys) {
      if (!allowed.contains(o)) throw _Usage('"$command" has no --$o.');
    }
  }

  /// The one thing given, or null.
  String? get single => switch (rest) {
    [] => null,
    [final one] => one,
    // A name with spaces, typed without quotes.
    _ => rest.join(' '),
  };
}
