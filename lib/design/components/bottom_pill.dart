import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Floating bottom glass pill: 5 tabs, 64 dp high (grows with text up to 1.3x).
/// Tab width: [tabW] max, narrower on small screens (5 tabs fit 360 dp); labels scale down to fit at 1.3x.
/// The highlight (lighter glass, radius concentric 32 - 6 = 26) moves on a spring (D-006):
/// a slight squash and stretch by speed, a small overshoot (follow-through), and a fade while it moves.
/// A new tap retargets from the current position and speed (interruptible).
/// Reduce motion: no movement, 120 ms cross-fade only.
class BottomPill extends StatefulWidget {
  const BottomPill({super.key, required this.index, required this.onChanged, this.tabs = defaultTabs, this.badges = const {}});

  static const height = 64.0, pad = 6.0, tabW = 96.0;
  static const defaultTabs = [(Ph.mapTrifold, 'Map'), (Ph.mountains, 'Mountains'), (Ph.chartBar, 'Stats'), (Ph.users, 'Friends'), (Ph.gearSix, 'Settings')];

  /// Underdamped: one small overshoot, settles in about 350 ms (Doherty threshold < 400 ms).
  static final spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 320, ratio: 0.62);

  /// Max x-stretch while moving (SPEC: about 1.08).
  static const maxStretch = 0.08;

  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, String)> tabs;

  /// Tab index -> count of new friend requests. 0 hides the badge.
  final Map<int, int> badges;

  /// Real pill height: labels and icons follow the text scale up to 1.3x.
  static double heightOf(BuildContext context) {
    final scaler = TextStyles.capped(context);
    return height + (scaler.scale(12) - 12) * 1.3 + (IconSize.scaled(context, IconSize.lg, max: 1.3) - IconSize.lg);
  }

  @override
  State<BottomPill> createState() => _BottomPillState();
}

class _BottomPillState extends State<BottomPill> with SingleTickerProviderStateMixin {
  late final AnimationController _x = AnimationController.unbounded(vsync: this, value: widget.index.toDouble());

  @override
  void didUpdateWidget(BottomPill old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    final target = widget.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = target; // the cross-fade does the change
      return;
    }
    // Retarget from the current position and speed.
    _x.animateWith(SpringSimulation(BottomPill.spring, _x.value, target, _x.velocity, tolerance: const Tolerance(distance: 0.001, velocity: 0.01)));
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  static String _badgeText(int count) =>
      count <= 0 ? '' : ', $count new friend request${count == 1 ? '' : 's'}';

  @override
  Widget build(BuildContext context) {
    final scaler = TextStyles.capped(context);
    final h = BottomPill.heightOf(context);
    var r = concentricRadius(h / 2, BottomPill.pad);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final n = widget.tabs.length;
    final tabW = math.min(BottomPill.tabW, (MediaQuery.sizeOf(context).width - 2 * Gap.edge - 2 * BottomPill.pad) / n);
    // Large text on narrow tabs makes the highlight a circle that cuts long labels: use squarer corners.
    if (h > BottomPill.height && tabW < h) r = math.min(r, tabW / 4);
    Widget highlight() => DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.fillActive,
            borderRadius: BorderRadius.circular(r),
            border: Border.all(color: Palette.rim, width: Line.hairline),
          ),
          child: SizedBox(width: tabW, height: double.infinity),
        );
    return Glass(
      radius: h / 2,
      child: Padding(
        padding: const EdgeInsets.all(BottomPill.pad),
        child: SizedBox(
          width: tabW * n,
          height: h - 2 * BottomPill.pad,
          child: Stack(
            children: [
              if (reduce)
                for (var i = 0; i < n; i++)
                  Positioned(
                    left: i * tabW,
                    top: 0,
                    bottom: 0,
                    child: AnimatedOpacity(opacity: i == widget.index ? 1 : 0, duration: Motion.reduced, child: highlight()),
                  )
              else
                AnimatedBuilder(
                  animation: _x,
                  builder: (_, child) {
                    final speed = _x.isAnimating ? _x.velocity.abs() : 0.0;
                    final sx = 1 + (speed * 0.012).clamp(0.0, BottomPill.maxStretch);
                    final sy = 1 - (sx - 1) * 0.5; // squash: keep the area about the same
                    return Transform.translate(
                      offset: Offset(_x.value * tabW, 0),
                      child: Transform.scale(
                        scaleX: sx,
                        scaleY: sy,
                        child: Opacity(opacity: 1 - (speed * 0.05).clamp(0.0, 0.35), child: child),
                      ),
                    );
                  },
                  child: Align(alignment: Alignment.centerLeft, child: highlight()),
                ),
              Row(
                children: [
                  for (var i = 0; i < n; i++)
                    SizedBox(
                      width: tabW,
                      child: Press(
                        onTap: () => widget.onChanged(i),
                        radius: r,
                        label: '${widget.tabs[i].$2}, tab ${i + 1} of $n${_badgeText(widget.badges[i] ?? 0)}',
                        selected: i == widget.index,
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(textScaler: scaler),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(widget.tabs[i].$1,
                                      size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: i == widget.index ? Palette.ink : Palette.ink2),
                                  if ((widget.badges[i] ?? 0) > 0)
                                    Positioned(top: -4, right: -8, child: _Badge(widget.badges[i]!)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              // "Mountains" at 1.3x on a 360 dp screen is a little wider than the tab: shrink, never cut.
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(widget.tabs[i].$2,
                                      maxLines: 1,
                                      style: TextStyles.label.copyWith(letterSpacing: 0.2, color: i == widget.index ? Palette.ink : Palette.ink2)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: Palette.ink,
          borderRadius: BorderRadius.circular(Corners.full),
          border: Border.all(color: Palette.bg, width: Line.hairline),
        ),
        child: Text(
          count > 9 ? '9+' : '$count',
          textAlign: TextAlign.center,
          style: TextStyles.label.copyWith(color: Palette.onPrimary, height: 1.2),
        ),
      );
}
