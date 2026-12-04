import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// Stats tab, view only. Pass the `StatsText` fields; null shows "–" (no value yet).
/// Layout: hero card (countries, numeralXl) + two cards (world %, continents), staggered glass entry,
/// then "Share my map". Text sits on glass, so map labels behind the dim do not cross it.
class StatsTabView extends StatelessWidget {
  const StatsTabView({
    super.key,
    this.countries,
    this.percent,
    this.continents,
    required this.includeTerritories,
    this.error,
    this.onShare,
  });

  /// For example "12 of 197".
  final String? countries;

  /// For example "6%" or "6.1%".
  final String? percent;

  /// For example "3 of 6".
  final String? continents;

  /// Shown in the rule note. The switch itself is in Settings.
  final bool includeTerritories;

  /// Fixed, user-safe text. Never the raw exception.
  final String? error;

  /// Opens the share page. Null: no button.
  final VoidCallback? onShare;

  static const _none = '–';

  @override
  Widget build(BuildContext context) {
    // Side by side only when the numerals keep room; at large text the cards stack.
    final wide = MediaQuery.textScalerOf(context).scale(16) <= 16 * 1.3 && MediaQuery.sizeOf(context).width >= 340;
    final percentCard = _Figure(key: const Key('stats-percent'), index: 1, label: 'Of the world', value: percent ?? _none);
    final continentsCard = _Figure(key: const Key('stats-continents'), index: 2, label: 'Continents', value: continents ?? _none);
    return AppScaffold(
      title: 'Stats',
      background: const Color(0x00000000), // the shell shows the dimmed map behind
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            GlassBanner(title: error!),
            const SizedBox(height: Gap.x3),
          ],
          _Figure(
            key: const Key('stats-countries'),
            index: 0,
            label: 'Countries',
            value: countries ?? _none,
            style: TextStyles.numeralXl,
            note: 'Been and Lived count. Wishlist does not. '
                'Territories: ${includeTerritories ? 'on' : 'off'}. Change in Settings.',
          ),
          const SizedBox(height: Gap.x3),
          if (wide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: percentCard),
                  const SizedBox(width: Gap.x3),
                  Expanded(child: continentsCard),
                ],
              ),
            )
          else ...[
            percentCard,
            const SizedBox(height: Gap.x3),
            continentsCard,
          ],
          if (onShare != null) ...[
            const SizedBox(height: Gap.x6),
            AppButton(
              key: const Key('stats-share'),
              label: 'Share my map',
              icon: Ph.shareNetwork,
              fullWidth: true,
              onPressed: onShare,
            ),
          ],
          const SizedBox(height: Gap.x6),
        ],
      ),
    );
  }
}

/// Splits "12 of 197" into "12" + " of 197" and "6.1%" into "6" + ".1%" (the tail is dimmed).
(String, String) splitNumeral(String v) {
  final i = v.indexOf(RegExp(r'[^0-9,]'));
  return i <= 0 ? (v, '') : (v.substring(0, i), v.substring(i));
}

/// One glass card with one figure. Read as one phrase by a screen reader: "Countries: 12 of 197".
class _Figure extends StatelessWidget {
  const _Figure({super.key, required this.index, required this.label, required this.value, this.style = TextStyles.numeralLg, this.note});

  final int index;
  final String label;
  final String value;
  final TextStyle style;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final none = value == StatsTabView._none;
    final (head, tail) = splitNumeral(value);
    return GlassEntrance(
      index: index,
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              container: true,
              label: '$label: ${none ? 'not known yet' : value}',
              excludeSemantics: true,
              child: NumeralBlock(label: label, head: head, tail: tail, style: style),
            ),
            if (note != null) ...[
              const SizedBox(height: Gap.x3),
              Text(note!, style: TextStyles.bodySm),
            ],
          ],
        ),
      ),
    );
  }
}
