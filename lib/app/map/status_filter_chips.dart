import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'hatch_tile.dart';
import 'status_colors.dart';

/// Status filter toggles (T-027): one chip per status (map pattern swatch, or [solid] colour, + word).
/// Shown: full swatch, word in ink2. Hidden: swatch fill at 35% alpha with an ink2 rim, word in ink3 (4.8:1 on worst glass) with a
/// strike-through (the non-colour cue). Each chip is a 48 dp target and one TalkBack node:
/// button, toggled, "Been, shown" / "Been, hidden". No own background: the caller puts it on glass.
/// [onToggle] null = display only (chips disabled). [solid]: plain status colour swatches (share card look), no map pattern.
class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({super.key, required this.shown, required this.onToggle, this.solid = false});

  final Set<Status> shown;
  final ValueChanged<Status>? onToggle;
  final bool solid;

  /// Every status that a chip can hide.
  static const all = {Status.been, Status.lived, Status.wishlist};

  static const _items = [(Status.been, 'Been'), (Status.lived, 'Lived'), (Status.wishlist, 'Wishlist')];

  @override
  Widget build(BuildContext context) {
    final sw = IconSize.scaled(context, IconSize.sm);
    return Wrap(
      children: [
        for (final (s, word) in _items) _Chip(status: s, word: word, on: shown.contains(s), swatch: sw, solid: solid, onToggle: onToggle),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.status, required this.word, required this.on, required this.swatch, required this.solid, required this.onToggle});

  final Status status;
  final String word;
  final bool on;
  final double swatch;
  final bool solid;
  final ValueChanged<Status>? onToggle;

  @override
  Widget build(BuildContext context) {
    final fg = on ? Palette.ink2 : Palette.ink3;
    return Semantics(
      container: true,
      button: true,
      label: '$word, ${on ? 'shown' : 'hidden'}',
      child: Press(
        onTap: onToggle == null ? null : () => onToggle!(status),
        radius: Corners.full,
        toggled: on,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: Gap.tap, minHeight: Gap.tap),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.x2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(size: Size.square(swatch), painter: StatusSwatch(status.kind, dim: !on, solid: solid)),
                  const SizedBox(width: Gap.x2 - 2),
                  Text(
                    word,
                    style: TextStyles.chip.copyWith(
                      color: fg,
                      decoration: on ? null : TextDecoration.lineThrough,
                      decorationColor: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Legend swatch: high-zoom map tint + map pattern + rim. [dim] = hidden status: fill and pattern
/// at 35% alpha, rim in ink2 so the swatch stays visible (alpha on the paint, never an Opacity widget).
class StatusSwatch extends CustomPainter {
  const StatusSwatch(this.kind, {this.dim = false, this.solid = false});
  final StatusKind kind;
  final bool dim;
  final bool solid;

  static const _dim = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    final style = StatusStyle.of(kind);
    final c = style.color0;
    final k = dim ? _dim : 1.0;
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(Corners.xs / 2));
    canvas.drawRRect(r, Paint()..color = c.withValues(alpha: (solid ? 1.0 : MapFill.tintHigh(kind)) * k));
    if (!solid) {
      canvas.save();
      canvas.clipRRect(r);
      final line = c.withValues(alpha: MapFill.pattern * k);
      switch (style.pattern) {
        case StatusPattern.hatch:
          paintHatch(canvas, size, line, stroke: size.width / 12, gap: size.width / 3);
        case StatusPattern.dots:
          paintDots(canvas, size, line, radius: size.width * 0.12);
        case StatusPattern.solid || StatusPattern.none:
          break;
      }
      canvas.restore();
    }
    canvas.drawRRect(
      r.deflate(Line.hairline / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Line.hairline
        ..color = dim ? Palette.ink2 : c,
    );
  }

  @override
  bool shouldRepaint(StatusSwatch old) => old.kind != kind || old.dim != dim || old.solid != solid;
}
