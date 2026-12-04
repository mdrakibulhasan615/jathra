import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// Stats tab, view only. Pass the `StatsText` fields; null shows "–" (no value yet).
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

  /// For example "6%".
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
    final c = AppColors.of(context);
    return AppScaffold(
      title: 'Stats',
      background: const Color(0x00000000), // the shell shows the dimmed map behind
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, size: Space.chipIconSize, color: c.error),
                  const SizedBox(width: Space.s8),
                  Expanded(
                    child: Text(error!, style: AppType.body.copyWith(color: c.text)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.s16),
          ],
          _Figure(
            key: const Key('stats-percent'),
            label: 'Of the world',
            value: percent ?? _none,
            big: true,
          ),
          const SizedBox(height: Space.s12),
          _Figure(
            key: const Key('stats-countries'),
            label: 'Countries',
            value: countries ?? _none,
          ),
          const SizedBox(height: Space.s12),
          _Figure(
            key: const Key('stats-continents'),
            label: 'Continents',
            value: continents ?? _none,
          ),
          if (onShare != null) ...[
            const SizedBox(height: Space.s24),
            AppButton(
              key: const Key('stats-share'),
              label: 'Share my map',
              icon: Icons.share_rounded,
              fullWidth: true,
              onPressed: onShare,
            ),
          ],
          const SizedBox(height: Space.s24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(Icons.info_outline_rounded, size: Space.chipIconSize, color: c.textMuted),
              ),
              const SizedBox(width: Space.s8),
              Expanded(
                child: Text(
                  'Been and Lived count. Wishlist does not. '
                  'Territories: ${includeTerritories ? 'on' : 'off'}. Change in Settings.',
                  style: AppType.body.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One figure. Read as one phrase by a screen reader: "Countries: 12 of 197".
class _Figure extends StatelessWidget {
  const _Figure({super.key, required this.label, required this.value, this.big = false});

  final String label;
  final String value;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final none = value == StatsTabView._none;
    return Semantics(
      container: true,
      label: '$label: ${none ? 'not known yet' : value}',
      excludeSemantics: true,
      child: AppCard(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppType.label.copyWith(color: c.textMuted)),
            const SizedBox(height: Space.s4),
            Text(
              value,
              style: (big ? AppType.display : AppType.title).copyWith(
                color: c.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
