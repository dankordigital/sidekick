import 'models.dart';

/// Sidekick's own updates (5.1): what the newest release on GitHub offers,
/// and which of its files this device installs.

/// Where releases are published.
const releasesApi = 'https://api.github.com/repos/dankordigital/sidekick/releases/latest';

class Release {
  Release({required this.version, required this.assets, required this.page});

  /// "5.1.0".
  final String version;

  /// File name → download address.
  final Map<String, String> assets;

  /// The release's page on GitHub.
  final String page;

  /// From GitHub's `releases/latest` answer; null for anything unexpected.
  static Release? fromJson(Object? json) {
    if (json is! Map) return null;
    final tag = json['tag_name'];
    if (tag is! String || json['draft'] == true || json['prerelease'] == true) return null;
    final version = tag.startsWith('v') ? tag.substring(1) : tag;
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) return null;
    final assets = <String, String>{
      for (final a in (json['assets'] is List ? json['assets'] as List : const []))
        if (a is Map && a['name'] is String && a['browser_download_url'] is String)
          a['name'] as String: a['browser_download_url'] as String,
    };
    return Release(
      version: version,
      assets: assets,
      page: json['html_url'] is String ? json['html_url'] as String : '',
    );
  }

  /// Newer than [current] ("5.0.0").
  bool isNewerThan(String current) => current.isNotEmpty && compareVersions(version, current) > 0;

  /// The file this device installs, or null when there's none for it (an
  /// iPhone, or a Linux install that isn't an AppImage).
  String? fileFor(UpdateTarget target) {
    final v = version;
    final name = switch (target) {
      UpdateTarget.windows => 'SidekickSetup-$v.exe',
      UpdateTarget.macAppleSilicon => 'Sidekick-$v-Apple-silicon.dmg',
      UpdateTarget.macIntel => 'Sidekick-$v-Intel.dmg',
      UpdateTarget.android => 'Sidekick-$v.apk',
      UpdateTarget.linuxX64AppImage => 'Sidekick-$v-linux-x64.AppImage',
      UpdateTarget.linuxArm64AppImage => 'Sidekick-$v-linux-arm64.AppImage',
      UpdateTarget.none => null,
    };
    return name != null && assets.containsKey(name) ? name : null;
  }
}

/// What kind of install this is, for picking the file.
enum UpdateTarget { windows, macAppleSilicon, macIntel, android, linuxX64AppImage, linuxArm64AppImage, none }
