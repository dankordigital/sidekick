import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sidekick/cli/cli.dart';
import 'package:sidekick/cli/store.dart';
import 'package:sidekick/platform/files.dart';

/// Two command lines on this computer, talking over real HTTPS.
void main() {
  late Directory tmp;
  final open = <_Terminal>[];
  setUp(() => tmp = Directory.systemTemp.createTempSync('sidekick-cli-test'));
  tearDown(() async {
    for (final t in open) {
      await t.cli.stop();
    }
    open.clear();
    tmp.deleteSync(recursive: true);
  });

  _Terminal terminal(String who, {bool interactive = true}) {
    final t = _Terminal(Directory(p.join(tmp.path, who)), interactive: interactive);
    open.add(t);
    return t;
  }

  /// Starts receiving as `a` into `in/`, and pairs `b` with it.
  Future<(_Terminal, Future<int>)> paired({List<String> options = const []}) async {
    final into = Directory(p.join(tmp.path, 'in'))..createSync();
    final a = terminal('a');
    final done = a.cli.run(['receive', '--dir', into.path, ...options]);
    await a.saw('Ready to receive');
    final b = terminal('b');
    final pairing = b.cli.run(['pair', '127.0.0.1:${a.cli.server!.port}']);
    final code = (await a.saw(RegExp(r'on it: (\d{3} \d{3})')))!.group(1)!;
    await b.saw('6 digits');
    b.type(code == '000 000' ? '111111' : '000000');
    await b.saw('Wrong code');
    b.type(code);
    expect(await pairing, 0);
    await a.saw('Paired with');
    return (a, done);
  }

  test('pairs, sends several files and stops after them with --once', () async {
    final (_, done) = await paired(options: ['--yes', '--once']);
    final one = File(p.join(tmp.path, 'one.bin'))..writeAsBytesSync(List.generate(9000000, (i) => i * 7 & 255));
    final two = File(p.join(tmp.path, 'tw o.txt'))..writeAsStringSync('two');
    final b = terminal('b');
    expect(await b.cli.run(['send', one.path, two.path]), 0, reason: '${b.err}');
    expect(await done, 0);
    expect(File(p.join(tmp.path, 'in', 'one.bin')).readAsBytesSync(), one.readAsBytesSync());
    expect(File(p.join(tmp.path, 'in', 'tw o.txt')).readAsStringSync(), 'two');
  });

  test('asks first: no means nothing arrives', () async {
    final (a, _) = await paired();
    final file = File(p.join(tmp.path, 'x.txt'))..writeAsStringSync('x');
    final b = terminal('b');
    final sending = b.cli.run(['send', file.path]);
    await a.saw('Accept?');
    a.type('');
    expect(await sending, 1);
    expect('${b.err}', contains('declined'));
    expect(Directory(p.join(tmp.path, 'in')).listSync(), isEmpty);
  });

  test('a paired device can send, but not look around', () async {
    final (a, _) = await paired();
    final store = CliStore.open(Directory(p.join(tmp.path, 'b')), defaultName: '');
    final http = HttpClient()..badCertificateCallback = (_, _, _) => true;
    Future<(int, String)> get(String path) async {
      final req = await http.getUrl(Uri.parse('https://127.0.0.1:${a.cli.server!.port}$path'));
      req.headers.set('authorization', 'Bearer ${store.paired.single.token}');
      final res = await req.close();
      return (res.statusCode, await utf8.decodeStream(res));
    }

    expect(await get('/v1/fs/roots'), (200, '[]'));
    expect((await get('/v1/fs/list?path=${Uri.encodeQueryComponent(tmp.path)}')).$1, 403);
    final key = p.join(tmp.path, 'a', 'sidekick.json');
    expect((await get('/v1/fs/download?path=${Uri.encodeQueryComponent(key)}')).$1, 403);
    expect((await get('/v1/input/status')).$1, 403);
    http.close(force: true);
  });

  test('notes cannot drive the terminal', () async {
    expect(printable('a\x1B[2Jb\u009Bc\u202Ed\ne'), 'a [2Jb cd e');
    expect(printable('a\x1B]0;x\x07\nb\tc', lines: true), 'a]0;x\nb\tc');
    final (a, _) = await paired();
    final b = terminal('b');
    expect(await b.cli.run(['text', 'hi \x1B[31m there']), 0);
    await a.saw('hi [31m there');
  });

  test('its keys are private, and a damaged file is never replaced', () async {
    final t = terminal('c');
    expect(await t.cli.run(['name', 'Attic', 'PC']), 0);
    expect('${t.out}', 'Attic PC\n');
    final file = File(p.join(tmp.path, 'c', 'sidekick.json'));
    if (!Platform.isWindows) expect(file.statSync().mode & 0x1FF, 0x180);
    file.writeAsStringSync('{');
    final again = terminal('c');
    expect(await again.cli.run(['name']), 1);
    expect(file.readAsStringSync(), '{');
  });

  test('the app never shows the command line\'s keys to a paired device', () {
    final home = cliHome();
    final files = FileService(home: tmp.path);
    expect(files.canRead(p.join(home.path, 'sidekick.json')), isFalse);
    expect(files.canWrite(home.path), isFalse);
  });

  test('says what is wrong with a command', () async {
    for (final args in [
      ['fly'],
      ['send'],
      ['send', '--yes', 'x'],
      ['ping', '--to'],
      ['devices', 'x'],
    ]) {
      expect(await terminal('d').cli.run(args), 2, reason: '$args');
    }
    final t = terminal('d');
    expect(await t.cli.run(['send', 'x.txt']), 1);
    expect('${t.err}', contains('sidekick pair'));
    final help = terminal('d');
    expect(await help.cli.run(['--help']), 0);
    expect('${help.out}', contains('sidekick send FILE... DEVICE'));
    expect(const LineSplitter().convert('${help.out}').every((l) => l.length <= 80), isTrue);
  });

  test('sizes read well', () {
    expect([0, 999, 1500, 999999, 60000000, 3400000000].map(formatSize), [
      '0 B',
      '999 B',
      '1.5 KB',
      '1000 KB',
      '60 MB',
      '3.4 GB',
    ]);
  });
}

class _Terminal {
  _Terminal(Directory home, {required bool interactive}) {
    cli = Cli(home: home, out: out, err: err, input: _keys.stream, interactive: interactive, port: 0);
  }
  late final Cli cli;
  final out = StringBuffer();
  final err = StringBuffer();
  final _keys = StreamController<List<int>>();

  void type(String line) => _keys.add(utf8.encode('$line\n'));

  /// Waits until [what] is on the screen.
  Future<Match?> saw(Pattern what) async {
    for (var i = 0; i < 300; i++) {
      final hit = what.allMatches('$err$out').firstOrNull;
      if (hit != null) return hit;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    fail('never saw $what in:\n$err$out');
  }
}
