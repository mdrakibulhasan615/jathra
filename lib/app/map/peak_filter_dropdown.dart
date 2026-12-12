import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'peak_filter.dart';
import 'peak_pin_style.dart';

/// Mountains button of the map bar (T-039): round glass, mountain icon. Blue icon = pins on.
/// The caller shows [PeakFilterMenu] when it opens (see MapTabView).
class PeakFilterButton extends StatelessWidget {
  const PeakFilterButton({super.key, required this.value, required this.open, required this.onTap});
  final PeakFilter value;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RoundMapButton(
    icon: Ph.mountains,
    label: 'Mountains, ${value.label.toLowerCase()}${open ? ', menu open' : ''}',
    active: value != PeakFilter.none,
    onTap: onTap,
  );
}

/// Floating glass menu with the five choices. One tap picks and the caller closes it.
/// The chosen row has a lighter fill and a check. Rows are 48 dp targets, one TalkBack node each.
class PeakFilterMenu extends StatelessWidget {
  const PeakFilterMenu({super.key, required this.value, required this.onSelect});
  final PeakFilter value;
  final ValueChanged<PeakFilter> onSelect;

  /// Wide enough for "Not climbed" at 130% text; the Column never overflows (rows grow).
  static const width = 220.0;

  static Widget glyph(PeakFilter f) => switch (f) {
    PeakFilter.climbed => const PinGlyph(PinKind.climbed),
    PeakFilter.notClimbed => const PinGlyph(PinKind.notClimbed),
    PeakFilter.wishlist => const PinGlyph(PinKind.wishlist),
    PeakFilter.all => const _Icon(Ph.mountains),
    PeakFilter.none => const _Icon(Ph.eyeSlash),
  };

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Mountains on the map',
    child: SizedBox(
      width: width,
      child: Glass(
        radius: Corners.lg,
        level: GlassLevel.raised,
        child: PeakFilterRows(value: value, onSelect: onSelect),
      ),
    ),
  );
}

/// The five rows without glass (the morph panel and [PeakFilterMenu] put their own glass around them).
class PeakFilterRows extends StatelessWidget {
  const PeakFilterRows({super.key, required this.value, required this.onSelect});
  final PeakFilter value;
  final ValueChanged<PeakFilter> onSelect;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Gap.x1),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [for (final f in PeakFilter.values) _Row(f, selected: f == value, onTap: () => onSelect(f))],
    ),
  );
}

class _Icon extends StatelessWidget {
  const _Icon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: Icon(icon, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: Palette.ink2));
}

class _Row extends StatelessWidget {
  const _Row(this.f, {required this.selected, required this.onTap});
  final PeakFilter f;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    radius: Corners.md,
    label: f.label,
    selected: selected,
    child: DecoratedBox(
      decoration: BoxDecoration(color: selected ? Palette.fillActive : null, borderRadius: BorderRadius.circular(Corners.md)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Gap.tap),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.x3),
          child: Row(
            children: [
              PeakFilterMenu.glyph(f),
              const SizedBox(width: Gap.x3),
              Expanded(child: Text(f.label, style: TextStyles.body)),
              if (selected) Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.been),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Share page version (T-039): a pill that opens the same menu as a floating panel over the page
/// (overlay, under the pill, clamped to the safe area). Tap outside or pick closes it.
/// A pick only changes the card.
class PeakFilterField extends StatefulWidget {
  const PeakFilterField({super.key, required this.value, required this.onSelect});
  final PeakFilter value;
  final ValueChanged<PeakFilter> onSelect;

  @override
  State<PeakFilterField> createState() => _PeakFilterFieldState();
}

class _PeakFilterFieldState extends State<PeakFilterField> {
  final _portal = OverlayPortalController();
  bool get _open => _portal.isShowing;

  void _toggle() => setState(_open ? _portal.hide : _portal.show);

  void _pick(PeakFilter f) {
    setState(_portal.hide);
    widget.onSelect(f);
  }

  Widget _panel(BuildContext _) {
    final box = context.findRenderObject()! as RenderBox;
    final pill = box.localToGlobal(Offset.zero) & box.size;
    final mq = MediaQuery.of(context);
    final safe = mq.padding;
    const w = PeakFilterMenu.width, h = 5 * Gap.tap + 2 * Gap.x1, gap = Gap.x2;
    final left = pill.left.clamp(safe.left + Gap.x2, mq.size.width - safe.right - Gap.x2 - w).toDouble();
    final top = (pill.bottom + gap).clamp(safe.top, mq.size.height - safe.bottom - Gap.x2 - h).toDouble();
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const Key('peak-menu-barrier'),
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(left: left, top: top, child: PeakFilterMenu(value: widget.value, onSelect: _pick)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: _panel,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Press(
        onTap: _toggle,
        radius: Corners.full,
        label: 'Mountains on the image, ${widget.value.label.toLowerCase()}${_open ? ', menu open' : ''}',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Gap.tap),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Palette.fillSecondary,
              borderRadius: BorderRadius.circular(Corners.full),
              border: Border.all(color: Palette.rim, width: Line.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.x4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Mountains', style: TextStyles.chip.copyWith(color: Palette.ink2)),
                  const SizedBox(width: Gap.x2),
                  Text(widget.value.label, style: TextStyles.chip),
                  const SizedBox(width: Gap.x2),
                  Icon(_open ? Ph.x : Ph.caretDown, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
