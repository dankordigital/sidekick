import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/bluetooth.dart';
import '../core/i18n.dart';
import 'devices_page.dart';
import 'widgets.dart';

/// Pairing over Bluetooth, for when there's no Wi-Fi: searches the whole
/// time it's open and lists every Sidekick device it hears, with what's
/// happening (reading its name, or why that failed).
Future<void> showBluetoothPairing(BuildContext context, AppState state) async {
  // Bluetooth is off unless the user turns it on; ask first.
  if (!state.bluetoothOn) {
    final on = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.bluetooth_rounded),
        title: Text(tr('Turn on Bluetooth?')),
        content: Text(
          tr(
            'Sidekick uses Wi-Fi. Bluetooth is for connecting when a device has no Wi-Fi, and you can turn it off again in Settings.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Not now'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Turn on'))),
        ],
      ),
    );
    if (on != true || !context.mounted) return;
    await state.setBluetooth(true);
    if (!context.mounted) return;
  }
  final page = _BluetoothPairing(state: state);
  if (usePhoneLayout(context)) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(heightFactor: 0.85, child: page),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640), child: page),
    ),
  );
}

class _BluetoothPairing extends StatefulWidget {
  const _BluetoothPairing({required this.state});
  final AppState state;

  @override
  State<_BluetoothPairing> createState() => _BluetoothPairingState();
}

class _BluetoothPairingState extends State<_BluetoothPairing> {
  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    state.bluetooth?.startSearch();
  }

  @override
  void dispose() {
    state.bluetooth?.stopSearch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final bt = state.bluetooth;
        final candidates = bt?.visibleCandidates ?? const <BleCandidate>[];
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.bluetooth_searching, color: scheme.primary, size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Text(tr('Pair over Bluetooth'), style: text.headlineSmall)),
                  IconButton(
                    tooltip: tr('Close'),
                    onPressed: () => Navigator.of(this.context).maybePop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'For when there\'s no Wi-Fi. Open Sidekick on the other device with Bluetooth on and keep it on screen. It shows up here within a few seconds.',
                ),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              _Status(state: state),
              const SizedBox(height: 16),
              Expanded(
                child: candidates.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (bt?.status == BluetoothStatus.on) const CircularProgressIndicator(),
                            const SizedBox(height: 16),
                            Text(
                              bt?.status == BluetoothStatus.on
                                  ? tr('Searching for Sidekick devices nearby…')
                                  : tr('Waiting for Bluetooth…'),
                              textAlign: TextAlign.center,
                            ),
                            if (bt?.lastDevicesAround case final around?) ...[
                              const SizedBox(height: 8),
                              Text(
                                around == 0
                                    ? tr('This device doesn\'t hear any Bluetooth devices at all right now.')
                                    : trn(
                                        around,
                                        'Hears {n} Bluetooth device around, but none running Sidekick yet.',
                                        'Hears {n} Bluetooth devices around, but none running Sidekick yet.',
                                      ),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView(
                        children: [
                          for (final c in candidates) _row(context, c.bleId, c),
                          if (bt?.searching ?? false)
                            const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator()),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, String key, BleCandidate c) {
    final scheme = Theme.of(context).colorScheme;
    final info = c.info;
    final paired = info == null ? null : state.pairedById(info.id);
    final signal = c.rssi == 0 ? '' : ' · ${_signal(c.rssi)}';
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          child: info == null
              ? (c.identifying
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.bluetooth))
              : Icon(platformIcon(info.platform)),
        ),
        title: Text(info?.name ?? (c.error == null ? tr('Sidekick device') : tr('Couldn\'t connect'))),
        subtitle: Text(
          info != null
              ? '${info.platform.name}$signal'
              : c.error != null
              ? '${c.error}$signal'
              : tr('Reading its name…{signal}', {'signal': signal}),
          maxLines: c.error != null && info == null ? 5 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: c.error != null && info == null ? scheme.error : null),
        ),
        isThreeLine: info == null && c.error != null && c.error!.length > 60,
        trailing: info == null
            ? (c.error != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(onPressed: () => state.bluetooth?.retry(key), child: Text(tr('Try again'))),
                        if (c.error == BluetoothService.stalePairingHelp &&
                            (state.bluetooth?.canOpenBluetoothSettings ?? false))
                          TextButton(
                            onPressed: () => state.bluetooth?.openBluetoothSettings(),
                            child: Text(tr('Settings')),
                          ),
                      ],
                    )
                  : null)
            : paired != null && state.needsRepair(paired) == null
            ? Chip(avatar: Icon(Icons.check, size: 16), label: Text(tr('Paired')))
            : FilledButton(
                onPressed: () {
                  if (paired != null) state.forgetForRepair(paired);
                  pairWith(context, state, info);
                },
                child: Text(paired != null ? tr('Pair again') : tr('Pair')),
              ),
      ),
    );
  }

  static String _signal(int rssi) => rssi > -60
      ? tr('very close')
      : rssi > -75
      ? tr('nearby')
      : tr('far');
}

class _Status extends StatelessWidget {
  const _Status({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bt = state.bluetooth;
    final problem = bt?.problem;
    final (icon, message, action) = switch (bt?.status) {
      _ when problem != null => (
        Icons.bluetooth_disabled,
        problem,
        bt!.canOpenBluetoothSettings
            ? TextButton(onPressed: bt.openBluetoothSettings, child: Text(tr('Settings')))
            : null,
      ),
      null || BluetoothStatus.unsupported => (
        Icons.bluetooth_disabled,
        tr('This device\'s Bluetooth is too old for Sidekick (it needs Bluetooth 4.0 or newer).'),
        null,
      ),
      BluetoothStatus.off => (Icons.bluetooth_disabled, tr('Bluetooth is off. Turn it on to pair.'), null),
      BluetoothStatus.unauthorized => (
        Icons.bluetooth_disabled,
        tr('Sidekick isn\'t allowed to use Bluetooth.'),
        TextButton(onPressed: bt!.requestPermission, child: Text(tr('Allow'))),
      ),
      BluetoothStatus.starting => (Icons.bluetooth, tr('Starting Bluetooth…'), null),
      BluetoothStatus.on => (
        Icons.bluetooth_connected,
        bt!.advertising
            ? tr('Other devices can find this one as "{name}".', {'name': state.name})
            : bt.cannotBeFound
            ? tr(
                'Other devices can\'t find this one over Bluetooth (its Bluetooth can\'t announce itself), but it can find them: search from here, with Sidekick open on the other device.',
              )
            : tr('This device can search, but can\'t be found. Search from here.'),
        null,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: scheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: scheme.onSecondaryContainer)),
          ),
          ?action,
        ],
      ),
    );
  }
}
