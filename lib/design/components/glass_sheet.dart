import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Floating glass sheet: raised glass, radius 32, drag handle 36 x 4, title + close (48 dp).
/// [showGlassSheet] places it 8 dp from the screen edges, slides it (300 / 200 ms) and closes it on Back.
/// With a bounded height (in the sheet route) the [child] gets the free height: give it a scroll view.
class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key, required this.title, required this.child, required this.onClose, this.closeLabel = 'Close'});
  final String title, closeLabel;
  final Widget child;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: Glass(
        radius: Corners.sheet,
        level: GlassLevel.raised,
        child: LayoutBuilder(
          builder: (context, c) {
            final body = Padding(padding: const EdgeInsets.only(right: Gap.x4), child: child);
            return Padding(
              padding: const EdgeInsets.fromLTRB(Gap.x6, Gap.x2, Gap.x2, Gap.x6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(right: Gap.x4),
                      child: Container(
                          width: 36, height: 4, decoration: BoxDecoration(color: Palette.rimStrong, borderRadius: BorderRadius.circular(2))),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(child: Semantics(header: true, child: Text(title, style: TextStyles.title))),
                      Press(
                        onTap: onClose,
                        radius: Corners.full,
                        label: closeLabel,
                        child: SizedBox.square(
                            dimension: Gap.tap, child: Icon(Ph.x, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2)),
                      ),
                    ],
                  ),
                  if (c.hasBoundedHeight) Flexible(child: body) else body,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Opens a [GlassSheet] from below (SPEC §6, §8): 300 ms in, 200 ms out, easeOutCubic, transform only.
/// 8 dp from the screen edges, max width 640. Back, Close and a tap above the sheet close it (result null).
/// The keyboard lifts the sheet (the shell itself never resizes). Reduce motion: shows and hides at once.
/// [builder] gives the body; make it scrollable, it gets the free height.
Future<T?> showGlassSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder, String closeLabel = 'Close'}) {
  final nav = Navigator.of(context);
  return nav.push<T>(_GlassSheetRoute<T>(
    title: title,
    closeLabel: closeLabel,
    builder: builder,
    reduce: MediaQuery.disableAnimationsOf(context),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    themes: InheritedTheme.capture(from: context, to: nav.context),
  ));
}

class _GlassSheetRoute<T> extends PopupRoute<T> {
  _GlassSheetRoute({
    required this.title,
    required this.closeLabel,
    required this.builder,
    required this.reduce,
    required this.barrierLabel,
    required this.themes,
  });

  final String title, closeLabel;
  final WidgetBuilder builder;
  final bool reduce;
  final CapturedThemes themes;

  @override
  final String? barrierLabel;

  // No dim: the map stays readable around the sheet. A tap on it closes the sheet.
  @override
  Color? get barrierColor => const Color(0x00000000);

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => reduce ? Duration.zero : Motion.sheet;

  @override
  Duration get reverseTransitionDuration => reduce ? Duration.zero : Motion.exit;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final mq = MediaQuery.of(context);
    return themes.wrap(Padding(
      padding: EdgeInsets.fromLTRB(
        mq.padding.left + Gap.x2,
        mq.padding.top + Gap.x6,
        mq.padding.right + Gap.x2,
        math.max(mq.padding.bottom, mq.viewInsets.bottom) + Gap.x2,
      ),
      // The sheet already sits above the keyboard: its fields must not pad for it again.
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Gap.maxContent),
            child: Material(
              type: MaterialType.transparency,
              child: GlassSheet(title: title, closeLabel: closeLabel, onClose: () => Navigator.of(context).maybePop(), child: Builder(builder: builder)),
            ),
          ),
        ),
      ),
    ));
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (reduce) return child;
    // Transform only (no Opacity above the glass).
    return SlideTransition(
      position: CurvedAnimation(parent: animation, curve: Motion.ease, reverseCurve: Curves.easeInCubic)
          .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
      child: child,
    );
  }
}
