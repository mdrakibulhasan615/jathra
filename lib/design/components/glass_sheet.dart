import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Floating glass sheet: raised glass, radius 32, drag handle 36 x 4, title + close (48 dp).
/// The caller places it 8 dp from the screen edges, slides it (300 / 200 ms) and closes it on Back.
class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key, required this.title, required this.child, required this.onClose, this.closeLabel = 'Close'});
  final String title, closeLabel;
  final Widget child;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: Glass(
        radius: Corners.sheet,
        level: GlassLevel.raised,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.x6, Gap.x2, Gap.x2, Gap.x6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: Gap.x4),
                  child: Container(
                      width: 36, height: 4, decoration: BoxDecoration(color: Palette.rimStrong, borderRadius: BorderRadius.circular(2))),
                ),
              ),
              Row(
                children: [
                  Expanded(child: Semantics(header: true, child: Text(title, style: TextStyles.title))),
                  Press(
                    onTap: onClose,
                    radius: Corners.full,
                    label: closeLabel,
                    child: SizedBox.square(
                        dimension: Gap.tap, child: Icon(Ph.x, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2)),
                  ),
                ],
              ),
              Padding(padding: const EdgeInsets.only(right: Gap.x4), child: child),
            ],
          ),
        ),
      ),
    );
  }
}
