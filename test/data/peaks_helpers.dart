// T-033 shared fixtures (no main). API contract: see header of peaks_repository_test.dart.
import 'dart:convert';

Map<String, Object?> _peak(
  String id,
  String name,
  int height, {
  int? prom,
  String cont = 'Asia',
  List<String> countries = const ['NPL'],
  String? range,
  required int world,
  required int contRank,
  Map<String, int>? countryRanks,
  List<String> challenges = const [],
}) =>
    {
      'id': id,
      'name': name,
      'height': height,
      'prominence': prom,
      'lat': 10.0,
      'lon': 20.0,
      'countries': countries,
      'continents': [cont],
      'range': range,
      'source': 'wikidata',
      'rank': {
        'world': world,
        'continent': {cont: contRank},
        'country': countryRanks ?? {for (final c in countries) c: contRank},
      },
      'challenges': challenges,
      'highPointOf': <String>[],
    };

const pA = 'peak:QA', pB = 'peak:QB', pC = 'peak:QC', pD = 'peak:QD', pE = 'peak:QE';
const pF = 'peak:QF', pK = 'peak:QK', pM = 'peak:QM', pN = 'peak:QN';

/// World order: A(1), C(2, prom 2000), B(2, prom 1000), D(4, Delta), E(4, Echo), F(6), K(7), M(8).
List<Map<String, Object?>> _peaksV1({int aHeight = 8000}) => [
      _peak(pA, 'Alpha', aHeight, prom: 3000, range: 'Himal', world: 1, contRank: 1),
      _peak(pB, 'Bravo', 7000,
          prom: 1000, range: 'Himal', countries: ['NPL', 'CHN'], world: 2, contRank: 2, countryRanks: {'NPL': 2, 'CHN': 1}),
      _peak(pC, 'Charlie', 7000, prom: 2000, range: 'Other', world: 2, contRank: 2),
      _peak(pD, 'Delta', 6000, prom: 500, cont: 'Europe', countries: ['CHE'], world: 4, contRank: 1),
      _peak(pE, 'Echo', 6000, prom: 500, cont: 'Europe', countries: ['CHE'], world: 4, contRank: 1),
      _peak(pF, 'Mount Foxtrot', 3000, prom: 100, cont: 'Europe', countries: ['CHE'], world: 6, contRank: 3),
      _peak(pK, 'Kilo', 2228, prom: 2228, cont: 'Oceania', countries: ['AUS'], world: 7, contRank: 1),
      _peak(pM, 'Mike', 2100, cont: 'Oceania', countries: ['IDN'], world: 8, contRank: 2, countryRanks: {'IDN': 1}),
    ];

Map<String, Object?> _challenges() => {
      '8000': [pA],
      'hp': {'NPL': pA, 'CHN': pA, 'CHE': pD},
      'seven': {
        'bass': [pA, pB, pC, pD, pE, pF, pK],
        'messner': [pA, pB, pC, pD, pE, pF, pM],
      },
      'my10': <String>[],
    };

String peaksFixtureV1() => jsonEncode({'version': 1, 'challenges': _challenges(), 'peaks': _peaksV1()});

/// Version 2: Alpha height 8001, Mount Foxtrot removed from the asset, new peak N.
String peaksFixtureV2() {
  final peaks = _peaksV1(aHeight: 8001)..removeWhere((p) => p['id'] == pF);
  peaks.add(_peak(pN, 'November', 1000, cont: 'Africa', countries: ['KEN'], world: 9, contRank: 1));
  return jsonEncode({'version': 2, 'challenges': _challenges(), 'peaks': peaks});
}

/// Same version 1 but changed data: must be ignored (version not higher).
String peaksFixtureV1Changed() =>
    jsonEncode({'version': 1, 'challenges': _challenges(), 'peaks': _peaksV1(aHeight: 1)});
