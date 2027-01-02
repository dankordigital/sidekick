import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/client.dart';
import '../core/discovery.dart';
import '../core/models.dart';

/// The command line's port. Not the app's: both can run on one computer,
/// and another device never mistakes one for the other.
const cliPort = sidekickPort + 1;

/// Asks every address on this computer's networks (each /24) for a
/// Sidekick. [until] stops early, once it's the one looked for.
Future<List<DeviceInfo>> sweep({required String myId, bool Function(DeviceInfo)? until}) async {
  final mine = await lanAddresses();
  final queue = <(String, int)>[
    for (final net in {for (final a in mine) a.substring(0, a.lastIndexOf('.'))})
      for (var i = 1; i < 255; i++)
        if (!mine.contains('$net.$i'))
          for (final port in const [cliPort, sidekickPort]) ('$net.$i', port),
  ];
  final found = <String, DeviceInfo>{};
  var stop = false;
  Future<void> worker() async {
    while (queue.isNotEmpty && !stop) {
      final (host, port) = queue.removeLast();
      try {
        final info = await PeerClient(host: host, port: port).info(timeout: const Duration(milliseconds: 900));
        if (info.id == myId) continue;
        found[info.id] = info;
        if (until?.call(info) ?? false) stop = true;
      } catch (_) {
        // Nothing there, or not Sidekick.
      }
    }
  }

  await Future.wait(List.generate(64, (_) => worker()));
  return found.values.toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// Tells the network this computer is receiving (see [Discovery], whose
/// port belongs to the app: this only ever sends). [known] are paired
/// devices' last addresses, told directly: iPhones hear no multicast.
class Announcer {
  Announcer({required this.self, required this.known});
  final DeviceInfo Function() self;
  final Iterable<String> Function() known;

  RawDatagramSocket? _socket;
  Timer? _timer;

  Future<void> start() async {
    final socket = _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.listen((_) => socket.receive(), onError: (Object _) {});
    try {
      socket.broadcastEnabled = true;
    } catch (_) {}
    _announce();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _announce());
  }

  void _announce() {
    final data = utf8.encode(jsonEncode({'type': 'sidekick.announce', 'reply': false, 'device': self().toJson()}));
    for (final to in {multicastGroup, '255.255.255.255', ...known()}) {
      try {
        final address = InternetAddress.tryParse(to);
        if (address != null) _socket?.send(data, address, sidekickPort);
      } catch (_) {
        // No network just now: the next round tries again.
      }
    }
  }

  void stop() {
    _timer?.cancel();
    _socket?.close();
  }
}
