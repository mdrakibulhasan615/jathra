import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Banner: raised glass, radius 24, orange warning triangle, title + body + optional text action + close.
/// Live region: TalkBack reads it when it appears.
class GlassBanner extends StatelessWidget {
  const GlassBanner({super.key, required this.title, this.body, this.action, this.onAction, this.onClose, this.closeLabel = 'Close', this.footer});
  final String title, closeLabel;
  final String? body, action;
  final VoidCallback? onAction, onClose;

  /// Own buttons under the text (for example "Not now" + an off "Back up"), when one text action is not enough.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      explicitChildNodes: true, // close and action stay own buttons; they do not merge into the message
      child: Glass(
        radius: Corners.lg,
        level: GlassLevel.raised,
        child: Padding(
          padding: EdgeInsets.fromLTRB(Gap.x4, Gap.x3, onClose == null ? Gap.x4 : Gap.x1, Gap.x3),
          child: Row(
            // Title only: centre it on the 48 dp close target.
            crossAxisAlignment: body == null && action == null && footer == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: ExcludeSemantics(child: Icon(Ph.warning, size: IconSize.scaled(context, IconSize.lg), color: Palette.warning)),
              ),
              const SizedBox(width: Gap.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyles.body),
                    if (body != null) Text(body!, style: TextStyles.bodySm),
                    ?footer,
                    if (action != null)
                      Press(
                        onTap: onAction,
                        radius: Corners.xs,
                        label: action,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: Gap.tap),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: 1,
                            child: Text(action!, style: TextStyles.button.copyWith(color: Palette.warning)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (onClose != null)
                Press(
                  onTap: onClose,
                  radius: Corners.full,
                  label: closeLabel,
                  child: SizedBox.square(
                      dimension: Gap.tap, child: Icon(Ph.x, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
