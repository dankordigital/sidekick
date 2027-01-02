import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../core/direct_link.dart';
import '../core/host.dart';

export '../core/direct_link.dart';

/// Opens or joins a direct Wi-Fi link the way this device can (see [DirectLink]).
DirectLink directLinkForCurrentPlatform() {
  if (Host.isAndroid) return AndroidDirectLink();
  if (Host.isWindows) return WindowsDirectLink();
  if (Host.isMacOS) return MacDirectLink();
  if (Host.isIOS) return IosDirectLink();
  return NoDirectLink();
}

// ---------------------------------------------------------------- Android

class AndroidDirectLink extends DirectLink {
  static const _channel = MethodChannel('sidekick/android');
  HotspotCredentials? _current;
  Timer? _safety;
  bool _joined = false;

  @override
  bool get canHost => true;

  @override
  bool get canJoin => true;

  @override
  Future<List<String>> join(HotspotCredentials c) async {
    try {
      await _channel.invokeMethod<void>('joinHotspot', c.toJson());
    } on PlatformException catch (e) {
      throw DirectLinkException(e.message ?? "Couldn't join ${c.ssid}.");
    }
    _joined = true;
    try {
      return await waitForSubnet(c.addresses);
    } catch (_) {
      await leave();
      rethrow;
    }
  }

  @override
  Future<void> leave() async {
    if (!_joined) return;
    _joined = false;
    try {
      await _channel.invokeMethod<void>('leaveHotspot');
    } catch (_) {}
  }

  @override
  Future<HotspotCredentials> host() async {
    final current = _current;
    if (current != null) return current;
    final before = (await ipv4Addresses()).toSet();
    final Map<Object?, Object?> result;
    try {
      result = (await _channel.invokeMapMethod<Object?, Object?>('startHotspot'))!;
    } on PlatformException catch (e) {
      throw DirectLinkException(e.message ?? "Couldn't open a hotspot.");
    }
    // The hotspot's own address shows up a moment after it starts.
    var added = <String>[];
    for (var i = 0; i < 12 && added.isEmpty; i++) {
      added = (await ipv4Addresses()).where((a) => !before.contains(a)).toList();
      if (added.isEmpty) await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    final ssid = result['ssid'];
    final passphrase = result['passphrase'];
    if (ssid is! String || passphrase is! String) {
      await stopHosting();
      throw DirectLinkException("The phone opened a hotspot but didn't share its password.");
    }
    final creds = HotspotCredentials(
      ssid: ssid,
      passphrase: passphrase,
      security: (result['security'] as String?) ?? 'wpa2',
      addresses: added.isNotEmpty
          ? added
          : [
              for (final a in await ipv4Addresses())
                if (a.startsWith('192.168.')) a,
            ],
    );
    _current = creds;
    // Never leave a hotspot running forgotten.
    _safety?.cancel();
    _safety = Timer(const Duration(minutes: 30), stopHosting);
    return creds;
  }

  @override
  Future<void> stopHosting() async {
    _safety?.cancel();
    _current = null;
    try {
      await _channel.invokeMethod<void>('stopHotspot');
    } catch (_) {}
  }
}

// ---------------------------------------------------------------- Windows

class WindowsDirectLink extends DirectLink {
  String? _joined;
  String? _previousProfile;
  Process? _publisher;
  HotspotCredentials? _hosting;

  @override
  bool get canJoin => true;

  @override
  bool get canHost => true;

