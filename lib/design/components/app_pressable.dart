import 'package:material_ui/material_ui.dart';

import '../tokens/colors.dart';
import '../tokens/motion.dart';

/// Shared press surface: ripple, hover 8%, pressed 12%, focus ring, press scale.
/// Disabled (onTap null): 38% opacity, no ripple.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.onTap,
    required this.radius,
    required this.child,
    this.fill,
    this.border,
    this.shadows,
    this.scaleOnPress = false,
    this.dimWhenDisabled = true,
    this.autofocus = false,
  });

  final VoidCallback? onTap;
  final double radius;
  final Widget child;
  final Color? fill;
  final BorderSide? border;
  final List<BoxShadow>? shadows;
  final bool scaleOnPress;
  final bool dimWhenDisabled;
  final bool autofocus;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _down = false, _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final r = BorderRadius.circular(widget.radius);
    final enabled = widget.onTap != null;
    Widget w = DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: widget.shadows),
      child: Material(
        color: widget.fill ?? Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: widget.border ?? BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          autofocus: widget.autofocus,
          borderRadius: r,
          onHighlightChanged: (v) => setState(() => _down = v),
          onFocusChange: (v) => setState(() => _focused = v),
          overlayColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.pressed)) return c.text.withValues(alpha: .12);
            if (s.contains(WidgetState.hovered)) return c.text.withValues(alpha: .08);
            return null;
          }),
          child: widget.child,
        ),
      ),
    );
    if (widget.scaleOnPress) {
      w = AnimatedScale(
        scale: _down ? .98 : 1,
        duration: Motion.of(context, Motion.fast),
        child: w,
      );
    }
    w = Stack(
      clipBehavior: Clip.none,
      children: [
        w,
        if (_focused)
          Positioned(
            left: -4,
            top: -4,
            right: -4,
            bottom: -4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius + 4),
                  border: Border.all(color: c.focusRing, width: 2),
                ),
              ),
            ),
          ),
      ],
    );
    return widget.dimWhenDisabled && !enabled ? Opacity(opacity: .38, child: w) : w;
  }
}
