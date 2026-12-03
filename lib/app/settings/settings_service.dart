import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../data/db/app_db.dart';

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

  /// Unknown or missing value = system.
  Future<ThemeMode> get themeMode async =>
      ThemeMode.values.asNameMap()[await _get('theme_mode')] ??
      ThemeMode.system;
  Future<void> setThemeMode(ThemeMode m) => _set('theme_mode', m.name);
}
