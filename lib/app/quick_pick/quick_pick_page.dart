import 'package:material_ui/material_ui.dart';

import '../../data/place_status.dart';
import '../../design/components/app_pressable.dart';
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
    required this.onDone,
    this.busy = false,
  });

  final List<QuickPickSection> sections;

  /// Marks that exist now. These rows show a chip and no checkbox.
  final Map<String, PlaceStatus> existing;
  final Set<String> picked;
  final ValueChanged<String> onToggle;
  final VoidCallback onSkip;

  /// Null turns the button off. The view also turns it off at 0 ticks.
  final VoidCallback? onDone;

  /// True while the marks save: Done shows a spinner, rows and Skip ignore taps.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    final n = picked.length;
    Widget centred(Widget w) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
        child: SizedBox(width: double.infinity, child: w),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Where have you been?'), automaticallyImplyLeading: false),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, Space.s8, pad, Space.s8),
              sliver: SliverToBoxAdapter(
                child: centred(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tick the countries you have been to.',
                        style: AppType.subtitle.copyWith(color: c.text),
                      ),
                      const SizedBox(height: Space.s4),
                      Text(
                        'They become Been. You can change each one later on the map.',
                        style: AppType.body.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            for (final s in sections) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, Space.s24, pad, Space.s8),
                sliver: SliverToBoxAdapter(
                  child: centred(
                    Semantics(
                      header: true,
                      child: Text(s.continent, style: AppType.label.copyWith(color: c.textMuted)),
                    ),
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
            const SliverToBoxAdapter(child: SizedBox(height: Space.s24)),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.outline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, Space.s12, pad, Space.s12),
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
                      style: AppType.label.copyWith(color: c.textMuted),
                    ),
                  ),
                  const SizedBox(height: Space.s8),
                  Row(
                    children: [
                      AppButton(
                        key: const Key('quick-pick-skip'),
                        label: 'Skip',
                        variant: AppButtonVariant.text,
                        onPressed: busy ? null : onSkip,
                      ),
                      const SizedBox(width: Space.s8),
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
class _TickRow extends StatelessWidget {
  const _TickRow({required this.row, required this.ticked, required this.onTap});

  final QuickPickRow row;
  final bool ticked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      checked: ticked,
      enabled: onTap != null,
      label: row.name,
      excludeSemantics: true,
      onTap: onTap,
      child: AppPressable(
        key: Key('quick-pick-${row.iso3}'),
        onTap: onTap,
        dimWhenDisabled: false, // busy is short; the spinner on Done shows it
        radius: Radii.sm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Space.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
            child: Row(
              children: [
                Expanded(child: Text(row.name, style: AppType.body.copyWith(color: c.text))),
                const SizedBox(width: Space.s12),
                AnimatedSwitcher(
                  duration: Motion.of(context, Motion.fast),
                  switchInCurve: Motion.enter,
                  child: Icon(
                    ticked ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                    key: ValueKey(ticked),
                    size: Space.iconSize,
                    color: ticked ? c.text : c.outlineStrong,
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
    final c = AppColors.of(context);
    final label = statusLabel(status);
    return Semantics(
      key: Key('quick-pick-locked-${row.iso3}'),
      container: true,
      label: '${row.name}, $label, already marked',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Space.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
          child: Row(
            children: [
              Expanded(flex: 3, child: Text(row.name, style: AppType.body.copyWith(color: c.textMuted))),
              const SizedBox(width: Space.s12),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: StatusChip(status: StatusKind.values.byName(status.name), label: label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
