/// Country stats (GEO-04, GEO-05). `percent` is a fraction 0..1.
class Stats {
  const Stats({required this.countries, required this.total, required this.continents});

  /// Places with status been or lived that are inside the total.
  final int countries;
  final int total;
  final int continents;

  double get percent => total == 0 ? 0 : countries / total;
}

/// Display text for [Stats]. Pure. T-021 reuses it for the share image.
class StatsText {
  const StatsText({required this.countries, required this.percent, required this.continents});

  /// For example "12 of 197".
  final String countries;

  /// For example "6%". Never "0%" for a non-zero count, never "100%" below the total.
  final String percent;

  /// For example "3 of 6" (6 continents: Antarctica never counts).
  final String continents;

  static StatsText build(Stats s) {
    final p = s.percent;
    final percent = p <= 0
        ? '0%'
        : p < 0.01
        ? '<1%'
        : p >= 1
        ? '100%'
        : p > 0.99
        ? '99%'
        : '${(p * 100).round()}%';
    return StatsText(
      countries: '${s.countries} of ${s.total}',
      percent: percent,
      continents: '${s.continents} of 6',
    );
  }
}
