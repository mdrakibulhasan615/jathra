import 'package:material_ui/material_ui.dart';

import '../tokens/colors.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'app_pressable.dart';
import 'shatter_transition.dart';

/// Light, dark, system. The thumb slides to the chosen side first. Then the glass cracks
/// from behind it: the old picture of the thumb is kept above the glass.
class ThemeSwitch extends StatefulWidget {
  const ThemeSwitch({super.key});

  @override
  State<ThemeSwitch> createState() => _ThemeSwitchState();
}

class _ThemeSwitchState extends State<ThemeSwitch> {
  final _thumb = GlobalKey();
  ThemeMode? _target; // set from the tap until the glass has finished
  ThemeMode? _pending; // waiting for the slide to end

  static const _items = [
    (ThemeMode.light, 'Light', Icons.light_mode_rounded),
    (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
    (ThemeMode.system, 'System', Icons.brightness_auto_rounded),
  ];

  void _select(ThemeMode m, ShatterTransitionState s) {
    if (m == (_target ?? s.mode)) return;
    setState(() => _target = m);
    if (Motion.of(context, Motion.slow) == Duration.zero) {
      _go(m, s);
    } else {
      _pending = m; // _go runs from onEnd of the slide
    }
  }

  Future<void> _go(ThemeMode m, ShatterTransitionState s) async {
    _pending = null;
    final box = _thumb.currentContext?.findRenderObject() as RenderBox?;
    final r = box == null || !box.attached
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    await s.switchTo(
      m,
      // No box (should not happen): start at the screen centre.
      r?.center ?? MediaQuery.sizeOf(context).center(Offset.zero),
      keepGlobal: r == null
          ? null
          : RRect.fromRectAndRadius(r, const Radius.circular(Radii.sm)),
    );
    if (mounted && _target == m) setState(() => _target = null);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shatter = ShatterTransition.maybeOf(context);
    final mode = _target ?? shatter?.mode ?? ThemeMode.system;
    final index = _items.indexWhere((e) => e.$1 == mode);
    final shown = _items[index];
    return Semantics(
      container: true,
      label: 'Theme',
      child: Container(
        padding: const EdgeInsets.all(Space.s4),
        decoration: BoxDecoration(
          border: Border.all(color: c.outlineStrong),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Stack(
          children: [
            Row(
              children: [
                for (final (m, label, icon) in _items)
                  Expanded(
                    child: Semantics(
                      button: true,
                      inMutuallyExclusiveGroup: true,
                      selected: m == mode,
                      child: AppPressable(
                        radius: Radii.sm,
                        onTap: shatter == null
                            ? null
                            : () => _select(m, shatter),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: Space.minTapTarget,
                          ),
                          child: _label(icon, label, c.text),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // The thumb: opaque, above the labels, carries the label of the chosen item.
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedAlign(
                    alignment: Alignment(index - 1.0, 0),
                    duration: Motion.of(context, Motion.slow),
                    curve: Motion.enter,
                    onEnd: () {
                      final m = _pending, s = shatter;
                      if (m != null && s != null) _go(m, s);
                    },
                    child: FractionallySizedBox(
                      widthFactor: 1 / _items.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        key: _thumb,
                        decoration: BoxDecoration(
                          color: c.primary,
                          borderRadius: BorderRadius.circular(Radii.sm),
                        ),
                        child: _label(shown.$3, shown.$2, c.onPrimary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(IconData icon, String label, Color color) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(icon, size: Space.chipIconSize, color: color),
      const SizedBox(width: Space.s4),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.label.copyWith(color: color),
        ),
      ),
    ],
  );
}
