import 'package:material_ui/material_ui.dart';

import '../../design/components/app_pressable.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';

/// Round 48 dp icon button with tooltip and semantics. [onPressed] null = disabled.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.floating = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Adds a soft shadow so the button reads on top of a map.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: Space.minTapTarget,
          child: AppPressable(
            onTap: onPressed,
            radius: Space.minTapTarget / 2,
            fill: c.surface,
            border: BorderSide(color: c.outline),
            shadows: floating
                ? const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
            child: Center(
              child: Icon(icon, size: Space.iconSize, color: c.text),
            ),
          ),
        ),
      ),
    );
  }
}
