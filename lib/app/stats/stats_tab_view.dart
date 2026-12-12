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
    this.summits,
    this.climbs,
    this.highest,
    this.highestName,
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

  /// Distinct climbed peaks, for example "7". Null: not loaded.
  final String? summits;

  /// Total climbs, for example "12". Null: not loaded.
  final String? climbs;

  /// Height of the highest climbed peak, for example "4,806 m". Null: none or not loaded.
  final String? highest;

  /// Name of the highest climbed peak. Null: omitted.
  final String? highestName;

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
    final summitsCard = _Figure(key: const Key('stats-summits'), index: 3, label: 'Summits climbed', value: summits ?? _none);
    final climbsCard = _Figure(key: const Key('stats-climbs'), index: 4, label: 'Total climbs', value: climbs ?? _none);
    final highestCard = _Figure(
      key: const Key('stats-highest'),
      index: 5,
      label: 'Highest summit',
      value: highest ?? _none,
      note: highest != null ? highestName : (summits != null ? 'Climb a peak to see it here.' : null),
      semanticValue: highest != null && highestName != null ? '$highestName, $highest' : null,
    );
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
          const SizedBox(height: Gap.x3),
          if (wide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: summitsCard),
                  const SizedBox(width: Gap.x3),
                  Expanded(child: climbsCard),
                ],
              ),
            )
          else ...[
            summitsCard,
            const SizedBox(height: Gap.x3),
            climbsCard,
          ],
          const SizedBox(height: Gap.x3),
          highestCard,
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
  const _Figure({super.key, required this.index, required this.label, required this.value, this.style = TextStyles.numeralLg, this.note, this.semanticValue});

  final int index;
  final String label;
  final String value;
  final TextStyle style;
  final String? note;

  /// Spoken instead of [value] (the highest card: "Mont Blanc, 4,806 m"). The note then stays out of semantics.
  final String? semanticValue;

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
              label: '$label: ${none ? 'not known yet' : semanticValue ?? value}',
              excludeSemantics: true,
              child: NumeralBlock(label: label, head: head, tail: tail, style: style),
            ),
            if (note != null) ...[
              const SizedBox(height: Gap.x3),
              ExcludeSemantics(
                excluding: semanticValue != null,
                child: Text(note!, style: TextStyles.bodySm, maxLines: semanticValue != null ? 2 : null, overflow: semanticValue != null ? TextOverflow.ellipsis : null),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
