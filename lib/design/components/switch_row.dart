import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';
import 'glass_toggle.dart';

/// Whole row toggles. One semantics node: label, subtitle and on/off state.
/// The [GlassToggle] keeps the keyboard focus; a tap anywhere on the row flips it too.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.subtitle,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tap = onChanged == null ? null : () => onChanged!(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: tap != null,
      label: title,
      hint: subtitle,
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyles.body),
                  const SizedBox(height: Gap.x1),
                  Text(subtitle, style: TextStyles.bodySm),
                ],
              ),
            ),
            const SizedBox(width: Gap.x3),
            GlassToggle(value: value, onChanged: onChanged, label: title),
          ],
        ),
      ),
    );
  }
}
