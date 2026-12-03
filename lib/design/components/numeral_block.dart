import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';

/// Large thin numeral with a dimmed tail: "12" + " of 197", "142," + "580", "6" + ".1%".
/// A tail that starts with a space is 40% size. One TalkBack label for the block.
class NumeralBlock extends StatelessWidget {
  const NumeralBlock({super.key, required this.label, required this.head, required this.tail, this.caption, this.style = TextStyles.numeralXl});

  final String label, head, tail;
  final String? caption;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final tailSize = style.fontSize! * 0.4;
    return Semantics(
      label: '$label: $head$tail${caption == null ? '' : ', $caption'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label.toUpperCase(), style: TextStyles.label),
          const SizedBox(height: Gap.x1),
          // Capped scale (1.3x) plus scale-down: the numeral never wraps.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: head, style: style),
                TextSpan(text: tail, style: style.copyWith(color: Palette.inkTail, fontSize: tail.startsWith(' ') ? tailSize : null)),
              ]),
              textScaler: TextStyles.capped(context),
              maxLines: 1,
            ),
          ),
          if (caption != null) ...[const SizedBox(height: Gap.x1), Text(caption!, style: TextStyles.bodySm)],
        ],
      ),
    );
  }
}
