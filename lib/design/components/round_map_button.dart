import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Round glass map button: 52 dp circle, plain (no ring). Active tints the icon Been blue.
/// Null [onTap] = disabled: greyed icon, TalkBack reports it as not enabled.
class RoundMapButton extends StatelessWidget {
  const RoundMapButton({super.key, required this.icon, required this.label, required this.onTap, this.active = false});

  static const size = 52.0;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Press(
      onTap: onTap,
      radius: Corners.full,
      label: label,
      selected: active,
      child: Glass(
        radius: size / 2,
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: onTap == null ? Palette.inkDisabled : (active ? Palette.been : Palette.ink)),
        ),
      ),
    );
  }
}
