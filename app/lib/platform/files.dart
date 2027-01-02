import 'dart:io';

import 'package:path/path.dart' as p;

import '../cli/store.dart' show cliHome;
import '../core/models.dart';
import '../core/host.dart';

/// Local file-system access used to answer peers' browse requests.
class FileService {
  FileService({String? home, List<String> privateDirs = const []})
    : _home = home ?? _defaultHome(),
      _extraPrivate = privateDirs;

  final String _home;
  final List<String> _extraPrivate;

  // ------------------------------------------------------------ what's off limits

  /// Folders a paired device may never look into, download from or write to
  /// (Browse files), even with Files on: Sidekick's own data (this device's
  /// private key and every other device's pairing keys), SSH and GPG keys,
  /// cloud logins, the Mac's keychains, password stores and browsers'
  /// profiles (saved passwords, cookies). A paired phone that's stolen, or a
  /// device paired by mistake, gets the user's files, never the keys to
  /// everything else.
  late final List<String> _private = [
    ..._extraPrivate,
    if (!Host.isWeb && !Host.isAndroid && !Host.isIOS) cliHome().path,
    for (final d in [
      '.ssh',
      '.gnupg',
      '.aws',
      '.azure',
      '.kube',
      '.docker',
      '.config/gcloud',
      '.password-store',
      '.netrc',
      '.local/share/keyrings',
      '.mozilla',
      '.config/google-chrome',
      '.config/chromium',
      '.config/BraveSoftware',
      '.config/microsoft-edge',
      '.config/sidekick',
      '.config/sidekick-cli',
      '.local/share/dev.sidekick.sidekick',
      'Library/Keychains',
      'Library/Cookies',
      'Library/Application Support/Google/Chrome',
      'Library/Application Support/Firefox',
      'Library/Application Support/BraveSoftware',
      'Library/Application Support/Microsoft Edge',
      'Library/Application Support/dev.sidekick.sidekick',
      'Library/Application Support/Sidekick CLI',
      'Library/Containers/dev.sidekick.sidekick',
      'Library/Safari',
      'AppData/Roaming/Microsoft/Credentials',
      'AppData/Local/Microsoft/Credentials',
      'AppData/Roaming/Microsoft/Protect',
      'AppData/Roaming/Mozilla',
      'AppData/Local/Google/Chrome/User Data',
      'AppData/Local/Microsoft/Edge/User Data',
      'AppData/Local/BraveSoftware',
      'AppData/Roaming/Sidekick',
      'AppData/Roaming/Sidekick CLI',
      'AppData/Roaming/dev.sidekick',
      'Android/data',
      'Android/obb',
    ])
      p.join(_home, d),
  ];

  /// Folders a paired device may look into but never write to: whatever is
  /// put there runs by itself at login (Windows' Startup folder, the Mac's
  /// LaunchAgents, Linux autostart and user services).
  late final List<String> _noWrite = [
    for (final d in [
      'AppData/Roaming/Microsoft/Windows/Start Menu/Programs/Startup',
      'Library/LaunchAgents',
      'Library/LaunchDaemons',
      '.config/autostart',
      '.config/systemd',
      '.local/share/applications',
    ])
      p.join(_home, d),
  ];

  /// Windows and the Mac don't tell upper from lower case in paths.
  static final bool _foldCase = Host.isWindows || Host.isMacOS;

  /// [path] as it really is: absolute, `..` gone, links followed (the part
  /// that exists; a link can't lead out of a guard).
  static String canonical(String path) {
    var rest = <String>[];
    var at = p.normalize(p.absolute(path));
    while (true) {
      try {
        final type = FileSystemEntity.typeSync(at, followLinks: false);
        if (type != FileSystemEntityType.notFound) {
          at = type == FileSystemEntityType.directory || type == FileSystemEntityType.link
              ? Directory(at).resolveSymbolicLinksSync()
              : File(at).resolveSymbolicLinksSync();
          break;
        }
      } catch (_) {}
      final parent = p.dirname(at);
      if (parent == at) break;
      rest = [p.basename(at), ...rest];
      at = parent;
    }
    final full = p.normalize(p.joinAll([at, ...rest]));
    return _foldCase ? full.toLowerCase() : full;
  }

  static bool _inside(String path, List<String> dirs) {
    final c = canonical(path);
    for (final d in dirs) {
      final g = canonical(d);
      if (c == g || p.isWithin(g, c)) return true;
    }
    return false;
  }

  /// Whether a paired device may list or download [path].
  bool canRead(String path) => !_inside(path, _private);

