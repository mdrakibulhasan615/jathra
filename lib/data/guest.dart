import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'db/app_db.dart';

/// Guest identity and the soft back-up prompt (D3, D4).
class GuestService {
  GuestService(this._db, {DateTime Function()? now}) : _now = now ?? (() => DateTime.now().toUtc());

  final AppDb _db;
  final DateTime Function() _now;

  Future<String?> _get(String key) async =>
      (await (_db.select(_db.meta)..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _set(String key, String value) =>
      _db.into(_db.meta).insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));

  /// UUID v4, made at the first call, kept in `meta`.
  Future<String> get guestId => _db.transaction(() async {
        final id = await _get('guest_id');
        if (id != null) return id;
        final fresh = const Uuid().v4();
        await _set('guest_id', fresh);
        return fresh;
      });

  /// Live places plus live area marks.
  Future<int> get entryCount async {
    final p = _db.places.id.count();
    final m = _db.areaMarks.id.count();
    final places = await (_db.selectOnly(_db.places)
          ..addColumns([p])
          ..where(_db.places.deletedAt.isNull()))
        .map((r) => r.read(p)!)
        .getSingle();
    final marks = await (_db.selectOnly(_db.areaMarks)
          ..addColumns([m])
          ..where(_db.areaMarks.deletedAt.isNull()))
        .map((r) => r.read(m)!)
        .getSingle();
    return places + marks;
  }

  Future<bool> shouldPromptBackup({required bool signedIn}) async {
    if (signedIn) return false;
    final at = int.tryParse(await _get('entries_at_dismiss') ?? '') ?? 0;
    return await entryCount >= (at + 10 > 10 ? at + 10 : 10);
  }

  Future<void> dismissBackupPrompt() async {
    await _set('entries_at_dismiss', '${await entryCount}');
    await _set('backup_prompt_dismissed_at', _now().toIso8601String());
  }
}
