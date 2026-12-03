import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';
import 'press.dart';

/// List row: min 56 dp, icon 24, title + optional subtitle, trailing widget or caret.
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.icon, this.iconColor, this.trailing, this.onTap, this.semantics});

  final String title;
  final String? subtitle;

  /// TalkBack label. Default: "title, subtitle".
  final String? semantics;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Gap.x14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.x2),
        child: Row(
          children: [
            if (icon != null) ...[
              ExcludeSemantics(child: Icon(icon, size: IconSize.scaled(context, IconSize.lg), color: iconColor ?? Palette.ink2)),
              const SizedBox(width: Gap.x4),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyles.body),
                  if (subtitle != null) Text(subtitle!, style: TextStyles.bodySm),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              ExcludeSemantics(child: Icon(Ph.caretRight, size: IconSize.scaled(context, IconSize.md), color: Palette.ink3)),
          ],
        ),
      ),
    );
    if (onTap == null) return Semantics(label: semantics, child: row);
    return Press(onTap: onTap, radius: Corners.sm, label: semantics ?? [title, ?subtitle].join(', '), child: row);
  }
}
