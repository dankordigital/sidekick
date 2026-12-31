import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/host.dart';
import '../core/updates.dart';

/// Sidekick's own updates (5.1): asks GitHub for the newest release,
/// downloads this device's file and installs it.
///
/// - Windows: the installer, silently (`/S --launch`): Windows asks once
///   for permission, the installer stops Sidekick, swaps it and starts it.
/// - Mac: the .dmg is opened, its Sidekick.app replaces this one, and it
///   starts again. If this copy can't be replaced (another user's folder),
///   the .dmg is shown to drag in by hand.
/// - Linux: an AppImage is replaced and started again; other installs
///   (.deb, .rpm, Arch) are told about the update only.
/// - Android: Android's installer asks "Update Sidekick?".
/// - iPhone: no app may update itself; it's only told (AltStore updates it).
class Updater {
  /// Which file this install takes.
  static Future<UpdateTarget> target() async {
    if (Host.isWindows) return UpdateTarget.windows;
    if (Host.isAndroid) return UpdateTarget.android;
    if (Host.isMacOS) return await _arm() ? UpdateTarget.macAppleSilicon : UpdateTarget.macIntel;
    if (Host.isLinux && (Platform.environment['APPIMAGE'] ?? '').isNotEmpty) {
      return await _arm() ? UpdateTarget.linuxArm64AppImage : UpdateTarget.linuxX64AppImage;
    }
    return UpdateTarget.none;
  }

  static Future<bool> _arm() async {
    try {
      final r = await Process.run('uname', ['-m']);
      final m = '${r.stdout}'.trim();
      return m == 'arm64' || m == 'aarch64';
    } catch (_) {
      return false;
    }
  }

  static HttpClient _client() => HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = 'Sidekick-app';

  /// The newest release, or null when GitHub can't be reached.
  static Future<Release?> latest() async {
    final client = _client();
    try {
      final req = await client.getUrl(Uri.parse(releasesApi)).timeout(const Duration(seconds: 20));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return null;
      return Release.fromJson(jsonDecode(await utf8.decodeStream(res).timeout(const Duration(seconds: 20))));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads [url] into the updates folder as [name] (again only if a
  /// complete copy isn't there yet).
  static Future<File> download(String url, String name, {void Function(double)? progress}) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'sidekick-updates'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, name));
    final client = _client();
    try {
      final res = await (await client.getUrl(Uri.parse(url))).close();
      if (res.statusCode != 200) throw HttpException('Download failed (${res.statusCode})');
      final total = res.contentLength;
      if (total > 0 && await file.exists() && await file.length() == total) {
        await res.drain<void>();
        return file;
      }
      final part = File('${file.path}.part');
      final sink = part.openWrite();
      var got = 0;
      try {
        await for (final chunk in res.timeout(const Duration(seconds: 60))) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) progress?.call(got / total);
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && got != total) throw const HttpException('Download was cut off');
      if (await file.exists()) await file.delete();
      return await part.rename(file.path);
    } finally {
      client.close(force: true);
    }
  }

  /// Installs [file]. On computers Sidekick quits and comes back updated.
  static Future<void> install(UpdateTarget target, File file) async {
    switch (target) {
      case UpdateTarget.windows:
        final home = Platform.environment['USERPROFILE'] ?? '';
        final public = Platform.environment['PUBLIC'] ?? r'C:\Users\Public';
        final desktop = [
          p.join(home, 'Desktop', 'Sidekick.lnk'),
          p.join(public, 'Desktop', 'Sidekick.lnk'),
        ].any((f) => File(f).existsSync());
        await Process.start(file.path, [
          '/S',
          '--launch',
          if (!desktop) '--no-desktop',
        ], mode: ProcessStartMode.detached);
      case UpdateTarget.macAppleSilicon || UpdateTarget.macIntel:
        await _replaceMacApp(file);
      case UpdateTarget.linuxX64AppImage || UpdateTarget.linuxArm64AppImage:
        await _replaceAndRestart(file, Platform.environment['APPIMAGE']!);
      case UpdateTarget.android:
        await const MethodChannel('sidekick/android').invokeMethod<void>('installUpdate', {'path': file.path});
      case UpdateTarget.none:
        break;
    }
  }

  /// This app's bundle: …/Sidekick.app.
  static String get _macBundle => p.dirname(p.dirname(p.dirname(Platform.resolvedExecutable)));

  static Future<void> _replaceMacApp(File dmg) async {
    final bundle = _macBundle;
    // Can this copy be replaced? (Dragged into /Applications by this user:
    // yes. Installed by the .pkg as root: no, then the .dmg opens instead.)
    final probe = File(p.join(p.dirname(bundle), '.sidekick-update-probe'));
    try {
      await probe.writeAsString('');
      await probe.delete();
      await File(p.join(bundle, 'Contents', '.sidekick-update-probe')).writeAsString('');
      await File(p.join(bundle, 'Contents', '.sidekick-update-probe')).delete();
    } catch (_) {
      await Process.run('open', [dmg.path]);
      return;
    }
    final script =
        '''
set -e
while kill -0 $pid 2>/dev/null; do sleep 0.3; done
mnt=\$(mktemp -d)
# Whatever goes wrong below, Sidekick is put back and opened again.
finish() {
  hdiutil detach "\$mnt" -quiet 2>/dev/null || true
  if [ -d "$bundle.old" ] && [ ! -d "$bundle/Contents" ]; then rm -rf "$bundle"; mv "$bundle.old" "$bundle"; fi
  open "$bundle"
}
trap finish EXIT
hdiutil attach -nobrowse -readonly -mountpoint "\$mnt" "${dmg.path}" >/dev/null
app=\$(ls -d "\$mnt"/*.app | head -n 1)
rm -rf "$bundle.old"
mv "$bundle" "$bundle.old"
ditto "\$app" "$bundle" || { rm -rf "$bundle"; mv "$bundle.old" "$bundle"; }
xattr -cr "$bundle" 2>/dev/null || true
rm -rf "$bundle.old"
''';
    await _runAfterQuit(script);
  }

  static Future<void> _replaceAndRestart(File update, String path) async {
    final script =
        '''
set -e
while kill -0 $pid 2>/dev/null; do sleep 0.3; done
# Whatever goes wrong below, Sidekick is opened again.
trap 'nohup "$path" >/dev/null 2>&1 &' EXIT
cp "${update.path}" "$path.new"
chmod +x "$path.new"
mv -f "$path.new" "$path"
''';
    await _runAfterQuit(script);
  }

  /// Runs [script] once this app has quit, then quits.
  static Future<void> _runAfterQuit(String script) async {
    final file = File(p.join((await getTemporaryDirectory()).path, 'sidekick-updates', 'update.sh'));
    await file.parent.create(recursive: true);
    await file.writeAsString(script);
    await Process.start('/bin/sh', [file.path], mode: ProcessStartMode.detached);
    exit(0);
  }
}
