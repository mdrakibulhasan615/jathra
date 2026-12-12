import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../place_status.dart';
import 'tables.dart';

part 'app_db.g.dart';

@DriftDatabase(tables: [Places, AreaMarks, Countries, Meta, Peaks, PeakRanks, Climbs, Wishlist])
class AppDb extends _$AppDb {
  AppDb(super.e);

  /// Pure Dart tests.
  AppDb.memory() : this(NativeDatabase.memory());

  AppDb.file(File f) : this(NativeDatabase(f));

  /// The app database on the phone.
  AppDb.device() : this(driftDatabase(name: 'summit_tracker'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await into(meta).insert(MetaCompanion.insert(key: 'schema_version', value: '2'));
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // T-033: peaks, ranks, climbs, wishlist. Old tables untouched.
            await m.createTable(peaks);
            await m.createTable(peakRanks);
            await m.createTable(climbs);
            await m.createTable(wishlist);
          }
          await into(meta).insertOnConflictUpdate(MetaCompanion.insert(key: 'schema_version', value: '$to'));
        },
      );
}
