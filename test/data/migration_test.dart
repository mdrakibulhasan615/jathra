// Schema migration tests (drift SchemaVerifier). After a schema change the Builder runs:
//  dart run drift_dev schema dump lib/data/db/app_db.dart drift_schemas/
//  dart run drift_dev schema generate drift_schemas/ test/data/generated/
// The generated test/data/generated/*.dart files are committed.
// T-033: schemaVersion 2 adds peaks, climbs, wishlist (+ rank/challenge storage); v1 data must survive.
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;
  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('fresh v2 schema matches the generated dump', () async {
    final conn = await verifier.startAt(2);
    final db = AppDb(conn);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 2);
  });

  test('v1 -> v2 upgrade validates and keeps places, area marks, meta', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(
        "INSERT INTO places (id, country_id, status, year, visit_count, notes, created_at, updated_at, dirty) "
        "VALUES ('place:MYS', 'MYS', 'been', 2020, 2, 'KL', 1000, 2000, 0)");
    schema.rawDatabase.execute(
        "INSERT INTO area_marks (id, area_id, country_id, status, updated_at, dirty) "
        "VALUES ('mark:a1', 'a1', 'MYS', 'lived', 3000, 1)");
    schema.rawDatabase.execute("INSERT INTO meta (key, value) VALUES ('schema_version', '1')");

    final db = AppDb(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 2);

    final p = (await db.select(db.places).get()).single;
    expect([p.id, p.status, p.year, p.visitCount, p.notes, p.dirty], ['place:MYS', PlaceStatus.been, 2020, 2, 'KL', false]);
    expect((await db.select(db.areaMarks).get()).single.areaId, 'a1');
    expect(await db.select(db.peaks).get(), isEmpty);
    expect(await db.select(db.climbs).get(), isEmpty);
    expect(await db.select(db.wishlist).get(), isEmpty);
  });
}
