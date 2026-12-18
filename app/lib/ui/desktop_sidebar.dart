import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import 'kit.dart';
import 'lucide.dart';

/// Computers (5.1): a desktop app's sidebar, like Finder's or Mail's. The
/// app's name, the sections as compact rows with hover, every paired device
/// (a click opens its Chat), and this computer's status at the bottom.
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.state,
    required this.items,
    required this.index,
    required this.split,
    required this.onTap,
    required this.onDevice,
  });
  final AppState state;

  /// (tab index, label, lucide icon).
  final List<(int, String, String)> items;
  final int index;

  /// Devices and Chat side by side: a device row is "selected" there.
  final bool split;
  final ValueChanged<int> onTap;
  final ValueChanged<String> onDevice;

  static const width = 232.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final ready = state.paired.where((d) => state.isOnline(d.id)).length;
      final chatShown = index == 1 || (split && index == 0);
      return Container(
        width: width,
        color: const Color(0xFF171717),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Room for the Mac's window buttons, which sit over the top.
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Image.asset('assets/logo/logo.png', height: 20, color: K.text, semanticLabel: 'Sidekick'),
                  const SizedBox(width: 10),
                  const Text(
                    'Sidekick',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: K.text, letterSpacing: -0.2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final (i, label, icon) in items)
              _Item(label: label, icon: LucideIcon(icon, size: 17), selected: i == index, onTap: () => onTap(i)),
            const SizedBox(height: 18),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(
                tr('DEVICES'),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: K.faint),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final d in state.paired)
                    _Item(
                      label: d.name,
                      icon: _Dot(platform: d.platform, online: state.isOnline(d.id)),
                      detail: state.isOnline(d.id) ? null : tr('Away'),
                      selected: chatShown && state.selectedId == d.id,
                      onTap: () => onDevice(d.id),
                    ),
                  if (state.paired.isEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
                      child: Text(tr('None yet'), style: TextStyle(fontSize: 12.5, color: K.faint)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: K.hair),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(color: K.green, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ready == 0 ? tr('Ready to receive') : tr('Ready · {ready} connected', {'ready': ready}),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: K.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// A device's platform icon with a small dot: green when it's reachable.
class _Dot extends StatelessWidget {
  const _Dot({required this.platform, required this.online});
  final DevicePlatform platform;
  final bool online;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 18,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        LucideIcon(deviceIconName(platform), size: 17, color: online ? K.platformColor(platform) : K.faint),
        Positioned(
          right: -2,
          bottom: -1,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: online ? K.green : const Color(0xFF555555),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF171717), width: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}

/// One sidebar row: 32 points tall, highlighted when chosen, lit on hover.
class _Item extends StatefulWidget {
  const _Item({required this.label, required this.icon, required this.selected, required this.onTap, this.detail});
  final String label;
  final Widget icon;
  final bool selected;
  final VoidCallback onTap;
  final String? detail;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.selected,
    label: widget.label,
    excludeSemantics: true,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 32,
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? const Color(0xFF2C2C2C)
                : _hover
                ? const Color(0xFF222222)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              IconTheme.merge(
                data: IconThemeData(color: widget.selected ? K.text : K.muted),
                child: DefaultTextStyle.merge(style: const TextStyle(), child: widget.icon),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: widget.selected ? FontWeight.w500 : FontWeight.w400,
                    color: widget.selected ? K.text : const Color(0xFFD0D0D4),
                  ),
                ),
              ),
              if (widget.detail case final detail?)
                Text(detail, style: const TextStyle(fontSize: 11.5, color: K.faint)),
            ],
          ),
        ),
      ),
    ),
  );
}
