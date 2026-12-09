import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// Sidekick 5.0's motion: things come into focus. Lists blur and fade at
/// the edges of what scrolls ([ScrollBlur]), and numbers roll from digit to
/// digit, blurred while they move ([RollingNumber]). Reduced motion turns
/// both off.

/// Blurs, fades and slightly shrinks its child as it scrolls toward the
/// edge of the list it's in, and brings it into focus as it comes in.
class ScrollBlur extends StatefulWidget {
  const ScrollBlur({super.key, required this.child, this.zone = 72});
  final Widget child;

  /// How far from the edge it starts to blur, in points.
  final double zone;

  @override
  State<ScrollBlur> createState() => _ScrollBlurState();
}

class _ScrollBlurState extends State<ScrollBlur> {
  ScrollPosition? _position;
  double _t = 0;
  double _dir = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = MediaQuery.disableAnimationsOf(context) ? null : Scrollable.maybeOf(context)?.position;
    if (next != _position) {
      _position?.removeListener(_schedule);
      _position = next?..addListener(_schedule);
      if (next == null && _t != 0) _t = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) => _update());
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_schedule);
    super.dispose();
  }

  bool _scheduled = false;

  /// The scroll moves before the list is laid out again: measure after.
  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _update();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _update() {
    if (!mounted || _position == null) return;
    final box = context.findRenderObject();
    final view = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (box is! RenderBox || view is! RenderBox || !box.attached || !view.attached || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero, ancestor: view).dy;
    final middle = top + box.size.height / 2;
    final height = view.size.height;
    final zone = widget.zone.clamp(1.0, height / 3);
    var t = 0.0, dir = 0.0;
    // Only an edge with more to scroll to blurs (a reversed list, like the
    // Chat, starts at the bottom).
    final pos = _position!;
    final reversed = axisDirectionIsReversed(Scrollable.of(context).axisDirection);
    final moreAbove = reversed ? pos.pixels < pos.maxScrollExtent : pos.pixels > pos.minScrollExtent;
    final moreBelow = reversed ? pos.pixels > pos.minScrollExtent : pos.pixels < pos.maxScrollExtent;
    if (middle < zone && moreAbove) {
      t = (1 - middle / zone).clamp(0.0, 1.0);
      dir = -1;
    } else if (middle > height - zone && moreBelow) {
      t = (1 - (height - middle) / zone).clamp(0.0, 1.0);
      dir = 1;
    }
    if ((t - _t).abs() > 0.01 || (t == 0) != (_t == 0)) {
      setState(() {
        _t = t;
        _dir = dir;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Always the same widgets, so the child keeps its state.
    final e = Curves.easeIn.transform(_t);
    return Opacity(
      opacity: 1 - 0.75 * e,
      child: Transform.translate(
        offset: Offset(0, 6 * e * _dir),
        child: Transform.scale(
          scale: 1 - 0.04 * e,
          child: ImageFiltered(
            enabled: e > 0.01,
            imageFilter: ImageFilter.blur(sigmaX: 6 * e, sigmaY: 6 * e),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Text whose digits roll to their new value, each blurred while it moves;
/// the other characters change in place.
class RollingNumber extends StatelessWidget {
  const RollingNumber(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final style = this.style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    if (reduce) return Text(text, style: style);
    final chars = text.characters.toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < chars.length; i++)
          // Keyed from the right, so 9% → 10% rolls the ones, not everything.
          _Digit(key: ValueKey(chars.length - i), char: chars[i], style: style),
      ],
    );
  }
}

class _Digit extends StatelessWidget {
  const _Digit({super.key, required this.char, required this.style});
  final String char;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.center, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(char);
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final v = animation.value;
            final blur = 5 * (1 - v);
            return FractionalTranslation(
              translation: Offset(0, (incoming ? 0.6 : -0.6) * (1 - v)),
              child: Opacity(
                opacity: v,
                child: blur < 0.05
                    ? child
                    : ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 0, sigmaY: blur),
                        child: child,
                      ),
              ),
            );
          },
        );
      },
      child: Text(char, key: ValueKey(char), style: style),
    ),
  );
}
