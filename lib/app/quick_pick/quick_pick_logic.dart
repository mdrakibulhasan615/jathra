import '../../data/data.dart';
import '../search/country_search.dart' show fold;

/// One country row in the quick pick.
typedef QuickPickRow = ({String iso3, String name});

/// One continent with its rows, both sorted A-Z.
typedef QuickPickSection = ({String continent, List<QuickPickRow> rows});

/// Counted countries only (no territories, no Antarctica), by continent A-Z, rows A-Z.
List<QuickPickSection> quickPickSections(List<Country> countries) {
  final by = <String, List<QuickPickRow>>{};
  for (final c in countries) {
    if (!c.countsByDefault) continue;
    (by[c.continent] ??= []).add((iso3: c.iso3, name: c.name));
  }
  return [
    for (final k in by.keys.toList()..sort())
      // Folded: "São Tomé" sorts with S, "eSwatini" with E.
      (continent: k, rows: by[k]!..sort((a, b) => fold(a.name).compareTo(fold(b.name)))),
  ];
}

/// Sets each picked country without a live mark to Been. Never overwrites a mark.
/// Returns the count added.
Future<int> applyQuickPick(PlacesRepository repo, Set<String> picked) async {
  var added = 0;
  for (final id in picked.toList()..sort()) {
    if (await repo.get(id) != null) continue;
    await repo.setStatus(id, PlaceStatus.been);
    added++;
  }
  return added;
}
