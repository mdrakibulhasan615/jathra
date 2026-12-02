// Shared helpers for T-009 tests.
// Assumed API (package:summit_tracker/data/data.dart):
//  AppDb.memory(), AppDb.file(File), AppDb(QueryExecutor), db.close(), db.places, db.areaMarks, db.countries
//  Place {id, countryId, status(PlaceStatus), year, visitCount, notes, createdAt, updatedAt(DateTime), deletedAt(DateTime?), dirty(bool)}
//  AreaMark {id, areaId, countryId, status, updatedAt, deletedAt, dirty}
//  CountriesRef.load(AppDb, {required String assetJson}) : Future<void>. JSON = array of
//   {iso3,name,continent,un_member,observer,territory,counts_by_default}.
//  Stats {int countries,total,continents; double percent (fraction 0..1)}
import 'dart:convert';
import 'dart:io';

import 'package:summit_tracker/data/data.dart';

/// Clock that moves 1 second per call, so updated_at is strictly increasing.
DateTime Function() fakeClock([DateTime? start]) {
  var t = (start ?? DateTime.utc(2026, 1, 1)).subtract(const Duration(seconds: 1));
  return () => t = t.add(const Duration(seconds: 1));
}

String smallFixture() => File('test/fixtures/data/countries_small.json').readAsStringSync();

/// 197 default countries (193 UN + VAT + PSE + TWN + KOS), 4 territories, 1 Antarctica.
String fullFixture() {
  const continents = ['Asia', 'Europe', 'Africa', 'North America', 'South America', 'Oceania'];
  Map<String, Object?> row(String id, String c,
          {bool un = false, bool obs = false, bool terr = false, bool def = false}) =>
      {
        'iso3': id,
        'name': id,
        'continent': c,
        'un_member': un,
        'observer': obs,
        'territory': terr,
        'counts_by_default': def,
      };
  final rows = <Map<String, Object?>>[
    for (var i = 0; i < 193; i++) row('u${i.toString().padLeft(3, '0')}', continents[i % 6], un: true, def: true),
    row('VAT', 'Europe', obs: true, def: true),
    row('PSE', 'Asia', obs: true, def: true),
    row('TWN', 'Asia', terr: true, def: true),
    row('KOS', 'Europe', terr: true, def: true),
    row('CYN', 'Asia', terr: true),
    row('SOL', 'Africa', terr: true),
    row('IOA', 'Asia', terr: true),
    row('ATC', 'Oceania', terr: true),
    row('ATA', 'Antarctica'),
  ];
  return jsonEncode(rows);
}

Future<AppDb> memDb({String? countries}) async {
  final db = AppDb.memory();
  if (countries != null) await CountriesRef.load(db, assetJson: countries);
  return db;
}
