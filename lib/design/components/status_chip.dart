import 'package:material_ui/material_ui.dart';

import '../tokens/colors.dart';
import '../tokens/glass_tokens.dart';
import '../tokens/spacing.dart';
import '../tokens/status.dart';
import 'app_pressable.dart';

/// Status chip: colour + icon + label (NFR-05). [label] comes from the caller.
/// Label text uses the `text` colour so it stays >= 4.5:1 on the tint.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final StatusKind status;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final style = StatusStyle.of(status);
    final color = style.color(c.brightness);
    final chip = AnimatedContainer(
      duration: Motion.of(context, Motion.base),
      constraints: const BoxConstraints(minHeight: Gap.x10),
      padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s4),
      // Pill chip look (SPEC §6): idle = rim only, selected = lighter glass + strong rim.
      decoration: ShapeDecoration(
        color: selected ? Palette.fillActive : const Color(0x00FFFFFF),
        shape: StadiumBorder(side: BorderSide(color: selected ? Palette.rimStrong : Palette.rim, width: Line.hairline)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (style.icon != null) ...[
            Icon(style.icon, size: IconSize.scaled(context, IconSize.sm), color: color),
            const SizedBox(width: Space.s4),
          ],
          Flexible(child: Text(label, style: TextStyles.chip.copyWith(color: c.text))),
        ],
      ),
    );
    final tappable = onTap != null;
    return Semantics(
      label: label,
      selected: selected,
      button: tappable,
      excludeSemantics: true,
      onTap: onTap,
      // Hit area is 48 high; the outer detector covers the margin around the 32 chip.
      child: tappable
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Space.minTapTarget),
                child: Center(
                  widthFactor: 1,
                  child: AppPressable(onTap: onTap, radius: Corners.full, child: chip),
                ),
              ),
            )
          : chip,
    );
  }
}
