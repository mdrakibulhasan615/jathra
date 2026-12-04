// T-009: the real asset assets/geo/countries.v1.json (made by scripts/build_countries.mjs).
// Fails until the Builder creates it. Format: array of
// {iso3,name,continent,un_member,observer,territory,counts_by_default}.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/country_layer.dart' show iso3Of;

void main() {
  late List<Map<String, Object?>> rows;
  late Map<String, Map<String, Object?>> byId;

  setUpAll(() {
    final f = File('assets/geo/countries.v1.json');
    expect(f.existsSync(), isTrue, reason: 'assets/geo/countries.v1.json is missing');
    rows = (jsonDecode(f.readAsStringSync()) as List).cast<Map<String, Object?>>();
    byId = {for (final r in rows) r['iso3']! as String: r};
  });

  int count(String k) => rows.where((r) => r[k] == true).length;

  test('ids are unique, 3 letters', () {
    expect(byId.length, rows.length);
    expect(rows.every((r) => (r['iso3']! as String).length == 3), isTrue);
  });
  test('197 counts_by_default', () => expect(count('counts_by_default'), 197));
  test('193 un_member and 2 observer', () {
    expect(count('un_member'), 193);
    expect(count('observer'), 2);
    expect(byId['VAT']!['observer'], true);
    expect(byId['PSE']!['observer'], true);
  });
  test('Kosovo and Taiwan: counted, not UN, territory flag', () {
    for (final id in ['KOS', 'TWN']) {
      expect(byId[id]!['counts_by_default'], true, reason: id);
      expect(byId[id]!['un_member'], false, reason: id);
      expect(byId[id]!['territory'], true, reason: id);
    }
  });
  test('CYN SOL IOA ATC: territory, not counted by default', () {
    for (final id in ['CYN', 'SOL', 'IOA', 'ATC']) {
      expect(byId[id]!['territory'], true, reason: id);
      expect(byId[id]!['counts_by_default'], false, reason: id);
    }
  });
  test('Antarctica is not counted; XKX is never used', () {
    expect(byId['ATA']?['counts_by_default'], isNot(true));
    expect(byId.containsKey('XKX'), isFalse);
  });
  test('every row has a name and a continent', () {
    expect(
        rows.every((r) =>
            (r['name'] as String?)?.isNotEmpty == true && (r['continent'] as String?)?.isNotEmpty == true),
        isTrue);
  });
  test('continent counts of the 197: Cyprus is Europe, no Seven seas', () {
    final c = <String, int>{};
    for (final r in rows.where((r) => r['counts_by_default'] == true)) {
      c.update(r['continent']! as String, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(byId['CYP']!['continent'], 'Europe');
    expect(c, {'Asia': 48, 'Europe': 46, 'Africa': 54, 'North America': 23, 'South America': 12, 'Oceania': 14});
  });
  test('only 6 continents and Antarctica', () {
    expect(rows.map((r) => r['continent']).toSet(),
        {'Asia', 'Europe', 'Africa', 'North America', 'South America', 'Oceania', 'Antarctica'});
  });
  test('ids equal the iso3Of ids of NE 50m', () {
    final ne = jsonDecode(File('assets/m0/ne_50m_admin_0_countries.geojson').readAsStringSync())
        as Map<String, Object?>;
    final neIds = <String>{};
    for (final f in ne['features']! as List) {
      final id = iso3Of(((f as Map)['properties'] as Map).cast<String, Object?>());
      if (id != null) neIds.add(id);
    }
    expect(byId.keys.toSet(), neIds);
  });
}
