import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';
import 'round_map_button.dart';

/// Zoom: one glass capsule (52 x 104) with two 52 dp targets and a hairline divider.
class ZoomCapsule extends StatelessWidget {
  const ZoomCapsule({super.key, required this.onIn, required this.onOut});
  final VoidCallback? onIn, onOut;

  @override
  Widget build(BuildContext context) {
    const s = RoundMapButton.size;
    Widget half(IconData i, String l, VoidCallback? f) => Press(
          onTap: f,
          radius: s / 2,
          label: l,
          child: SizedBox.square(dimension: s, child: Icon(i, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: f == null ? Palette.inkDisabled : Palette.ink)),
        );
    return Glass(
      radius: s / 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          half(Ph.plus, 'Zoom in', onIn),
          Container(width: Gap.x6, height: Line.hairline, color: Palette.rim),
          half(Ph.minus, 'Zoom out', onOut),
        ],
      ),
    );
  }
}