  /// Opens a Wi-Fi Direct network in "legacy" mode, which any phone or
  /// computer joins like a normal Wi-Fi network; the PC stays on its own
  /// Wi-Fi meanwhile, when its card can do both. Windows' own WinRT API,
  /// run by its built-in PowerShell, which keeps it open until told to stop.
  @override
  Future<HotspotCredentials> host() async {
    final current = _hosting;
    if (current != null && _publisher != null) return current;
    final ssid = 'DIRECT-sk-${_random(4, upper: true)}';
    final passphrase = _random(12);
    final before = (await ipv4Addresses()).toSet();
    final process = await Process.start(
      'powershell.exe',
      // Base64 of UTF-16: quotes in a plain -Command don't survive the
      // command line intact.
      ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', _encoded(_publishScript)],
      environment: {'SK_SSID': ssid, 'SK_PASS': passphrase},
    );
    final lines = process.stdout.transform(utf8.decoder).transform(const LineSplitter()).asBroadcastStream();
    unawaited(process.stderr.drain<void>());
    final String first;
    try {
      first = await lines
          .firstWhere((l) => l.startsWith('STARTED') || l.startsWith('ERROR'), orElse: () => 'ERROR exited')
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      process.kill();
      throw DirectLinkException("This PC's Wi-Fi didn't open a network in time.");
    }
    if (!first.startsWith('STARTED')) {
      process.kill();
      throw DirectLinkException(
        "This PC's Wi-Fi can't open a network (Wi-Fi Direct)${first.length > 6 ? ': ${first.substring(6)}' : ''}.",
      );
    }
    _publisher = process;
    unawaited(
      process.exitCode.then((_) {
        if (_publisher == process) {
          _publisher = null;
          _hosting = null;
        }
      }),
    );
    // Its address shows up once the network is up.
    var added = <String>[];
    for (var i = 0; i < 16 && added.isEmpty; i++) {
      added = (await ipv4Addresses()).where((a) => !before.contains(a)).toList();
      if (added.isEmpty) await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return _hosting = HotspotCredentials(
      ssid: ssid,
      passphrase: passphrase,
      // Windows' usual address on networks it opens.
      addresses: added.isNotEmpty ? added : const ['192.168.137.1'],
    );
  }

  @override
  Future<void> stopHosting() async {
    final process = _publisher;
    _publisher = null;
    _hosting = null;
    if (process == null) return;
    try {
      process.stdin.writeln('stop');
      await process.stdin.close();
      await process.exitCode.timeout(const Duration(seconds: 3));
    } catch (_) {
      process.kill();
    }
  }

  static String _encoded(String script) {
    final bytes = <int>[];
    for (final unit in script.codeUnits) {
      bytes
        ..add(unit & 0xff)
        ..add(unit >> 8);
    }
    return base64.encode(bytes);
  }

  static String _random(int length, {bool upper = false}) {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final rng = Random.secure();
    final s = String.fromCharCodes(Iterable.generate(length, (_) => chars.codeUnitAt(rng.nextInt(chars.length))));
    return upper ? s.toUpperCase() : s;
  }

  static const _publishScript = r'''
$ErrorActionPreference = 'Stop'
try {
  $null = [Windows.Devices.WiFiDirect.WiFiDirectAdvertisementPublisher, Windows.Devices.WiFiDirect, ContentType = WindowsRuntime]
  $null = [Windows.Security.Credentials.PasswordCredential, Windows.Security.Credentials, ContentType = WindowsRuntime]
  $publisher = New-Object Windows.Devices.WiFiDirect.WiFiDirectAdvertisementPublisher
  $publisher.Advertisement.IsAutonomousGroupOwnerEnabled = $true
  $legacy = $publisher.Advertisement.LegacySettings
  $legacy.IsEnabled = $true
  $legacy.Ssid = $env:SK_SSID
  $credential = New-Object Windows.Security.Credentials.PasswordCredential
  $credential.Password = $env:SK_PASS
  $legacy.Passphrase = $credential
  $publisher.Start()
  for ($i = 0; $i -lt 100 -and "$($publisher.Status)" -eq 'Created'; $i++) { Start-Sleep -Milliseconds 100 }
  if ("$($publisher.Status)" -ne 'Started') { [Console]::Out.WriteLine("ERROR $($publisher.Status)"); exit 1 }
  [Console]::Out.WriteLine('STARTED')
  [Console]::Out.Flush()
  $null = [Console]::In.ReadLine()
  $publisher.Stop()
} catch {
  [Console]::Out.WriteLine("ERROR $($_.Exception.Message)")
  exit 1
}
''';

  static String _xml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  Future<ProcessResult> _netsh(List<String> args) => Process.run('netsh', ['wlan', ...args]);

  @override
  Future<List<String>> join(HotspotCredentials c) async {
    // Remember the current network so we can go back to it afterwards.
    // "Profile" is "Profil" in some languages; the value is what matters.
    final show = await _netsh(['show', 'interfaces']);
    final match = RegExp(r'^\s*Profil\w*\s*:\s*(.+?)\s*$', multiLine: true).firstMatch('${show.stdout}');
    _previousProfile = match?.group(1);

    final auth = c.security == 'wpa3' ? 'WPA3SAE' : 'WPA2PSK';
    final profile =
        '''<?xml version="1.0"?>
<WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1">
  <name>${_xml(c.ssid)}</name>
  <SSIDConfig><SSID><name>${_xml(c.ssid)}</name></SSID></SSIDConfig>
  <connectionType>ESS</connectionType>
  <connectionMode>manual</connectionMode>
  <MSM><security>
    <authEncryption><authentication>$auth</authentication><encryption>AES</encryption><useOneX>false</useOneX></authEncryption>
    <sharedKey><keyType>passPhrase</keyType><protected>false</protected><keyMaterial>${_xml(c.passphrase)}</keyMaterial></sharedKey>
  </security></MSM>
</WLANProfile>''';
    final dir = await Directory.systemTemp.createTemp('sidekick_wlan');
    try {
      final file = File(p.join(dir.path, 'profile.xml'));
      await file.writeAsString(profile);
      final add = await _netsh(['add', 'profile', 'filename=${file.path}', 'user=current']);
      if (add.exitCode != 0) throw DirectLinkException("Windows didn't accept the hotspot: ${add.stdout}".trim());
    } finally {
      await dir.delete(recursive: true);
    }
    _joined = c.ssid;
    final connect = await _netsh(['connect', 'name=${c.ssid}', 'ssid=${c.ssid}']);
    if (connect.exitCode != 0) {
      await leave();
      throw DirectLinkException("Couldn't join the phone's hotspot. Is Wi-Fi turned on?");
    }
    try {
      return await waitForSubnet(c.addresses);
    } catch (_) {
      await leave();
      rethrow;
    }
  }

  @override
  Future<void> leave() async {
    final ssid = _joined;
    _joined = null;
    if (ssid == null) return;
    await _netsh(['delete', 'profile', 'name=$ssid']);
    final previous = _previousProfile;
    if (previous != null && previous != ssid) await _netsh(['connect', 'name=$previous']);
  }
}

// ---------------------------------------------------------------- macOS

class MacDirectLink extends DirectLink {
  String? _joined;
  String? _device;

