import 'package:material_ui/material_ui.dart';

import '../../data/place_status.dart';
import '../../design/design.dart';
import 'quick_pick_logic.dart';

export 'quick_pick_logic.dart' show QuickPickRow, QuickPickSection;

/// Status chip label for a mark. Shared with the share card legend.
String statusLabel(PlaceStatus s) => switch (s) {
  PlaceStatus.been => 'Been',
  PlaceStatus.lived => 'Lived',
  PlaceStatus.wishlist => 'Wishlist',
  PlaceStatus.unmarked => 'Not marked',
};

/// First-run quick pick (GEO-06), view only. Rows with an existing mark are locked.
class QuickPickView extends StatelessWidget {
  const QuickPickView({
    super.key,
    required this.sections,
    required this.existing,
    required this.picked,
    required this.onToggle,
    required this.onSkip,
    this.skipLabel = 'Skip',
    required this.onDone,
    this.busy = false,
  });

  final List<QuickPickSection> sections;

  /// Marks that exist now. These rows show a chip and no checkbox.
  final Map<String, PlaceStatus> existing;
  final Set<String> picked;
  final ValueChanged<String> onToggle;
  final VoidCallback onSkip;

  /// 'Skip' on first run, 'Cancel' when opened again from Settings.
  final String skipLabel;

  /// Null turns the button off. The view also turns it off at 0 ticks.
  final VoidCallback? onDone;

  /// True while the marks save: Done shows a spinner, rows and Skip ignore taps.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final pad = Gap.edgeFor(MediaQuery.sizeOf(context).width);
    final n = picked.length;
    Widget centred(Widget w) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Gap.maxContent),
        child: SizedBox(width: double.infinity, child: w),
      ),
    );
    // First run, before the map: opaque page (no glass behind), bgRaised bar at the bottom.
    return Scaffold(
      backgroundColor: Palette.bg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, Gap.x6, pad, Gap.x2),
              sliver: SliverToBoxAdapter(
                child: centred(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: const Text('Where have you been?', style: TextStyles.pageTitle)),
                      const SizedBox(height: Gap.x3),
                      const Text('Tick the countries you have been to.', style: TextStyles.body),
                      const SizedBox(height: Gap.x1),
                      const Text('They become Been. You can change each one later on the map.', style: TextStyles.bodySm),
                    ],
                  ),
                ),
              ),
            ),
            for (final s in sections) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, Gap.x6, pad, Gap.x1),
                sliver: SliverToBoxAdapter(
                  child: centred(
                    Semantics(header: true, child: Text(s.continent.toUpperCase(), style: TextStyles.label)),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                sliver: SliverList.builder(
                  itemCount: s.rows.length,
                  itemBuilder: (_, i) {
                    final r = s.rows[i];
                    final mark = existing[r.iso3];
                    return centred(
                      mark != null && mark != PlaceStatus.unmarked
                          ? _LockedRow(row: r, status: mark)
                          : _TickRow(
                              row: r,
                              ticked: picked.contains(r.iso3),
                              onTap: busy ? null : () => onToggle(r.iso3),
                            ),
                    );
                  },
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: Gap.x6)),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Palette.bgRaised,
          border: Border(top: BorderSide(color: Palette.rim, width: Line.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, Gap.x3, pad, Gap.x3),
            child: centred(
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      key: const Key('quick-pick-count'),
                      n == 0 ? 'No country ticked' : n == 1 ? '1 country ticked' : '$n countries ticked',
                      style: TextStyles.bodySm,
                    ),
                  ),
                  const SizedBox(height: Gap.x2),
                  Row(
                    children: [
                      AppButton(
                        key: const Key('quick-pick-skip'),
                        label: skipLabel,
                        variant: AppButtonVariant.text,
                        onPressed: busy ? null : onSkip,
                      ),
                      const SizedBox(width: Gap.x2),
                      Expanded(
                        child: AppButton(
                          key: const Key('quick-pick-done'),
                          label: n == 0 ? 'Add as Been' : 'Add $n as Been',
                          fullWidth: true,
                          loading: busy,
                          onPressed: n == 0 ? null : onDone,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Whole row toggles. One semantics node: name and checked state.
/// Ticked = Been check-circle in Been blue; not ticked = empty ring. TalkBack says "checked".
class _TickRow extends StatelessWidget {
  const _TickRow({required this.row, required this.ticked, required this.onTap});

  final QuickPickRow row;
  final bool ticked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final size = IconSize.scaled(context, IconSize.lg);
    return Semantics(
      checked: ticked,
      enabled: onTap != null,
      label: row.name,
      excludeSemantics: true,
      onTap: onTap,
      child: Press(
        key: Key('quick-pick-${row.iso3}'),
        onTap: onTap,
        radius: Corners.sm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Gap.tap),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.x2),
            child: Row(
              children: [
                Expanded(child: Text(row.name, style: TextStyles.body)),
                const SizedBox(width: Gap.x3),
                AnimatedSwitcher(
                  duration: Motion.of(context, Motion.base),
                  switchInCurve: Motion.ease,
                  child: ticked
                      ? Icon(Ph.checkCircle, key: const ValueKey(true), size: size, color: Palette.been)
                      : Container(
                          key: const ValueKey(false),
                          width: size,
                          height: size,
                          padding: EdgeInsets.all(size / 12),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Palette.rimStrong, width: Line.icon),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row with a mark: the chip shows it, no checkbox, no tap. The quick pick never overwrites it.
class _LockedRow extends StatelessWidget {
  const _LockedRow({required this.row, required this.status});

  final QuickPickRow row;
  final PlaceStatus status;

  @override
  Widget build(BuildContext context) {
    final label = statusLabel(status);
    final style = StatusStyle.of(StatusKind.values.byName(status.name));
    return Semantics(
      key: Key('quick-pick-locked-${row.iso3}'),
      container: true,
      label: '${row.name}, $label, already marked',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Gap.tap),
        child: Row(
          children: [
            Expanded(child: Text(row.name, style: TextStyles.body.copyWith(color: Palette.ink2))),
            const SizedBox(width: Gap.x3),
            // The chip takes its one-line width (the word never splits); the name wraps in the rest.
            IntrinsicWidth(
              child: PillChip(label: label, icon: style.icon, iconColor: style.color0, selected: true, onTap: null),
            ),
          ],
        ),
      ),
    );
  }
}
