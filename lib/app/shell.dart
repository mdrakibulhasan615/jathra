import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import 'app_scope.dart';
import 'map/map_tab_view.dart' show MapChrome;

/// App shell (T-023, SPEC §1, §7, §8). One Stack under one [BackdropGroup]:
/// 1. the map tab, always at the bottom and always live;
/// 2. a dim layer (`Palette.bg` 65% off the map tab, 200 ms linear colour tween; 0 ms with reduce motion);
/// 3. Mountains, Stats, Friends and Settings in an [IndexedStack] (state kept, hidden on the map tab);
/// 4. the floating [BottomPill], 16 dp above the safe bottom.
/// Off the map tab the map ignores touches and TalkBack (it is only a backdrop).
/// No Opacity here: an offscreen layer gives every Glass above it a black backdrop.
class Shell extends StatefulWidget {
  const Shell({
    super.key,
    required this.mapTab,
    required this.mountainsTab,
    required this.statsTab,
    this.friendsTab = const SizedBox.shrink(),
    required this.settingsTab,
    this.initialIndex = 0,
  });

  final Widget mapTab;
  final Widget mountainsTab;
  final Widget statsTab;
  final Widget friendsTab;
  final Widget settingsTab;
  final int initialIndex;

  /// Dim over the map behind Stats and Settings. 65% (SPEC said 50%): map labels crossed the page title (T-025).
  static final dim = Palette.bg.withValues(alpha: .65);

  /// Distance from the screen bottom to the top of the pill.
  static double pillTop(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + Gap.x4 + BottomPill.heightOf(context);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final onMap = _index == 0;
    final theme = Theme.of(context);
    final requests = AppScope.maybeOf(context)?.friendRequests;
    Widget pill(int friendRequests) => BottomPill(
          index: _index,
          onChanged: (i) => setState(() => _index = i),
          badges: {3: friendRequests},
        );
    // Floating snacks sit 8 dp above the pill (the snack itself ignores the safe bottom inset).
    return Theme(
      data: theme.copyWith(
        snackBarTheme: theme.snackBarTheme.copyWith(
          insetPadding: EdgeInsets.fromLTRB(Gap.edge, Gap.x2, Gap.edge, Shell.pillTop(context) + Gap.x2),
        ),
      ),
      child: Scaffold(
      backgroundColor: Palette.bg,
      // The keyboard (Search route on top) must not resize the live map: MapLibre
      // draws no new frame after the resize and shows noise (T-023). Tab pages keep
      // the inset in their own AppScaffold.
      resizeToAvoidBottomInset: false,
      body: BackdropGroup(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              excluding: !onMap,
              child: AbsorbPointer(
                absorbing: !onMap,
                child: MapChrome(visible: onMap, child: widget.mapTab),
              ),
            ),
            IgnorePointer(
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: onMap ? Shell.dim.withValues(alpha: 0) : Shell.dim),
                duration: Motion.of(context, Motion.base),
                builder: (_, c, _) => ColoredBox(key: const Key('shell-dim'), color: c!),
              ),
            ),
            // Tabs end at the pill top: their SafeArea keeps content clear of the pill.
            MediaQuery(
              data: mq.copyWith(padding: mq.padding.copyWith(bottom: Shell.pillTop(context))),
              child: TickerMode(
                enabled: !onMap,
                child: Offstage(
                  offstage: onMap,
                  child: IndexedStack(
                    index: math.max(0, _index - 1),
                    children: [widget.mountainsTab, widget.statsTab, widget.friendsTab, widget.settingsTab],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: mq.padding.bottom + Gap.x4,
              child: Center(
                child: requests == null
                    ? pill(0)
                    : ValueListenableBuilder(valueListenable: requests, builder: (_, n, _) => pill(n)),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
