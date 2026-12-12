import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// Preview card after a pin tap (T-039, ref option-c frame 1): name, rank line, height,
/// corner arrow opens the mountain page. Rises in with [GlassEntrance] (fade-only with reduce motion).
/// The caller places it above the bottom pill and hides it on a map tap ([onClose] gives TalkBack the dismiss action).
class PeakPreviewCard extends StatelessWidget {
  const PeakPreviewCard({
    super.key,
    required this.name,
    required this.height,
    required this.rankLine,
    required this.onOpen,
    this.climbed = false,
    this.onClose,
  });

  final String name;

  /// Metres, shown with thousands separator.
  final int height;

  /// Second line, for example "#3 in Jathra". Built by the caller (rank scope is data).
  final String rankLine;
  final bool climbed;
  final VoidCallback onOpen;
  final VoidCallback? onClose;

  static String _fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  @override
  Widget build(BuildContext context) {
    final m = IconSize.scaled(context, IconSize.md, max: 1.3);
    return Semantics(
      container: true,
      onDismiss: onClose,
      child: GlassEntrance(
        index: 0,
        child: GlassCard(
          onOpen: onOpen,
          openLabel: 'Open $name',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(name, style: TextStyles.headline, maxLines: 2, overflow: TextOverflow.ellipsis)),
                        if (climbed) ...[
                          const SizedBox(width: Gap.x2),
                          Semantics(label: 'Climbed', child: Icon(Ph.checkCircle, size: m, color: Palette.been)),
                        ],
                      ],
                    ),
                    Text(rankLine, style: TextStyles.bodySm),
                  ],
                ),
              ),
              const SizedBox(width: Gap.x3),
              // Own sub-tree: the numeral and unit read as "8,849 metres".
              Semantics(
                label: '${_fmt(height)} metres',
                excludeSemantics: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_fmt(height), style: TextStyles.numeralMd),
                    Text(' m', style: TextStyles.bodySm),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