  @override
  bool get canJoin => true;

  /// The Wi-Fi interface, usually en0.
  Future<String> _wifiDevice() async {
    if (_device != null) return _device!;
    final ports = await Process.run('networksetup', ['-listallhardwareports']);
    final match = RegExp(r'Hardware Port: (?:Wi-Fi|AirPort)\s*\nDevice: (\S+)').firstMatch('${ports.stdout}');
    if (match == null) throw DirectLinkException('This Mac has no Wi-Fi.');
    return _device = match.group(1)!;
  }

  @override
  Future<List<String>> join(HotspotCredentials c) async {
    final device = await _wifiDevice();
    await Process.run('networksetup', ['-setairportpower', device, 'on']);
    final result = await Process.run('networksetup', ['-setairportnetwork', device, c.ssid, c.passphrase]);
    // networksetup exits 0 even when it fails, but then prints why.
    final output = '${result.stdout}${result.stderr}'.trim();
    if (result.exitCode != 0 || output.isNotEmpty) {
      throw DirectLinkException("Couldn't join the phone's hotspot${output.isEmpty ? '' : ': $output'}");
    }
    _joined = c.ssid;
    try {
      return await waitForSubnet(c.addresses);
    } catch (_) {
      await leave();
      rethrow;
    }
  }

  @override
  Future<void> leave() async {
    final ssid = _joined;
    _joined = null;
    if (ssid == null) return;
    // Forgetting it makes the Mac go back to its usual networks once the
    // phone closes the hotspot.
    await Process.run('networksetup', ['-removepreferredwirelessnetwork', await _wifiDevice(), ssid]);
  }
}

// ---------------------------------------------------------------- iPhone

/// Joins another device's network (`joinHotspot` on `sidekick/ios`:
/// NEHotspotConfiguration, which asks the user "Join …?"). Without Apple's
/// permission for that in this build, the user joins it in Settings
/// ([JoinByHand]).
class IosDirectLink extends DirectLink {
  static const _channel = MethodChannel('sidekick/ios');
  String? _joined;

  @override
  bool get canJoin => true;

  @override
  Future<List<String>> join(HotspotCredentials c) async {
    var byHand = false;
    try {
      await _channel.invokeMethod<void>('joinHotspot', c.toJson());
      _joined = c.ssid;
    } on PlatformException catch (e) {
      if (e.code != 'byHand') throw DirectLinkException(e.message ?? "Couldn't join ${c.ssid}.");
      byHand = true;
    } on MissingPluginException {
      byHand = true;
    }
    if (byHand) throw JoinByHand(c);
    try {
      return await waitForSubnet(c.addresses);
    } catch (_) {
      await leave();
      rethrow;
    }
  }

  @override
  Future<void> leave() async {
    final ssid = _joined;
    _joined = null;
    if (ssid == null) return;
    try {
      await _channel.invokeMethod<void>('leaveHotspot', {'ssid': ssid});
    } catch (_) {}
  }
}
