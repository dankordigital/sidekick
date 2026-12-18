import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/host.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/server.dart';
import '../platform/desktop_window.dart';
import 'kit.dart';
import 'lucide.dart';
import 'ping.dart';
import 'widgets.dart';

/// What a click on the tray / menu-bar icon opens (Windows and Mac), like
/// CleanMyMac's: how Sidekick is doing, this device's network, the last
/// file received, and every paired device with Send and Ping; Open Sidekick,
/// Settings and Quit at the bottom. It closes when you click anywhere else.
///
/// In Sidekick 4.0's look (4.0.3, the owner: "the tray is outdated"): the
/// #121212 page, #1c1c1c panels, device tiles in their colours, line icons,
/// and the main action as a white pill.
class TrayPanel extends StatelessWidget {
  const TrayPanel({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => Material(
    color: K.page,
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: K.text),
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
                children: [
                  Entrance(child: _Header(state: state)),
                  const SizedBox(height: 16),
                  Entrance(index: 1, child: _StatusPanel(state: state)),
                  const SizedBox(height: 10),
                  for (final offer in state.receivingOffers) ...[
                    Entrance(index: 2, child: _Incoming(offer: offer)),
                    const SizedBox(height: 10),
                  ],
                  Entrance(index: 2, child: _ReceivedPanel(state: state)),
                  const SizedBox(height: 6),
                  Entrance(index: 3, child: _Devices(state: state)),
                  const SizedBox(height: 14),
                  Entrance(index: 4, child: const _Tip()),
                ],
              ),
            ),
            const _Footer(),
          ],
        ),
      ),
    ),
  );
}

/// "Sidekick" with a green Ready pill, this device and how many are connected.
class _Header extends StatelessWidget {
  const _Header({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final online = state.paired.where((d) => state.isOnline(d.id)).length;
    final me = Host.isMacOS ? DevicePlatform.macos : (Host.isLinux ? DevicePlatform.linux : DevicePlatform.windows);
    return Row(
      children: [
        KDeviceTile(platform: me, color: K.green, size: 48),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Flexible(
                    child: Text(
                      'Sidekick',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: K.text),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.fromLTRB(8, 3, 10, 4),
                    decoration: BoxDecoration(
                      color: K.green.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(color: K.green, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr('Ready'),
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: K.green),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${state.name} · ${online == 0 ? tr('no devices connected') : trn(online, '{n} connected', '{n} connected')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, color: K.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Encrypted, ready to receive, and the network.
class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final address = state.addresses.isEmpty ? null : state.addresses.first;
    return KPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              LucideIcon('shield', size: 20, color: K.green),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr('Encrypted end to end'),
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: K.text),
                ),
              ),
              LucideIcon('check', size: 15, color: K.muted),
              SizedBox(width: 5),
              Text(tr('Ready to receive'), style: TextStyle(fontSize: 12.5, color: K.muted)),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: K.hair),
          const SizedBox(height: 10),
          Row(
            children: [
              LucideIcon('wifi', size: 18, color: state.wifiConnected ? K.text : K.muted),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  state.wifiConnected
                      ? address == null
                            ? tr('On Wi-Fi')
                            : tr('On Wi-Fi · {address}', {'address': address})
                      : tr('No Wi-Fi: devices connect directly'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, color: K.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The last file that came in, with Show.
/// Files coming in (5.0): a click opens Sidekick, where Devices has the card.
class _Incoming extends StatelessWidget {
  const _Incoming({required this.offer});
  final TransferOffer offer;

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: offer.progress,
    initialData: offer.received,
    builder: (context, snap) {
      final total = offer.totalBytes;
      final fraction = total > 0 ? ((snap.data ?? 0) / total).clamp(0.0, 1.0) : 0.0;
      return KPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KRow(
              platform: offer.from.platform,
              color: K.platformColor(offer.from.platform),
              name: offer.from.name,
              status: tr('Receiving · {pct}% · {done} of {total}', {
                'pct': (fraction * 100).floor(),
                'done': formatBytes(snap.data ?? 0),
                'total': formatBytes(total),
              }),
              statusColor: K.muted,
              padding: EdgeInsets.zero,
              onTap: () => DesktopWindow.instance.openFromPanel(),
              action: KPill(
                tr('View'),
                style: KPillStyle.dark,
                small: true,
                onPressed: () => DesktopWindow.instance.openFromPanel(),
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(value: fraction, minHeight: 3, color: K.white, backgroundColor: K.btn),
            ),
          ],
        ),
      );
    },
  );
}

class _ReceivedPanel extends StatelessWidget {
  const _ReceivedPanel({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final last = state.transfers.where((t) => t.received && t.state == TransferState.done).lastOrNull;
    final photo =
        last != null && RegExp(r'\.(jpe?g|png|heic|gif|webp|mov|mp4)$', caseSensitive: false).hasMatch(last.name);
    return KPanel(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: K.raised, borderRadius: BorderRadius.circular(12)),
            child: Center(
              child: LucideIcon(last == null ? 'download' : (photo ? 'photo' : 'file'), size: 19, color: K.text),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last == null ? tr('Nothing received yet') : last.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: K.text),
                ),
                const SizedBox(height: 2),
                Text(
                  last == null
                      ? tr('Files sent to this computer show here')
                      : tr('Received from {deviceName}', {'deviceName': last.deviceName}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: K.muted),
                ),
              ],
            ),
          ),
          if (last?.localPath case final path?) ...[
            const SizedBox(width: 8),
            KPill(tr('Show'), small: true, style: KPillStyle.dark, onPressed: () => revealInFolder(path)),
          ],
        ],
      ),
    );
  }
}

