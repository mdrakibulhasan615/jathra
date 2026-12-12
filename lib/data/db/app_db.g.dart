// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_db.dart';

// ignore_for_file: type=lint
class $PlacesTable extends Places with TableInfo<$PlacesTable, Place> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryIdMeta = const VerificationMeta(
    'countryId',
  );
  @override
  late final GeneratedColumn<String> countryId = GeneratedColumn<String>(
    'country_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlaceStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PlaceStatus>($PlacesTable.$converterstatus);
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _visitCountMeta = const VerificationMeta(
    'visitCount',
  );
  @override
  late final GeneratedColumn<int> visitCount = GeneratedColumn<int>(
    'visit_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlacesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlacesTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PlacesTable.$converterdeletedAtn);
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    countryId,
    status,
    year,
    visitCount,
    notes,
    createdAt,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'places';
  @override
  VerificationContext validateIntegrity(
    Insertable<Place> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('country_id')) {
      context.handle(
        _countryIdMeta,
        countryId.isAcceptableOrUnknown(data['country_id']!, _countryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_countryIdMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('visit_count')) {
      context.handle(
        _visitCountMeta,
        visitCount.isAcceptableOrUnknown(data['visit_count']!, _visitCountMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Place map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Place(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      countryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_id'],
      )!,
      status: $PlacesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      visitCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}visit_count'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: $PlacesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $PlacesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $PlacesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $PlacesTable createAlias(String alias) {
    return $PlacesTable(attachedDatabase, alias);
  }

  static TypeConverter<PlaceStatus, String> $converterstatus =
      const PlaceStatusConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class Place extends DataClass implements Insertable<Place> {
  final String id;
  final String countryId;
  final PlaceStatus status;
  final int? year;
  final int visitCount;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const Place({
    required this.id,
    required this.countryId,
    required this.status,
    this.year,
    required this.visitCount,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['country_id'] = Variable<String>(countryId);
    {
      map['status'] = Variable<String>(
        $PlacesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    map['visit_count'] = Variable<int>(visitCount);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    {
      map['created_at'] = Variable<int>(
        $PlacesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $PlacesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PlacesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  PlacesCompanion toCompanion(bool nullToAbsent) {
    return PlacesCompanion(
      id: Value(id),
      countryId: Value(countryId),
      status: Value(status),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      visitCount: Value(visitCount),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory Place.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Place(
      id: serializer.fromJson<String>(json['id']),
      countryId: serializer.fromJson<String>(json['countryId']),
      status: serializer.fromJson<PlaceStatus>(json['status']),
      year: serializer.fromJson<int?>(json['year']),
      visitCount: serializer.fromJson<int>(json['visitCount']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'countryId': serializer.toJson<String>(countryId),
      'status': serializer.toJson<PlaceStatus>(status),
      'year': serializer.toJson<int?>(year),
      'visitCount': serializer.toJson<int>(visitCount),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  Place copyWith({
    String? id,
    String? countryId,
    PlaceStatus? status,
    Value<int?> year = const Value.absent(),
    int? visitCount,
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => Place(
    id: id ?? this.id,
    countryId: countryId ?? this.countryId,
    status: status ?? this.status,
    year: year.present ? year.value : this.year,
    visitCount: visitCount ?? this.visitCount,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  Place copyWithCompanion(PlacesCompanion data) {
    return Place(
      id: data.id.present ? data.id.value : this.id,
      countryId: data.countryId.present ? data.countryId.value : this.countryId,
      status: data.status.present ? data.status.value : this.status,
      year: data.year.present ? data.year.value : this.year,
      visitCount: data.visitCount.present
          ? data.visitCount.value
          : this.visitCount,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Place(')
          ..write('id: $id, ')
          ..write('countryId: $countryId, ')
          ..write('status: $status, ')
          ..write('year: $year, ')
          ..write('visitCount: $visitCount, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    countryId,
    status,
    year,
    visitCount,
    notes,
    createdAt,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Place &&
          other.id == this.id &&
          other.countryId == this.countryId &&
          other.status == this.status &&
          other.year == this.year &&
          other.visitCount == this.visitCount &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class PlacesCompanion extends UpdateCompanion<Place> {
  final Value<String> id;
  final Value<String> countryId;
  final Value<PlaceStatus> status;
  final Value<int?> year;
  final Value<int> visitCount;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const PlacesCompanion({
    this.id = const Value.absent(),
    this.countryId = const Value.absent(),
    this.status = const Value.absent(),
    this.year = const Value.absent(),
    this.visitCount = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlacesCompanion.insert({
    required String id,
    required String countryId,
    required PlaceStatus status,
    this.year = const Value.absent(),
    this.visitCount = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       countryId = Value(countryId),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Place> custom({
    Expression<String>? id,
    Expression<String>? countryId,
    Expression<String>? status,
    Expression<int>? year,
    Expression<int>? visitCount,
    Expression<String>? notes,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (countryId != null) 'country_id': countryId,
      if (status != null) 'status': status,
      if (year != null) 'year': year,
      if (visitCount != null) 'visit_count': visitCount,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlacesCompanion copyWith({
    Value<String>? id,
    Value<String>? countryId,
    Value<PlaceStatus>? status,
    Value<int?>? year,
    Value<int>? visitCount,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return PlacesCompanion(
      id: id ?? this.id,
      countryId: countryId ?? this.countryId,
      status: status ?? this.status,
      year: year ?? this.year,
      visitCount: visitCount ?? this.visitCount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (countryId.present) {
      map['country_id'] = Variable<String>(countryId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $PlacesTable.$converterstatus.toSql(status.value),
      );
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (visitCount.present) {
      map['visit_count'] = Variable<int>(visitCount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $PlacesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PlacesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PlacesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacesCompanion(')
          ..write('id: $id, ')
          ..write('countryId: $countryId, ')
          ..write('status: $status, ')
          ..write('year: $year, ')
          ..write('visitCount: $visitCount, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AreaMarksTable extends AreaMarks
    with TableInfo<$AreaMarksTable, AreaMark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AreaMarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _areaIdMeta = const VerificationMeta('areaId');
  @override
  late final GeneratedColumn<String> areaId = GeneratedColumn<String>(
    'area_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryIdMeta = const VerificationMeta(
    'countryId',
  );
  @override
  late final GeneratedColumn<String> countryId = GeneratedColumn<String>(
    'country_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlaceStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PlaceStatus>($AreaMarksTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($AreaMarksTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($AreaMarksTable.$converterdeletedAtn);
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    areaId,
    countryId,
    status,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'area_marks';
  @override
  VerificationContext validateIntegrity(
    Insertable<AreaMark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('area_id')) {
      context.handle(
        _areaIdMeta,
        areaId.isAcceptableOrUnknown(data['area_id']!, _areaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_areaIdMeta);
    }
    if (data.containsKey('country_id')) {
      context.handle(
        _countryIdMeta,
        countryId.isAcceptableOrUnknown(data['country_id']!, _countryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_countryIdMeta);
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AreaMark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AreaMark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      areaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}area_id'],
      )!,
      countryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_id'],
      )!,
      status: $AreaMarksTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      updatedAt: $AreaMarksTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $AreaMarksTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $AreaMarksTable createAlias(String alias) {
    return $AreaMarksTable(attachedDatabase, alias);
  }

  static TypeConverter<PlaceStatus, String> $converterstatus =
      const PlaceStatusConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class AreaMark extends DataClass implements Insertable<AreaMark> {
  final String id;
  final String areaId;
  final String countryId;
  final PlaceStatus status;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const AreaMark({
    required this.id,
    required this.areaId,
    required this.countryId,
    required this.status,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['area_id'] = Variable<String>(areaId);
    map['country_id'] = Variable<String>(countryId);
    {
      map['status'] = Variable<String>(
        $AreaMarksTable.$converterstatus.toSql(status),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $AreaMarksTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $AreaMarksTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  AreaMarksCompanion toCompanion(bool nullToAbsent) {
    return AreaMarksCompanion(
      id: Value(id),
      areaId: Value(areaId),
      countryId: Value(countryId),
      status: Value(status),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory AreaMark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AreaMark(
      id: serializer.fromJson<String>(json['id']),
      areaId: serializer.fromJson<String>(json['areaId']),
      countryId: serializer.fromJson<String>(json['countryId']),
      status: serializer.fromJson<PlaceStatus>(json['status']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'areaId': serializer.toJson<String>(areaId),
      'countryId': serializer.toJson<String>(countryId),
      'status': serializer.toJson<PlaceStatus>(status),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  AreaMark copyWith({
    String? id,
    String? areaId,
    String? countryId,
    PlaceStatus? status,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => AreaMark(
    id: id ?? this.id,
    areaId: areaId ?? this.areaId,
    countryId: countryId ?? this.countryId,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  AreaMark copyWithCompanion(AreaMarksCompanion data) {
    return AreaMark(
      id: data.id.present ? data.id.value : this.id,
      areaId: data.areaId.present ? data.areaId.value : this.areaId,
      countryId: data.countryId.present ? data.countryId.value : this.countryId,
      status: data.status.present ? data.status.value : this.status,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AreaMark(')
          ..write('id: $id, ')
          ..write('areaId: $areaId, ')
          ..write('countryId: $countryId, ')
          ..write('status: $status, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, areaId, countryId, status, updatedAt, deletedAt, dirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AreaMark &&
          other.id == this.id &&
          other.areaId == this.areaId &&
          other.countryId == this.countryId &&
          other.status == this.status &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class AreaMarksCompanion extends UpdateCompanion<AreaMark> {
  final Value<String> id;
  final Value<String> areaId;
  final Value<String> countryId;
  final Value<PlaceStatus> status;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const AreaMarksCompanion({
    this.id = const Value.absent(),
    this.areaId = const Value.absent(),
    this.countryId = const Value.absent(),
    this.status = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AreaMarksCompanion.insert({
    required String id,
    required String areaId,
    required String countryId,
    required PlaceStatus status,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       areaId = Value(areaId),
       countryId = Value(countryId),
       status = Value(status),
       updatedAt = Value(updatedAt);
  static Insertable<AreaMark> custom({
    Expression<String>? id,
    Expression<String>? areaId,
    Expression<String>? countryId,
    Expression<String>? status,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (areaId != null) 'area_id': areaId,
      if (countryId != null) 'country_id': countryId,
      if (status != null) 'status': status,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AreaMarksCompanion copyWith({
    Value<String>? id,
    Value<String>? areaId,
    Value<String>? countryId,
    Value<PlaceStatus>? status,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return AreaMarksCompanion(
      id: id ?? this.id,
      areaId: areaId ?? this.areaId,
      countryId: countryId ?? this.countryId,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (areaId.present) {
      map['area_id'] = Variable<String>(areaId.value);
    }
    if (countryId.present) {
      map['country_id'] = Variable<String>(countryId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $AreaMarksTable.$converterstatus.toSql(status.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $AreaMarksTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $AreaMarksTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AreaMarksCompanion(')
          ..write('id: $id, ')
          ..write('areaId: $areaId, ')
          ..write('countryId: $countryId, ')
          ..write('status: $status, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CountriesTable extends Countries
    with TableInfo<$CountriesTable, Country> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CountriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _iso3Meta = const VerificationMeta('iso3');
  @override
  late final GeneratedColumn<String> iso3 = GeneratedColumn<String>(
    'iso3',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _continentMeta = const VerificationMeta(
    'continent',
  );
  @override
  late final GeneratedColumn<String> continent = GeneratedColumn<String>(
    'continent',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unMemberMeta = const VerificationMeta(
    'unMember',
  );
  @override
  late final GeneratedColumn<bool> unMember = GeneratedColumn<bool>(
    'un_member',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("un_member" IN (0, 1))',
    ),
  );
  static const VerificationMeta _observerMeta = const VerificationMeta(
    'observer',
  );
  @override
  late final GeneratedColumn<bool> observer = GeneratedColumn<bool>(
    'observer',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("observer" IN (0, 1))',
    ),
  );
  static const VerificationMeta _territoryMeta = const VerificationMeta(
    'territory',
  );
  @override
  late final GeneratedColumn<bool> territory = GeneratedColumn<bool>(
    'territory',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("territory" IN (0, 1))',
    ),
  );
  static const VerificationMeta _countsByDefaultMeta = const VerificationMeta(
    'countsByDefault',
  );
  @override
  late final GeneratedColumn<bool> countsByDefault = GeneratedColumn<bool>(
    'counts_by_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("counts_by_default" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    iso3,
    name,
    continent,
    unMember,
    observer,
    territory,
    countsByDefault,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'countries';
  @override
  VerificationContext validateIntegrity(
    Insertable<Country> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('iso3')) {
      context.handle(
        _iso3Meta,
        iso3.isAcceptableOrUnknown(data['iso3']!, _iso3Meta),
      );
    } else if (isInserting) {
      context.missing(_iso3Meta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('continent')) {
      context.handle(
        _continentMeta,
        continent.isAcceptableOrUnknown(data['continent']!, _continentMeta),
      );
    } else if (isInserting) {
      context.missing(_continentMeta);
    }
    if (data.containsKey('un_member')) {
      context.handle(
        _unMemberMeta,
        unMember.isAcceptableOrUnknown(data['un_member']!, _unMemberMeta),
      );
    } else if (isInserting) {
      context.missing(_unMemberMeta);
    }
    if (data.containsKey('observer')) {
      context.handle(
        _observerMeta,
        observer.isAcceptableOrUnknown(data['observer']!, _observerMeta),
      );
    } else if (isInserting) {
      context.missing(_observerMeta);
    }
    if (data.containsKey('territory')) {
      context.handle(
        _territoryMeta,
        territory.isAcceptableOrUnknown(data['territory']!, _territoryMeta),
      );
    } else if (isInserting) {
      context.missing(_territoryMeta);
    }
    if (data.containsKey('counts_by_default')) {
      context.handle(
        _countsByDefaultMeta,
        countsByDefault.isAcceptableOrUnknown(
          data['counts_by_default']!,
          _countsByDefaultMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countsByDefaultMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {iso3};
  @override
  Country map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Country(
      iso3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}iso3'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      continent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}continent'],
      )!,
      unMember: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}un_member'],
      )!,
      observer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}observer'],
      )!,
      territory: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}territory'],
      )!,
      countsByDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}counts_by_default'],
      )!,
    );
  }

  @override
  $CountriesTable createAlias(String alias) {
    return $CountriesTable(attachedDatabase, alias);
  }
}

class Country extends DataClass implements Insertable<Country> {
  final String iso3;
  final String name;
  final String continent;
  final bool unMember;
  final bool observer;
  final bool territory;
  final bool countsByDefault;
  const Country({
    required this.iso3,
    required this.name,
    required this.continent,
    required this.unMember,
    required this.observer,
    required this.territory,
    required this.countsByDefault,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['iso3'] = Variable<String>(iso3);
    map['name'] = Variable<String>(name);
    map['continent'] = Variable<String>(continent);
    map['un_member'] = Variable<bool>(unMember);
    map['observer'] = Variable<bool>(observer);
    map['territory'] = Variable<bool>(territory);
    map['counts_by_default'] = Variable<bool>(countsByDefault);
    return map;
  }

  CountriesCompanion toCompanion(bool nullToAbsent) {
    return CountriesCompanion(
      iso3: Value(iso3),
      name: Value(name),
      continent: Value(continent),
      unMember: Value(unMember),
      observer: Value(observer),
      territory: Value(territory),
      countsByDefault: Value(countsByDefault),
    );
  }

  factory Country.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Country(
      iso3: serializer.fromJson<String>(json['iso3']),
      name: serializer.fromJson<String>(json['name']),
      continent: serializer.fromJson<String>(json['continent']),
      unMember: serializer.fromJson<bool>(json['unMember']),
      observer: serializer.fromJson<bool>(json['observer']),
      territory: serializer.fromJson<bool>(json['territory']),
      countsByDefault: serializer.fromJson<bool>(json['countsByDefault']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'iso3': serializer.toJson<String>(iso3),
      'name': serializer.toJson<String>(name),
      'continent': serializer.toJson<String>(continent),
      'unMember': serializer.toJson<bool>(unMember),
      'observer': serializer.toJson<bool>(observer),
      'territory': serializer.toJson<bool>(territory),
      'countsByDefault': serializer.toJson<bool>(countsByDefault),
    };
  }

  Country copyWith({
    String? iso3,
    String? name,
    String? continent,
    bool? unMember,
    bool? observer,
    bool? territory,
    bool? countsByDefault,
  }) => Country(
    iso3: iso3 ?? this.iso3,
    name: name ?? this.name,
    continent: continent ?? this.continent,
    unMember: unMember ?? this.unMember,
    observer: observer ?? this.observer,
    territory: territory ?? this.territory,
    countsByDefault: countsByDefault ?? this.countsByDefault,
  );
  Country copyWithCompanion(CountriesCompanion data) {
    return Country(
      iso3: data.iso3.present ? data.iso3.value : this.iso3,
      name: data.name.present ? data.name.value : this.name,
      continent: data.continent.present ? data.continent.value : this.continent,
      unMember: data.unMember.present ? data.unMember.value : this.unMember,
      observer: data.observer.present ? data.observer.value : this.observer,
      territory: data.territory.present ? data.territory.value : this.territory,
      countsByDefault: data.countsByDefault.present
          ? data.countsByDefault.value
          : this.countsByDefault,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Country(')
          ..write('iso3: $iso3, ')
          ..write('name: $name, ')
          ..write('continent: $continent, ')
          ..write('unMember: $unMember, ')
          ..write('observer: $observer, ')
          ..write('territory: $territory, ')
          ..write('countsByDefault: $countsByDefault')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    iso3,
    name,
    continent,
    unMember,
    observer,
    territory,
    countsByDefault,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Country &&
          other.iso3 == this.iso3 &&
          other.name == this.name &&
          other.continent == this.continent &&
          other.unMember == this.unMember &&
          other.observer == this.observer &&
          other.territory == this.territory &&
          other.countsByDefault == this.countsByDefault);
}

class CountriesCompanion extends UpdateCompanion<Country> {
  final Value<String> iso3;
  final Value<String> name;
  final Value<String> continent;
  final Value<bool> unMember;
  final Value<bool> observer;
  final Value<bool> territory;
  final Value<bool> countsByDefault;
  final Value<int> rowid;
  const CountriesCompanion({
    this.iso3 = const Value.absent(),
    this.name = const Value.absent(),
    this.continent = const Value.absent(),
    this.unMember = const Value.absent(),
    this.observer = const Value.absent(),
    this.territory = const Value.absent(),
    this.countsByDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CountriesCompanion.insert({
    required String iso3,
    required String name,
    required String continent,
    required bool unMember,
    required bool observer,
    required bool territory,
    required bool countsByDefault,
    this.rowid = const Value.absent(),
  }) : iso3 = Value(iso3),
       name = Value(name),
       continent = Value(continent),
       unMember = Value(unMember),
       observer = Value(observer),
       territory = Value(territory),
       countsByDefault = Value(countsByDefault);
  static Insertable<Country> custom({
    Expression<String>? iso3,
    Expression<String>? name,
    Expression<String>? continent,
    Expression<bool>? unMember,
    Expression<bool>? observer,
    Expression<bool>? territory,
    Expression<bool>? countsByDefault,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (iso3 != null) 'iso3': iso3,
      if (name != null) 'name': name,
      if (continent != null) 'continent': continent,
      if (unMember != null) 'un_member': unMember,
      if (observer != null) 'observer': observer,
      if (territory != null) 'territory': territory,
      if (countsByDefault != null) 'counts_by_default': countsByDefault,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CountriesCompanion copyWith({
    Value<String>? iso3,
    Value<String>? name,
    Value<String>? continent,
    Value<bool>? unMember,
    Value<bool>? observer,
    Value<bool>? territory,
    Value<bool>? countsByDefault,
    Value<int>? rowid,
  }) {
    return CountriesCompanion(
      iso3: iso3 ?? this.iso3,
      name: name ?? this.name,
      continent: continent ?? this.continent,
      unMember: unMember ?? this.unMember,
      observer: observer ?? this.observer,
      territory: territory ?? this.territory,
      countsByDefault: countsByDefault ?? this.countsByDefault,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (iso3.present) {
      map['iso3'] = Variable<String>(iso3.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (continent.present) {
      map['continent'] = Variable<String>(continent.value);
    }
    if (unMember.present) {
      map['un_member'] = Variable<bool>(unMember.value);
    }
    if (observer.present) {
      map['observer'] = Variable<bool>(observer.value);
    }
    if (territory.present) {
      map['territory'] = Variable<bool>(territory.value);
    }
    if (countsByDefault.present) {
      map['counts_by_default'] = Variable<bool>(countsByDefault.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CountriesCompanion(')
          ..write('iso3: $iso3, ')
          ..write('name: $name, ')
          ..write('continent: $continent, ')
          ..write('unMember: $unMember, ')
          ..write('observer: $observer, ')
          ..write('territory: $territory, ')
          ..write('countsByDefault: $countsByDefault, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetaTable extends Meta with TableInfo<$MetaTable, MetaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  MetaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaEntry(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $MetaTable createAlias(String alias) {
    return $MetaTable(attachedDatabase, alias);
  }
}

class MetaEntry extends DataClass implements Insertable<MetaEntry> {
  final String key;
  final String value;
  const MetaEntry({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  MetaCompanion toCompanion(bool nullToAbsent) {
    return MetaCompanion(key: Value(key), value: Value(value));
  }

  factory MetaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaEntry(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  MetaEntry copyWith({String? key, String? value}) =>
      MetaEntry(key: key ?? this.key, value: value ?? this.value);
  MetaEntry copyWithCompanion(MetaCompanion data) {
    return MetaEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaEntry(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetaEntry &&
          other.key == this.key &&
          other.value == this.value);
}

class MetaCompanion extends UpdateCompanion<MetaEntry> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const MetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<MetaEntry> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return MetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeaksTable extends Peaks with TableInfo<$PeaksTable, Peak> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeaksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prominenceMeta = const VerificationMeta(
    'prominence',
  );
  @override
  late final GeneratedColumn<int> prominence = GeneratedColumn<int>(
    'prominence',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rangeMeta = const VerificationMeta('range');
  @override
  late final GeneratedColumn<String> range = GeneratedColumn<String>(
    'range',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    height,
    prominence,
    lat,
    lon,
    range,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'peaks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Peak> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('prominence')) {
      context.handle(
        _prominenceMeta,
        prominence.isAcceptableOrUnknown(data['prominence']!, _prominenceMeta),
      );
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('range')) {
      context.handle(
        _rangeMeta,
        range.isAcceptableOrUnknown(data['range']!, _rangeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Peak map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Peak(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      prominence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prominence'],
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      range: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}range'],
      ),
    );
  }

  @override
  $PeaksTable createAlias(String alias) {
    return $PeaksTable(attachedDatabase, alias);
  }
}

class Peak extends DataClass implements Insertable<Peak> {
  final String id;
  final String name;
  final int height;
  final int? prominence;
  final double lat;
  final double lon;
  final String? range;
  const Peak({
    required this.id,
    required this.name,
    required this.height,
    this.prominence,
    required this.lat,
    required this.lon,
    this.range,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['height'] = Variable<int>(height);
    if (!nullToAbsent || prominence != null) {
      map['prominence'] = Variable<int>(prominence);
    }
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    if (!nullToAbsent || range != null) {
      map['range'] = Variable<String>(range);
    }
    return map;
  }

  PeaksCompanion toCompanion(bool nullToAbsent) {
    return PeaksCompanion(
      id: Value(id),
      name: Value(name),
      height: Value(height),
      prominence: prominence == null && nullToAbsent
          ? const Value.absent()
          : Value(prominence),
      lat: Value(lat),
      lon: Value(lon),
      range: range == null && nullToAbsent
          ? const Value.absent()
          : Value(range),
    );
  }

  factory Peak.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Peak(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      height: serializer.fromJson<int>(json['height']),
      prominence: serializer.fromJson<int?>(json['prominence']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      range: serializer.fromJson<String?>(json['range']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'height': serializer.toJson<int>(height),
      'prominence': serializer.toJson<int?>(prominence),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'range': serializer.toJson<String?>(range),
    };
  }

  Peak copyWith({
    String? id,
    String? name,
    int? height,
    Value<int?> prominence = const Value.absent(),
    double? lat,
    double? lon,
    Value<String?> range = const Value.absent(),
  }) => Peak(
    id: id ?? this.id,
    name: name ?? this.name,
    height: height ?? this.height,
    prominence: prominence.present ? prominence.value : this.prominence,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    range: range.present ? range.value : this.range,
  );
  Peak copyWithCompanion(PeaksCompanion data) {
    return Peak(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      height: data.height.present ? data.height.value : this.height,
      prominence: data.prominence.present
          ? data.prominence.value
          : this.prominence,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      range: data.range.present ? data.range.value : this.range,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Peak(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('height: $height, ')
          ..write('prominence: $prominence, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('range: $range')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, height, prominence, lat, lon, range);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Peak &&
          other.id == this.id &&
          other.name == this.name &&
          other.height == this.height &&
          other.prominence == this.prominence &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.range == this.range);
}

class PeaksCompanion extends UpdateCompanion<Peak> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> height;
  final Value<int?> prominence;
  final Value<double> lat;
  final Value<double> lon;
  final Value<String?> range;
  final Value<int> rowid;
  const PeaksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.height = const Value.absent(),
    this.prominence = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.range = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeaksCompanion.insert({
    required String id,
    required String name,
    required int height,
    this.prominence = const Value.absent(),
    required double lat,
    required double lon,
    this.range = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       height = Value(height),
       lat = Value(lat),
       lon = Value(lon);
  static Insertable<Peak> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? height,
    Expression<int>? prominence,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? range,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (height != null) 'height': height,
      if (prominence != null) 'prominence': prominence,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (range != null) 'range': range,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeaksCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? height,
    Value<int?>? prominence,
    Value<double>? lat,
    Value<double>? lon,
    Value<String?>? range,
    Value<int>? rowid,
  }) {
    return PeaksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      height: height ?? this.height,
      prominence: prominence ?? this.prominence,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      range: range ?? this.range,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (prominence.present) {
      map['prominence'] = Variable<int>(prominence.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (range.present) {
      map['range'] = Variable<String>(range.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeaksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('height: $height, ')
          ..write('prominence: $prominence, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('range: $range, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeakRanksTable extends PeakRanks
    with TableInfo<$PeakRanksTable, PeakRank> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeakRanksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _peakIdMeta = const VerificationMeta('peakId');
  @override
  late final GeneratedColumn<String> peakId = GeneratedColumn<String>(
    'peak_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rankMeta = const VerificationMeta('rank');
  @override
  late final GeneratedColumn<int> rank = GeneratedColumn<int>(
    'rank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [peakId, scope, rank];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'peak_ranks';
  @override
  VerificationContext validateIntegrity(
    Insertable<PeakRank> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('peak_id')) {
      context.handle(
        _peakIdMeta,
        peakId.isAcceptableOrUnknown(data['peak_id']!, _peakIdMeta),
      );
    } else if (isInserting) {
      context.missing(_peakIdMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('rank')) {
      context.handle(
        _rankMeta,
        rank.isAcceptableOrUnknown(data['rank']!, _rankMeta),
      );
    } else if (isInserting) {
      context.missing(_rankMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {peakId, scope};
  @override
  PeakRank map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PeakRank(
      peakId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peak_id'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      rank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rank'],
      )!,
    );
  }

  @override
  $PeakRanksTable createAlias(String alias) {
    return $PeakRanksTable(attachedDatabase, alias);
  }
}

class PeakRank extends DataClass implements Insertable<PeakRank> {
  final String peakId;
  final String scope;
  final int rank;
  const PeakRank({
    required this.peakId,
    required this.scope,
    required this.rank,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['peak_id'] = Variable<String>(peakId);
    map['scope'] = Variable<String>(scope);
    map['rank'] = Variable<int>(rank);
    return map;
  }

  PeakRanksCompanion toCompanion(bool nullToAbsent) {
    return PeakRanksCompanion(
      peakId: Value(peakId),
      scope: Value(scope),
      rank: Value(rank),
    );
  }

  factory PeakRank.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PeakRank(
      peakId: serializer.fromJson<String>(json['peakId']),
      scope: serializer.fromJson<String>(json['scope']),
      rank: serializer.fromJson<int>(json['rank']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'peakId': serializer.toJson<String>(peakId),
      'scope': serializer.toJson<String>(scope),
      'rank': serializer.toJson<int>(rank),
    };
  }

  PeakRank copyWith({String? peakId, String? scope, int? rank}) => PeakRank(
    peakId: peakId ?? this.peakId,
    scope: scope ?? this.scope,
    rank: rank ?? this.rank,
  );
  PeakRank copyWithCompanion(PeakRanksCompanion data) {
    return PeakRank(
      peakId: data.peakId.present ? data.peakId.value : this.peakId,
      scope: data.scope.present ? data.scope.value : this.scope,
      rank: data.rank.present ? data.rank.value : this.rank,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PeakRank(')
          ..write('peakId: $peakId, ')
          ..write('scope: $scope, ')
          ..write('rank: $rank')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(peakId, scope, rank);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PeakRank &&
          other.peakId == this.peakId &&
          other.scope == this.scope &&
          other.rank == this.rank);
}

class PeakRanksCompanion extends UpdateCompanion<PeakRank> {
  final Value<String> peakId;
  final Value<String> scope;
  final Value<int> rank;
  final Value<int> rowid;
  const PeakRanksCompanion({
    this.peakId = const Value.absent(),
    this.scope = const Value.absent(),
    this.rank = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeakRanksCompanion.insert({
    required String peakId,
    required String scope,
    required int rank,
    this.rowid = const Value.absent(),
  }) : peakId = Value(peakId),
       scope = Value(scope),
       rank = Value(rank);
  static Insertable<PeakRank> custom({
    Expression<String>? peakId,
    Expression<String>? scope,
    Expression<int>? rank,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (peakId != null) 'peak_id': peakId,
      if (scope != null) 'scope': scope,
      if (rank != null) 'rank': rank,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeakRanksCompanion copyWith({
    Value<String>? peakId,
    Value<String>? scope,
    Value<int>? rank,
    Value<int>? rowid,
  }) {
    return PeakRanksCompanion(
      peakId: peakId ?? this.peakId,
      scope: scope ?? this.scope,
      rank: rank ?? this.rank,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (peakId.present) {
      map['peak_id'] = Variable<String>(peakId.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (rank.present) {
      map['rank'] = Variable<int>(rank.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeakRanksCompanion(')
          ..write('peakId: $peakId, ')
          ..write('scope: $scope, ')
          ..write('rank: $rank, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClimbsTable extends Climbs with TableInfo<$ClimbsTable, Climb> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClimbsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peakIdMeta = const VerificationMeta('peakId');
  @override
  late final GeneratedColumn<String> peakId = GeneratedColumn<String>(
    'peak_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<int> month = GeneratedColumn<int>(
    'month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _partnersMeta = const VerificationMeta(
    'partners',
  );
  @override
  late final GeneratedColumn<String> partners = GeneratedColumn<String>(
    'partners',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ClimbsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ClimbsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ClimbsTable.$converterdeletedAtn);
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    peakId,
    year,
    month,
    day,
    route,
    partners,
    notes,
    createdAt,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'climbs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Climb> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('peak_id')) {
      context.handle(
        _peakIdMeta,
        peakId.isAcceptableOrUnknown(data['peak_id']!, _peakIdMeta),
      );
    } else if (isInserting) {
      context.missing(_peakIdMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('route')) {
      context.handle(
        _routeMeta,
        route.isAcceptableOrUnknown(data['route']!, _routeMeta),
      );
    }
    if (data.containsKey('partners')) {
      context.handle(
        _partnersMeta,
        partners.isAcceptableOrUnknown(data['partners']!, _partnersMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Climb map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Climb(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      peakId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peak_id'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month'],
      ),
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      route: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route'],
      ),
      partners: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}partners'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: $ClimbsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ClimbsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $ClimbsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $ClimbsTable createAlias(String alias) {
    return $ClimbsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class Climb extends DataClass implements Insertable<Climb> {
  final String id;
  final String peakId;
  final int year;
  final int? month;
  final int? day;
  final String? route;
  final String? partners;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const Climb({
    required this.id,
    required this.peakId,
    required this.year,
    this.month,
    this.day,
    this.route,
    this.partners,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['peak_id'] = Variable<String>(peakId);
    map['year'] = Variable<int>(year);
    if (!nullToAbsent || month != null) {
      map['month'] = Variable<int>(month);
    }
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    if (!nullToAbsent || route != null) {
      map['route'] = Variable<String>(route);
    }
    if (!nullToAbsent || partners != null) {
      map['partners'] = Variable<String>(partners);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    {
      map['created_at'] = Variable<int>(
        $ClimbsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ClimbsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ClimbsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  ClimbsCompanion toCompanion(bool nullToAbsent) {
    return ClimbsCompanion(
      id: Value(id),
      peakId: Value(peakId),
      year: Value(year),
      month: month == null && nullToAbsent
          ? const Value.absent()
          : Value(month),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      route: route == null && nullToAbsent
          ? const Value.absent()
          : Value(route),
      partners: partners == null && nullToAbsent
          ? const Value.absent()
          : Value(partners),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory Climb.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Climb(
      id: serializer.fromJson<String>(json['id']),
      peakId: serializer.fromJson<String>(json['peakId']),
      year: serializer.fromJson<int>(json['year']),
      month: serializer.fromJson<int?>(json['month']),
      day: serializer.fromJson<int?>(json['day']),
      route: serializer.fromJson<String?>(json['route']),
      partners: serializer.fromJson<String?>(json['partners']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'peakId': serializer.toJson<String>(peakId),
      'year': serializer.toJson<int>(year),
      'month': serializer.toJson<int?>(month),
      'day': serializer.toJson<int?>(day),
      'route': serializer.toJson<String?>(route),
      'partners': serializer.toJson<String?>(partners),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  Climb copyWith({
    String? id,
    String? peakId,
    int? year,
    Value<int?> month = const Value.absent(),
    Value<int?> day = const Value.absent(),
    Value<String?> route = const Value.absent(),
    Value<String?> partners = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => Climb(
    id: id ?? this.id,
    peakId: peakId ?? this.peakId,
    year: year ?? this.year,
    month: month.present ? month.value : this.month,
    day: day.present ? day.value : this.day,
    route: route.present ? route.value : this.route,
    partners: partners.present ? partners.value : this.partners,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  Climb copyWithCompanion(ClimbsCompanion data) {
    return Climb(
      id: data.id.present ? data.id.value : this.id,
      peakId: data.peakId.present ? data.peakId.value : this.peakId,
      year: data.year.present ? data.year.value : this.year,
      month: data.month.present ? data.month.value : this.month,
      day: data.day.present ? data.day.value : this.day,
      route: data.route.present ? data.route.value : this.route,
      partners: data.partners.present ? data.partners.value : this.partners,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Climb(')
          ..write('id: $id, ')
          ..write('peakId: $peakId, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('day: $day, ')
          ..write('route: $route, ')
          ..write('partners: $partners, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    peakId,
    year,
    month,
    day,
    route,
    partners,
    notes,
    createdAt,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Climb &&
          other.id == this.id &&
          other.peakId == this.peakId &&
          other.year == this.year &&
          other.month == this.month &&
          other.day == this.day &&
          other.route == this.route &&
          other.partners == this.partners &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class ClimbsCompanion extends UpdateCompanion<Climb> {
  final Value<String> id;
  final Value<String> peakId;
  final Value<int> year;
  final Value<int?> month;
  final Value<int?> day;
  final Value<String?> route;
  final Value<String?> partners;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const ClimbsCompanion({
    this.id = const Value.absent(),
    this.peakId = const Value.absent(),
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.day = const Value.absent(),
    this.route = const Value.absent(),
    this.partners = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClimbsCompanion.insert({
    required String id,
    required String peakId,
    required int year,
    this.month = const Value.absent(),
    this.day = const Value.absent(),
    this.route = const Value.absent(),
    this.partners = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       peakId = Value(peakId),
       year = Value(year),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Climb> custom({
    Expression<String>? id,
    Expression<String>? peakId,
    Expression<int>? year,
    Expression<int>? month,
    Expression<int>? day,
    Expression<String>? route,
    Expression<String>? partners,
    Expression<String>? notes,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (peakId != null) 'peak_id': peakId,
      if (year != null) 'year': year,
      if (month != null) 'month': month,
      if (day != null) 'day': day,
      if (route != null) 'route': route,
      if (partners != null) 'partners': partners,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClimbsCompanion copyWith({
    Value<String>? id,
    Value<String>? peakId,
    Value<int>? year,
    Value<int?>? month,
    Value<int?>? day,
    Value<String?>? route,
    Value<String?>? partners,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return ClimbsCompanion(
      id: id ?? this.id,
      peakId: peakId ?? this.peakId,
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
      route: route ?? this.route,
      partners: partners ?? this.partners,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (peakId.present) {
      map['peak_id'] = Variable<String>(peakId.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (month.present) {
      map['month'] = Variable<int>(month.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (partners.present) {
      map['partners'] = Variable<String>(partners.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ClimbsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ClimbsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ClimbsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClimbsCompanion(')
          ..write('id: $id, ')
          ..write('peakId: $peakId, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('day: $day, ')
          ..write('route: $route, ')
          ..write('partners: $partners, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WishlistTable extends Wishlist
    with TableInfo<$WishlistTable, WishlistEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WishlistTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _peakIdMeta = const VerificationMeta('peakId');
  @override
  late final GeneratedColumn<String> peakId = GeneratedColumn<String>(
    'peak_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($WishlistTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($WishlistTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($WishlistTable.$converterdeletedAtn);
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    peakId,
    createdAt,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wishlist';
  @override
  VerificationContext validateIntegrity(
    Insertable<WishlistEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('peak_id')) {
      context.handle(
        _peakIdMeta,
        peakId.isAcceptableOrUnknown(data['peak_id']!, _peakIdMeta),
      );
    } else if (isInserting) {
      context.missing(_peakIdMeta);
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {peakId};
  @override
  WishlistEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WishlistEntry(
      peakId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peak_id'],
      )!,
      createdAt: $WishlistTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $WishlistTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $WishlistTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $WishlistTable createAlias(String alias) {
    return $WishlistTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcMsConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class WishlistEntry extends DataClass implements Insertable<WishlistEntry> {
  final String peakId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const WishlistEntry({
    required this.peakId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['peak_id'] = Variable<String>(peakId);
    {
      map['created_at'] = Variable<int>(
        $WishlistTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $WishlistTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $WishlistTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  WishlistCompanion toCompanion(bool nullToAbsent) {
    return WishlistCompanion(
      peakId: Value(peakId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory WishlistEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WishlistEntry(
      peakId: serializer.fromJson<String>(json['peakId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'peakId': serializer.toJson<String>(peakId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  WishlistEntry copyWith({
    String? peakId,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => WishlistEntry(
    peakId: peakId ?? this.peakId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  WishlistEntry copyWithCompanion(WishlistCompanion data) {
    return WishlistEntry(
      peakId: data.peakId.present ? data.peakId.value : this.peakId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WishlistEntry(')
          ..write('peakId: $peakId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(peakId, createdAt, updatedAt, deletedAt, dirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WishlistEntry &&
          other.peakId == this.peakId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class WishlistCompanion extends UpdateCompanion<WishlistEntry> {
  final Value<String> peakId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const WishlistCompanion({
    this.peakId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WishlistCompanion.insert({
    required String peakId,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : peakId = Value(peakId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WishlistEntry> custom({
    Expression<String>? peakId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (peakId != null) 'peak_id': peakId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WishlistCompanion copyWith({
    Value<String>? peakId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return WishlistCompanion(
      peakId: peakId ?? this.peakId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (peakId.present) {
      map['peak_id'] = Variable<String>(peakId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $WishlistTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $WishlistTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $WishlistTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WishlistCompanion(')
          ..write('peakId: $peakId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDb extends GeneratedDatabase {
  _$AppDb(QueryExecutor e) : super(e);
  $AppDbManager get managers => $AppDbManager(this);
  late final $PlacesTable places = $PlacesTable(this);
  late final $AreaMarksTable areaMarks = $AreaMarksTable(this);
  late final $CountriesTable countries = $CountriesTable(this);
  late final $MetaTable meta = $MetaTable(this);
  late final $PeaksTable peaks = $PeaksTable(this);
  late final $PeakRanksTable peakRanks = $PeakRanksTable(this);
  late final $ClimbsTable climbs = $ClimbsTable(this);
  late final $WishlistTable wishlist = $WishlistTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    places,
    areaMarks,
    countries,
    meta,
    peaks,
    peakRanks,
    climbs,
    wishlist,
  ];
}

typedef $$PlacesTableCreateCompanionBuilder = PlacesCompanion Function({
  required String id,
  required String countryId,
  required PlaceStatus status,
  Value<int?> year,
  Value<int> visitCount,
  Value<String?> notes,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});
typedef $$PlacesTableUpdateCompanionBuilder = PlacesCompanion Function({
  Value<String> id,
  Value<String> countryId,
  Value<PlaceStatus> status,
  Value<int?> year,
  Value<int> visitCount,
  Value<String?> notes,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});

class $$PlacesTableFilterComposer extends Composer<_$AppDb, $PlacesTable> {
  $$PlacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryId => $composableBuilder(
    column: $table.countryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlaceStatus, PlaceStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get visitCount => $composableBuilder(
    column: $table.visitCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlacesTableOrderingComposer extends Composer<_$AppDb, $PlacesTable> {
  $$PlacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryId => $composableBuilder(
    column: $table.countryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get visitCount => $composableBuilder(
    column: $table.visitCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlacesTableAnnotationComposer extends Composer<_$AppDb, $PlacesTable> {
  $$PlacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get countryId =>
      $composableBuilder(column: $table.countryId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlaceStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get visitCount => $composableBuilder(
    column: $table.visitCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);
}

class $$PlacesTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $PlacesTable,
          Place,
          $$PlacesTableFilterComposer,
          $$PlacesTableOrderingComposer,
          $$PlacesTableAnnotationComposer,
          $$PlacesTableCreateCompanionBuilder,
          $$PlacesTableUpdateCompanionBuilder,
          (Place, BaseReferences<_$AppDb, $PlacesTable, Place>),
          Place,
          PrefetchHooks Function()
        > {
  $$PlacesTableTableManager(_$AppDb db, $PlacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> countryId = const Value.absent(),
                Value<PlaceStatus> status = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<int> visitCount = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacesCompanion(
                id: id,
                countryId: countryId,
                status: status,
                year: year,
                visitCount: visitCount,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String countryId,
                required PlaceStatus status,
                Value<int?> year = const Value.absent(),
                Value<int> visitCount = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacesCompanion.insert(
                id: id,
                countryId: countryId,
                status: status,
                year: year,
                visitCount: visitCount,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacesTable, Place>(table),
                  BaseReferences<_$AppDb, $PlacesTable, Place>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $PlacesTable,
      Place,
      $$PlacesTableFilterComposer,
      $$PlacesTableOrderingComposer,
      $$PlacesTableAnnotationComposer,
      $$PlacesTableCreateCompanionBuilder,
      $$PlacesTableUpdateCompanionBuilder,
      (Place, BaseReferences<_$AppDb, $PlacesTable, Place>),
      Place,
      PrefetchHooks Function()
    >;
typedef $$AreaMarksTableCreateCompanionBuilder = AreaMarksCompanion Function({
  required String id,
  required String areaId,
  required String countryId,
  required PlaceStatus status,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});
typedef $$AreaMarksTableUpdateCompanionBuilder = AreaMarksCompanion Function({
  Value<String> id,
  Value<String> areaId,
  Value<String> countryId,
  Value<PlaceStatus> status,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});

class $$AreaMarksTableFilterComposer
    extends Composer<_$AppDb, $AreaMarksTable> {
  $$AreaMarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get areaId => $composableBuilder(
    column: $table.areaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryId => $composableBuilder(
    column: $table.countryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlaceStatus, PlaceStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AreaMarksTableOrderingComposer
    extends Composer<_$AppDb, $AreaMarksTable> {
  $$AreaMarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get areaId => $composableBuilder(
    column: $table.areaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryId => $composableBuilder(
    column: $table.countryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AreaMarksTableAnnotationComposer
    extends Composer<_$AppDb, $AreaMarksTable> {
  $$AreaMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get areaId =>
      $composableBuilder(column: $table.areaId, builder: (column) => column);

  GeneratedColumn<String> get countryId =>
      $composableBuilder(column: $table.countryId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlaceStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);
}

class $$AreaMarksTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $AreaMarksTable,
          AreaMark,
          $$AreaMarksTableFilterComposer,
          $$AreaMarksTableOrderingComposer,
          $$AreaMarksTableAnnotationComposer,
          $$AreaMarksTableCreateCompanionBuilder,
          $$AreaMarksTableUpdateCompanionBuilder,
          (AreaMark, BaseReferences<_$AppDb, $AreaMarksTable, AreaMark>),
          AreaMark,
          PrefetchHooks Function()
        > {
  $$AreaMarksTableTableManager(_$AppDb db, $AreaMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AreaMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AreaMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AreaMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> areaId = const Value.absent(),
                Value<String> countryId = const Value.absent(),
                Value<PlaceStatus> status = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AreaMarksCompanion(
                id: id,
                areaId: areaId,
                countryId: countryId,
                status: status,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String areaId,
                required String countryId,
                required PlaceStatus status,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AreaMarksCompanion.insert(
                id: id,
                areaId: areaId,
                countryId: countryId,
                status: status,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AreaMarksTable, AreaMark>(table),
                  BaseReferences<_$AppDb, $AreaMarksTable, AreaMark>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AreaMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $AreaMarksTable,
      AreaMark,
      $$AreaMarksTableFilterComposer,
      $$AreaMarksTableOrderingComposer,
      $$AreaMarksTableAnnotationComposer,
      $$AreaMarksTableCreateCompanionBuilder,
      $$AreaMarksTableUpdateCompanionBuilder,
      (AreaMark, BaseReferences<_$AppDb, $AreaMarksTable, AreaMark>),
      AreaMark,
      PrefetchHooks Function()
    >;
typedef $$CountriesTableCreateCompanionBuilder = CountriesCompanion Function({
  required String iso3,
  required String name,
  required String continent,
  required bool unMember,
  required bool observer,
  required bool territory,
  required bool countsByDefault,
  Value<int> rowid,
});
typedef $$CountriesTableUpdateCompanionBuilder = CountriesCompanion Function({
  Value<String> iso3,
  Value<String> name,
  Value<String> continent,
  Value<bool> unMember,
  Value<bool> observer,
  Value<bool> territory,
  Value<bool> countsByDefault,
  Value<int> rowid,
});

class $$CountriesTableFilterComposer
    extends Composer<_$AppDb, $CountriesTable> {
  $$CountriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get iso3 => $composableBuilder(
    column: $table.iso3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get continent => $composableBuilder(
    column: $table.continent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unMember => $composableBuilder(
    column: $table.unMember,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get observer => $composableBuilder(
    column: $table.observer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get territory => $composableBuilder(
    column: $table.territory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get countsByDefault => $composableBuilder(
    column: $table.countsByDefault,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CountriesTableOrderingComposer
    extends Composer<_$AppDb, $CountriesTable> {
  $$CountriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get iso3 => $composableBuilder(
    column: $table.iso3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get continent => $composableBuilder(
    column: $table.continent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unMember => $composableBuilder(
    column: $table.unMember,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get observer => $composableBuilder(
    column: $table.observer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get territory => $composableBuilder(
    column: $table.territory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get countsByDefault => $composableBuilder(
    column: $table.countsByDefault,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CountriesTableAnnotationComposer
    extends Composer<_$AppDb, $CountriesTable> {
  $$CountriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get iso3 =>
      $composableBuilder(column: $table.iso3, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get continent =>
      $composableBuilder(column: $table.continent, builder: (column) => column);

  GeneratedColumn<bool> get unMember =>
      $composableBuilder(column: $table.unMember, builder: (column) => column);

  GeneratedColumn<bool> get observer =>
      $composableBuilder(column: $table.observer, builder: (column) => column);

  GeneratedColumn<bool> get territory =>
      $composableBuilder(column: $table.territory, builder: (column) => column);

  GeneratedColumn<bool> get countsByDefault => $composableBuilder(
    column: $table.countsByDefault,
    builder: (column) => column,
  );
}

class $$CountriesTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $CountriesTable,
          Country,
          $$CountriesTableFilterComposer,
          $$CountriesTableOrderingComposer,
          $$CountriesTableAnnotationComposer,
          $$CountriesTableCreateCompanionBuilder,
          $$CountriesTableUpdateCompanionBuilder,
          (Country, BaseReferences<_$AppDb, $CountriesTable, Country>),
          Country,
          PrefetchHooks Function()
        > {
  $$CountriesTableTableManager(_$AppDb db, $CountriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CountriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CountriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CountriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> iso3 = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> continent = const Value.absent(),
                Value<bool> unMember = const Value.absent(),
                Value<bool> observer = const Value.absent(),
                Value<bool> territory = const Value.absent(),
                Value<bool> countsByDefault = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CountriesCompanion(
                iso3: iso3,
                name: name,
                continent: continent,
                unMember: unMember,
                observer: observer,
                territory: territory,
                countsByDefault: countsByDefault,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String iso3,
                required String name,
                required String continent,
                required bool unMember,
                required bool observer,
                required bool territory,
                required bool countsByDefault,
                Value<int> rowid = const Value.absent(),
              }) => CountriesCompanion.insert(
                iso3: iso3,
                name: name,
                continent: continent,
                unMember: unMember,
                observer: observer,
                territory: territory,
                countsByDefault: countsByDefault,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CountriesTable, Country>(table),
                  BaseReferences<_$AppDb, $CountriesTable, Country>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CountriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $CountriesTable,
      Country,
      $$CountriesTableFilterComposer,
      $$CountriesTableOrderingComposer,
      $$CountriesTableAnnotationComposer,
      $$CountriesTableCreateCompanionBuilder,
      $$CountriesTableUpdateCompanionBuilder,
      (Country, BaseReferences<_$AppDb, $CountriesTable, Country>),
      Country,
      PrefetchHooks Function()
    >;
typedef $$MetaTableCreateCompanionBuilder = MetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$MetaTableUpdateCompanionBuilder = MetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$MetaTableFilterComposer extends Composer<_$AppDb, $MetaTable> {
  $$MetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetaTableOrderingComposer extends Composer<_$AppDb, $MetaTable> {
  $$MetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetaTableAnnotationComposer extends Composer<_$AppDb, $MetaTable> {
  $$MetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$MetaTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $MetaTable,
          MetaEntry,
          $$MetaTableFilterComposer,
          $$MetaTableOrderingComposer,
          $$MetaTableAnnotationComposer,
          $$MetaTableCreateCompanionBuilder,
          $$MetaTableUpdateCompanionBuilder,
          (MetaEntry, BaseReferences<_$AppDb, $MetaTable, MetaEntry>),
          MetaEntry,
          PrefetchHooks Function()
        > {
  $$MetaTableTableManager(_$AppDb db, $MetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => MetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetaTable, MetaEntry>(table),
                  BaseReferences<_$AppDb, $MetaTable, MetaEntry>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $MetaTable,
      MetaEntry,
      $$MetaTableFilterComposer,
      $$MetaTableOrderingComposer,
      $$MetaTableAnnotationComposer,
      $$MetaTableCreateCompanionBuilder,
      $$MetaTableUpdateCompanionBuilder,
      (MetaEntry, BaseReferences<_$AppDb, $MetaTable, MetaEntry>),
      MetaEntry,
      PrefetchHooks Function()
    >;
typedef $$PeaksTableCreateCompanionBuilder = PeaksCompanion Function({
  required String id,
  required String name,
  required int height,
  Value<int?> prominence,
  required double lat,
  required double lon,
  Value<String?> range,
  Value<int> rowid,
});
typedef $$PeaksTableUpdateCompanionBuilder = PeaksCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> height,
  Value<int?> prominence,
  Value<double> lat,
  Value<double> lon,
  Value<String?> range,
  Value<int> rowid,
});

class $$PeaksTableFilterComposer extends Composer<_$AppDb, $PeaksTable> {
  $$PeaksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get prominence => $composableBuilder(
    column: $table.prominence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get range => $composableBuilder(
    column: $table.range,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeaksTableOrderingComposer extends Composer<_$AppDb, $PeaksTable> {
  $$PeaksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get prominence => $composableBuilder(
    column: $table.prominence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get range => $composableBuilder(
    column: $table.range,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeaksTableAnnotationComposer extends Composer<_$AppDb, $PeaksTable> {
  $$PeaksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get prominence => $composableBuilder(
    column: $table.prominence,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get range =>
      $composableBuilder(column: $table.range, builder: (column) => column);
}

class $$PeaksTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $PeaksTable,
          Peak,
          $$PeaksTableFilterComposer,
          $$PeaksTableOrderingComposer,
          $$PeaksTableAnnotationComposer,
          $$PeaksTableCreateCompanionBuilder,
          $$PeaksTableUpdateCompanionBuilder,
          (Peak, BaseReferences<_$AppDb, $PeaksTable, Peak>),
          Peak,
          PrefetchHooks Function()
        > {
  $$PeaksTableTableManager(_$AppDb db, $PeaksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeaksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeaksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeaksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<int?> prominence = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<String?> range = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeaksCompanion(
                id: id,
                name: name,
                height: height,
                prominence: prominence,
                lat: lat,
                lon: lon,
                range: range,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required int height,
                Value<int?> prominence = const Value.absent(),
                required double lat,
                required double lon,
                Value<String?> range = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeaksCompanion.insert(
                id: id,
                name: name,
                height: height,
                prominence: prominence,
                lat: lat,
                lon: lon,
                range: range,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeaksTable, Peak>(table),
                  BaseReferences<_$AppDb, $PeaksTable, Peak>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeaksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $PeaksTable,
      Peak,
      $$PeaksTableFilterComposer,
      $$PeaksTableOrderingComposer,
      $$PeaksTableAnnotationComposer,
      $$PeaksTableCreateCompanionBuilder,
      $$PeaksTableUpdateCompanionBuilder,
      (Peak, BaseReferences<_$AppDb, $PeaksTable, Peak>),
      Peak,
      PrefetchHooks Function()
    >;
typedef $$PeakRanksTableCreateCompanionBuilder = PeakRanksCompanion Function({
  required String peakId,
  required String scope,
  required int rank,
  Value<int> rowid,
});
typedef $$PeakRanksTableUpdateCompanionBuilder = PeakRanksCompanion Function({
  Value<String> peakId,
  Value<String> scope,
  Value<int> rank,
  Value<int> rowid,
});

class $$PeakRanksTableFilterComposer
    extends Composer<_$AppDb, $PeakRanksTable> {
  $$PeakRanksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get peakId => $composableBuilder(
    column: $table.peakId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rank => $composableBuilder(
    column: $table.rank,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeakRanksTableOrderingComposer
    extends Composer<_$AppDb, $PeakRanksTable> {
  $$PeakRanksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get peakId => $composableBuilder(
    column: $table.peakId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rank => $composableBuilder(
    column: $table.rank,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeakRanksTableAnnotationComposer
    extends Composer<_$AppDb, $PeakRanksTable> {
  $$PeakRanksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get peakId =>
      $composableBuilder(column: $table.peakId, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<int> get rank =>
      $composableBuilder(column: $table.rank, builder: (column) => column);
}

class $$PeakRanksTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $PeakRanksTable,
          PeakRank,
          $$PeakRanksTableFilterComposer,
          $$PeakRanksTableOrderingComposer,
          $$PeakRanksTableAnnotationComposer,
          $$PeakRanksTableCreateCompanionBuilder,
          $$PeakRanksTableUpdateCompanionBuilder,
          (PeakRank, BaseReferences<_$AppDb, $PeakRanksTable, PeakRank>),
          PeakRank,
          PrefetchHooks Function()
        > {
  $$PeakRanksTableTableManager(_$AppDb db, $PeakRanksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeakRanksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeakRanksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeakRanksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> peakId = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<int> rank = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeakRanksCompanion(
                peakId: peakId,
                scope: scope,
                rank: rank,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String peakId,
                required String scope,
                required int rank,
                Value<int> rowid = const Value.absent(),
              }) => PeakRanksCompanion.insert(
                peakId: peakId,
                scope: scope,
                rank: rank,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeakRanksTable, PeakRank>(table),
                  BaseReferences<_$AppDb, $PeakRanksTable, PeakRank>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeakRanksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $PeakRanksTable,
      PeakRank,
      $$PeakRanksTableFilterComposer,
      $$PeakRanksTableOrderingComposer,
      $$PeakRanksTableAnnotationComposer,
      $$PeakRanksTableCreateCompanionBuilder,
      $$PeakRanksTableUpdateCompanionBuilder,
      (PeakRank, BaseReferences<_$AppDb, $PeakRanksTable, PeakRank>),
      PeakRank,
      PrefetchHooks Function()
    >;
typedef $$ClimbsTableCreateCompanionBuilder = ClimbsCompanion Function({
  required String id,
  required String peakId,
  required int year,
  Value<int?> month,
  Value<int?> day,
  Value<String?> route,
  Value<String?> partners,
  Value<String?> notes,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});
typedef $$ClimbsTableUpdateCompanionBuilder = ClimbsCompanion Function({
  Value<String> id,
  Value<String> peakId,
  Value<int> year,
  Value<int?> month,
  Value<int?> day,
  Value<String?> route,
  Value<String?> partners,
  Value<String?> notes,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});

class $$ClimbsTableFilterComposer extends Composer<_$AppDb, $ClimbsTable> {
  $$ClimbsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peakId => $composableBuilder(
    column: $table.peakId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get partners => $composableBuilder(
    column: $table.partners,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClimbsTableOrderingComposer extends Composer<_$AppDb, $ClimbsTable> {
  $$ClimbsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peakId => $composableBuilder(
    column: $table.peakId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partners => $composableBuilder(
    column: $table.partners,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClimbsTableAnnotationComposer extends Composer<_$AppDb, $ClimbsTable> {
  $$ClimbsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get peakId =>
      $composableBuilder(column: $table.peakId, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumn<String> get partners =>
      $composableBuilder(column: $table.partners, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);
}

class $$ClimbsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $ClimbsTable,
          Climb,
          $$ClimbsTableFilterComposer,
          $$ClimbsTableOrderingComposer,
          $$ClimbsTableAnnotationComposer,
          $$ClimbsTableCreateCompanionBuilder,
          $$ClimbsTableUpdateCompanionBuilder,
          (Climb, BaseReferences<_$AppDb, $ClimbsTable, Climb>),
          Climb,
          PrefetchHooks Function()
        > {
  $$ClimbsTableTableManager(_$AppDb db, $ClimbsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClimbsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClimbsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClimbsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> peakId = const Value.absent(),
                Value<int> year = const Value.absent(),
                Value<int?> month = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<String?> route = const Value.absent(),
                Value<String?> partners = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClimbsCompanion(
                id: id,
                peakId: peakId,
                year: year,
                month: month,
                day: day,
                route: route,
                partners: partners,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String peakId,
                required int year,
                Value<int?> month = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<String?> route = const Value.absent(),
                Value<String?> partners = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClimbsCompanion.insert(
                id: id,
                peakId: peakId,
                year: year,
                month: month,
                day: day,
                route: route,
                partners: partners,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClimbsTable, Climb>(table),
                  BaseReferences<_$AppDb, $ClimbsTable, Climb>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClimbsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $ClimbsTable,
      Climb,
      $$ClimbsTableFilterComposer,
      $$ClimbsTableOrderingComposer,
      $$ClimbsTableAnnotationComposer,
      $$ClimbsTableCreateCompanionBuilder,
      $$ClimbsTableUpdateCompanionBuilder,
      (Climb, BaseReferences<_$AppDb, $ClimbsTable, Climb>),
      Climb,
      PrefetchHooks Function()
    >;
typedef $$WishlistTableCreateCompanionBuilder = WishlistCompanion Function({
  required String peakId,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});
typedef $$WishlistTableUpdateCompanionBuilder = WishlistCompanion Function({
  Value<String> peakId,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<int> rowid,
});

class $$WishlistTableFilterComposer extends Composer<_$AppDb, $WishlistTable> {
  $$WishlistTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get peakId => $composableBuilder(
    column: $table.peakId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WishlistTableOrderingComposer
    extends Composer<_$AppDb, $WishlistTable> {
  $$WishlistTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get peakId => $composableBuilder(
    column: $table.peakId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WishlistTableAnnotationComposer
    extends Composer<_$AppDb, $WishlistTable> {
  $$WishlistTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get peakId =>
      $composableBuilder(column: $table.peakId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);
}

class $$WishlistTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $WishlistTable,
          WishlistEntry,
          $$WishlistTableFilterComposer,
          $$WishlistTableOrderingComposer,
          $$WishlistTableAnnotationComposer,
          $$WishlistTableCreateCompanionBuilder,
          $$WishlistTableUpdateCompanionBuilder,
          (
            WishlistEntry,
            BaseReferences<_$AppDb, $WishlistTable, WishlistEntry>,
          ),
          WishlistEntry,
          PrefetchHooks Function()
        > {
  $$WishlistTableTableManager(_$AppDb db, $WishlistTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WishlistTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WishlistTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WishlistTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> peakId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishlistCompanion(
                peakId: peakId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String peakId,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishlistCompanion.insert(
                peakId: peakId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WishlistTable, WishlistEntry>(table),
                  BaseReferences<_$AppDb, $WishlistTable, WishlistEntry>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WishlistTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $WishlistTable,
      WishlistEntry,
      $$WishlistTableFilterComposer,
      $$WishlistTableOrderingComposer,
      $$WishlistTableAnnotationComposer,
      $$WishlistTableCreateCompanionBuilder,
      $$WishlistTableUpdateCompanionBuilder,
      (WishlistEntry, BaseReferences<_$AppDb, $WishlistTable, WishlistEntry>),
      WishlistEntry,
      PrefetchHooks Function()
    >;

class $AppDbManager {
  final _$AppDb _db;
  $AppDbManager(this._db);
  $$PlacesTableTableManager get places =>
      $$PlacesTableTableManager(_db, _db.places);
  $$AreaMarksTableTableManager get areaMarks =>
      $$AreaMarksTableTableManager(_db, _db.areaMarks);
  $$CountriesTableTableManager get countries =>
      $$CountriesTableTableManager(_db, _db.countries);
  $$MetaTableTableManager get meta => $$MetaTableTableManager(_db, _db.meta);
  $$PeaksTableTableManager get peaks =>
      $$PeaksTableTableManager(_db, _db.peaks);
  $$PeakRanksTableTableManager get peakRanks =>
      $$PeakRanksTableTableManager(_db, _db.peakRanks);
  $$ClimbsTableTableManager get climbs =>
      $$ClimbsTableTableManager(_db, _db.climbs);
  $$WishlistTableTableManager get wishlist =>
      $$WishlistTableTableManager(_db, _db.wishlist);
}
