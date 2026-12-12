import 'dart:convert';

import 'package:drift/drift.dart';

import 'db/app_db.dart';

/// Fills the static peaks + peak_ranks tables from the bundled asset (T-033, D-004).
/// Challenge lists are kept as the asset JSON in Meta 'peaks_challenges'.
class PeaksRef {
  static const versionKey = 'peaks_version';
  static const challengesKey = 'peaks_challenges';

  /// Loads only when the asset version is higher than the stored one. Upserts peaks and replaces
  /// the rank rows of every peak in the asset; never deletes a peak, never touches climbs or wishlist.
  /// Throws [FormatException] on a bad asset (nothing is written). Returns true when it loaded.
  // shortcut: decodes the full ~1 MB asset on each start to read its version; split the version out if start time hurts.
  static Future<bool> load(AppDb db, {required String assetJson}) async {
    final (version, challenges, peaks, ranks) = _parse(assetJson);
    final stored = await (db.select(db.meta)..where((m) => m.key.equals(versionKey))).getSingleOrNull();
    if (version <= (int.tryParse(stored?.value ?? '') ?? 0)) return false;
    await db.transaction(() async {
      await (db.delete(db.peakRanks)..where((r) => r.peakId.isIn([for (final p in peaks) p.id.value]))).go();
      await db.batch((b) {
        b.insertAllOnConflictUpdate(db.peaks, peaks);
        b.insertAll(db.peakRanks, ranks);
        b.insertAllOnConflictUpdate(db.meta, [
          MetaCompanion.insert(key: challengesKey, value: jsonEncode(challenges)),
          MetaCompanion.insert(key: versionKey, value: '$version'),
        ]);
      });
    });
    return true;
  }

  static (int, Map<String, Object?>, List<PeaksCompanion>, List<PeakRanksCompanion>) _parse(String assetJson) {
    try {
      final root = jsonDecode(assetJson) as Map<String, Object?>;
      final version = root['version']! as int;
      final challenges = root['challenges']! as Map<String, Object?>;
      final peaks = <PeaksCompanion>[];
      final ranks = <PeakRanksCompanion>[];
      for (final p in (root['peaks']! as List).cast<Map<String, Object?>>()) {
        final id = p['id']! as String;
        if (!id.startsWith('peak:')) throw FormatException('peaks asset: bad id $id');
        peaks.add(PeaksCompanion.insert(
          id: id,
          name: p['name']! as String,
          height: p['height']! as int,
          prominence: Value(p['prominence'] as int?),
          lat: (p['lat']! as num).toDouble(),
          lon: (p['lon']! as num).toDouble(),
          range: Value(p['range'] as String?),
        ));
        final r = p['rank']! as Map<String, Object?>;
        PeakRanksCompanion row(String scope, Object? rank) => PeakRanksCompanion.insert(peakId: id, scope: scope, rank: rank! as int);
        ranks.add(row('world', r['world']));
        for (final e in (r['continent']! as Map<String, Object?>).entries) {
          ranks.add(row('continent:${e.key}', e.value));
        }
        for (final e in (r['country']! as Map<String, Object?>).entries) {
          ranks.add(row('country:${e.key}', e.value));
        }
      }
      return (version, challenges, peaks, ranks);
    } on FormatException {
      rethrow;
    } catch (_) {
      // TypeError / null check from a wrong shape: report as a bad asset.
      throw const FormatException('peaks asset: unexpected JSON shape');
    }
  }
}