/// Every paired device: connected ones first, each with Send and Ping.
class _Devices extends StatelessWidget {
  const _Devices({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final devices = [...state.paired]
      ..sort((a, b) {
        final oa = state.isOnline(a.id), ob = state.isOnline(b.id);
        if (oa != ob) return oa ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KLabel(tr('Your devices')),
        const SizedBox(height: 8),
        KPanel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: devices.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    tr('None paired yet. Open Sidekick to connect one.'),
                    style: TextStyle(fontSize: 13.5, color: K.muted),
                  ),
                )
              : Column(
                  children: [for (final d in devices) _DeviceRow(state: state, device: d)],
                ),
        ),
      ],
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.state, required this.device});
  final AppState state;
  final PairedDevice device;

  @override
  Widget build(BuildContext context) {
    final online = state.isOnline(device.id);
    final status = !online
        ? tr('Offline')
        : state.viaDirectWifi(device.id) || state.viaDirectLinkOnly(device.id)
        ? tr('Direct Wi-Fi')
        : state.viaBluetooth(device.id)
        ? tr('Nearby')
        : tr('Same Wi-Fi');
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
      child: Row(
        children: [
          KDeviceTile(platform: device.platform, color: online ? K.platformColor(device.platform) : K.faint, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: online ? K.text : K.muted),
                ),
                const SizedBox(height: 2),
                Text(status, style: TextStyle(fontSize: 12.5, color: online ? K.green : K.faint)),
              ],
            ),
          ),
          if (online) ...[
            _Round(
              icon: 'send',
              tooltip: tr('Send files to {name}', {'name': device.name}),
              onTap: () => _sendFromPanel(context, state, device),
            ),
            const SizedBox(width: 6),
            _Round(
              icon: 'ping',
              tooltip: tr('Ping {name}', {'name': device.name}),
              onTap: () => _pingFromPanel(context, state, device),
            ),
          ],
        ],
      ),
    );
  }
}

/// A 40 px round button with a line icon (the design's dark buttons).
class _Round extends StatefulWidget {
  const _Round({required this.icon, required this.tooltip, required this.onTap, this.size = 40});
  final String icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  State<_Round> createState() => _RoundState();
}

class _RoundState extends State<_Round> {
  bool _hover = false, _down = false;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: widget.tooltip,
    child: Semantics(
      button: true,
      label: widget.tooltip,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down ? 0.92 : 1,
            duration: Duration(milliseconds: _down ? 90 : 300),
            curve: _down ? Curves.easeOut : const Cubic(0.34, 1.56, 0.64, 1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(color: _hover ? K.raised : K.btn, shape: BoxShape.circle),
              child: Center(
                child: LucideIcon(widget.icon, size: widget.size * 0.45, color: K.text),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// "Did you know": one of Sidekick's tricks, a different one each hour.
class _Tip extends StatelessWidget {
  const _Tip();

  static List<({String icon, String title, String body})> get _tips => [
    (
      icon: 'ping',
      title: tr('Can\'t find your phone?'),
      body: tr('Ping it: it rings until you tap Found It!, even on silent.'),
    ),
    (icon: 'wifi', title: tr('No Wi-Fi? No problem'), body: tr('Direct Wi-Fi connects your devices without a router.')),
    (icon: 'download', title: tr('Drop to send'), body: tr('Drag files onto a device in Sidekick to send them.')),
  ];

  @override
  Widget build(BuildContext context) {
    final tip = _tips[DateTime.now().hour % _tips.length];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: K.line),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: K.blue.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
            child: Center(child: LucideIcon(tip.icon, size: 19, color: K.blue)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: K.text),
                ),
                const SizedBox(height: 2),
                Text(tip.body, style: const TextStyle(fontSize: 12.5, height: 1.35, color: K.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Open Sidekick (the white pill), Settings and Quit.
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final window = DesktopWindow.instance;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: const BoxDecoration(
        color: K.page,
        border: Border(top: BorderSide(color: K.hair)),
      ),
      child: Row(
        children: [
          Expanded(child: KPill(tr('Open Sidekick'), onPressed: () => window.openFromPanel())),
          const SizedBox(width: 8),
          _Round(icon: 'settings', tooltip: tr('Settings'), size: 44, onTap: () => window.openFromPanel(tab: 4)),
          const SizedBox(width: 8),
          _Round(icon: 'power', tooltip: tr('Quit Sidekick'), size: 44, onTap: window.quit),
        ],
      ),
    );
  }
}

Future<void> _sendFromPanel(BuildContext context, AppState state, PairedDevice device) async {
  final window = DesktopWindow.instance;
  // The file picker takes the focus: that's not leaving the panel.
  window.holdPanel = true;
  try {
    final files = await pickFilesToSend(context, title: tr('Send to {name}', {'name': device.name}));
    if (files.isEmpty) return;
    // The full window follows the send.
    await window.openFromPanel();
    await state.sendFiles(device, files);
  } finally {
    window.holdPanel = false;
  }
}

Future<void> _pingFromPanel(BuildContext context, AppState state, PairedDevice device) async {
  final rang = await state.ping(device);
  if (!rang && context.mounted) await showAlreadyPinged(context, device.name);
}
