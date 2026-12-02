import 'db/app_db.dart';
import 'place_status.dart';
import 'stats.dart';

/// Result of `remapAreaIds`. The lists hold old area ids.
class RemapResult {
  const RemapResult({this.remapped = 0, this.skippedTargetExists = const [], this.skippedMissing = const []});
  final int remapped;
  final List<String> skippedTargetExists;
  final List<String> skippedMissing;
}

abstract interface class PlacesRepository {
  Future<void> setStatus(String countryId, PlaceStatus s, {int? year, int? visits, String? notes});
  Future<void> clear(String countryId);

  /// The live row of one country, or null (none, or deleted).
  Future<Place?> get(String countryId);
  Future<List<Place>> list();
  Stream<Map<String, PlaceStatus>> watchStatuses();
  Stream<Stats> watchStats({bool includeTerritories = false});

  Future<void> setAreaStatus(String areaId, String countryId, PlaceStatus s);
  Future<void> clearArea(String areaId);
  Stream<Map<String, PlaceStatus>> watchAreaStatuses(String countryId);
  Future<RemapResult> remapAreaIds(Map<String, String> legacyToNew);

  Future<String> exportJson();
  Future<void> deleteAll();

  /// Rows to upload (deleted rows too).
  Future<List<Place>> dirtyRows();

  /// Area marks to upload (deleted ones too), ordered by `updated_at` then id.
  Future<List<AreaMark>> dirtyAreaMarks();

  /// Clears `dirty` for places and area marks in [ids] with `updated_at <= upTo`.
  Future<void> markSynced(List<String> ids, DateTime upTo);
}
