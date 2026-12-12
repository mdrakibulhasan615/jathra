import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';

/// Dialog: raised glass, radius 28, padding 24, max width 400. Buttons keep their own pill radius (24 dp gap).
/// [actions] are stacked full width in the given order (SPEC §6: Cancel first, then the destructive action).
/// Give the Cancel button `autofocus: true` so the safe action has the first focus.
class GlassDialog extends StatelessWidget {
  const GlassDialog({super.key, required this.title, required this.body, required this.actions, this.bodyKey, this.content});
  final String title, body;

  /// Inputs between the body and the actions.
  final Widget? content;

  /// Test hook for the body text.
  final Key? bodyKey;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Glass(
          radius: Corners.card,
          level: GlassLevel.raised,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text(title, style: TextStyles.title)),
                const SizedBox(height: Gap.x2),
                Text(body, key: bodyKey, style: TextStyles.body.copyWith(color: Palette.ink2)),
                const SizedBox(height: Gap.x4),
                ?content,
                for (final a in actions) Padding(padding: const EdgeInsets.only(top: Gap.x2), child: a),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a [GlassDialog] over the 60% scrim. Back and a scrim tap cancel (result null).
/// Entry: 200 ms, scale 0.96 to 1 (transform only); the glass fades in its own shader via [GlassAppear].
/// No Opacity/FadeTransition sits above the glass (showDialog adds one: black backdrop while it fades).
/// Reduce motion: duration 0, no transform.
Future<T?> showGlassDialog<T>(BuildContext context, {required Widget Function(BuildContext) builder}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Palette.scrim,
    transitionDuration: Motion.of(context, Motion.base),
    pageBuilder: (c, _, _) => SafeArea(
      child: Center(
        // viewInsets: the dialog stays above the keyboard.
        child: Padding(
          padding: const EdgeInsets.all(Gap.x6) + MediaQuery.viewInsetsOf(c),
          child: Material(type: MaterialType.transparency, child: builder(c)),
        ),
      ),
    ),
    transitionBuilder: (_, a, _, child) {
      final appear = GlassAppear(box: a, content: a, blur: false, child: child);
      if (reduce) return appear;
      return AnimatedBuilder(
        animation: a,
        builder: (_, child) => Transform.scale(scale: 0.96 + 0.04 * Motion.ease.transform(a.value), child: child),
        child: appear,
      );
    },
  );
}
