// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProjectsTable extends Projects
    with TableInfo<$ProjectsTable, ProjectRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _isSampleMeta = const VerificationMeta(
    'isSample',
  );
  @override
  late final GeneratedColumn<bool> isSample = GeneratedColumn<bool>(
    'is_sample',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_sample" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    isSample,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'projects';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProjectRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_sample')) {
      context.handle(
        _isSampleMeta,
        isSample.isAcceptableOrUnknown(data['is_sample']!, _isSampleMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProjectRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProjectRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isSample: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_sample'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProjectsTable createAlias(String alias) {
    return $ProjectsTable(attachedDatabase, alias);
  }
}

class ProjectRow extends DataClass implements Insertable<ProjectRow> {
  final int id;
  final String name;
  final bool isSample;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ProjectRow({
    required this.id,
    required this.name,
    required this.isSample,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['is_sample'] = Variable<bool>(isSample);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProjectsCompanion toCompanion(bool nullToAbsent) {
    return ProjectsCompanion(
      id: Value(id),
      name: Value(name),
      isSample: Value(isSample),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProjectRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProjectRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      isSample: serializer.fromJson<bool>(json['isSample']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'isSample': serializer.toJson<bool>(isSample),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ProjectRow copyWith({
    int? id,
    String? name,
    bool? isSample,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ProjectRow(
    id: id ?? this.id,
    name: name ?? this.name,
    isSample: isSample ?? this.isSample,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProjectRow copyWithCompanion(ProjectsCompanion data) {
    return ProjectRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isSample: data.isSample.present ? data.isSample.value : this.isSample,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProjectRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isSample: $isSample, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, isSample, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProjectRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.isSample == this.isSample &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProjectsCompanion extends UpdateCompanion<ProjectRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<bool> isSample;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ProjectsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.isSample = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ProjectsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.isSample = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProjectRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<bool>? isSample,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (isSample != null) 'is_sample': isSample,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ProjectsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<bool>? isSample,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return ProjectsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      isSample: isSample ?? this.isSample,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isSample.present) {
      map['is_sample'] = Variable<bool>(isSample.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isSample: $isSample, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $RoomsTable extends Rooms with TableInfo<$RoomsTable, RoomRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoomsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<int> projectId = GeneratedColumn<int>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES projects (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _cornerUncertaintyMMeta =
      const VerificationMeta('cornerUncertaintyM');
  @override
  late final GeneratedColumn<double> cornerUncertaintyM =
      GeneratedColumn<double>(
        'corner_uncertainty_m',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _scaleUncertaintyMeta = const VerificationMeta(
    'scaleUncertainty',
  );
  @override
  late final GeneratedColumn<double> scaleUncertainty = GeneratedColumn<double>(
    'scale_uncertainty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ceilingHeightMMeta = const VerificationMeta(
    'ceilingHeightM',
  );
  @override
  late final GeneratedColumn<double> ceilingHeightM = GeneratedColumn<double>(
    'ceiling_height_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ceilingUncertaintyMMeta =
      const VerificationMeta('ceilingUncertaintyM');
  @override
  late final GeneratedColumn<double> ceilingUncertaintyM =
      GeneratedColumn<double>(
        'ceiling_uncertainty_m',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  @override
  late final GeneratedColumnWithTypeConverter<MeasurementSource, String>
  ceilingSource = GeneratedColumn<String>(
    'ceiling_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MeasurementSource>($RoomsTable.$converterceilingSource);
  @override
  late final GeneratedColumnWithTypeConverter<ScanTier, String> scanTier =
      GeneratedColumn<String>(
        'scan_tier',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ScanTier>($RoomsTable.$converterscanTier);
  static const VerificationMeta _headingRadMeta = const VerificationMeta(
    'headingRad',
  );
  @override
  late final GeneratedColumn<double> headingRad = GeneratedColumn<double>(
    'heading_rad',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cityIdMeta = const VerificationMeta('cityId');
  @override
  late final GeneratedColumn<String> cityId = GeneratedColumn<String>(
    'city_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    projectId,
    cornerUncertaintyM,
    scaleUncertainty,
    ceilingHeightM,
    ceilingUncertaintyM,
    ceilingSource,
    scanTier,
    headingRad,
    latitude,
    longitude,
    cityId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rooms';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoomRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('corner_uncertainty_m')) {
      context.handle(
        _cornerUncertaintyMMeta,
        cornerUncertaintyM.isAcceptableOrUnknown(
          data['corner_uncertainty_m']!,
          _cornerUncertaintyMMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cornerUncertaintyMMeta);
    }
    if (data.containsKey('scale_uncertainty')) {
      context.handle(
        _scaleUncertaintyMeta,
        scaleUncertainty.isAcceptableOrUnknown(
          data['scale_uncertainty']!,
          _scaleUncertaintyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scaleUncertaintyMeta);
    }
    if (data.containsKey('ceiling_height_m')) {
      context.handle(
        _ceilingHeightMMeta,
        ceilingHeightM.isAcceptableOrUnknown(
          data['ceiling_height_m']!,
          _ceilingHeightMMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ceilingHeightMMeta);
    }
    if (data.containsKey('ceiling_uncertainty_m')) {
      context.handle(
        _ceilingUncertaintyMMeta,
        ceilingUncertaintyM.isAcceptableOrUnknown(
          data['ceiling_uncertainty_m']!,
          _ceilingUncertaintyMMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ceilingUncertaintyMMeta);
    }
    if (data.containsKey('heading_rad')) {
      context.handle(
        _headingRadMeta,
        headingRad.isAcceptableOrUnknown(data['heading_rad']!, _headingRadMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('city_id')) {
      context.handle(
        _cityIdMeta,
        cityId.isAcceptableOrUnknown(data['city_id']!, _cityIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoomRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoomRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}project_id'],
      )!,
      cornerUncertaintyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}corner_uncertainty_m'],
      )!,
      scaleUncertainty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}scale_uncertainty'],
      )!,
      ceilingHeightM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ceiling_height_m'],
      )!,
      ceilingUncertaintyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ceiling_uncertainty_m'],
      )!,
      ceilingSource: $RoomsTable.$converterceilingSource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}ceiling_source'],
        )!,
      ),
      scanTier: $RoomsTable.$converterscanTier.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}scan_tier'],
        )!,
      ),
      headingRad: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}heading_rad'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      cityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_id'],
      ),
    );
  }

  @override
  $RoomsTable createAlias(String alias) {
    return $RoomsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MeasurementSource, String, String>
  $converterceilingSource = const EnumNameConverter<MeasurementSource>(
    MeasurementSource.values,
  );
  static JsonTypeConverter2<ScanTier, String, String> $converterscanTier =
      const EnumNameConverter<ScanTier>(ScanTier.values);
}

class RoomRow extends DataClass implements Insertable<RoomRow> {
  final int id;
  final int projectId;
  final double cornerUncertaintyM;
  final double scaleUncertainty;
  final double ceilingHeightM;
  final double ceilingUncertaintyM;
  final MeasurementSource ceilingSource;
  final ScanTier scanTier;
  final double? headingRad;
  final double? latitude;
  final double? longitude;

  /// See `cities.dart`. Null for a typed place.
  final String? cityId;
  const RoomRow({
    required this.id,
    required this.projectId,
    required this.cornerUncertaintyM,
    required this.scaleUncertainty,
    required this.ceilingHeightM,
    required this.ceilingUncertaintyM,
    required this.ceilingSource,
    required this.scanTier,
    this.headingRad,
    this.latitude,
    this.longitude,
    this.cityId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['project_id'] = Variable<int>(projectId);
    map['corner_uncertainty_m'] = Variable<double>(cornerUncertaintyM);
    map['scale_uncertainty'] = Variable<double>(scaleUncertainty);
    map['ceiling_height_m'] = Variable<double>(ceilingHeightM);
    map['ceiling_uncertainty_m'] = Variable<double>(ceilingUncertaintyM);
    {
      map['ceiling_source'] = Variable<String>(
        $RoomsTable.$converterceilingSource.toSql(ceilingSource),
      );
    }
    {
      map['scan_tier'] = Variable<String>(
        $RoomsTable.$converterscanTier.toSql(scanTier),
      );
    }
    if (!nullToAbsent || headingRad != null) {
      map['heading_rad'] = Variable<double>(headingRad);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || cityId != null) {
      map['city_id'] = Variable<String>(cityId);
    }
    return map;
  }

  RoomsCompanion toCompanion(bool nullToAbsent) {
    return RoomsCompanion(
      id: Value(id),
      projectId: Value(projectId),
      cornerUncertaintyM: Value(cornerUncertaintyM),
      scaleUncertainty: Value(scaleUncertainty),
      ceilingHeightM: Value(ceilingHeightM),
      ceilingUncertaintyM: Value(ceilingUncertaintyM),
      ceilingSource: Value(ceilingSource),
      scanTier: Value(scanTier),
      headingRad: headingRad == null && nullToAbsent
          ? const Value.absent()
          : Value(headingRad),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      cityId: cityId == null && nullToAbsent
          ? const Value.absent()
          : Value(cityId),
    );
  }

  factory RoomRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoomRow(
      id: serializer.fromJson<int>(json['id']),
      projectId: serializer.fromJson<int>(json['projectId']),
      cornerUncertaintyM: serializer.fromJson<double>(
        json['cornerUncertaintyM'],
      ),
      scaleUncertainty: serializer.fromJson<double>(json['scaleUncertainty']),
      ceilingHeightM: serializer.fromJson<double>(json['ceilingHeightM']),
      ceilingUncertaintyM: serializer.fromJson<double>(
        json['ceilingUncertaintyM'],
      ),
      ceilingSource: $RoomsTable.$converterceilingSource.fromJson(
        serializer.fromJson<String>(json['ceilingSource']),
      ),
      scanTier: $RoomsTable.$converterscanTier.fromJson(
        serializer.fromJson<String>(json['scanTier']),
      ),
      headingRad: serializer.fromJson<double?>(json['headingRad']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      cityId: serializer.fromJson<String?>(json['cityId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'projectId': serializer.toJson<int>(projectId),
      'cornerUncertaintyM': serializer.toJson<double>(cornerUncertaintyM),
      'scaleUncertainty': serializer.toJson<double>(scaleUncertainty),
      'ceilingHeightM': serializer.toJson<double>(ceilingHeightM),
      'ceilingUncertaintyM': serializer.toJson<double>(ceilingUncertaintyM),
      'ceilingSource': serializer.toJson<String>(
        $RoomsTable.$converterceilingSource.toJson(ceilingSource),
      ),
      'scanTier': serializer.toJson<String>(
        $RoomsTable.$converterscanTier.toJson(scanTier),
      ),
      'headingRad': serializer.toJson<double?>(headingRad),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'cityId': serializer.toJson<String?>(cityId),
    };
  }

  RoomRow copyWith({
    int? id,
    int? projectId,
    double? cornerUncertaintyM,
    double? scaleUncertainty,
    double? ceilingHeightM,
    double? ceilingUncertaintyM,
    MeasurementSource? ceilingSource,
    ScanTier? scanTier,
    Value<double?> headingRad = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> cityId = const Value.absent(),
  }) => RoomRow(
    id: id ?? this.id,
    projectId: projectId ?? this.projectId,
    cornerUncertaintyM: cornerUncertaintyM ?? this.cornerUncertaintyM,
    scaleUncertainty: scaleUncertainty ?? this.scaleUncertainty,
    ceilingHeightM: ceilingHeightM ?? this.ceilingHeightM,
    ceilingUncertaintyM: ceilingUncertaintyM ?? this.ceilingUncertaintyM,
    ceilingSource: ceilingSource ?? this.ceilingSource,
    scanTier: scanTier ?? this.scanTier,
    headingRad: headingRad.present ? headingRad.value : this.headingRad,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    cityId: cityId.present ? cityId.value : this.cityId,
  );
  RoomRow copyWithCompanion(RoomsCompanion data) {
    return RoomRow(
      id: data.id.present ? data.id.value : this.id,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      cornerUncertaintyM: data.cornerUncertaintyM.present
          ? data.cornerUncertaintyM.value
          : this.cornerUncertaintyM,
      scaleUncertainty: data.scaleUncertainty.present
          ? data.scaleUncertainty.value
          : this.scaleUncertainty,
      ceilingHeightM: data.ceilingHeightM.present
          ? data.ceilingHeightM.value
          : this.ceilingHeightM,
      ceilingUncertaintyM: data.ceilingUncertaintyM.present
          ? data.ceilingUncertaintyM.value
          : this.ceilingUncertaintyM,
      ceilingSource: data.ceilingSource.present
          ? data.ceilingSource.value
          : this.ceilingSource,
      scanTier: data.scanTier.present ? data.scanTier.value : this.scanTier,
      headingRad: data.headingRad.present
          ? data.headingRad.value
          : this.headingRad,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      cityId: data.cityId.present ? data.cityId.value : this.cityId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoomRow(')
          ..write('id: $id, ')
          ..write('projectId: $projectId, ')
          ..write('cornerUncertaintyM: $cornerUncertaintyM, ')
          ..write('scaleUncertainty: $scaleUncertainty, ')
          ..write('ceilingHeightM: $ceilingHeightM, ')
          ..write('ceilingUncertaintyM: $ceilingUncertaintyM, ')
          ..write('ceilingSource: $ceilingSource, ')
          ..write('scanTier: $scanTier, ')
          ..write('headingRad: $headingRad, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('cityId: $cityId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    projectId,
    cornerUncertaintyM,
    scaleUncertainty,
    ceilingHeightM,
    ceilingUncertaintyM,
    ceilingSource,
    scanTier,
    headingRad,
    latitude,
    longitude,
    cityId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoomRow &&
          other.id == this.id &&
          other.projectId == this.projectId &&
          other.cornerUncertaintyM == this.cornerUncertaintyM &&
          other.scaleUncertainty == this.scaleUncertainty &&
          other.ceilingHeightM == this.ceilingHeightM &&
          other.ceilingUncertaintyM == this.ceilingUncertaintyM &&
          other.ceilingSource == this.ceilingSource &&
          other.scanTier == this.scanTier &&
          other.headingRad == this.headingRad &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.cityId == this.cityId);
}

class RoomsCompanion extends UpdateCompanion<RoomRow> {
  final Value<int> id;
  final Value<int> projectId;
  final Value<double> cornerUncertaintyM;
  final Value<double> scaleUncertainty;
  final Value<double> ceilingHeightM;
  final Value<double> ceilingUncertaintyM;
  final Value<MeasurementSource> ceilingSource;
  final Value<ScanTier> scanTier;
  final Value<double?> headingRad;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> cityId;
  const RoomsCompanion({
    this.id = const Value.absent(),
    this.projectId = const Value.absent(),
    this.cornerUncertaintyM = const Value.absent(),
    this.scaleUncertainty = const Value.absent(),
    this.ceilingHeightM = const Value.absent(),
    this.ceilingUncertaintyM = const Value.absent(),
    this.ceilingSource = const Value.absent(),
    this.scanTier = const Value.absent(),
    this.headingRad = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.cityId = const Value.absent(),
  });
  RoomsCompanion.insert({
    this.id = const Value.absent(),
    required int projectId,
    required double cornerUncertaintyM,
    required double scaleUncertainty,
    required double ceilingHeightM,
    required double ceilingUncertaintyM,
    required MeasurementSource ceilingSource,
    required ScanTier scanTier,
    this.headingRad = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.cityId = const Value.absent(),
  }) : projectId = Value(projectId),
       cornerUncertaintyM = Value(cornerUncertaintyM),
       scaleUncertainty = Value(scaleUncertainty),
       ceilingHeightM = Value(ceilingHeightM),
       ceilingUncertaintyM = Value(ceilingUncertaintyM),
       ceilingSource = Value(ceilingSource),
       scanTier = Value(scanTier);
  static Insertable<RoomRow> custom({
    Expression<int>? id,
    Expression<int>? projectId,
    Expression<double>? cornerUncertaintyM,
    Expression<double>? scaleUncertainty,
    Expression<double>? ceilingHeightM,
    Expression<double>? ceilingUncertaintyM,
    Expression<String>? ceilingSource,
    Expression<String>? scanTier,
    Expression<double>? headingRad,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? cityId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (projectId != null) 'project_id': projectId,
      if (cornerUncertaintyM != null)
        'corner_uncertainty_m': cornerUncertaintyM,
      if (scaleUncertainty != null) 'scale_uncertainty': scaleUncertainty,
      if (ceilingHeightM != null) 'ceiling_height_m': ceilingHeightM,
      if (ceilingUncertaintyM != null)
        'ceiling_uncertainty_m': ceilingUncertaintyM,
      if (ceilingSource != null) 'ceiling_source': ceilingSource,
      if (scanTier != null) 'scan_tier': scanTier,
      if (headingRad != null) 'heading_rad': headingRad,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (cityId != null) 'city_id': cityId,
    });
  }

  RoomsCompanion copyWith({
    Value<int>? id,
    Value<int>? projectId,
    Value<double>? cornerUncertaintyM,
    Value<double>? scaleUncertainty,
    Value<double>? ceilingHeightM,
    Value<double>? ceilingUncertaintyM,
    Value<MeasurementSource>? ceilingSource,
    Value<ScanTier>? scanTier,
    Value<double?>? headingRad,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? cityId,
  }) {
    return RoomsCompanion(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      cornerUncertaintyM: cornerUncertaintyM ?? this.cornerUncertaintyM,
      scaleUncertainty: scaleUncertainty ?? this.scaleUncertainty,
      ceilingHeightM: ceilingHeightM ?? this.ceilingHeightM,
      ceilingUncertaintyM: ceilingUncertaintyM ?? this.ceilingUncertaintyM,
      ceilingSource: ceilingSource ?? this.ceilingSource,
      scanTier: scanTier ?? this.scanTier,
      headingRad: headingRad ?? this.headingRad,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      cityId: cityId ?? this.cityId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<int>(projectId.value);
    }
    if (cornerUncertaintyM.present) {
      map['corner_uncertainty_m'] = Variable<double>(cornerUncertaintyM.value);
    }
    if (scaleUncertainty.present) {
      map['scale_uncertainty'] = Variable<double>(scaleUncertainty.value);
    }
    if (ceilingHeightM.present) {
      map['ceiling_height_m'] = Variable<double>(ceilingHeightM.value);
    }
    if (ceilingUncertaintyM.present) {
      map['ceiling_uncertainty_m'] = Variable<double>(
        ceilingUncertaintyM.value,
      );
    }
    if (ceilingSource.present) {
      map['ceiling_source'] = Variable<String>(
        $RoomsTable.$converterceilingSource.toSql(ceilingSource.value),
      );
    }
    if (scanTier.present) {
      map['scan_tier'] = Variable<String>(
        $RoomsTable.$converterscanTier.toSql(scanTier.value),
      );
    }
    if (headingRad.present) {
      map['heading_rad'] = Variable<double>(headingRad.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (cityId.present) {
      map['city_id'] = Variable<String>(cityId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoomsCompanion(')
          ..write('id: $id, ')
          ..write('projectId: $projectId, ')
          ..write('cornerUncertaintyM: $cornerUncertaintyM, ')
          ..write('scaleUncertainty: $scaleUncertainty, ')
          ..write('ceilingHeightM: $ceilingHeightM, ')
          ..write('ceilingUncertaintyM: $ceilingUncertaintyM, ')
          ..write('ceilingSource: $ceilingSource, ')
          ..write('scanTier: $scanTier, ')
          ..write('headingRad: $headingRad, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('cityId: $cityId')
          ..write(')'))
        .toString();
  }
}

class $RoomCornersTable extends RoomCorners
    with TableInfo<$RoomCornersTable, RoomCorner> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoomCornersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _roomIdMeta = const VerificationMeta('roomId');
  @override
  late final GeneratedColumn<int> roomId = GeneratedColumn<int>(
    'room_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES rooms (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xMMeta = const VerificationMeta('xM');
  @override
  late final GeneratedColumn<double> xM = GeneratedColumn<double>(
    'x_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zMMeta = const VerificationMeta('zM');
  @override
  late final GeneratedColumn<double> zM = GeneratedColumn<double>(
    'z_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wallTypedMeta = const VerificationMeta(
    'wallTyped',
  );
  @override
  late final GeneratedColumn<bool> wallTyped = GeneratedColumn<bool>(
    'wall_typed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("wall_typed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _wallGuessedMeta = const VerificationMeta(
    'wallGuessed',
  );
  @override
  late final GeneratedColumn<bool> wallGuessed = GeneratedColumn<bool>(
    'wall_guessed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("wall_guessed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    roomId,
    position,
    xM,
    zM,
    wallTyped,
    wallGuessed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'room_corners';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoomCorner> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('room_id')) {
      context.handle(
        _roomIdMeta,
        roomId.isAcceptableOrUnknown(data['room_id']!, _roomIdMeta),
      );
    } else if (isInserting) {
      context.missing(_roomIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('x_m')) {
      context.handle(_xMMeta, xM.isAcceptableOrUnknown(data['x_m']!, _xMMeta));
    } else if (isInserting) {
      context.missing(_xMMeta);
    }
    if (data.containsKey('z_m')) {
      context.handle(_zMMeta, zM.isAcceptableOrUnknown(data['z_m']!, _zMMeta));
    } else if (isInserting) {
      context.missing(_zMMeta);
    }
    if (data.containsKey('wall_typed')) {
      context.handle(
        _wallTypedMeta,
        wallTyped.isAcceptableOrUnknown(data['wall_typed']!, _wallTypedMeta),
      );
    }
    if (data.containsKey('wall_guessed')) {
      context.handle(
        _wallGuessedMeta,
        wallGuessed.isAcceptableOrUnknown(
          data['wall_guessed']!,
          _wallGuessedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {roomId, position};
  @override
  RoomCorner map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoomCorner(
      roomId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}room_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      xM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x_m'],
      )!,
      zM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}z_m'],
      )!,
      wallTyped: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}wall_typed'],
      )!,
      wallGuessed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}wall_guessed'],
      )!,
    );
  }

  @override
  $RoomCornersTable createAlias(String alias) {
    return $RoomCornersTable(attachedDatabase, alias);
  }
}

class RoomCorner extends DataClass implements Insertable<RoomCorner> {
  final int roomId;

  /// Order of the corner around the room.
  final int position;
  final double xM;
  final double zM;

  /// The wall from this corner to the next was measured with a tape.
  final bool wallTyped;

  /// The camera did not see that wall well enough. Its place is a guess.
  final bool wallGuessed;
  const RoomCorner({
    required this.roomId,
    required this.position,
    required this.xM,
    required this.zM,
    required this.wallTyped,
    required this.wallGuessed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['room_id'] = Variable<int>(roomId);
    map['position'] = Variable<int>(position);
    map['x_m'] = Variable<double>(xM);
    map['z_m'] = Variable<double>(zM);
    map['wall_typed'] = Variable<bool>(wallTyped);
    map['wall_guessed'] = Variable<bool>(wallGuessed);
    return map;
  }

  RoomCornersCompanion toCompanion(bool nullToAbsent) {
    return RoomCornersCompanion(
      roomId: Value(roomId),
      position: Value(position),
      xM: Value(xM),
      zM: Value(zM),
      wallTyped: Value(wallTyped),
      wallGuessed: Value(wallGuessed),
    );
  }

  factory RoomCorner.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoomCorner(
      roomId: serializer.fromJson<int>(json['roomId']),
      position: serializer.fromJson<int>(json['position']),
      xM: serializer.fromJson<double>(json['xM']),
      zM: serializer.fromJson<double>(json['zM']),
      wallTyped: serializer.fromJson<bool>(json['wallTyped']),
      wallGuessed: serializer.fromJson<bool>(json['wallGuessed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'roomId': serializer.toJson<int>(roomId),
      'position': serializer.toJson<int>(position),
      'xM': serializer.toJson<double>(xM),
      'zM': serializer.toJson<double>(zM),
      'wallTyped': serializer.toJson<bool>(wallTyped),
      'wallGuessed': serializer.toJson<bool>(wallGuessed),
    };
  }

  RoomCorner copyWith({
    int? roomId,
    int? position,
    double? xM,
    double? zM,
    bool? wallTyped,
    bool? wallGuessed,
  }) => RoomCorner(
    roomId: roomId ?? this.roomId,
    position: position ?? this.position,
    xM: xM ?? this.xM,
    zM: zM ?? this.zM,
    wallTyped: wallTyped ?? this.wallTyped,
    wallGuessed: wallGuessed ?? this.wallGuessed,
  );
  RoomCorner copyWithCompanion(RoomCornersCompanion data) {
    return RoomCorner(
      roomId: data.roomId.present ? data.roomId.value : this.roomId,
      position: data.position.present ? data.position.value : this.position,
      xM: data.xM.present ? data.xM.value : this.xM,
      zM: data.zM.present ? data.zM.value : this.zM,
      wallTyped: data.wallTyped.present ? data.wallTyped.value : this.wallTyped,
      wallGuessed: data.wallGuessed.present
          ? data.wallGuessed.value
          : this.wallGuessed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoomCorner(')
          ..write('roomId: $roomId, ')
          ..write('position: $position, ')
          ..write('xM: $xM, ')
          ..write('zM: $zM, ')
          ..write('wallTyped: $wallTyped, ')
          ..write('wallGuessed: $wallGuessed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(roomId, position, xM, zM, wallTyped, wallGuessed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoomCorner &&
          other.roomId == this.roomId &&
          other.position == this.position &&
          other.xM == this.xM &&
          other.zM == this.zM &&
          other.wallTyped == this.wallTyped &&
          other.wallGuessed == this.wallGuessed);
}

class RoomCornersCompanion extends UpdateCompanion<RoomCorner> {
  final Value<int> roomId;
  final Value<int> position;
  final Value<double> xM;
  final Value<double> zM;
  final Value<bool> wallTyped;
  final Value<bool> wallGuessed;
  final Value<int> rowid;
  const RoomCornersCompanion({
    this.roomId = const Value.absent(),
    this.position = const Value.absent(),
    this.xM = const Value.absent(),
    this.zM = const Value.absent(),
    this.wallTyped = const Value.absent(),
    this.wallGuessed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoomCornersCompanion.insert({
    required int roomId,
    required int position,
    required double xM,
    required double zM,
    this.wallTyped = const Value.absent(),
    this.wallGuessed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : roomId = Value(roomId),
       position = Value(position),
       xM = Value(xM),
       zM = Value(zM);
  static Insertable<RoomCorner> custom({
    Expression<int>? roomId,
    Expression<int>? position,
    Expression<double>? xM,
    Expression<double>? zM,
    Expression<bool>? wallTyped,
    Expression<bool>? wallGuessed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (roomId != null) 'room_id': roomId,
      if (position != null) 'position': position,
      if (xM != null) 'x_m': xM,
      if (zM != null) 'z_m': zM,
      if (wallTyped != null) 'wall_typed': wallTyped,
      if (wallGuessed != null) 'wall_guessed': wallGuessed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoomCornersCompanion copyWith({
    Value<int>? roomId,
    Value<int>? position,
    Value<double>? xM,
    Value<double>? zM,
    Value<bool>? wallTyped,
    Value<bool>? wallGuessed,
    Value<int>? rowid,
  }) {
    return RoomCornersCompanion(
      roomId: roomId ?? this.roomId,
      position: position ?? this.position,
      xM: xM ?? this.xM,
      zM: zM ?? this.zM,
      wallTyped: wallTyped ?? this.wallTyped,
      wallGuessed: wallGuessed ?? this.wallGuessed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (roomId.present) {
      map['room_id'] = Variable<int>(roomId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (xM.present) {
      map['x_m'] = Variable<double>(xM.value);
    }
    if (zM.present) {
      map['z_m'] = Variable<double>(zM.value);
    }
    if (wallTyped.present) {
      map['wall_typed'] = Variable<bool>(wallTyped.value);
    }
    if (wallGuessed.present) {
      map['wall_guessed'] = Variable<bool>(wallGuessed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoomCornersCompanion(')
          ..write('roomId: $roomId, ')
          ..write('position: $position, ')
          ..write('xM: $xM, ')
          ..write('zM: $zM, ')
          ..write('wallTyped: $wallTyped, ')
          ..write('wallGuessed: $wallGuessed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OpeningsTable extends Openings
    with TableInfo<$OpeningsTable, OpeningRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OpeningsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _roomIdMeta = const VerificationMeta('roomId');
  @override
  late final GeneratedColumn<int> roomId = GeneratedColumn<int>(
    'room_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES rooms (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<OpeningKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OpeningKind>($OpeningsTable.$converterkind);
  static const VerificationMeta _wallIndexMeta = const VerificationMeta(
    'wallIndex',
  );
  @override
  late final GeneratedColumn<int> wallIndex = GeneratedColumn<int>(
    'wall_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offsetMMeta = const VerificationMeta(
    'offsetM',
  );
  @override
  late final GeneratedColumn<double> offsetM = GeneratedColumn<double>(
    'offset_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMMeta = const VerificationMeta('widthM');
  @override
  late final GeneratedColumn<double> widthM = GeneratedColumn<double>(
    'width_m',
    aliasedName,
    false,
    check: () => ComparableExpr(widthM).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMMeta = const VerificationMeta(
    'heightM',
  );
  @override
  late final GeneratedColumn<double> heightM = GeneratedColumn<double>(
    'height_m',
    aliasedName,
    false,
    check: () => ComparableExpr(heightM).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sillHeightMMeta = const VerificationMeta(
    'sillHeightM',
  );
  @override
  late final GeneratedColumn<double> sillHeightM = GeneratedColumn<double>(
    'sill_height_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<HingeSide?, String> hinge =
      GeneratedColumn<String>(
        'hinge',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<HingeSide?>($OpeningsTable.$converterhingen);
  @override
  late final GeneratedColumnWithTypeConverter<DoorSwing?, String> swing =
      GeneratedColumn<String>(
        'swing',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DoorSwing?>($OpeningsTable.$converterswingn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    roomId,
    kind,
    wallIndex,
    offsetM,
    widthM,
    heightM,
    sillHeightM,
    hinge,
    swing,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'openings';
  @override
  VerificationContext validateIntegrity(
    Insertable<OpeningRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('room_id')) {
      context.handle(
        _roomIdMeta,
        roomId.isAcceptableOrUnknown(data['room_id']!, _roomIdMeta),
      );
    } else if (isInserting) {
      context.missing(_roomIdMeta);
    }
    if (data.containsKey('wall_index')) {
      context.handle(
        _wallIndexMeta,
        wallIndex.isAcceptableOrUnknown(data['wall_index']!, _wallIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_wallIndexMeta);
    }
    if (data.containsKey('offset_m')) {
      context.handle(
        _offsetMMeta,
        offsetM.isAcceptableOrUnknown(data['offset_m']!, _offsetMMeta),
      );
    } else if (isInserting) {
      context.missing(_offsetMMeta);
    }
    if (data.containsKey('width_m')) {
      context.handle(
        _widthMMeta,
        widthM.isAcceptableOrUnknown(data['width_m']!, _widthMMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMMeta);
    }
    if (data.containsKey('height_m')) {
      context.handle(
        _heightMMeta,
        heightM.isAcceptableOrUnknown(data['height_m']!, _heightMMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMMeta);
    }
    if (data.containsKey('sill_height_m')) {
      context.handle(
        _sillHeightMMeta,
        sillHeightM.isAcceptableOrUnknown(
          data['sill_height_m']!,
          _sillHeightMMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sillHeightMMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OpeningRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OpeningRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      roomId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}room_id'],
      )!,
      kind: $OpeningsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      wallIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wall_index'],
      )!,
      offsetM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}offset_m'],
      )!,
      widthM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width_m'],
      )!,
      heightM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_m'],
      )!,
      sillHeightM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sill_height_m'],
      )!,
      hinge: $OpeningsTable.$converterhingen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}hinge'],
        ),
      ),
      swing: $OpeningsTable.$converterswingn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}swing'],
        ),
      ),
    );
  }

  @override
  $OpeningsTable createAlias(String alias) {
    return $OpeningsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OpeningKind, String, String> $converterkind =
      const EnumNameConverter<OpeningKind>(OpeningKind.values);
  static JsonTypeConverter2<HingeSide, String, String> $converterhinge =
      const EnumNameConverter<HingeSide>(HingeSide.values);
  static JsonTypeConverter2<HingeSide?, String?, String?> $converterhingen =
      JsonTypeConverter2.asNullable($converterhinge);
  static JsonTypeConverter2<DoorSwing, String, String> $converterswing =
      const EnumNameConverter<DoorSwing>(DoorSwing.values);
  static JsonTypeConverter2<DoorSwing?, String?, String?> $converterswingn =
      JsonTypeConverter2.asNullable($converterswing);
}

class OpeningRow extends DataClass implements Insertable<OpeningRow> {
  final int id;
  final int roomId;
  final OpeningKind kind;
  final int wallIndex;
  final double offsetM;
  final double widthM;
  final double heightM;
  final double sillHeightM;
  final HingeSide? hinge;
  final DoorSwing? swing;
  const OpeningRow({
    required this.id,
    required this.roomId,
    required this.kind,
    required this.wallIndex,
    required this.offsetM,
    required this.widthM,
    required this.heightM,
    required this.sillHeightM,
    this.hinge,
    this.swing,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['room_id'] = Variable<int>(roomId);
    {
      map['kind'] = Variable<String>($OpeningsTable.$converterkind.toSql(kind));
    }
    map['wall_index'] = Variable<int>(wallIndex);
    map['offset_m'] = Variable<double>(offsetM);
    map['width_m'] = Variable<double>(widthM);
    map['height_m'] = Variable<double>(heightM);
    map['sill_height_m'] = Variable<double>(sillHeightM);
    if (!nullToAbsent || hinge != null) {
      map['hinge'] = Variable<String>(
        $OpeningsTable.$converterhingen.toSql(hinge),
      );
    }
    if (!nullToAbsent || swing != null) {
      map['swing'] = Variable<String>(
        $OpeningsTable.$converterswingn.toSql(swing),
      );
    }
    return map;
  }

  OpeningsCompanion toCompanion(bool nullToAbsent) {
    return OpeningsCompanion(
      id: Value(id),
      roomId: Value(roomId),
      kind: Value(kind),
      wallIndex: Value(wallIndex),
      offsetM: Value(offsetM),
      widthM: Value(widthM),
      heightM: Value(heightM),
      sillHeightM: Value(sillHeightM),
      hinge: hinge == null && nullToAbsent
          ? const Value.absent()
          : Value(hinge),
      swing: swing == null && nullToAbsent
          ? const Value.absent()
          : Value(swing),
    );
  }

  factory OpeningRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OpeningRow(
      id: serializer.fromJson<int>(json['id']),
      roomId: serializer.fromJson<int>(json['roomId']),
      kind: $OpeningsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      wallIndex: serializer.fromJson<int>(json['wallIndex']),
      offsetM: serializer.fromJson<double>(json['offsetM']),
      widthM: serializer.fromJson<double>(json['widthM']),
      heightM: serializer.fromJson<double>(json['heightM']),
      sillHeightM: serializer.fromJson<double>(json['sillHeightM']),
      hinge: $OpeningsTable.$converterhingen.fromJson(
        serializer.fromJson<String?>(json['hinge']),
      ),
      swing: $OpeningsTable.$converterswingn.fromJson(
        serializer.fromJson<String?>(json['swing']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'roomId': serializer.toJson<int>(roomId),
      'kind': serializer.toJson<String>(
        $OpeningsTable.$converterkind.toJson(kind),
      ),
      'wallIndex': serializer.toJson<int>(wallIndex),
      'offsetM': serializer.toJson<double>(offsetM),
      'widthM': serializer.toJson<double>(widthM),
      'heightM': serializer.toJson<double>(heightM),
      'sillHeightM': serializer.toJson<double>(sillHeightM),
      'hinge': serializer.toJson<String?>(
        $OpeningsTable.$converterhingen.toJson(hinge),
      ),
      'swing': serializer.toJson<String?>(
        $OpeningsTable.$converterswingn.toJson(swing),
      ),
    };
  }

  OpeningRow copyWith({
    int? id,
    int? roomId,
    OpeningKind? kind,
    int? wallIndex,
    double? offsetM,
    double? widthM,
    double? heightM,
    double? sillHeightM,
    Value<HingeSide?> hinge = const Value.absent(),
    Value<DoorSwing?> swing = const Value.absent(),
  }) => OpeningRow(
    id: id ?? this.id,
    roomId: roomId ?? this.roomId,
    kind: kind ?? this.kind,
    wallIndex: wallIndex ?? this.wallIndex,
    offsetM: offsetM ?? this.offsetM,
    widthM: widthM ?? this.widthM,
    heightM: heightM ?? this.heightM,
    sillHeightM: sillHeightM ?? this.sillHeightM,
    hinge: hinge.present ? hinge.value : this.hinge,
    swing: swing.present ? swing.value : this.swing,
  );
  OpeningRow copyWithCompanion(OpeningsCompanion data) {
    return OpeningRow(
      id: data.id.present ? data.id.value : this.id,
      roomId: data.roomId.present ? data.roomId.value : this.roomId,
      kind: data.kind.present ? data.kind.value : this.kind,
      wallIndex: data.wallIndex.present ? data.wallIndex.value : this.wallIndex,
      offsetM: data.offsetM.present ? data.offsetM.value : this.offsetM,
      widthM: data.widthM.present ? data.widthM.value : this.widthM,
      heightM: data.heightM.present ? data.heightM.value : this.heightM,
      sillHeightM: data.sillHeightM.present
          ? data.sillHeightM.value
          : this.sillHeightM,
      hinge: data.hinge.present ? data.hinge.value : this.hinge,
      swing: data.swing.present ? data.swing.value : this.swing,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OpeningRow(')
          ..write('id: $id, ')
          ..write('roomId: $roomId, ')
          ..write('kind: $kind, ')
          ..write('wallIndex: $wallIndex, ')
          ..write('offsetM: $offsetM, ')
          ..write('widthM: $widthM, ')
          ..write('heightM: $heightM, ')
          ..write('sillHeightM: $sillHeightM, ')
          ..write('hinge: $hinge, ')
          ..write('swing: $swing')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    roomId,
    kind,
    wallIndex,
    offsetM,
    widthM,
    heightM,
    sillHeightM,
    hinge,
    swing,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OpeningRow &&
          other.id == this.id &&
          other.roomId == this.roomId &&
          other.kind == this.kind &&
          other.wallIndex == this.wallIndex &&
          other.offsetM == this.offsetM &&
          other.widthM == this.widthM &&
          other.heightM == this.heightM &&
          other.sillHeightM == this.sillHeightM &&
          other.hinge == this.hinge &&
          other.swing == this.swing);
}

class OpeningsCompanion extends UpdateCompanion<OpeningRow> {
  final Value<int> id;
  final Value<int> roomId;
  final Value<OpeningKind> kind;
  final Value<int> wallIndex;
  final Value<double> offsetM;
  final Value<double> widthM;
  final Value<double> heightM;
  final Value<double> sillHeightM;
  final Value<HingeSide?> hinge;
  final Value<DoorSwing?> swing;
  const OpeningsCompanion({
    this.id = const Value.absent(),
    this.roomId = const Value.absent(),
    this.kind = const Value.absent(),
    this.wallIndex = const Value.absent(),
    this.offsetM = const Value.absent(),
    this.widthM = const Value.absent(),
    this.heightM = const Value.absent(),
    this.sillHeightM = const Value.absent(),
    this.hinge = const Value.absent(),
    this.swing = const Value.absent(),
  });
  OpeningsCompanion.insert({
    this.id = const Value.absent(),
    required int roomId,
    required OpeningKind kind,
    required int wallIndex,
    required double offsetM,
    required double widthM,
    required double heightM,
    required double sillHeightM,
    this.hinge = const Value.absent(),
    this.swing = const Value.absent(),
  }) : roomId = Value(roomId),
       kind = Value(kind),
       wallIndex = Value(wallIndex),
       offsetM = Value(offsetM),
       widthM = Value(widthM),
       heightM = Value(heightM),
       sillHeightM = Value(sillHeightM);
  static Insertable<OpeningRow> custom({
    Expression<int>? id,
    Expression<int>? roomId,
    Expression<String>? kind,
    Expression<int>? wallIndex,
    Expression<double>? offsetM,
    Expression<double>? widthM,
    Expression<double>? heightM,
    Expression<double>? sillHeightM,
    Expression<String>? hinge,
    Expression<String>? swing,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (roomId != null) 'room_id': roomId,
      if (kind != null) 'kind': kind,
      if (wallIndex != null) 'wall_index': wallIndex,
      if (offsetM != null) 'offset_m': offsetM,
      if (widthM != null) 'width_m': widthM,
      if (heightM != null) 'height_m': heightM,
      if (sillHeightM != null) 'sill_height_m': sillHeightM,
      if (hinge != null) 'hinge': hinge,
      if (swing != null) 'swing': swing,
    });
  }

  OpeningsCompanion copyWith({
    Value<int>? id,
    Value<int>? roomId,
    Value<OpeningKind>? kind,
    Value<int>? wallIndex,
    Value<double>? offsetM,
    Value<double>? widthM,
    Value<double>? heightM,
    Value<double>? sillHeightM,
    Value<HingeSide?>? hinge,
    Value<DoorSwing?>? swing,
  }) {
    return OpeningsCompanion(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      kind: kind ?? this.kind,
      wallIndex: wallIndex ?? this.wallIndex,
      offsetM: offsetM ?? this.offsetM,
      widthM: widthM ?? this.widthM,
      heightM: heightM ?? this.heightM,
      sillHeightM: sillHeightM ?? this.sillHeightM,
      hinge: hinge ?? this.hinge,
      swing: swing ?? this.swing,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (roomId.present) {
      map['room_id'] = Variable<int>(roomId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $OpeningsTable.$converterkind.toSql(kind.value),
      );
    }
    if (wallIndex.present) {
      map['wall_index'] = Variable<int>(wallIndex.value);
    }
    if (offsetM.present) {
      map['offset_m'] = Variable<double>(offsetM.value);
    }
    if (widthM.present) {
      map['width_m'] = Variable<double>(widthM.value);
    }
    if (heightM.present) {
      map['height_m'] = Variable<double>(heightM.value);
    }
    if (sillHeightM.present) {
      map['sill_height_m'] = Variable<double>(sillHeightM.value);
    }
    if (hinge.present) {
      map['hinge'] = Variable<String>(
        $OpeningsTable.$converterhingen.toSql(hinge.value),
      );
    }
    if (swing.present) {
      map['swing'] = Variable<String>(
        $OpeningsTable.$converterswingn.toSql(swing.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OpeningsCompanion(')
          ..write('id: $id, ')
          ..write('roomId: $roomId, ')
          ..write('kind: $kind, ')
          ..write('wallIndex: $wallIndex, ')
          ..write('offsetM: $offsetM, ')
          ..write('widthM: $widthM, ')
          ..write('heightM: $heightM, ')
          ..write('sillHeightM: $sillHeightM, ')
          ..write('hinge: $hinge, ')
          ..write('swing: $swing')
          ..write(')'))
        .toString();
  }
}

class $LayoutsTable extends Layouts with TableInfo<$LayoutsTable, LayoutRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LayoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _roomIdMeta = const VerificationMeta('roomId');
  @override
  late final GeneratedColumn<int> roomId = GeneratedColumn<int>(
    'room_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES rooms (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ergonomicsScoreMeta = const VerificationMeta(
    'ergonomicsScore',
  );
  @override
  late final GeneratedColumn<double> ergonomicsScore = GeneratedColumn<double>(
    'ergonomics_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _movementScoreMeta = const VerificationMeta(
    'movementScore',
  );
  @override
  late final GeneratedColumn<double> movementScore = GeneratedColumn<double>(
    'movement_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lightScoreMeta = const VerificationMeta(
    'lightScore',
  );
  @override
  late final GeneratedColumn<double> lightScore = GeneratedColumn<double>(
    'light_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _airflowScoreMeta = const VerificationMeta(
    'airflowScore',
  );
  @override
  late final GeneratedColumn<double> airflowScore = GeneratedColumn<double>(
    'airflow_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appearanceScoreMeta = const VerificationMeta(
    'appearanceScore',
  );
  @override
  late final GeneratedColumn<double> appearanceScore = GeneratedColumn<double>(
    'appearance_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    roomId,
    name,
    createdAt,
    ergonomicsScore,
    movementScore,
    lightScore,
    airflowScore,
    appearanceScore,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'layouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LayoutRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('room_id')) {
      context.handle(
        _roomIdMeta,
        roomId.isAcceptableOrUnknown(data['room_id']!, _roomIdMeta),
      );
    } else if (isInserting) {
      context.missing(_roomIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('ergonomics_score')) {
      context.handle(
        _ergonomicsScoreMeta,
        ergonomicsScore.isAcceptableOrUnknown(
          data['ergonomics_score']!,
          _ergonomicsScoreMeta,
        ),
      );
    }
    if (data.containsKey('movement_score')) {
      context.handle(
        _movementScoreMeta,
        movementScore.isAcceptableOrUnknown(
          data['movement_score']!,
          _movementScoreMeta,
        ),
      );
    }
    if (data.containsKey('light_score')) {
      context.handle(
        _lightScoreMeta,
        lightScore.isAcceptableOrUnknown(data['light_score']!, _lightScoreMeta),
      );
    }
    if (data.containsKey('airflow_score')) {
      context.handle(
        _airflowScoreMeta,
        airflowScore.isAcceptableOrUnknown(
          data['airflow_score']!,
          _airflowScoreMeta,
        ),
      );
    }
    if (data.containsKey('appearance_score')) {
      context.handle(
        _appearanceScoreMeta,
        appearanceScore.isAcceptableOrUnknown(
          data['appearance_score']!,
          _appearanceScoreMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LayoutRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LayoutRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      roomId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}room_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      ergonomicsScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ergonomics_score'],
      ),
      movementScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}movement_score'],
      ),
      lightScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}light_score'],
      ),
      airflowScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}airflow_score'],
      ),
      appearanceScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}appearance_score'],
      ),
    );
  }

  @override
  $LayoutsTable createAlias(String alias) {
    return $LayoutsTable(attachedDatabase, alias);
  }
}

class LayoutRow extends DataClass implements Insertable<LayoutRow> {
  final int id;
  final int roomId;
  final String name;
  final DateTime createdAt;
  final double? ergonomicsScore;
  final double? movementScore;
  final double? lightScore;
  final double? airflowScore;
  final double? appearanceScore;
  const LayoutRow({
    required this.id,
    required this.roomId,
    required this.name,
    required this.createdAt,
    this.ergonomicsScore,
    this.movementScore,
    this.lightScore,
    this.airflowScore,
    this.appearanceScore,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['room_id'] = Variable<int>(roomId);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || ergonomicsScore != null) {
      map['ergonomics_score'] = Variable<double>(ergonomicsScore);
    }
    if (!nullToAbsent || movementScore != null) {
      map['movement_score'] = Variable<double>(movementScore);
    }
    if (!nullToAbsent || lightScore != null) {
      map['light_score'] = Variable<double>(lightScore);
    }
    if (!nullToAbsent || airflowScore != null) {
      map['airflow_score'] = Variable<double>(airflowScore);
    }
    if (!nullToAbsent || appearanceScore != null) {
      map['appearance_score'] = Variable<double>(appearanceScore);
    }
    return map;
  }

  LayoutsCompanion toCompanion(bool nullToAbsent) {
    return LayoutsCompanion(
      id: Value(id),
      roomId: Value(roomId),
      name: Value(name),
      createdAt: Value(createdAt),
      ergonomicsScore: ergonomicsScore == null && nullToAbsent
          ? const Value.absent()
          : Value(ergonomicsScore),
      movementScore: movementScore == null && nullToAbsent
          ? const Value.absent()
          : Value(movementScore),
      lightScore: lightScore == null && nullToAbsent
          ? const Value.absent()
          : Value(lightScore),
      airflowScore: airflowScore == null && nullToAbsent
          ? const Value.absent()
          : Value(airflowScore),
      appearanceScore: appearanceScore == null && nullToAbsent
          ? const Value.absent()
          : Value(appearanceScore),
    );
  }

  factory LayoutRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LayoutRow(
      id: serializer.fromJson<int>(json['id']),
      roomId: serializer.fromJson<int>(json['roomId']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      ergonomicsScore: serializer.fromJson<double?>(json['ergonomicsScore']),
      movementScore: serializer.fromJson<double?>(json['movementScore']),
      lightScore: serializer.fromJson<double?>(json['lightScore']),
      airflowScore: serializer.fromJson<double?>(json['airflowScore']),
      appearanceScore: serializer.fromJson<double?>(json['appearanceScore']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'roomId': serializer.toJson<int>(roomId),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'ergonomicsScore': serializer.toJson<double?>(ergonomicsScore),
      'movementScore': serializer.toJson<double?>(movementScore),
      'lightScore': serializer.toJson<double?>(lightScore),
      'airflowScore': serializer.toJson<double?>(airflowScore),
      'appearanceScore': serializer.toJson<double?>(appearanceScore),
    };
  }

  LayoutRow copyWith({
    int? id,
    int? roomId,
    String? name,
    DateTime? createdAt,
    Value<double?> ergonomicsScore = const Value.absent(),
    Value<double?> movementScore = const Value.absent(),
    Value<double?> lightScore = const Value.absent(),
    Value<double?> airflowScore = const Value.absent(),
    Value<double?> appearanceScore = const Value.absent(),
  }) => LayoutRow(
    id: id ?? this.id,
    roomId: roomId ?? this.roomId,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    ergonomicsScore: ergonomicsScore.present
        ? ergonomicsScore.value
        : this.ergonomicsScore,
    movementScore: movementScore.present
        ? movementScore.value
        : this.movementScore,
    lightScore: lightScore.present ? lightScore.value : this.lightScore,
    airflowScore: airflowScore.present ? airflowScore.value : this.airflowScore,
    appearanceScore: appearanceScore.present
        ? appearanceScore.value
        : this.appearanceScore,
  );
  LayoutRow copyWithCompanion(LayoutsCompanion data) {
    return LayoutRow(
      id: data.id.present ? data.id.value : this.id,
      roomId: data.roomId.present ? data.roomId.value : this.roomId,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      ergonomicsScore: data.ergonomicsScore.present
          ? data.ergonomicsScore.value
          : this.ergonomicsScore,
      movementScore: data.movementScore.present
          ? data.movementScore.value
          : this.movementScore,
      lightScore: data.lightScore.present
          ? data.lightScore.value
          : this.lightScore,
      airflowScore: data.airflowScore.present
          ? data.airflowScore.value
          : this.airflowScore,
      appearanceScore: data.appearanceScore.present
          ? data.appearanceScore.value
          : this.appearanceScore,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LayoutRow(')
          ..write('id: $id, ')
          ..write('roomId: $roomId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('ergonomicsScore: $ergonomicsScore, ')
          ..write('movementScore: $movementScore, ')
          ..write('lightScore: $lightScore, ')
          ..write('airflowScore: $airflowScore, ')
          ..write('appearanceScore: $appearanceScore')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    roomId,
    name,
    createdAt,
    ergonomicsScore,
    movementScore,
    lightScore,
    airflowScore,
    appearanceScore,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LayoutRow &&
          other.id == this.id &&
          other.roomId == this.roomId &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.ergonomicsScore == this.ergonomicsScore &&
          other.movementScore == this.movementScore &&
          other.lightScore == this.lightScore &&
          other.airflowScore == this.airflowScore &&
          other.appearanceScore == this.appearanceScore);
}

class LayoutsCompanion extends UpdateCompanion<LayoutRow> {
  final Value<int> id;
  final Value<int> roomId;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<double?> ergonomicsScore;
  final Value<double?> movementScore;
  final Value<double?> lightScore;
  final Value<double?> airflowScore;
  final Value<double?> appearanceScore;
  const LayoutsCompanion({
    this.id = const Value.absent(),
    this.roomId = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.ergonomicsScore = const Value.absent(),
    this.movementScore = const Value.absent(),
    this.lightScore = const Value.absent(),
    this.airflowScore = const Value.absent(),
    this.appearanceScore = const Value.absent(),
  });
  LayoutsCompanion.insert({
    this.id = const Value.absent(),
    required int roomId,
    required String name,
    required DateTime createdAt,
    this.ergonomicsScore = const Value.absent(),
    this.movementScore = const Value.absent(),
    this.lightScore = const Value.absent(),
    this.airflowScore = const Value.absent(),
    this.appearanceScore = const Value.absent(),
  }) : roomId = Value(roomId),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<LayoutRow> custom({
    Expression<int>? id,
    Expression<int>? roomId,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<double>? ergonomicsScore,
    Expression<double>? movementScore,
    Expression<double>? lightScore,
    Expression<double>? airflowScore,
    Expression<double>? appearanceScore,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (roomId != null) 'room_id': roomId,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (ergonomicsScore != null) 'ergonomics_score': ergonomicsScore,
      if (movementScore != null) 'movement_score': movementScore,
      if (lightScore != null) 'light_score': lightScore,
      if (airflowScore != null) 'airflow_score': airflowScore,
      if (appearanceScore != null) 'appearance_score': appearanceScore,
    });
  }

  LayoutsCompanion copyWith({
    Value<int>? id,
    Value<int>? roomId,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<double?>? ergonomicsScore,
    Value<double?>? movementScore,
    Value<double?>? lightScore,
    Value<double?>? airflowScore,
    Value<double?>? appearanceScore,
  }) {
    return LayoutsCompanion(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      ergonomicsScore: ergonomicsScore ?? this.ergonomicsScore,
      movementScore: movementScore ?? this.movementScore,
      lightScore: lightScore ?? this.lightScore,
      airflowScore: airflowScore ?? this.airflowScore,
      appearanceScore: appearanceScore ?? this.appearanceScore,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (roomId.present) {
      map['room_id'] = Variable<int>(roomId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (ergonomicsScore.present) {
      map['ergonomics_score'] = Variable<double>(ergonomicsScore.value);
    }
    if (movementScore.present) {
      map['movement_score'] = Variable<double>(movementScore.value);
    }
    if (lightScore.present) {
      map['light_score'] = Variable<double>(lightScore.value);
    }
    if (airflowScore.present) {
      map['airflow_score'] = Variable<double>(airflowScore.value);
    }
    if (appearanceScore.present) {
      map['appearance_score'] = Variable<double>(appearanceScore.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LayoutsCompanion(')
          ..write('id: $id, ')
          ..write('roomId: $roomId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('ergonomicsScore: $ergonomicsScore, ')
          ..write('movementScore: $movementScore, ')
          ..write('lightScore: $lightScore, ')
          ..write('airflowScore: $airflowScore, ')
          ..write('appearanceScore: $appearanceScore')
          ..write(')'))
        .toString();
  }
}

class $ItemsTable extends Items with TableInfo<$ItemsTable, ItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _layoutIdMeta = const VerificationMeta(
    'layoutId',
  );
  @override
  late final GeneratedColumn<int> layoutId = GeneratedColumn<int>(
    'layout_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES layouts (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _catalogIdMeta = const VerificationMeta(
    'catalogId',
  );
  @override
  late final GeneratedColumn<String> catalogId = GeneratedColumn<String>(
    'catalog_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customNameMeta = const VerificationMeta(
    'customName',
  );
  @override
  late final GeneratedColumn<String> customName = GeneratedColumn<String>(
    'custom_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMMeta = const VerificationMeta('widthM');
  @override
  late final GeneratedColumn<double> widthM = GeneratedColumn<double>(
    'width_m',
    aliasedName,
    false,
    check: () => ComparableExpr(widthM).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _depthMMeta = const VerificationMeta('depthM');
  @override
  late final GeneratedColumn<double> depthM = GeneratedColumn<double>(
    'depth_m',
    aliasedName,
    false,
    check: () => ComparableExpr(depthM).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMMeta = const VerificationMeta(
    'heightM',
  );
  @override
  late final GeneratedColumn<double> heightM = GeneratedColumn<double>(
    'height_m',
    aliasedName,
    false,
    check: () => ComparableExpr(heightM).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xMMeta = const VerificationMeta('xM');
  @override
  late final GeneratedColumn<double> xM = GeneratedColumn<double>(
    'x_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMMeta = const VerificationMeta('yM');
  @override
  late final GeneratedColumn<double> yM = GeneratedColumn<double>(
    'y_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zMMeta = const VerificationMeta('zM');
  @override
  late final GeneratedColumn<double> zM = GeneratedColumn<double>(
    'z_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rotationRadMeta = const VerificationMeta(
    'rotationRad',
  );
  @override
  late final GeneratedColumn<double> rotationRad = GeneratedColumn<double>(
    'rotation_rad',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lockedMeta = const VerificationMeta('locked');
  @override
  late final GeneratedColumn<bool> locked = GeneratedColumn<bool>(
    'locked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("locked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lumensMeta = const VerificationMeta('lumens');
  @override
  late final GeneratedColumn<double> lumens = GeneratedColumn<double>(
    'lumens',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kelvinMeta = const VerificationMeta('kelvin');
  @override
  late final GeneratedColumn<double> kelvin = GeneratedColumn<double>(
    'kelvin',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lightColorMeta = const VerificationMeta(
    'lightColor',
  );
  @override
  late final GeneratedColumn<int> lightColor = GeneratedColumn<int>(
    'light_color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lightOnMeta = const VerificationMeta(
    'lightOn',
  );
  @override
  late final GeneratedColumn<bool> lightOn = GeneratedColumn<bool>(
    'light_on',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("light_on" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    layoutId,
    catalogId,
    customName,
    widthM,
    depthM,
    heightM,
    xM,
    yM,
    zM,
    rotationRad,
    locked,
    lumens,
    kelvin,
    lightColor,
    lightOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('layout_id')) {
      context.handle(
        _layoutIdMeta,
        layoutId.isAcceptableOrUnknown(data['layout_id']!, _layoutIdMeta),
      );
    } else if (isInserting) {
      context.missing(_layoutIdMeta);
    }
    if (data.containsKey('catalog_id')) {
      context.handle(
        _catalogIdMeta,
        catalogId.isAcceptableOrUnknown(data['catalog_id']!, _catalogIdMeta),
      );
    }
    if (data.containsKey('custom_name')) {
      context.handle(
        _customNameMeta,
        customName.isAcceptableOrUnknown(data['custom_name']!, _customNameMeta),
      );
    }
    if (data.containsKey('width_m')) {
      context.handle(
        _widthMMeta,
        widthM.isAcceptableOrUnknown(data['width_m']!, _widthMMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMMeta);
    }
    if (data.containsKey('depth_m')) {
      context.handle(
        _depthMMeta,
        depthM.isAcceptableOrUnknown(data['depth_m']!, _depthMMeta),
      );
    } else if (isInserting) {
      context.missing(_depthMMeta);
    }
    if (data.containsKey('height_m')) {
      context.handle(
        _heightMMeta,
        heightM.isAcceptableOrUnknown(data['height_m']!, _heightMMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMMeta);
    }
    if (data.containsKey('x_m')) {
      context.handle(_xMMeta, xM.isAcceptableOrUnknown(data['x_m']!, _xMMeta));
    } else if (isInserting) {
      context.missing(_xMMeta);
    }
    if (data.containsKey('y_m')) {
      context.handle(_yMMeta, yM.isAcceptableOrUnknown(data['y_m']!, _yMMeta));
    } else if (isInserting) {
      context.missing(_yMMeta);
    }
    if (data.containsKey('z_m')) {
      context.handle(_zMMeta, zM.isAcceptableOrUnknown(data['z_m']!, _zMMeta));
    } else if (isInserting) {
      context.missing(_zMMeta);
    }
    if (data.containsKey('rotation_rad')) {
      context.handle(
        _rotationRadMeta,
        rotationRad.isAcceptableOrUnknown(
          data['rotation_rad']!,
          _rotationRadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rotationRadMeta);
    }
    if (data.containsKey('locked')) {
      context.handle(
        _lockedMeta,
        locked.isAcceptableOrUnknown(data['locked']!, _lockedMeta),
      );
    }
    if (data.containsKey('lumens')) {
      context.handle(
        _lumensMeta,
        lumens.isAcceptableOrUnknown(data['lumens']!, _lumensMeta),
      );
    }
    if (data.containsKey('kelvin')) {
      context.handle(
        _kelvinMeta,
        kelvin.isAcceptableOrUnknown(data['kelvin']!, _kelvinMeta),
      );
    }
    if (data.containsKey('light_color')) {
      context.handle(
        _lightColorMeta,
        lightColor.isAcceptableOrUnknown(data['light_color']!, _lightColorMeta),
      );
    }
    if (data.containsKey('light_on')) {
      context.handle(
        _lightOnMeta,
        lightOn.isAcceptableOrUnknown(data['light_on']!, _lightOnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      layoutId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}layout_id'],
      )!,
      catalogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_id'],
      ),
      customName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_name'],
      ),
      widthM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width_m'],
      )!,
      depthM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}depth_m'],
      )!,
      heightM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_m'],
      )!,
      xM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x_m'],
      )!,
      yM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y_m'],
      )!,
      zM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}z_m'],
      )!,
      rotationRad: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rotation_rad'],
      )!,
      locked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}locked'],
      )!,
      lumens: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lumens'],
      ),
      kelvin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kelvin'],
      ),
      lightColor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}light_color'],
      ),
      lightOn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}light_on'],
      ),
    );
  }

  @override
  $ItemsTable createAlias(String alias) {
    return $ItemsTable(attachedDatabase, alias);
  }
}

class ItemRow extends DataClass implements Insertable<ItemRow> {
  final int id;
  final int layoutId;
  final String? catalogId;
  final String? customName;
  final double widthM;
  final double depthM;
  final double heightM;
  final double xM;
  final double yM;
  final double zM;
  final double rotationRad;
  final bool locked;

  /// Light of a lamp. All null until the user changes it.
  final double? lumens;
  final double? kelvin;
  final int? lightColor;
  final bool? lightOn;
  const ItemRow({
    required this.id,
    required this.layoutId,
    this.catalogId,
    this.customName,
    required this.widthM,
    required this.depthM,
    required this.heightM,
    required this.xM,
    required this.yM,
    required this.zM,
    required this.rotationRad,
    required this.locked,
    this.lumens,
    this.kelvin,
    this.lightColor,
    this.lightOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['layout_id'] = Variable<int>(layoutId);
    if (!nullToAbsent || catalogId != null) {
      map['catalog_id'] = Variable<String>(catalogId);
    }
    if (!nullToAbsent || customName != null) {
      map['custom_name'] = Variable<String>(customName);
    }
    map['width_m'] = Variable<double>(widthM);
    map['depth_m'] = Variable<double>(depthM);
    map['height_m'] = Variable<double>(heightM);
    map['x_m'] = Variable<double>(xM);
    map['y_m'] = Variable<double>(yM);
    map['z_m'] = Variable<double>(zM);
    map['rotation_rad'] = Variable<double>(rotationRad);
    map['locked'] = Variable<bool>(locked);
    if (!nullToAbsent || lumens != null) {
      map['lumens'] = Variable<double>(lumens);
    }
    if (!nullToAbsent || kelvin != null) {
      map['kelvin'] = Variable<double>(kelvin);
    }
    if (!nullToAbsent || lightColor != null) {
      map['light_color'] = Variable<int>(lightColor);
    }
    if (!nullToAbsent || lightOn != null) {
      map['light_on'] = Variable<bool>(lightOn);
    }
    return map;
  }

  ItemsCompanion toCompanion(bool nullToAbsent) {
    return ItemsCompanion(
      id: Value(id),
      layoutId: Value(layoutId),
      catalogId: catalogId == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogId),
      customName: customName == null && nullToAbsent
          ? const Value.absent()
          : Value(customName),
      widthM: Value(widthM),
      depthM: Value(depthM),
      heightM: Value(heightM),
      xM: Value(xM),
      yM: Value(yM),
      zM: Value(zM),
      rotationRad: Value(rotationRad),
      locked: Value(locked),
      lumens: lumens == null && nullToAbsent
          ? const Value.absent()
          : Value(lumens),
      kelvin: kelvin == null && nullToAbsent
          ? const Value.absent()
          : Value(kelvin),
      lightColor: lightColor == null && nullToAbsent
          ? const Value.absent()
          : Value(lightColor),
      lightOn: lightOn == null && nullToAbsent
          ? const Value.absent()
          : Value(lightOn),
    );
  }

  factory ItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemRow(
      id: serializer.fromJson<int>(json['id']),
      layoutId: serializer.fromJson<int>(json['layoutId']),
      catalogId: serializer.fromJson<String?>(json['catalogId']),
      customName: serializer.fromJson<String?>(json['customName']),
      widthM: serializer.fromJson<double>(json['widthM']),
      depthM: serializer.fromJson<double>(json['depthM']),
      heightM: serializer.fromJson<double>(json['heightM']),
      xM: serializer.fromJson<double>(json['xM']),
      yM: serializer.fromJson<double>(json['yM']),
      zM: serializer.fromJson<double>(json['zM']),
      rotationRad: serializer.fromJson<double>(json['rotationRad']),
      locked: serializer.fromJson<bool>(json['locked']),
      lumens: serializer.fromJson<double?>(json['lumens']),
      kelvin: serializer.fromJson<double?>(json['kelvin']),
      lightColor: serializer.fromJson<int?>(json['lightColor']),
      lightOn: serializer.fromJson<bool?>(json['lightOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'layoutId': serializer.toJson<int>(layoutId),
      'catalogId': serializer.toJson<String?>(catalogId),
      'customName': serializer.toJson<String?>(customName),
      'widthM': serializer.toJson<double>(widthM),
      'depthM': serializer.toJson<double>(depthM),
      'heightM': serializer.toJson<double>(heightM),
      'xM': serializer.toJson<double>(xM),
      'yM': serializer.toJson<double>(yM),
      'zM': serializer.toJson<double>(zM),
      'rotationRad': serializer.toJson<double>(rotationRad),
      'locked': serializer.toJson<bool>(locked),
      'lumens': serializer.toJson<double?>(lumens),
      'kelvin': serializer.toJson<double?>(kelvin),
      'lightColor': serializer.toJson<int?>(lightColor),
      'lightOn': serializer.toJson<bool?>(lightOn),
    };
  }

  ItemRow copyWith({
    int? id,
    int? layoutId,
    Value<String?> catalogId = const Value.absent(),
    Value<String?> customName = const Value.absent(),
    double? widthM,
    double? depthM,
    double? heightM,
    double? xM,
    double? yM,
    double? zM,
    double? rotationRad,
    bool? locked,
    Value<double?> lumens = const Value.absent(),
    Value<double?> kelvin = const Value.absent(),
    Value<int?> lightColor = const Value.absent(),
    Value<bool?> lightOn = const Value.absent(),
  }) => ItemRow(
    id: id ?? this.id,
    layoutId: layoutId ?? this.layoutId,
    catalogId: catalogId.present ? catalogId.value : this.catalogId,
    customName: customName.present ? customName.value : this.customName,
    widthM: widthM ?? this.widthM,
    depthM: depthM ?? this.depthM,
    heightM: heightM ?? this.heightM,
    xM: xM ?? this.xM,
    yM: yM ?? this.yM,
    zM: zM ?? this.zM,
    rotationRad: rotationRad ?? this.rotationRad,
    locked: locked ?? this.locked,
    lumens: lumens.present ? lumens.value : this.lumens,
    kelvin: kelvin.present ? kelvin.value : this.kelvin,
    lightColor: lightColor.present ? lightColor.value : this.lightColor,
    lightOn: lightOn.present ? lightOn.value : this.lightOn,
  );
  ItemRow copyWithCompanion(ItemsCompanion data) {
    return ItemRow(
      id: data.id.present ? data.id.value : this.id,
      layoutId: data.layoutId.present ? data.layoutId.value : this.layoutId,
      catalogId: data.catalogId.present ? data.catalogId.value : this.catalogId,
      customName: data.customName.present
          ? data.customName.value
          : this.customName,
      widthM: data.widthM.present ? data.widthM.value : this.widthM,
      depthM: data.depthM.present ? data.depthM.value : this.depthM,
      heightM: data.heightM.present ? data.heightM.value : this.heightM,
      xM: data.xM.present ? data.xM.value : this.xM,
      yM: data.yM.present ? data.yM.value : this.yM,
      zM: data.zM.present ? data.zM.value : this.zM,
      rotationRad: data.rotationRad.present
          ? data.rotationRad.value
          : this.rotationRad,
      locked: data.locked.present ? data.locked.value : this.locked,
      lumens: data.lumens.present ? data.lumens.value : this.lumens,
      kelvin: data.kelvin.present ? data.kelvin.value : this.kelvin,
      lightColor: data.lightColor.present
          ? data.lightColor.value
          : this.lightColor,
      lightOn: data.lightOn.present ? data.lightOn.value : this.lightOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemRow(')
          ..write('id: $id, ')
          ..write('layoutId: $layoutId, ')
          ..write('catalogId: $catalogId, ')
          ..write('customName: $customName, ')
          ..write('widthM: $widthM, ')
          ..write('depthM: $depthM, ')
          ..write('heightM: $heightM, ')
          ..write('xM: $xM, ')
          ..write('yM: $yM, ')
          ..write('zM: $zM, ')
          ..write('rotationRad: $rotationRad, ')
          ..write('locked: $locked, ')
          ..write('lumens: $lumens, ')
          ..write('kelvin: $kelvin, ')
          ..write('lightColor: $lightColor, ')
          ..write('lightOn: $lightOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    layoutId,
    catalogId,
    customName,
    widthM,
    depthM,
    heightM,
    xM,
    yM,
    zM,
    rotationRad,
    locked,
    lumens,
    kelvin,
    lightColor,
    lightOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemRow &&
          other.id == this.id &&
          other.layoutId == this.layoutId &&
          other.catalogId == this.catalogId &&
          other.customName == this.customName &&
          other.widthM == this.widthM &&
          other.depthM == this.depthM &&
          other.heightM == this.heightM &&
          other.xM == this.xM &&
          other.yM == this.yM &&
          other.zM == this.zM &&
          other.rotationRad == this.rotationRad &&
          other.locked == this.locked &&
          other.lumens == this.lumens &&
          other.kelvin == this.kelvin &&
          other.lightColor == this.lightColor &&
          other.lightOn == this.lightOn);
}

class ItemsCompanion extends UpdateCompanion<ItemRow> {
  final Value<int> id;
  final Value<int> layoutId;
  final Value<String?> catalogId;
  final Value<String?> customName;
  final Value<double> widthM;
  final Value<double> depthM;
  final Value<double> heightM;
  final Value<double> xM;
  final Value<double> yM;
  final Value<double> zM;
  final Value<double> rotationRad;
  final Value<bool> locked;
  final Value<double?> lumens;
  final Value<double?> kelvin;
  final Value<int?> lightColor;
  final Value<bool?> lightOn;
  const ItemsCompanion({
    this.id = const Value.absent(),
    this.layoutId = const Value.absent(),
    this.catalogId = const Value.absent(),
    this.customName = const Value.absent(),
    this.widthM = const Value.absent(),
    this.depthM = const Value.absent(),
    this.heightM = const Value.absent(),
    this.xM = const Value.absent(),
    this.yM = const Value.absent(),
    this.zM = const Value.absent(),
    this.rotationRad = const Value.absent(),
    this.locked = const Value.absent(),
    this.lumens = const Value.absent(),
    this.kelvin = const Value.absent(),
    this.lightColor = const Value.absent(),
    this.lightOn = const Value.absent(),
  });
  ItemsCompanion.insert({
    this.id = const Value.absent(),
    required int layoutId,
    this.catalogId = const Value.absent(),
    this.customName = const Value.absent(),
    required double widthM,
    required double depthM,
    required double heightM,
    required double xM,
    required double yM,
    required double zM,
    required double rotationRad,
    this.locked = const Value.absent(),
    this.lumens = const Value.absent(),
    this.kelvin = const Value.absent(),
    this.lightColor = const Value.absent(),
    this.lightOn = const Value.absent(),
  }) : layoutId = Value(layoutId),
       widthM = Value(widthM),
       depthM = Value(depthM),
       heightM = Value(heightM),
       xM = Value(xM),
       yM = Value(yM),
       zM = Value(zM),
       rotationRad = Value(rotationRad);
  static Insertable<ItemRow> custom({
    Expression<int>? id,
    Expression<int>? layoutId,
    Expression<String>? catalogId,
    Expression<String>? customName,
    Expression<double>? widthM,
    Expression<double>? depthM,
    Expression<double>? heightM,
    Expression<double>? xM,
    Expression<double>? yM,
    Expression<double>? zM,
    Expression<double>? rotationRad,
    Expression<bool>? locked,
    Expression<double>? lumens,
    Expression<double>? kelvin,
    Expression<int>? lightColor,
    Expression<bool>? lightOn,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (layoutId != null) 'layout_id': layoutId,
      if (catalogId != null) 'catalog_id': catalogId,
      if (customName != null) 'custom_name': customName,
      if (widthM != null) 'width_m': widthM,
      if (depthM != null) 'depth_m': depthM,
      if (heightM != null) 'height_m': heightM,
      if (xM != null) 'x_m': xM,
      if (yM != null) 'y_m': yM,
      if (zM != null) 'z_m': zM,
      if (rotationRad != null) 'rotation_rad': rotationRad,
      if (locked != null) 'locked': locked,
      if (lumens != null) 'lumens': lumens,
      if (kelvin != null) 'kelvin': kelvin,
      if (lightColor != null) 'light_color': lightColor,
      if (lightOn != null) 'light_on': lightOn,
    });
  }

  ItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? layoutId,
    Value<String?>? catalogId,
    Value<String?>? customName,
    Value<double>? widthM,
    Value<double>? depthM,
    Value<double>? heightM,
    Value<double>? xM,
    Value<double>? yM,
    Value<double>? zM,
    Value<double>? rotationRad,
    Value<bool>? locked,
    Value<double?>? lumens,
    Value<double?>? kelvin,
    Value<int?>? lightColor,
    Value<bool?>? lightOn,
  }) {
    return ItemsCompanion(
      id: id ?? this.id,
      layoutId: layoutId ?? this.layoutId,
      catalogId: catalogId ?? this.catalogId,
      customName: customName ?? this.customName,
      widthM: widthM ?? this.widthM,
      depthM: depthM ?? this.depthM,
      heightM: heightM ?? this.heightM,
      xM: xM ?? this.xM,
      yM: yM ?? this.yM,
      zM: zM ?? this.zM,
      rotationRad: rotationRad ?? this.rotationRad,
      locked: locked ?? this.locked,
      lumens: lumens ?? this.lumens,
      kelvin: kelvin ?? this.kelvin,
      lightColor: lightColor ?? this.lightColor,
      lightOn: lightOn ?? this.lightOn,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (layoutId.present) {
      map['layout_id'] = Variable<int>(layoutId.value);
    }
    if (catalogId.present) {
      map['catalog_id'] = Variable<String>(catalogId.value);
    }
    if (customName.present) {
      map['custom_name'] = Variable<String>(customName.value);
    }
    if (widthM.present) {
      map['width_m'] = Variable<double>(widthM.value);
    }
    if (depthM.present) {
      map['depth_m'] = Variable<double>(depthM.value);
    }
    if (heightM.present) {
      map['height_m'] = Variable<double>(heightM.value);
    }
    if (xM.present) {
      map['x_m'] = Variable<double>(xM.value);
    }
    if (yM.present) {
      map['y_m'] = Variable<double>(yM.value);
    }
    if (zM.present) {
      map['z_m'] = Variable<double>(zM.value);
    }
    if (rotationRad.present) {
      map['rotation_rad'] = Variable<double>(rotationRad.value);
    }
    if (locked.present) {
      map['locked'] = Variable<bool>(locked.value);
    }
    if (lumens.present) {
      map['lumens'] = Variable<double>(lumens.value);
    }
    if (kelvin.present) {
      map['kelvin'] = Variable<double>(kelvin.value);
    }
    if (lightColor.present) {
      map['light_color'] = Variable<int>(lightColor.value);
    }
    if (lightOn.present) {
      map['light_on'] = Variable<bool>(lightOn.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemsCompanion(')
          ..write('id: $id, ')
          ..write('layoutId: $layoutId, ')
          ..write('catalogId: $catalogId, ')
          ..write('customName: $customName, ')
          ..write('widthM: $widthM, ')
          ..write('depthM: $depthM, ')
          ..write('heightM: $heightM, ')
          ..write('xM: $xM, ')
          ..write('yM: $yM, ')
          ..write('zM: $zM, ')
          ..write('rotationRad: $rotationRad, ')
          ..write('locked: $locked, ')
          ..write('lumens: $lumens, ')
          ..write('kelvin: $kelvin, ')
          ..write('lightColor: $lightColor, ')
          ..write('lightOn: $lightOn')
          ..write(')'))
        .toString();
  }
}

class $PreferenceEntriesTable extends PreferenceEntries
    with TableInfo<$PreferenceEntriesTable, PreferenceEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PreferenceEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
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
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'preference_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<PreferenceEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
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
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  PreferenceEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PreferenceEntry(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $PreferenceEntriesTable createAlias(String alias) {
    return $PreferenceEntriesTable(attachedDatabase, alias);
  }
}

class PreferenceEntry extends DataClass implements Insertable<PreferenceEntry> {
  final String name;
  final String value;
  const PreferenceEntry({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  PreferenceEntriesCompanion toCompanion(bool nullToAbsent) {
    return PreferenceEntriesCompanion(name: Value(name), value: Value(value));
  }

  factory PreferenceEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PreferenceEntry(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  PreferenceEntry copyWith({String? name, String? value}) =>
      PreferenceEntry(name: name ?? this.name, value: value ?? this.value);
  PreferenceEntry copyWithCompanion(PreferenceEntriesCompanion data) {
    return PreferenceEntry(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PreferenceEntry(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PreferenceEntry &&
          other.name == this.name &&
          other.value == this.value);
}

class PreferenceEntriesCompanion extends UpdateCompanion<PreferenceEntry> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const PreferenceEntriesCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PreferenceEntriesCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       value = Value(value);
  static Insertable<PreferenceEntry> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PreferenceEntriesCompanion copyWith({
    Value<String>? name,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return PreferenceEntriesCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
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
    return (StringBuffer('PreferenceEntriesCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProjectsTable projects = $ProjectsTable(this);
  late final $RoomsTable rooms = $RoomsTable(this);
  late final $RoomCornersTable roomCorners = $RoomCornersTable(this);
  late final $OpeningsTable openings = $OpeningsTable(this);
  late final $LayoutsTable layouts = $LayoutsTable(this);
  late final $ItemsTable items = $ItemsTable(this);
  late final $PreferenceEntriesTable preferenceEntries =
      $PreferenceEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    projects,
    rooms,
    roomCorners,
    openings,
    layouts,
    items,
    preferenceEntries,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'projects',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('rooms', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'rooms',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('room_corners', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'rooms',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('openings', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'rooms',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('layouts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'layouts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('items', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$ProjectsTableCreateCompanionBuilder = ProjectsCompanion Function({
  Value<int> id,
  required String name,
  Value<bool> isSample,
  required DateTime createdAt,
  required DateTime updatedAt,
});
typedef $$ProjectsTableUpdateCompanionBuilder = ProjectsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<bool> isSample,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$ProjectsTableReferences
    extends BaseReferences<_$AppDatabase, $ProjectsTable, ProjectRow> {
  $$ProjectsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RoomsTable, List<RoomRow>> _roomsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.rooms,
    aliasName: 'projects__id__rooms__project_id',
  );

  $$RoomsTableProcessedTableManager get roomsRefs {
    final manager = $$RoomsTableTableManager(
      $_db,
      $_db.rooms,
    ).filter((f) => f.projectId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_roomsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProjectsTableFilterComposer
    extends Composer<_$AppDatabase, $ProjectsTable> {
  $$ProjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSample => $composableBuilder(
    column: $table.isSample,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> roomsRefs(
    Expression<bool> Function($$RoomsTableFilterComposer f) f,
  ) {
    final $$RoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableFilterComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProjectsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProjectsTable> {
  $$ProjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSample => $composableBuilder(
    column: $table.isSample,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProjectsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProjectsTable> {
  $$ProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isSample =>
      $composableBuilder(column: $table.isSample, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> roomsRefs<T extends Object>(
    Expression<T> Function($$RoomsTableAnnotationComposer a) f,
  ) {
    final $$RoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProjectsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProjectsTable,
          ProjectRow,
          $$ProjectsTableFilterComposer,
          $$ProjectsTableOrderingComposer,
          $$ProjectsTableAnnotationComposer,
          $$ProjectsTableCreateCompanionBuilder,
          $$ProjectsTableUpdateCompanionBuilder,
          (ProjectRow, $$ProjectsTableReferences),
          ProjectRow,
          PrefetchHooks Function({bool roomsRefs})
        > {
  $$ProjectsTableTableManager(_$AppDatabase db, $ProjectsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isSample = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ProjectsCompanion(
                id: id,
                name: name,
                isSample: isSample,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<bool> isSample = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => ProjectsCompanion.insert(
                id: id,
                name: name,
                isSample: isSample,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProjectsTable, ProjectRow>(table),
                  $$ProjectsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({roomsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (roomsRefs) db.rooms],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (roomsRefs)
                    await $_getPrefetchedDataByColumns<
                      ProjectRow,
                      $ProjectsTable,
                      RoomRow,
                      $RoomsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ProjectsTableReferences
                          ._roomsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ProjectsTableReferences(db, table, p0).roomsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'project_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ProjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProjectsTable,
      ProjectRow,
      $$ProjectsTableFilterComposer,
      $$ProjectsTableOrderingComposer,
      $$ProjectsTableAnnotationComposer,
      $$ProjectsTableCreateCompanionBuilder,
      $$ProjectsTableUpdateCompanionBuilder,
      (ProjectRow, $$ProjectsTableReferences),
      ProjectRow,
      PrefetchHooks Function({bool roomsRefs})
    >;
typedef $$RoomsTableCreateCompanionBuilder = RoomsCompanion Function({
  Value<int> id,
  required int projectId,
  required double cornerUncertaintyM,
  required double scaleUncertainty,
  required double ceilingHeightM,
  required double ceilingUncertaintyM,
  required MeasurementSource ceilingSource,
  required ScanTier scanTier,
  Value<double?> headingRad,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<String?> cityId,
});
typedef $$RoomsTableUpdateCompanionBuilder = RoomsCompanion Function({
  Value<int> id,
  Value<int> projectId,
  Value<double> cornerUncertaintyM,
  Value<double> scaleUncertainty,
  Value<double> ceilingHeightM,
  Value<double> ceilingUncertaintyM,
  Value<MeasurementSource> ceilingSource,
  Value<ScanTier> scanTier,
  Value<double?> headingRad,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<String?> cityId,
});

final class $$RoomsTableReferences
    extends BaseReferences<_$AppDatabase, $RoomsTable, RoomRow> {
  $$RoomsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProjectsTable _projectIdTable(_$AppDatabase db) =>
      db.projects.createAlias('rooms__project_id__projects__id');

  $$ProjectsTableProcessedTableManager get projectId {
    final $_column = $_itemColumn<int>('project_id')!;

    final manager = $$ProjectsTableTableManager(
      $_db,
      $_db.projects,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_projectIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$RoomCornersTable, List<RoomCorner>>
  _roomCornersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.roomCorners,
    aliasName: 'rooms__id__room_corners__room_id',
  );

  $$RoomCornersTableProcessedTableManager get roomCornersRefs {
    final manager = $$RoomCornersTableTableManager(
      $_db,
      $_db.roomCorners,
    ).filter((f) => f.roomId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_roomCornersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OpeningsTable, List<OpeningRow>>
  _openingsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.openings,
    aliasName: 'rooms__id__openings__room_id',
  );

  $$OpeningsTableProcessedTableManager get openingsRefs {
    final manager = $$OpeningsTableTableManager(
      $_db,
      $_db.openings,
    ).filter((f) => f.roomId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_openingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LayoutsTable, List<LayoutRow>> _layoutsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.layouts,
    aliasName: 'rooms__id__layouts__room_id',
  );

  $$LayoutsTableProcessedTableManager get layoutsRefs {
    final manager = $$LayoutsTableTableManager(
      $_db,
      $_db.layouts,
    ).filter((f) => f.roomId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_layoutsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RoomsTableFilterComposer extends Composer<_$AppDatabase, $RoomsTable> {
  $$RoomsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cornerUncertaintyM => $composableBuilder(
    column: $table.cornerUncertaintyM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get scaleUncertainty => $composableBuilder(
    column: $table.scaleUncertainty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ceilingHeightM => $composableBuilder(
    column: $table.ceilingHeightM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ceilingUncertaintyM => $composableBuilder(
    column: $table.ceilingUncertaintyM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MeasurementSource, MeasurementSource, String>
  get ceilingSource => $composableBuilder(
    column: $table.ceilingSource,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ScanTier, ScanTier, String> get scanTier =>
      $composableBuilder(
        column: $table.scanTier,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get headingRad => $composableBuilder(
    column: $table.headingRad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cityId => $composableBuilder(
    column: $table.cityId,
    builder: (column) => ColumnFilters(column),
  );

  $$ProjectsTableFilterComposer get projectId {
    final $$ProjectsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.projects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProjectsTableFilterComposer(
            $db: $db,
            $table: $db.projects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> roomCornersRefs(
    Expression<bool> Function($$RoomCornersTableFilterComposer f) f,
  ) {
    final $$RoomCornersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.roomCorners,
      getReferencedColumn: (t) => t.roomId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomCornersTableFilterComposer(
            $db: $db,
            $table: $db.roomCorners,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> openingsRefs(
    Expression<bool> Function($$OpeningsTableFilterComposer f) f,
  ) {
    final $$OpeningsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.openings,
      getReferencedColumn: (t) => t.roomId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OpeningsTableFilterComposer(
            $db: $db,
            $table: $db.openings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> layoutsRefs(
    Expression<bool> Function($$LayoutsTableFilterComposer f) f,
  ) {
    final $$LayoutsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.layouts,
      getReferencedColumn: (t) => t.roomId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LayoutsTableFilterComposer(
            $db: $db,
            $table: $db.layouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RoomsTableOrderingComposer
    extends Composer<_$AppDatabase, $RoomsTable> {
  $$RoomsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cornerUncertaintyM => $composableBuilder(
    column: $table.cornerUncertaintyM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get scaleUncertainty => $composableBuilder(
    column: $table.scaleUncertainty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ceilingHeightM => $composableBuilder(
    column: $table.ceilingHeightM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ceilingUncertaintyM => $composableBuilder(
    column: $table.ceilingUncertaintyM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ceilingSource => $composableBuilder(
    column: $table.ceilingSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scanTier => $composableBuilder(
    column: $table.scanTier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get headingRad => $composableBuilder(
    column: $table.headingRad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cityId => $composableBuilder(
    column: $table.cityId,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProjectsTableOrderingComposer get projectId {
    final $$ProjectsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.projects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProjectsTableOrderingComposer(
            $db: $db,
            $table: $db.projects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoomsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoomsTable> {
  $$RoomsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get cornerUncertaintyM => $composableBuilder(
    column: $table.cornerUncertaintyM,
    builder: (column) => column,
  );

  GeneratedColumn<double> get scaleUncertainty => $composableBuilder(
    column: $table.scaleUncertainty,
    builder: (column) => column,
  );

  GeneratedColumn<double> get ceilingHeightM => $composableBuilder(
    column: $table.ceilingHeightM,
    builder: (column) => column,
  );

  GeneratedColumn<double> get ceilingUncertaintyM => $composableBuilder(
    column: $table.ceilingUncertaintyM,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<MeasurementSource, String>
  get ceilingSource => $composableBuilder(
    column: $table.ceilingSource,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ScanTier, String> get scanTier =>
      $composableBuilder(column: $table.scanTier, builder: (column) => column);

  GeneratedColumn<double> get headingRad => $composableBuilder(
    column: $table.headingRad,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get cityId =>
      $composableBuilder(column: $table.cityId, builder: (column) => column);

  $$ProjectsTableAnnotationComposer get projectId {
    final $$ProjectsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.projects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProjectsTableAnnotationComposer(
            $db: $db,
            $table: $db.projects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> roomCornersRefs<T extends Object>(
    Expression<T> Function($$RoomCornersTableAnnotationComposer a) f,
  ) {
    final $$RoomCornersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.roomCorners,
      getReferencedColumn: (t) => t.roomId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomCornersTableAnnotationComposer(
            $db: $db,
            $table: $db.roomCorners,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> openingsRefs<T extends Object>(
    Expression<T> Function($$OpeningsTableAnnotationComposer a) f,
  ) {
    final $$OpeningsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.openings,
      getReferencedColumn: (t) => t.roomId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OpeningsTableAnnotationComposer(
            $db: $db,
            $table: $db.openings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> layoutsRefs<T extends Object>(
    Expression<T> Function($$LayoutsTableAnnotationComposer a) f,
  ) {
    final $$LayoutsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.layouts,
      getReferencedColumn: (t) => t.roomId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LayoutsTableAnnotationComposer(
            $db: $db,
            $table: $db.layouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RoomsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoomsTable,
          RoomRow,
          $$RoomsTableFilterComposer,
          $$RoomsTableOrderingComposer,
          $$RoomsTableAnnotationComposer,
          $$RoomsTableCreateCompanionBuilder,
          $$RoomsTableUpdateCompanionBuilder,
          (RoomRow, $$RoomsTableReferences),
          RoomRow,
          PrefetchHooks Function({
            bool projectId,
            bool roomCornersRefs,
            bool openingsRefs,
            bool layoutsRefs,
          })
        > {
  $$RoomsTableTableManager(_$AppDatabase db, $RoomsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoomsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoomsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoomsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> projectId = const Value.absent(),
                Value<double> cornerUncertaintyM = const Value.absent(),
                Value<double> scaleUncertainty = const Value.absent(),
                Value<double> ceilingHeightM = const Value.absent(),
                Value<double> ceilingUncertaintyM = const Value.absent(),
                Value<MeasurementSource> ceilingSource = const Value.absent(),
                Value<ScanTier> scanTier = const Value.absent(),
                Value<double?> headingRad = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> cityId = const Value.absent(),
              }) => RoomsCompanion(
                id: id,
                projectId: projectId,
                cornerUncertaintyM: cornerUncertaintyM,
                scaleUncertainty: scaleUncertainty,
                ceilingHeightM: ceilingHeightM,
                ceilingUncertaintyM: ceilingUncertaintyM,
                ceilingSource: ceilingSource,
                scanTier: scanTier,
                headingRad: headingRad,
                latitude: latitude,
                longitude: longitude,
                cityId: cityId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int projectId,
                required double cornerUncertaintyM,
                required double scaleUncertainty,
                required double ceilingHeightM,
                required double ceilingUncertaintyM,
                required MeasurementSource ceilingSource,
                required ScanTier scanTier,
                Value<double?> headingRad = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> cityId = const Value.absent(),
              }) => RoomsCompanion.insert(
                id: id,
                projectId: projectId,
                cornerUncertaintyM: cornerUncertaintyM,
                scaleUncertainty: scaleUncertainty,
                ceilingHeightM: ceilingHeightM,
                ceilingUncertaintyM: ceilingUncertaintyM,
                ceilingSource: ceilingSource,
                scanTier: scanTier,
                headingRad: headingRad,
                latitude: latitude,
                longitude: longitude,
                cityId: cityId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RoomsTable, RoomRow>(table),
                  $$RoomsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                projectId = false,
                roomCornersRefs = false,
                openingsRefs = false,
                layoutsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (roomCornersRefs) db.roomCorners,
                    if (openingsRefs) db.openings,
                    if (layoutsRefs) db.layouts,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (projectId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.projectId,
                            referencedTable: $$RoomsTableReferences
                                ._projectIdTable(db),
                            referencedColumn: $$RoomsTableReferences
                                ._projectIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (roomCornersRefs)
                        await $_getPrefetchedDataByColumns<
                          RoomRow,
                          $RoomsTable,
                          RoomCorner,
                          $RoomCornersTable
                        >(
                          currentTable: table,
                          referencedTable: $$RoomsTableReferences
                              ._roomCornersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RoomsTableReferences(
                                db,
                                table,
                                p0,
                              ).roomCornersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'room_id',
                          typedResults: items,
                        ),
                      if (openingsRefs)
                        await $_getPrefetchedDataByColumns<
                          RoomRow,
                          $RoomsTable,
                          OpeningRow,
                          $OpeningsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RoomsTableReferences
                              ._openingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RoomsTableReferences(
                                db,
                                table,
                                p0,
                              ).openingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'room_id',
                          typedResults: items,
                        ),
                      if (layoutsRefs)
                        await $_getPrefetchedDataByColumns<
                          RoomRow,
                          $RoomsTable,
                          LayoutRow,
                          $LayoutsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RoomsTableReferences
                              ._layoutsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RoomsTableReferences(db, table, p0).layoutsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'room_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RoomsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoomsTable,
      RoomRow,
      $$RoomsTableFilterComposer,
      $$RoomsTableOrderingComposer,
      $$RoomsTableAnnotationComposer,
      $$RoomsTableCreateCompanionBuilder,
      $$RoomsTableUpdateCompanionBuilder,
      (RoomRow, $$RoomsTableReferences),
      RoomRow,
      PrefetchHooks Function({
        bool projectId,
        bool roomCornersRefs,
        bool openingsRefs,
        bool layoutsRefs,
      })
    >;
typedef $$RoomCornersTableCreateCompanionBuilder =
    RoomCornersCompanion Function({
      required int roomId,
      required int position,
      required double xM,
      required double zM,
      Value<bool> wallTyped,
      Value<bool> wallGuessed,
      Value<int> rowid,
    });
typedef $$RoomCornersTableUpdateCompanionBuilder =
    RoomCornersCompanion Function({
      Value<int> roomId,
      Value<int> position,
      Value<double> xM,
      Value<double> zM,
      Value<bool> wallTyped,
      Value<bool> wallGuessed,
      Value<int> rowid,
    });

final class $$RoomCornersTableReferences
    extends BaseReferences<_$AppDatabase, $RoomCornersTable, RoomCorner> {
  $$RoomCornersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RoomsTable _roomIdTable(_$AppDatabase db) =>
      db.rooms.createAlias('room_corners__room_id__rooms__id');

  $$RoomsTableProcessedTableManager get roomId {
    final $_column = $_itemColumn<int>('room_id')!;

    final manager = $$RoomsTableTableManager(
      $_db,
      $_db.rooms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_roomIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RoomCornersTableFilterComposer
    extends Composer<_$AppDatabase, $RoomCornersTable> {
  $$RoomCornersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get xM => $composableBuilder(
    column: $table.xM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get zM => $composableBuilder(
    column: $table.zM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wallTyped => $composableBuilder(
    column: $table.wallTyped,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wallGuessed => $composableBuilder(
    column: $table.wallGuessed,
    builder: (column) => ColumnFilters(column),
  );

  $$RoomsTableFilterComposer get roomId {
    final $$RoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableFilterComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoomCornersTableOrderingComposer
    extends Composer<_$AppDatabase, $RoomCornersTable> {
  $$RoomCornersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get xM => $composableBuilder(
    column: $table.xM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get zM => $composableBuilder(
    column: $table.zM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wallTyped => $composableBuilder(
    column: $table.wallTyped,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wallGuessed => $composableBuilder(
    column: $table.wallGuessed,
    builder: (column) => ColumnOrderings(column),
  );

  $$RoomsTableOrderingComposer get roomId {
    final $$RoomsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableOrderingComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoomCornersTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoomCornersTable> {
  $$RoomCornersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<double> get xM =>
      $composableBuilder(column: $table.xM, builder: (column) => column);

  GeneratedColumn<double> get zM =>
      $composableBuilder(column: $table.zM, builder: (column) => column);

  GeneratedColumn<bool> get wallTyped =>
      $composableBuilder(column: $table.wallTyped, builder: (column) => column);

  GeneratedColumn<bool> get wallGuessed => $composableBuilder(
    column: $table.wallGuessed,
    builder: (column) => column,
  );

  $$RoomsTableAnnotationComposer get roomId {
    final $$RoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoomCornersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoomCornersTable,
          RoomCorner,
          $$RoomCornersTableFilterComposer,
          $$RoomCornersTableOrderingComposer,
          $$RoomCornersTableAnnotationComposer,
          $$RoomCornersTableCreateCompanionBuilder,
          $$RoomCornersTableUpdateCompanionBuilder,
          (RoomCorner, $$RoomCornersTableReferences),
          RoomCorner,
          PrefetchHooks Function({bool roomId})
        > {
  $$RoomCornersTableTableManager(_$AppDatabase db, $RoomCornersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoomCornersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoomCornersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoomCornersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> roomId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<double> xM = const Value.absent(),
                Value<double> zM = const Value.absent(),
                Value<bool> wallTyped = const Value.absent(),
                Value<bool> wallGuessed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoomCornersCompanion(
                roomId: roomId,
                position: position,
                xM: xM,
                zM: zM,
                wallTyped: wallTyped,
                wallGuessed: wallGuessed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int roomId,
                required int position,
                required double xM,
                required double zM,
                Value<bool> wallTyped = const Value.absent(),
                Value<bool> wallGuessed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoomCornersCompanion.insert(
                roomId: roomId,
                position: position,
                xM: xM,
                zM: zM,
                wallTyped: wallTyped,
                wallGuessed: wallGuessed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RoomCornersTable, RoomCorner>(table),
                  $$RoomCornersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({roomId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (roomId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.roomId,
                        referencedTable: $$RoomCornersTableReferences
                            ._roomIdTable(db),
                        referencedColumn: $$RoomCornersTableReferences
                            ._roomIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RoomCornersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoomCornersTable,
      RoomCorner,
      $$RoomCornersTableFilterComposer,
      $$RoomCornersTableOrderingComposer,
      $$RoomCornersTableAnnotationComposer,
      $$RoomCornersTableCreateCompanionBuilder,
      $$RoomCornersTableUpdateCompanionBuilder,
      (RoomCorner, $$RoomCornersTableReferences),
      RoomCorner,
      PrefetchHooks Function({bool roomId})
    >;
typedef $$OpeningsTableCreateCompanionBuilder = OpeningsCompanion Function({
  Value<int> id,
  required int roomId,
  required OpeningKind kind,
  required int wallIndex,
  required double offsetM,
  required double widthM,
  required double heightM,
  required double sillHeightM,
  Value<HingeSide?> hinge,
  Value<DoorSwing?> swing,
});
typedef $$OpeningsTableUpdateCompanionBuilder = OpeningsCompanion Function({
  Value<int> id,
  Value<int> roomId,
  Value<OpeningKind> kind,
  Value<int> wallIndex,
  Value<double> offsetM,
  Value<double> widthM,
  Value<double> heightM,
  Value<double> sillHeightM,
  Value<HingeSide?> hinge,
  Value<DoorSwing?> swing,
});

final class $$OpeningsTableReferences
    extends BaseReferences<_$AppDatabase, $OpeningsTable, OpeningRow> {
  $$OpeningsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RoomsTable _roomIdTable(_$AppDatabase db) =>
      db.rooms.createAlias('openings__room_id__rooms__id');

  $$RoomsTableProcessedTableManager get roomId {
    final $_column = $_itemColumn<int>('room_id')!;

    final manager = $$RoomsTableTableManager(
      $_db,
      $_db.rooms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_roomIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OpeningsTableFilterComposer
    extends Composer<_$AppDatabase, $OpeningsTable> {
  $$OpeningsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OpeningKind, OpeningKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get wallIndex => $composableBuilder(
    column: $table.wallIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get offsetM => $composableBuilder(
    column: $table.offsetM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get widthM => $composableBuilder(
    column: $table.widthM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get heightM => $composableBuilder(
    column: $table.heightM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sillHeightM => $composableBuilder(
    column: $table.sillHeightM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<HingeSide?, HingeSide, String> get hinge =>
      $composableBuilder(
        column: $table.hinge,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DoorSwing?, DoorSwing, String> get swing =>
      $composableBuilder(
        column: $table.swing,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$RoomsTableFilterComposer get roomId {
    final $$RoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableFilterComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpeningsTableOrderingComposer
    extends Composer<_$AppDatabase, $OpeningsTable> {
  $$OpeningsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wallIndex => $composableBuilder(
    column: $table.wallIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get offsetM => $composableBuilder(
    column: $table.offsetM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get widthM => $composableBuilder(
    column: $table.widthM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightM => $composableBuilder(
    column: $table.heightM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sillHeightM => $composableBuilder(
    column: $table.sillHeightM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hinge => $composableBuilder(
    column: $table.hinge,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get swing => $composableBuilder(
    column: $table.swing,
    builder: (column) => ColumnOrderings(column),
  );

  $$RoomsTableOrderingComposer get roomId {
    final $$RoomsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableOrderingComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpeningsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OpeningsTable> {
  $$OpeningsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OpeningKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get wallIndex =>
      $composableBuilder(column: $table.wallIndex, builder: (column) => column);

  GeneratedColumn<double> get offsetM =>
      $composableBuilder(column: $table.offsetM, builder: (column) => column);

  GeneratedColumn<double> get widthM =>
      $composableBuilder(column: $table.widthM, builder: (column) => column);

  GeneratedColumn<double> get heightM =>
      $composableBuilder(column: $table.heightM, builder: (column) => column);

  GeneratedColumn<double> get sillHeightM => $composableBuilder(
    column: $table.sillHeightM,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<HingeSide?, String> get hinge =>
      $composableBuilder(column: $table.hinge, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DoorSwing?, String> get swing =>
      $composableBuilder(column: $table.swing, builder: (column) => column);

  $$RoomsTableAnnotationComposer get roomId {
    final $$RoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpeningsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OpeningsTable,
          OpeningRow,
          $$OpeningsTableFilterComposer,
          $$OpeningsTableOrderingComposer,
          $$OpeningsTableAnnotationComposer,
          $$OpeningsTableCreateCompanionBuilder,
          $$OpeningsTableUpdateCompanionBuilder,
          (OpeningRow, $$OpeningsTableReferences),
          OpeningRow,
          PrefetchHooks Function({bool roomId})
        > {
  $$OpeningsTableTableManager(_$AppDatabase db, $OpeningsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OpeningsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OpeningsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OpeningsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> roomId = const Value.absent(),
                Value<OpeningKind> kind = const Value.absent(),
                Value<int> wallIndex = const Value.absent(),
                Value<double> offsetM = const Value.absent(),
                Value<double> widthM = const Value.absent(),
                Value<double> heightM = const Value.absent(),
                Value<double> sillHeightM = const Value.absent(),
                Value<HingeSide?> hinge = const Value.absent(),
                Value<DoorSwing?> swing = const Value.absent(),
              }) => OpeningsCompanion(
                id: id,
                roomId: roomId,
                kind: kind,
                wallIndex: wallIndex,
                offsetM: offsetM,
                widthM: widthM,
                heightM: heightM,
                sillHeightM: sillHeightM,
                hinge: hinge,
                swing: swing,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int roomId,
                required OpeningKind kind,
                required int wallIndex,
                required double offsetM,
                required double widthM,
                required double heightM,
                required double sillHeightM,
                Value<HingeSide?> hinge = const Value.absent(),
                Value<DoorSwing?> swing = const Value.absent(),
              }) => OpeningsCompanion.insert(
                id: id,
                roomId: roomId,
                kind: kind,
                wallIndex: wallIndex,
                offsetM: offsetM,
                widthM: widthM,
                heightM: heightM,
                sillHeightM: sillHeightM,
                hinge: hinge,
                swing: swing,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OpeningsTable, OpeningRow>(table),
                  $$OpeningsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({roomId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (roomId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.roomId,
                        referencedTable: $$OpeningsTableReferences._roomIdTable(
                          db,
                        ),
                        referencedColumn: $$OpeningsTableReferences
                            ._roomIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OpeningsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OpeningsTable,
      OpeningRow,
      $$OpeningsTableFilterComposer,
      $$OpeningsTableOrderingComposer,
      $$OpeningsTableAnnotationComposer,
      $$OpeningsTableCreateCompanionBuilder,
      $$OpeningsTableUpdateCompanionBuilder,
      (OpeningRow, $$OpeningsTableReferences),
      OpeningRow,
      PrefetchHooks Function({bool roomId})
    >;
typedef $$LayoutsTableCreateCompanionBuilder = LayoutsCompanion Function({
  Value<int> id,
  required int roomId,
  required String name,
  required DateTime createdAt,
  Value<double?> ergonomicsScore,
  Value<double?> movementScore,
  Value<double?> lightScore,
  Value<double?> airflowScore,
  Value<double?> appearanceScore,
});
typedef $$LayoutsTableUpdateCompanionBuilder = LayoutsCompanion Function({
  Value<int> id,
  Value<int> roomId,
  Value<String> name,
  Value<DateTime> createdAt,
  Value<double?> ergonomicsScore,
  Value<double?> movementScore,
  Value<double?> lightScore,
  Value<double?> airflowScore,
  Value<double?> appearanceScore,
});

final class $$LayoutsTableReferences
    extends BaseReferences<_$AppDatabase, $LayoutsTable, LayoutRow> {
  $$LayoutsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RoomsTable _roomIdTable(_$AppDatabase db) =>
      db.rooms.createAlias('layouts__room_id__rooms__id');

  $$RoomsTableProcessedTableManager get roomId {
    final $_column = $_itemColumn<int>('room_id')!;

    final manager = $$RoomsTableTableManager(
      $_db,
      $_db.rooms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_roomIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ItemsTable, List<ItemRow>> _itemsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.items,
    aliasName: 'layouts__id__items__layout_id',
  );

  $$ItemsTableProcessedTableManager get itemsRefs {
    final manager = $$ItemsTableTableManager(
      $_db,
      $_db.items,
    ).filter((f) => f.layoutId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LayoutsTableFilterComposer
    extends Composer<_$AppDatabase, $LayoutsTable> {
  $$LayoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ergonomicsScore => $composableBuilder(
    column: $table.ergonomicsScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get movementScore => $composableBuilder(
    column: $table.movementScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lightScore => $composableBuilder(
    column: $table.lightScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get airflowScore => $composableBuilder(
    column: $table.airflowScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get appearanceScore => $composableBuilder(
    column: $table.appearanceScore,
    builder: (column) => ColumnFilters(column),
  );

  $$RoomsTableFilterComposer get roomId {
    final $$RoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableFilterComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> itemsRefs(
    Expression<bool> Function($$ItemsTableFilterComposer f) f,
  ) {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.layoutId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LayoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $LayoutsTable> {
  $$LayoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ergonomicsScore => $composableBuilder(
    column: $table.ergonomicsScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get movementScore => $composableBuilder(
    column: $table.movementScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lightScore => $composableBuilder(
    column: $table.lightScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get airflowScore => $composableBuilder(
    column: $table.airflowScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get appearanceScore => $composableBuilder(
    column: $table.appearanceScore,
    builder: (column) => ColumnOrderings(column),
  );

  $$RoomsTableOrderingComposer get roomId {
    final $$RoomsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableOrderingComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LayoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LayoutsTable> {
  $$LayoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<double> get ergonomicsScore => $composableBuilder(
    column: $table.ergonomicsScore,
    builder: (column) => column,
  );

  GeneratedColumn<double> get movementScore => $composableBuilder(
    column: $table.movementScore,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lightScore => $composableBuilder(
    column: $table.lightScore,
    builder: (column) => column,
  );

  GeneratedColumn<double> get airflowScore => $composableBuilder(
    column: $table.airflowScore,
    builder: (column) => column,
  );

  GeneratedColumn<double> get appearanceScore => $composableBuilder(
    column: $table.appearanceScore,
    builder: (column) => column,
  );

  $$RoomsTableAnnotationComposer get roomId {
    final $$RoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roomId,
      referencedTable: $db.rooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.rooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> itemsRefs<T extends Object>(
    Expression<T> Function($$ItemsTableAnnotationComposer a) f,
  ) {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.layoutId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LayoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LayoutsTable,
          LayoutRow,
          $$LayoutsTableFilterComposer,
          $$LayoutsTableOrderingComposer,
          $$LayoutsTableAnnotationComposer,
          $$LayoutsTableCreateCompanionBuilder,
          $$LayoutsTableUpdateCompanionBuilder,
          (LayoutRow, $$LayoutsTableReferences),
          LayoutRow,
          PrefetchHooks Function({bool roomId, bool itemsRefs})
        > {
  $$LayoutsTableTableManager(_$AppDatabase db, $LayoutsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LayoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LayoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LayoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> roomId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<double?> ergonomicsScore = const Value.absent(),
                Value<double?> movementScore = const Value.absent(),
                Value<double?> lightScore = const Value.absent(),
                Value<double?> airflowScore = const Value.absent(),
                Value<double?> appearanceScore = const Value.absent(),
              }) => LayoutsCompanion(
                id: id,
                roomId: roomId,
                name: name,
                createdAt: createdAt,
                ergonomicsScore: ergonomicsScore,
                movementScore: movementScore,
                lightScore: lightScore,
                airflowScore: airflowScore,
                appearanceScore: appearanceScore,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int roomId,
                required String name,
                required DateTime createdAt,
                Value<double?> ergonomicsScore = const Value.absent(),
                Value<double?> movementScore = const Value.absent(),
                Value<double?> lightScore = const Value.absent(),
                Value<double?> airflowScore = const Value.absent(),
                Value<double?> appearanceScore = const Value.absent(),
              }) => LayoutsCompanion.insert(
                id: id,
                roomId: roomId,
                name: name,
                createdAt: createdAt,
                ergonomicsScore: ergonomicsScore,
                movementScore: movementScore,
                lightScore: lightScore,
                airflowScore: airflowScore,
                appearanceScore: appearanceScore,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LayoutsTable, LayoutRow>(table),
                  $$LayoutsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({roomId = false, itemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (itemsRefs) db.items],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (roomId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.roomId,
                        referencedTable: $$LayoutsTableReferences._roomIdTable(
                          db,
                        ),
                        referencedColumn: $$LayoutsTableReferences
                            ._roomIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (itemsRefs)
                    await $_getPrefetchedDataByColumns<
                      LayoutRow,
                      $LayoutsTable,
                      ItemRow,
                      $ItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$LayoutsTableReferences._itemsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$LayoutsTableReferences(db, table, p0).itemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'layout_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$LayoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LayoutsTable,
      LayoutRow,
      $$LayoutsTableFilterComposer,
      $$LayoutsTableOrderingComposer,
      $$LayoutsTableAnnotationComposer,
      $$LayoutsTableCreateCompanionBuilder,
      $$LayoutsTableUpdateCompanionBuilder,
      (LayoutRow, $$LayoutsTableReferences),
      LayoutRow,
      PrefetchHooks Function({bool roomId, bool itemsRefs})
    >;
typedef $$ItemsTableCreateCompanionBuilder = ItemsCompanion Function({
  Value<int> id,
  required int layoutId,
  Value<String?> catalogId,
  Value<String?> customName,
  required double widthM,
  required double depthM,
  required double heightM,
  required double xM,
  required double yM,
  required double zM,
  required double rotationRad,
  Value<bool> locked,
  Value<double?> lumens,
  Value<double?> kelvin,
  Value<int?> lightColor,
  Value<bool?> lightOn,
});
typedef $$ItemsTableUpdateCompanionBuilder = ItemsCompanion Function({
  Value<int> id,
  Value<int> layoutId,
  Value<String?> catalogId,
  Value<String?> customName,
  Value<double> widthM,
  Value<double> depthM,
  Value<double> heightM,
  Value<double> xM,
  Value<double> yM,
  Value<double> zM,
  Value<double> rotationRad,
  Value<bool> locked,
  Value<double?> lumens,
  Value<double?> kelvin,
  Value<int?> lightColor,
  Value<bool?> lightOn,
});

final class $$ItemsTableReferences
    extends BaseReferences<_$AppDatabase, $ItemsTable, ItemRow> {
  $$ItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LayoutsTable _layoutIdTable(_$AppDatabase db) =>
      db.layouts.createAlias('items__layout_id__layouts__id');

  $$LayoutsTableProcessedTableManager get layoutId {
    final $_column = $_itemColumn<int>('layout_id')!;

    final manager = $$LayoutsTableTableManager(
      $_db,
      $_db.layouts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_layoutIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ItemsTableFilterComposer extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogId => $composableBuilder(
    column: $table.catalogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customName => $composableBuilder(
    column: $table.customName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get widthM => $composableBuilder(
    column: $table.widthM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get depthM => $composableBuilder(
    column: $table.depthM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get heightM => $composableBuilder(
    column: $table.heightM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get xM => $composableBuilder(
    column: $table.xM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get yM => $composableBuilder(
    column: $table.yM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get zM => $composableBuilder(
    column: $table.zM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rotationRad => $composableBuilder(
    column: $table.rotationRad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lumens => $composableBuilder(
    column: $table.lumens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kelvin => $composableBuilder(
    column: $table.kelvin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lightColor => $composableBuilder(
    column: $table.lightColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lightOn => $composableBuilder(
    column: $table.lightOn,
    builder: (column) => ColumnFilters(column),
  );

  $$LayoutsTableFilterComposer get layoutId {
    final $$LayoutsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.layoutId,
      referencedTable: $db.layouts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LayoutsTableFilterComposer(
            $db: $db,
            $table: $db.layouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogId => $composableBuilder(
    column: $table.catalogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customName => $composableBuilder(
    column: $table.customName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get widthM => $composableBuilder(
    column: $table.widthM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get depthM => $composableBuilder(
    column: $table.depthM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightM => $composableBuilder(
    column: $table.heightM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get xM => $composableBuilder(
    column: $table.xM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get yM => $composableBuilder(
    column: $table.yM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get zM => $composableBuilder(
    column: $table.zM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rotationRad => $composableBuilder(
    column: $table.rotationRad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lumens => $composableBuilder(
    column: $table.lumens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kelvin => $composableBuilder(
    column: $table.kelvin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lightColor => $composableBuilder(
    column: $table.lightColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lightOn => $composableBuilder(
    column: $table.lightOn,
    builder: (column) => ColumnOrderings(column),
  );

  $$LayoutsTableOrderingComposer get layoutId {
    final $$LayoutsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.layoutId,
      referencedTable: $db.layouts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LayoutsTableOrderingComposer(
            $db: $db,
            $table: $db.layouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get catalogId =>
      $composableBuilder(column: $table.catalogId, builder: (column) => column);

  GeneratedColumn<String> get customName => $composableBuilder(
    column: $table.customName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get widthM =>
      $composableBuilder(column: $table.widthM, builder: (column) => column);

  GeneratedColumn<double> get depthM =>
      $composableBuilder(column: $table.depthM, builder: (column) => column);

  GeneratedColumn<double> get heightM =>
      $composableBuilder(column: $table.heightM, builder: (column) => column);

  GeneratedColumn<double> get xM =>
      $composableBuilder(column: $table.xM, builder: (column) => column);

  GeneratedColumn<double> get yM =>
      $composableBuilder(column: $table.yM, builder: (column) => column);

  GeneratedColumn<double> get zM =>
      $composableBuilder(column: $table.zM, builder: (column) => column);

  GeneratedColumn<double> get rotationRad => $composableBuilder(
    column: $table.rotationRad,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get locked =>
      $composableBuilder(column: $table.locked, builder: (column) => column);

  GeneratedColumn<double> get lumens =>
      $composableBuilder(column: $table.lumens, builder: (column) => column);

  GeneratedColumn<double> get kelvin =>
      $composableBuilder(column: $table.kelvin, builder: (column) => column);

  GeneratedColumn<int> get lightColor => $composableBuilder(
    column: $table.lightColor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get lightOn =>
      $composableBuilder(column: $table.lightOn, builder: (column) => column);

  $$LayoutsTableAnnotationComposer get layoutId {
    final $$LayoutsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.layoutId,
      referencedTable: $db.layouts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LayoutsTableAnnotationComposer(
            $db: $db,
            $table: $db.layouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ItemsTable,
          ItemRow,
          $$ItemsTableFilterComposer,
          $$ItemsTableOrderingComposer,
          $$ItemsTableAnnotationComposer,
          $$ItemsTableCreateCompanionBuilder,
          $$ItemsTableUpdateCompanionBuilder,
          (ItemRow, $$ItemsTableReferences),
          ItemRow,
          PrefetchHooks Function({bool layoutId})
        > {
  $$ItemsTableTableManager(_$AppDatabase db, $ItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> layoutId = const Value.absent(),
                Value<String?> catalogId = const Value.absent(),
                Value<String?> customName = const Value.absent(),
                Value<double> widthM = const Value.absent(),
                Value<double> depthM = const Value.absent(),
                Value<double> heightM = const Value.absent(),
                Value<double> xM = const Value.absent(),
                Value<double> yM = const Value.absent(),
                Value<double> zM = const Value.absent(),
                Value<double> rotationRad = const Value.absent(),
                Value<bool> locked = const Value.absent(),
                Value<double?> lumens = const Value.absent(),
                Value<double?> kelvin = const Value.absent(),
                Value<int?> lightColor = const Value.absent(),
                Value<bool?> lightOn = const Value.absent(),
              }) => ItemsCompanion(
                id: id,
                layoutId: layoutId,
                catalogId: catalogId,
                customName: customName,
                widthM: widthM,
                depthM: depthM,
                heightM: heightM,
                xM: xM,
                yM: yM,
                zM: zM,
                rotationRad: rotationRad,
                locked: locked,
                lumens: lumens,
                kelvin: kelvin,
                lightColor: lightColor,
                lightOn: lightOn,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int layoutId,
                Value<String?> catalogId = const Value.absent(),
                Value<String?> customName = const Value.absent(),
                required double widthM,
                required double depthM,
                required double heightM,
                required double xM,
                required double yM,
                required double zM,
                required double rotationRad,
                Value<bool> locked = const Value.absent(),
                Value<double?> lumens = const Value.absent(),
                Value<double?> kelvin = const Value.absent(),
                Value<int?> lightColor = const Value.absent(),
                Value<bool?> lightOn = const Value.absent(),
              }) => ItemsCompanion.insert(
                id: id,
                layoutId: layoutId,
                catalogId: catalogId,
                customName: customName,
                widthM: widthM,
                depthM: depthM,
                heightM: heightM,
                xM: xM,
                yM: yM,
                zM: zM,
                rotationRad: rotationRad,
                locked: locked,
                lumens: lumens,
                kelvin: kelvin,
                lightColor: lightColor,
                lightOn: lightOn,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ItemsTable, ItemRow>(table),
                  $$ItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({layoutId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (layoutId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.layoutId,
                        referencedTable: $$ItemsTableReferences._layoutIdTable(
                          db,
                        ),
                        referencedColumn: $$ItemsTableReferences
                            ._layoutIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ItemsTable,
      ItemRow,
      $$ItemsTableFilterComposer,
      $$ItemsTableOrderingComposer,
      $$ItemsTableAnnotationComposer,
      $$ItemsTableCreateCompanionBuilder,
      $$ItemsTableUpdateCompanionBuilder,
      (ItemRow, $$ItemsTableReferences),
      ItemRow,
      PrefetchHooks Function({bool layoutId})
    >;
typedef $$PreferenceEntriesTableCreateCompanionBuilder =
    PreferenceEntriesCompanion Function({
      required String name,
      required String value,
      Value<int> rowid,
    });
typedef $$PreferenceEntriesTableUpdateCompanionBuilder =
    PreferenceEntriesCompanion Function({
      Value<String> name,
      Value<String> value,
      Value<int> rowid,
    });

class $$PreferenceEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $PreferenceEntriesTable> {
  $$PreferenceEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PreferenceEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $PreferenceEntriesTable> {
  $$PreferenceEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PreferenceEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PreferenceEntriesTable> {
  $$PreferenceEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$PreferenceEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PreferenceEntriesTable,
          PreferenceEntry,
          $$PreferenceEntriesTableFilterComposer,
          $$PreferenceEntriesTableOrderingComposer,
          $$PreferenceEntriesTableAnnotationComposer,
          $$PreferenceEntriesTableCreateCompanionBuilder,
          $$PreferenceEntriesTableUpdateCompanionBuilder,
          (
            PreferenceEntry,
            BaseReferences<
              _$AppDatabase,
              $PreferenceEntriesTable,
              PreferenceEntry
            >,
          ),
          PreferenceEntry,
          PrefetchHooks Function()
        > {
  $$PreferenceEntriesTableTableManager(
    _$AppDatabase db,
    $PreferenceEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PreferenceEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PreferenceEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PreferenceEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> name = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PreferenceEntriesCompanion(
                name: name,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String name,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => PreferenceEntriesCompanion.insert(
                name: name,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PreferenceEntriesTable, PreferenceEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PreferenceEntriesTable,
                    PreferenceEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PreferenceEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PreferenceEntriesTable,
      PreferenceEntry,
      $$PreferenceEntriesTableFilterComposer,
      $$PreferenceEntriesTableOrderingComposer,
      $$PreferenceEntriesTableAnnotationComposer,
      $$PreferenceEntriesTableCreateCompanionBuilder,
      $$PreferenceEntriesTableUpdateCompanionBuilder,
      (
        PreferenceEntry,
        BaseReferences<_$AppDatabase, $PreferenceEntriesTable, PreferenceEntry>,
      ),
      PreferenceEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProjectsTableTableManager get projects =>
      $$ProjectsTableTableManager(_db, _db.projects);
  $$RoomsTableTableManager get rooms =>
      $$RoomsTableTableManager(_db, _db.rooms);
  $$RoomCornersTableTableManager get roomCorners =>
      $$RoomCornersTableTableManager(_db, _db.roomCorners);
  $$OpeningsTableTableManager get openings =>
      $$OpeningsTableTableManager(_db, _db.openings);
  $$LayoutsTableTableManager get layouts =>
      $$LayoutsTableTableManager(_db, _db.layouts);
  $$ItemsTableTableManager get items =>
      $$ItemsTableTableManager(_db, _db.items);
  $$PreferenceEntriesTableTableManager get preferenceEntries =>
      $$PreferenceEntriesTableTableManager(_db, _db.preferenceEntries);
}
