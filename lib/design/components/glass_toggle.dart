import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Toggle: track 52 x 32 (radius 16), thumb 24 (padding 4 -> concentric 12). Thumb slides 200 ms.
class GlassToggle extends StatelessWidget {
  const GlassToggle({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    const w = 52.0, h = 32.0, pad = 4.0, thumb = h - 2 * pad;
    final d = Motion.of(context, Motion.base);
    return Press(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      radius: h / 2,
      label: label,
      toggled: value,
      child: Opacity(
        opacity: onChanged == null ? 0.38 : 1,
        child: SizedBox(
          width: w,
          height: Gap.tap,
          child: Center(
            child: AnimatedContainer(
              duration: d,
              curve: Motion.ease,
              width: w,
              height: h,
              padding: const EdgeInsets.all(pad),
              decoration: BoxDecoration(
                color: value ? Palette.ink : Palette.fillSecondary,
                borderRadius: BorderRadius.circular(h / 2),
                border: Border.all(color: value ? Palette.ink : Palette.rimStrong, width: Line.hairline),
              ),
              child: AnimatedAlign(
                duration: d,
                curve: Motion.ease,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: BoxDecoration(
                    color: value ? Palette.bg : Palette.ink2,
                    borderRadius: BorderRadius.circular(concentricRadius(h / 2, pad)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
