import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';

/// Connection status: green 8 dp dot + "Online", orange warning triangle + "Offline" in orange.
/// Never colour alone: the word always shows. Words come from the caller.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.online, this.onlineLabel = 'Online', this.offlineLabel = 'Offline'});
  final bool online;
  final String onlineLabel, offlineLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: online
              ? Container(width: Gap.x2, height: Gap.x2, decoration: const BoxDecoration(color: Palette.online, shape: BoxShape.circle))
              : Icon(Ph.warning, size: IconSize.scaled(context, 14), color: Palette.warning),
        ),
        const SizedBox(width: Gap.x2 - 2),
        Flexible(
          child: Text(online ? onlineLabel : offlineLabel,
              style: TextStyles.bodySm.copyWith(color: online ? Palette.ink2 : Palette.warning)),
        ),
      ],
    );
  }
}
