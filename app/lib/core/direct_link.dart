import 'dart:async';
import 'dart:io';

import 'i18n.dart';
import 'models.dart';

/// A private Wi-Fi network one device opens for another, AirDrop style:
/// Bluetooth carries the name and password, then files and remote control
/// run over Wi-Fi at full speed.
class HotspotCredentials {
  const HotspotCredentials({
    required this.ssid,
    required this.passphrase,
    this.security = 'wpa2',
    this.addresses = const [],
  });

  final String ssid;
  final String passphrase;

  /// `wpa2` (also covers WPA2/WPA3 transition mode) or `wpa3`.
  final String security;

  /// The host's IPv4 addresses on the hotspot.
  final List<String> addresses;

  Map<String, Object?> toJson() => {
    'ssid': ssid,
    'passphrase': passphrase,
    'security': security,
    'addresses': addresses,
  };

  factory HotspotCredentials.fromJson(Map<String, dynamic> json) => HotspotCredentials(
    ssid: json['ssid'] as String,
    passphrase: json['passphrase'] as String,
    security: (json['security'] as String?) ?? 'wpa2',
    addresses: [for (final a in (json['addresses'] as List?) ?? const []) '$a'],
  );
}

class DirectLinkException implements Exception {
  DirectLinkException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// This iPhone can't join a network by itself (the app has no permission
/// to): the user joins [credentials] in Settings → Wi-Fi.
class JoinByHand extends DirectLinkException {
  JoinByHand(this.credentials) : super(tr('Join {ssid} in Settings → Wi-Fi.', {'ssid': credentials.ssid}));
  final HotspotCredentials credentials;
}

/// Opens or joins a direct Wi-Fi link, for devices on no shared network
/// (iPhones and Macs use Apple's own link between them instead):
///
/// | | opens one | joins one |
/// |---|---|---|
/// | Android | local-only hotspot | Android 10+ (asks once) |
/// | Windows | Wi-Fi Direct network | yes |
/// | Mac | no (Apple allows no app to) | yes |
/// | iPhone | no (Apple allows no app to) | yes (or by hand, [JoinByHand]) |
abstract class DirectLink {
  /// Can open a hotspot for another device to join.
  bool get canHost => false;

  /// Can join another device's hotspot.
  bool get canJoin => false;

  Future<HotspotCredentials> host() => throw DirectLinkException("This device can't open a hotspot.");
  Future<void> stopHosting() async {}

  /// Joins [c] and returns our own addresses on it.
  Future<List<String>> join(HotspotCredentials c) => throw DirectLinkException("This device can't join a hotspot.");
  Future<void> leave() async {}
}

class NoDirectLink extends DirectLink {}

/// How much a device should be the one opening the network: an Android
/// phone's hotspot is the most reliable, then a Windows PC's Wi-Fi Direct
/// network. Macs and iPhones can't open one (Apple allows no app to); they
/// join, and between the two of them Apple's own link is used instead.
int hostRank(DevicePlatform p) => switch (p) {
  DevicePlatform.android => 2,
  DevicePlatform.windows => 1,
  _ => 0,
};

/// For a direct link between this device ([mine], [myId]) and another:
/// true if this one opens the network, false if the other does, null if
/// neither can. Every device can join one.
bool? directLinkHost({
  required DevicePlatform mine,
  required DevicePlatform theirs,
  required String myId,
  required String theirId,
  required bool canHost,
  required bool canJoin,
}) {
  final me = canHost ? hostRank(mine) : 0;
  final them = hostRank(theirs);
  if (me == 0 && them == 0) return null;
  if (me != them) return me > them ? true : (canJoin ? false : null);
  // Two of a kind (two Android phones, two PCs): the smaller id opens it.
  return myId.compareTo(theirId) < 0;
}

/// IPv4 addresses of this device, excluding loopback.
Future<List<String>> ipv4Addresses() async => [
  for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
    for (final a in i.addresses)
      if (!a.isLoopback && !a.isLinkLocal) a.address,
];

String _prefix24(String ip) => ip.substring(0, ip.lastIndexOf('.'));

/// Waits until this device has an address on the same /24 as one of
/// [hostAddresses] and returns our addresses there.
Future<List<String>> waitForSubnet(List<String> hostAddresses, {Duration timeout = const Duration(seconds: 25)}) async {
  final deadline = DateTime.now().add(timeout);
  final hosts = hostAddresses.map(_prefix24).toSet();
  while (DateTime.now().isBefore(deadline)) {
    final mine = [
      for (final a in await ipv4Addresses())
        if (hosts.contains(_prefix24(a)) && !hostAddresses.contains(a)) a,
    ];
    if (mine.isNotEmpty) return mine;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  throw DirectLinkException("Joined the hotspot but didn't get an address on it.");
}
