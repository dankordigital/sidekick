import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sidekick/platform/files.dart';

void main() {
  late Directory home;
  late FileService files;

  setUp(() async {
    home = await Directory.systemTemp.createTemp('sidekick-guard');
    for (final d in ['.ssh', 'Documents', 'own', '.config/autostart', 'Library/LaunchAgents']) {
      await Directory(p.join(home.path, d)).create(recursive: true);
    }
    files = FileService(home: home.path, privateDirs: [p.join(home.path, 'own')]);
  });

  tearDown(() => home.delete(recursive: true));

  test("keys and Sidekick's own data are never shown", () {
    expect(files.canRead(p.join(home.path, 'Documents')), isTrue);
    expect(files.canRead(p.join(home.path, '.ssh')), isFalse);
    expect(files.canRead(p.join(home.path, '.ssh', 'id_ed25519')), isFalse);
    expect(files.canRead(p.join(home.path, 'own', 'secrets.json')), isFalse);
    // Climbing back in with .. doesn't help.
    expect(files.canRead(p.join(home.path, 'Documents', '..', '.ssh', 'id_rsa')), isFalse);
  });

  test('a link into a private folder is private too', () async {
    if (Platform.isWindows) return;
    final link = Link(p.join(home.path, 'Documents', 'innocent'));
    await link.create(p.join(home.path, '.ssh'));
    expect(files.canRead(link.path), isFalse);
    expect(files.canRead(p.join(link.path, 'id_rsa')), isFalse);
  });

  test('nothing is written where files run by themselves', () {
    expect(files.canWrite(p.join(home.path, 'Documents')), isTrue);
    expect(files.canWrite(p.join(home.path, '.config', 'autostart')), isFalse);
    expect(files.canWrite(p.join(home.path, 'Library', 'LaunchAgents')), isFalse);
    expect(files.canRead(p.join(home.path, 'Library', 'LaunchAgents')), isTrue);
    expect(files.canWrite(p.join(home.path, '.ssh')), isFalse);
  });

  test('private folders are left out of listings', () async {
    final names = (await files.list(home.path)).map((e) => e.name);
    expect(names, contains('Documents'));
    expect(names, isNot(contains('.ssh')));
    expect(names, isNot(contains('own')));
  });

  test('file names lose direction tricks and device names', () {
    expect(sanitizeFileName('photo\u202Egpj.exe'), 'photogpj.exe');
    expect(sanitizeFileName('COM7.txt'), '_COM7.txt');
    expect(sanitizeFileName('../../.ssh/authorized_keys'), 'authorized_keys');
  });
}
