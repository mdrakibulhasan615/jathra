import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';

/// Tap, keyboard and focus behaviour shared by every glass control.
/// Press: scale 0.97 in 120 ms (0 ms with reduce motion) + haptic tick. Focus: 2 dp ring.
class Press extends StatefulWidget {
  const Press({
    super.key,
    required this.onTap,
    required this.radius,
    required this.child,
    this.label,
    this.selected,
    this.toggled,
    this.autofocus = false,
  });

  final VoidCallback? onTap;
  final double radius;
  final Widget child;

  /// TalkBack label. When set, it replaces the child semantics.
  final String? label;
  final bool? selected, toggled;
  final bool autofocus;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false, _focus = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  void _tap() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: widget.toggled == null,
      toggled: widget.toggled,
      enabled: on,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: on ? _tap : null,
      child: FocusableActionDetector(
        enabled: on,
        autofocus: widget.autofocus,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _tap())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true, // the Semantics above owns the tap action
          onTapDown: on ? (_) => _set(true) : null,
          onTapUp: on ? (_) => _set(false) : null,
          onTapCancel: () => _set(false),
          onTap: on ? _tap : null,
          child: AnimatedScale(
            scale: _down ? Motion.pressScale : 1,
            duration: Motion.of(context, Motion.press),
            curve: Motion.ease,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                border: _focus ? Border.all(color: Palette.focus, width: Line.focus) : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
