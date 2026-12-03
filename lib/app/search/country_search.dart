/// One search result: the id the page returns and the name it shows.
typedef CountryHit = ({String iso3, String name});

const _accents = 'àáâãäåçèéêëìíîïñòóôõöøùúûüýÿ';
const _plain = 'aaaaaaceeeeiiiinoooooouuuuyy';

/// Lower case with Latin accents removed, so "Cote" matches "Côte d'Ivoire".
String fold(String s) {
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = _accents.indexOf(ch);
    out.write(i < 0 ? ch : _plain[i]);
  }
  return out.toString();
}

/// Country names that contain [query] (case- and accent-insensitive, trimmed).
/// Prefix matches come first, then the rest; each group is A-Z. Empty query gives [].
List<CountryHit> searchCountries(Map<String, String> names, String query) {
  final q = fold(query.trim());
  if (q.isEmpty) return const [];
  final hits = [
    for (final MapEntry(key: iso3, value: name) in names.entries)
      if (fold(name).contains(q)) (iso3: iso3, name: name),
  ];
  int rank(CountryHit h) => fold(h.name).startsWith(q) ? 0 : 1;
  return hits..sort((a, b) {
    final r = rank(a) - rank(b);
    return r != 0 ? r : fold(a.name).compareTo(fold(b.name));
  });
}
