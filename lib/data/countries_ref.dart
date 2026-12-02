import 'dart:convert';

import 'db/app_db.dart';

/// Fills the static `countries` table from the bundled asset JSON. Safe to call again.
class CountriesRef {
  static Future<void> load(AppDb db, {required String assetJson}) async {
    final rows = jsonDecode(assetJson);
    if (rows is! List) throw const FormatException('countries asset: expected a JSON array');
    final companions = [
      for (final r in rows.cast<Map<String, Object?>>())
        CountriesCompanion.insert(
          iso3: r['iso3']! as String,
          name: r['name']! as String,
          continent: r['continent']! as String,
          unMember: r['un_member']! as bool,
          observer: r['observer']! as bool,
          territory: r['territory']! as bool,
          countsByDefault: r['counts_by_default']! as bool,
        ),
    ];
    await db.batch((b) => b.insertAllOnConflictUpdate(db.countries, companions));
  }
}
