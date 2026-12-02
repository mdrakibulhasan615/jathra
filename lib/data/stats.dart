/// Country stats (GEO-04, GEO-05). `percent` is a fraction 0..1.
class Stats {
  const Stats({required this.countries, required this.total, required this.continents});

  /// Places with status been or lived that are inside the total.
  final int countries;
  final int total;
  final int continents;

  double get percent => total == 0 ? 0 : countries / total;
}
