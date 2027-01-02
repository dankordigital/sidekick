import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/crypto.dart';
import '../core/host.dart';
import '../core/models.dart';
import '../core/trust.dart';

/// Where the command line keeps its key and pairings. Apart from the app's:
/// the two are separate devices, so either works without the other.
/// The app never lets a paired device browse it (platform/files.dart).
Directory cliHome([Map<String, String>? environment]) {
  final env = environment ?? Platform.environment;
  final set = env['SIDEKICK_CLI_HOME'];
  if (set != null && set.isNotEmpty) return Directory(set);
  final home = env['USERPROFILE'] ?? env['HOME'] ?? Directory.current.path;
  if (Host.isWindows) {
    return Directory(p.join(env['APPDATA'] ?? p.join(home, 'AppData', 'Roaming'), 'Sidekick CLI'));
  }
  if (Host.isMacOS) return Directory(p.join(home, 'Library', 'Application Support', 'Sidekick CLI'));
  final xdg = env['XDG_CONFIG_HOME'];
  return Directory(p.join(xdg != null && p.isAbsolute(xdg) ? xdg : p.join(home, '.config'), 'sidekick-cli'));
}

/// The command line's own identity, name and pairings: one JSON file only
/// this user can read.
class CliStore {
  CliStore._(this._file, this.id, this.name, this.identity, this.paired, this.trust) {
    trust.onChanged = save;
  }

  final File _file;
  final String id;
  String name;
  final Identity identity;
  final List<PairedDevice> paired;
  final TrustStore trust;

  /// Opens the store in [dir], making a new identity the first time.
  static CliStore open(Directory dir, {required String defaultName}) {
    final file = File(p.join(dir.path, 'sidekick.json'));
    if (file.existsSync()) {
      final Map<String, dynamic> json;
      try {
        json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        return CliStore._(
          file,
          json['id'] as String,
          json['name'] as String,
          Identity.fromJson(json['identity'] as Map<String, dynamic>),
          [for (final d in json['paired'] as List) PairedDevice.fromJson(d as Map<String, dynamic>)],
          TrustStore([for (final t in json['trusted'] as List) TrustedPeer.fromJson(t as Map<String, dynamic>)]),
        );
      } catch (_) {
        // Never replaced by itself: that would silently drop every pairing.
        throw StoreDamaged(file.path);
      }
    }
    return CliStore._(file, newDeviceId(), defaultName, Identity.generate(), [], TrustStore())..save();
  }

  void save() {
    final dir = _file.parent..createSync(recursive: true);
    final next = File('${_file.path}.new');
    if (next.existsSync()) next.deleteSync();
    next.createSync();
    if (!Host.isWindows) {
      // Closed to everyone else before anything secret goes in.
      _chmod('700', dir.path);
      _chmod('600', next.path);
    }
    next.writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert({
        'id': id,
        'name': name,
        'identity': identity.toJson(),
        'paired': [for (final d in paired) d.toJson()],
        'trusted': [for (final t in trust.peers) t.toJson()],
      }),
      flush: true,
    );
    next.renameSync(_file.path);
  }

  static void _chmod(String mode, String path) {
    final done = Process.runSync('chmod', [mode, path]);
    if (done.exitCode != 0) throw FileSystemException("Couldn't make this private to you", path);
  }

  void addPaired(PairedDevice device) {
    paired
      ..removeWhere((d) => d.id == device.id)
      ..add(device);
    save();
  }

  /// Forgets a device, both ways.
  void forget(String id) {
    paired.removeWhere((d) => d.id == id);
    trust.remove(id);
    save();
  }
}

class StoreDamaged implements Exception {
  StoreDamaged(this.path);
  final String path;
  @override
  String toString() => "Can't read $path. Move it away to start over (devices then need pairing again).";
}
