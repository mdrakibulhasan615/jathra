import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Pill chip: 40 dp visual in a 48 dp target. Idle = rim only. Active = lighter glass (14% white + strong rim).
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    this.icon,
    this.iconColor,
    this.count,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final Color? iconColor;
  final String? count;
  final bool selected;
  final VoidCallback? onTap;

  /// Compact: icon + count only (tight rows); the word stays in the TalkBack label.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // A selected chip without a tap shows a fixed state (quick pick locked row): full ink, not disabled grey.
    final fg = selected ? Palette.ink : (onTap == null ? Palette.inkDisabled : Palette.ink2);
    return Press(
      onTap: onTap,
      radius: Corners.full,
      selected: selected,
      label: [?count, label].join(' '),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.x1),
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.base),
          curve: Motion.ease,
          constraints: const BoxConstraints(minHeight: Gap.x10),
          padding: const EdgeInsets.symmetric(horizontal: Gap.x4),
          decoration: BoxDecoration(
            color: selected ? Palette.fillActive : const Color(0x00FFFFFF),
            borderRadius: BorderRadius.circular(Corners.full),
            border: Border.all(color: selected ? Palette.rimStrong : Palette.rim, width: Line.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: IconSize.scaled(context, IconSize.sm), color: iconColor ?? fg),
                const SizedBox(width: Gap.x2 - 2),
              ],
              if (count != null) ...[
                Text(count!, style: TextStyles.chip.copyWith(color: fg, fontWeight: FontWeight.w500)),
                if (!compact) const SizedBox(width: Gap.x1),
              ],
              if (!compact) Flexible(child: Text(label, style: TextStyles.chip.copyWith(color: fg))),
            ],
          ),
        ),
      ),
    );
  }
}
