import 'package:flutter/services.dart' show rootBundle;

import '../data/data.dart';
import 'settings/settings_service.dart';

const countriesAsset = 'assets/geo/countries.v1.json';

/// Services the app screens use. Made once by [bootstrap].
class AppServices {
  AppServices({
    required this.db,
    required this.repo,
    required this.guest,
    required this.settings,
    required this.countryNames,
  });

  final AppDb db;
  final PlacesRepository repo;
  final GuestService guest;
  final SettingsService settings;

  /// iso3 -> display name, from the countries table. The keys are the only valid tap codes.
  final Map<String, String> countryNames;
}

/// Opens the DB and fills the countries table (upsert: safe on each start).
/// On failure the DB is closed and the error goes to the caller (Try again).
Future<AppServices> bootstrap({
  AppDb Function() openDb = AppDb.device,
  Future<String> Function()? loadCountriesJson,
}) async {
  final db = openDb();
  try {
    final json =
        await (loadCountriesJson ??
            () => rootBundle.loadString(countriesAsset))();
    await CountriesRef.load(db, assetJson: json);
    final names = {
      for (final c in await db.select(db.countries).get()) c.iso3: c.name,
    };
    return AppServices(
      db: db,
      repo: DriftPlacesRepository(db),
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: names,
    );
  } catch (_) {
    await db.close().catchError((Object _) {});
    rethrow;
  }
}
