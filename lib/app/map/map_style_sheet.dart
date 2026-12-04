import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'map_session.dart';

/// Copy state of the green tiles on the first green open (T-024).
enum GreenPrep { idle, preparing, failed }

/// "Map style" rows (T-024 Design spec): three radio rows. The caller saves, switches and closes.
/// T-030: [showMapStyleSheet] shows them in the shared glass sheet (no X; drag, fling, map tap, Back close).
/// Scrolls inside the sheet's free height (200% text on a small screen).
class MapStyleList extends StatelessWidget {
  const MapStyleList({super.key, required this.look, required this.prep, required this.onSelect});

  final MapLook look;
  final GreenPrep prep;
  final ValueChanged<MapLook> onSelect;

  static const title = 'Map style';
  static const preparingText = 'Preparing the map…';
  static const failedText = 'Could not prepare the map. Tap to try again.';

  static const _rows = [
    (MapLook.flat, Ph.mapTrifold, 'Simple', 'Dark flat map. Works offline.'),
    (MapLook.globe, Ph.globe, 'Globe', '3D globe. Needs the internet.'),
    (MapLook.green, Ph.mountains, 'Green', 'Terrain colours and relief. Works offline. Tilt with two fingers.'),
  ];

  @override
  Widget build(BuildContext context) {
    final busy = prep == GreenPrep.preparing;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, (l, icon, title, sub)) in _rows.indexed) ...[
            if (i > 0) const SizedBox(height: Gap.x1),
            if (l == MapLook.green && prep != GreenPrep.idle)
              _StyleRow(
                icon: icon,
                title: title,
                subtitle: busy ? MapStyleList.preparingText : MapStyleList.failedText,
                subtitleColor: busy ? null : Palette.danger,
                selected: look == l,
                live: true,
                trailing: busy ? const _Spinner() : const _Warning(),
                onTap: () => onSelect(l),
              )
            else
              _StyleRow(
                icon: icon,
                title: title,
                subtitle: sub,
                selected: look == l,
                trailing: _Radio(selected: look == l),
                onTap: busy && l != MapLook.green ? null : () => onSelect(l),
              ),
          ],
        ],
      ),
    );
  }
}

/// ListRow layout (56 dp min, icon 24, title + subtitle, trailing) with a selected fill,
/// disabled colours and one radio semantics node.
class _StyleRow extends StatelessWidget {
  const _StyleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.trailing,
    required this.onTap,
    this.subtitleColor,
    this.live = false,
  });

  final IconData icon;
  final String title, subtitle;
  final Color? subtitleColor;
  final bool selected, live;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    final ink = off ? Palette.inkDisabled : null;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      liveRegion: live,
      child: Press(
        onTap: onTap,
        radius: Corners.sm,
        label: '$title, $subtitle',
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.base),
          curve: Motion.ease,
          constraints: const BoxConstraints(minHeight: Gap.x14),
          padding: const EdgeInsets.symmetric(horizontal: Gap.x3, vertical: Gap.x2),
          decoration: BoxDecoration(
            color: selected ? Palette.fillActive : Palette.fillActive.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(Corners.sm),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: IconSize.scaled(context, IconSize.lg),
                color: ink ?? (selected ? Palette.ink : Palette.ink2),
              ),
              const SizedBox(width: Gap.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyles.body.copyWith(color: ink)),
                    Text(subtitle, style: TextStyles.bodySm.copyWith(color: ink ?? subtitleColor)),
                  ],
                ),
              ),
              const SizedBox(width: Gap.x3),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// 20 dp radio: hairline rim; selected = ink rim + 10 dp ink dot. Not Ph.checkCircle (that means Been).
class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final s = IconSize.scaled(context, IconSize.md);
    final d = Motion.of(context, Motion.base);
    return AnimatedContainer(
      duration: d,
      curve: Motion.ease,
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? Palette.ink : Palette.rim, width: Line.hairline),
      ),
      child: AnimatedContainer(
        duration: d,
        curve: Motion.ease,
        width: selected ? s / 2 : 0,
        height: selected ? s / 2 : 0,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Palette.ink),
      ),
    );
  }
}

/// Preparing: spinner; reduce motion: a static hourglass.
class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    final s = IconSize.scaled(context, IconSize.md);
    if (MediaQuery.disableAnimationsOf(context)) return Icon(Ph.hourglass, size: s, color: Palette.ink2);
    return SizedBox.square(
      dimension: s,
      child: const CircularProgressIndicator(strokeWidth: Line.icon, color: Palette.ink2),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning();

  @override
  Widget build(BuildContext context) =>
      Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.danger);
}

/// Shows the Map style rows in the shared glass sheet ([showGlassSheet], T-030): no dim, no X.
/// [onSelect] returns true when the sheet must close. [onMapTap]: a map tap closed the sheet (the map gets it too). Drag, fling, a map tap, Back and TalkBack dismiss close it.
Future<void> showMapStyleSheet(
  BuildContext context, {
  required ValueListenable<MapLook> look,
  required ValueListenable<GreenPrep> prep,
  required Future<bool> Function(MapLook) onSelect,
  VoidCallback? onMapTap,
}) {
  return showGlassSheet<void>(
    context,
    title: MapStyleList.title,
    passThroughTaps: true,
    onOutsideTap: onMapTap,
    builder: (c) {
      void close() {
        if (c.mounted && (ModalRoute.of(c)?.isCurrent ?? false)) Navigator.of(c).pop();
      }

      return ListenableBuilder(
        listenable: Listenable.merge([look, prep]),
        builder: (_, _) => MapStyleList(
          look: look.value,
          prep: prep.value,
          onSelect: (l) async {
            if (await onSelect(l)) close();
          },
        ),
      );
    },
  );
}
