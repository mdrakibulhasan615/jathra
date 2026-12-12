import '../../data/db/app_db.dart';
import '../map/map_session.dart' show MapLook;
import '../map/peak_filter.dart';

/// App settings in the `meta` key/value table. No own table.
class SettingsService {
  SettingsService(this._db);

  final AppDb _db;

  Future<String?> _get(String key) async => (await (_db.select(
    _db.meta,
  )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _set(String key, String value) => _db
      .into(_db.meta)
      .insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));

  Future<bool> get includeTerritories async =>
      await _get('include_territories') == 'true';
  Future<void> setIncludeTerritories(bool v) =>
      _set('include_territories', '$v');

  /// Sends the current value, then each change. Missing row = false.
  Stream<bool> watchIncludeTerritories() =>
      (_db.select(_db.meta)..where((m) => m.key.equals('include_territories')))
          .watchSingleOrNull()
          .map((m) => m?.value == 'true');

  Future<bool> get quickPickDone async =>
      await _get('quick_pick_done') == 'true';
  Future<void> setQuickPickDone(bool v) => _set('quick_pick_done', '$v');

  /// Saved map look. Missing or unknown value = flat.
  Future<MapLook> get mapLook async {
    final v = await _get('map_look');
    return MapLook.values.firstWhere((l) => l.name == v, orElse: () => MapLook.flat);
  }

  Future<void> setMapLook(MapLook l) => _set('map_look', l.name);

  /// Saved peak pin choice (T-039). Missing or unknown value = all.
  Future<PeakFilter> get peakFilter async => PeakFilter.fromName(await _get('peak_filter'));

  Future<void> setPeakFilter(PeakFilter f) => _set('peak_filter', f.name);
}