  /// Whether a paired device may put files or folders in the folder [dir].
  bool canWrite(String dir) => !_inside(dir, _private) && !_inside(dir, _noWrite);

  static String _defaultHome() {
    if (Host.isAndroid) return '/storage/emulated/0';
    return Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? Directory.current.path;
  }

  /// Starting points shown before the peer picks a folder: common user
  /// folders first, then every drive (Windows), `/` (desktop) or the whole
  /// internal storage (Android).
  Future<List<RemoteEntry>> roots() async {
    final entries = <RemoteEntry>[];
    // iOS apps only see their own sandbox: Sidekick's Documents folder, which
    // is also what the Files app shows under On My iPhone → Sidekick.
    if (Host.isIOS) return [RemoteEntry(name: 'Sidekick files', path: _home, isDir: true)];
    final folders = Host.isAndroid
        ? ['DCIM', 'Pictures', 'Download', 'Documents', 'Music', 'Movies']
        : ['Desktop', 'Documents', 'Downloads', 'Pictures', 'Music', 'Videos'];
    for (final name in folders) {
      final dir = Directory(p.join(_home, name));
      if (await dir.exists()) entries.add(RemoteEntry(name: name, path: dir.path, isDir: true));
    }
    entries.add(RemoteEntry(name: Host.isAndroid ? 'Internal storage' : 'Home', path: _home, isDir: true));
    if (Host.isAndroid) return entries;
    if (Host.isWindows) {
      for (var c = 0x41; c <= 0x5A; c++) {
        final drive = '${String.fromCharCode(c)}:\\';
        if (await Directory(drive).exists()) {
          entries.add(RemoteEntry(name: drive.substring(0, 2), path: drive, isDir: true));
        }
      }
    } else {
      entries.add(const RemoteEntry(name: '/', path: '/', isDir: true));
    }
    return entries;
  }

  /// Lists [path]: folders first, then files, each sorted by name.
  /// Entries we can't stat (permissions, broken links) are skipped.
  Future<List<RemoteEntry>> list(String path) async {
    final dir = Directory(path);
    final entries = <RemoteEntry>[];
    await for (final entity in dir.list(followLinks: false).handleError((_) {})) {
      if (!canRead(entity.path)) continue;
      try {
        final stat = await entity.stat();
        final isDir = stat.type == FileSystemEntityType.directory;
        if (!isDir && stat.type != FileSystemEntityType.file) continue;
        entries.add(
          RemoteEntry(
            name: p.basename(entity.path),
            path: entity.path,
            isDir: isDir,
            size: isDir ? 0 : stat.size,
            modified: stat.modified,
          ),
        );
      } catch (_) {
        // Skip entries we can't read.
      }
    }
    entries.sort((a, b) {
      if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return entries;
  }
}

/// Makes a peer-supplied file name safe to write on any OS: no directories,
/// no characters Windows forbids, no reserved device names.
String sanitizeFileName(String name) {
  var base = name.split(RegExp(r'[\\/]')).last;
  // Control characters, and the invisible marks that flip text direction
  // ("photo\u202Egpj.exe" reads as "photoexe.jpg").
  base = base.replaceAll(RegExp('[\u200E\u200F\u202A-\u202E\u2066-\u2069\u061C]'), '');
  base = base.replaceAll(RegExp(r'[<>:"|?*\x00-\x1F\x7F]'), '_').trim();
  base = base.replaceAll(RegExp(r'[. ]+$'), '');
  if (base.isEmpty || base == '.' || base == '..') return 'file';
  final stem = base.split('.').first.toUpperCase();
  final reserved = {
    'CON', 'PRN', 'AUX', 'NUL', 'CONIN\$', 'CONOUT\$', //
    for (var i = 0; i <= 9; i++) ...['COM$i', 'LPT$i'],
  };
  if (reserved.contains(stem)) base = '_$base';
  if (base.length > 200) {
    final ext = p.extension(base);
    base = base.substring(0, 200 - ext.length) + ext;
  }
  return base;
}

/// Returns a path in [dir] for [name] that doesn't exist yet, adding
/// " (1)", " (2)", … before the extension if needed.
Future<File> uniqueFile(String dir, String name) async {
  final ext = p.extension(name);
  final stem = p.basenameWithoutExtension(name);
  var candidate = File(p.join(dir, name));
  for (var i = 1; await candidate.exists(); i++) {
    candidate = File(p.join(dir, '$stem ($i)$ext'));
  }
  return candidate;
}
