import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Glass card. Radius 28, padding 20. Optional corner arrow button (opens the detail).
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.onOpen, this.openLabel, this.level = GlassLevel.base});

  final Widget child;
  final VoidCallback? onOpen;

  /// TalkBack label of the corner arrow, for example "Open distance details".
  final String? openLabel;
  final GlassLevel level;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: Corners.card,
      level: level,
      child: Stack(
        children: [
          // Text keeps 56 dp clear of the corner arrow (48 dp target + 8 dp edge).
          Padding(padding: EdgeInsets.fromLTRB(Gap.x5, Gap.x5, onOpen == null ? Gap.x5 : Gap.x14, Gap.x5), child: child),
          if (onOpen != null)
            Positioned(
              // 8 dp gap to the card edge: concentric zone, but a circle keeps its own radius.
              top: Gap.x2,
              right: Gap.x2,
              child: CornerArrow(onTap: onOpen!, label: openLabel ?? 'Open'),
            ),
        ],
      ),
    );
  }
}

/// "↗" button: 40 dp circle, 48 dp target.
class CornerArrow extends StatelessWidget {
  const CornerArrow({super.key, required this.onTap, required this.label});
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Press(
      onTap: onTap,
      radius: Corners.full,
      label: label,
      child: SizedBox.square(
        dimension: Gap.tap,
        child: Center(
          child: Container(
            width: Gap.x10,
            height: Gap.x10,
            decoration: BoxDecoration(
              color: Palette.fillSecondary,
              shape: BoxShape.circle,
              border: Border.all(color: Palette.rim, width: Line.hairline),
            ),
            child: Icon(Ph.arrowUpRight, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink),
          ),
        ),
      ),
    );
  }
}
