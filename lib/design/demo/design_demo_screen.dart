import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:material_ui/material_ui.dart';

import '../../m0/m0_probes.dart';
import '../../m0/map_test_page.dart';
import '../../m0/route3d/route3d_entry.dart';
import '../../m0/route3d/route3d_page.dart';
import '../components/app_pressable.dart';
import '../design.dart';

/// Light, dark, system. The thumb slides to the chosen side first. Then the glass cracks
/// from behind it: the old picture of the thumb is kept above the glass.
class _ThemeSwitch extends StatefulWidget {
  const _ThemeSwitch();

  @override
  State<_ThemeSwitch> createState() => _ThemeSwitchState();
}

class _ThemeSwitchState extends State<_ThemeSwitch> {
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

/// Shows every component. Strings here are demo text only.
class DesignDemoScreen extends StatelessWidget {
  const DesignDemoScreen({super.key});

  Widget _section(BuildContext context, String title, List<Widget> children) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.title.copyWith(color: c.text)),
          const SizedBox(height: Space.s12),
          ...children,
        ],
      ),
    );
  }

  static const _gap = SizedBox(height: Space.s12);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppScaffold(
      title: 'Design system',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s24),
            child: Text(
              'Follows system light/dark',
              style: AppType.body.copyWith(color: c.textMuted),
            ),
          ),
          _section(context, 'Theme', const [_ThemeSwitch()]),
          _section(context, 'Status', [
            const Wrap(
              spacing: Space.s8,
              runSpacing: Space.s8,
              children: [
                StatusChip(status: StatusKind.been, label: 'Been'),
                StatusChip(status: StatusKind.lived, label: 'Lived'),
                StatusChip(status: StatusKind.wishlist, label: 'Wishlist'),
                StatusChip(status: StatusKind.unmarked, label: 'Not visited'),
                StatusChip(
                  status: StatusKind.been,
                  label: 'Been (selected)',
                  selected: true,
                ),
              ],
            ),
          ]),
          _section(context, 'Buttons', [
            AppButton(label: 'Save country', onPressed: () {}),
            _gap,
            AppButton(
              label: 'Add photo',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
            _gap,
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.text,
              onPressed: () {},
            ),
            _gap,
            const AppButton(label: 'Save country', onPressed: null),
            _gap,
            AppButton(label: 'Save country', loading: true, onPressed: () {}),
          ]),
          _section(context, 'Fields', const [
            AppTextField(label: 'Country', helperText: 'Start typing a name'),
            _gap,
            AppTextField(
              label: 'Email',
              requiredMark: '(required)',
              errorText: 'Enter an email like name@example.com',
            ),
          ]),
          _section(context, 'Cards', [
            const AppCard(
              title: 'Malaysia',
              body: Text('Visited 3 times'),
              trailing: StatusChip(status: StatusKind.been, label: 'Been'),
            ),
            _gap,
            AppCard.empty(
              icon: Icons.map_outlined,
              message: 'No places yet',
              actionLabel: 'Mark a country',
              onAction: () {},
            ),
          ]),
          if (!kReleaseMode)
            _section(context, 'Debug', [
              AppButton(
                label: 'Open map test (M0)',
                variant: AppButtonVariant.secondary,
                icon: Icons.public_rounded,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        MapTestPage(probes: m0Probes, areas: m0Areas),
                  ),
                ),
              ),
              _gap,
              AppButton(
                label: 'Open 3D route (M0)',
                variant: AppButtonVariant.secondary,
                icon: Icons.terrain_rounded,
                // One controller per open. The route builder runs again on a theme change.
                onPressed: () {
                  final c = m0Route3d();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => Route3dPage(controller: c),
                    ),
                  );
                },
              ),
            ]),
        ],
      ),
    );
  }
}
