import 'package:drift/drift.dart';

import '../place_status.dart';

/// Status stored as its enum name. Unknown text (newer app version) reads as unmarked.
class PlaceStatusConverter extends TypeConverter<PlaceStatus, String> {
  const PlaceStatusConverter();
  @override
  PlaceStatus fromSql(String fromDb) =>
      PlaceStatus.values.firstWhere((s) => s.name == fromDb, orElse: () => PlaceStatus.unmarked);
  @override
  String toSql(PlaceStatus value) => value.name;
}

/// UTC time stored as epoch milliseconds (drift default is seconds).
class UtcMsConverter extends TypeConverter<DateTime, int> {
  const UtcMsConverter();
  @override
  DateTime fromSql(int fromDb) => DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);
  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

class Places extends Table {
  TextColumn get id => text()(); // place:<iso3>
  TextColumn get countryId => text()();
  TextColumn get status => text().map(const PlaceStatusConverter())();
  IntColumn get year => integer().nullable()();
  IntColumn get visitCount => integer().withDefault(const Constant(1))();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcMsConverter())();
  IntColumn get updatedAt => integer().map(const UtcMsConverter())();
  IntColumn get deletedAt => integer().map(const UtcMsConverter()).nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  @override
  Set<Column> get primaryKey => {id};
}

class AreaMarks extends Table {
  TextColumn get id => text()(); // mark:<area_id>
  TextColumn get areaId => text()();
  TextColumn get countryId => text()();
  TextColumn get status => text().map(const PlaceStatusConverter())();
  IntColumn get updatedAt => integer().map(const UtcMsConverter())();
  IntColumn get deletedAt => integer().map(const UtcMsConverter()).nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  @override
  Set<Column> get primaryKey => {id};
}

/// Static reference, filled from the bundled asset. Not synced.
class Countries extends Table {
  TextColumn get iso3 => text()();
  TextColumn get name => text()();
  TextColumn get continent => text()();
  BoolColumn get unMember => boolean()();
  BoolColumn get observer => boolean()();
  BoolColumn get territory => boolean()();
  BoolColumn get countsByDefault => boolean()();
  @override
  Set<Column> get primaryKey => {iso3};
}

@DataClassName('MetaEntry')
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

/// Static reference from assets/geo/peaks.vN.json (T-033). Not synced. Rows are never deleted.
class Peaks extends Table {
  TextColumn get id => text()(); // peak:<QID>
  TextColumn get name => text()();
  IntColumn get height => integer()();
  IntColumn get prominence => integer().nullable()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  TextColumn get range => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Precomputed rank of a peak in one scope: `world`, `continent:<name>`, `country:<ISO3>`. Not synced.
class PeakRanks extends Table {
  TextColumn get peakId => text()();
  TextColumn get scope => text()();
  IntColumn get rank => integer()();
  @override
  Set<Column> get primaryKey => {peakId, scope};
}

class Climbs extends Table {
  TextColumn get id => text()(); // uuid v4
  TextColumn get peakId => text()();
  IntColumn get year => integer()();
  IntColumn get month => integer().nullable()();
  IntColumn get day => integer().nullable()();
  TextColumn get route => text().nullable()();
  TextColumn get partners => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcMsConverter())();
  IntColumn get updatedAt => integer().map(const UtcMsConverter())();
  IntColumn get deletedAt => integer().map(const UtcMsConverter()).nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WishlistEntry')
class Wishlist extends Table {
  TextColumn get peakId => text()();
  IntColumn get createdAt => integer().map(const UtcMsConverter())();
  IntColumn get updatedAt => integer().map(const UtcMsConverter())();
  IntColumn get deletedAt => integer().map(const UtcMsConverter()).nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  @override
  Set<Column> get primaryKey => {peakId};
}
