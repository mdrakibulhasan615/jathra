// T-009 schema v1 migration test (drift SchemaVerifier). Needs, from the Builder:
//  1. `AppDb(QueryExecutor)` default constructor, schemaVersion = 1
//  2. dart run drift_dev schema dump lib/data/db/app_db.dart drift_schemas/
//  3. dart run drift_dev schema generate drift_schemas/ test/data/generated/
// The generated test/data/generated/schema.dart is committed.
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;
  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('v1 schema matches the generated dump', () async {
    final conn = await verifier.startAt(1);
    final db = AppDb(conn);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 1);
  });
}
