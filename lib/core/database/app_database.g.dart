// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CountriesTable extends Countries
    with TableInfo<$CountriesTable, Country> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CountriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('default'),
  );
  static const VerificationMeta _visitedAtMeta = const VerificationMeta(
    'visitedAt',
  );
  @override
  late final GeneratedColumn<int> visitedAt = GeneratedColumn<int>(
    'visited_at',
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
  static const VerificationMeta _placeHydrationStateMeta =
      const VerificationMeta('placeHydrationState');
  @override
  late final GeneratedColumn<String> placeHydrationState =
      GeneratedColumn<String>(
        'place_hydration_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('none'),
      );
  static const VerificationMeta _placesHydratedAtMeta = const VerificationMeta(
    'placesHydratedAt',
  );
  @override
  late final GeneratedColumn<int> placesHydratedAt = GeneratedColumn<int>(
    'places_hydrated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    status,
    visitedAt,
    lat,
    lon,
    placeHydrationState,
    placesHydratedAt,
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
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('visited_at')) {
      context.handle(
        _visitedAtMeta,
        visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta),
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
    if (data.containsKey('place_hydration_state')) {
      context.handle(
        _placeHydrationStateMeta,
        placeHydrationState.isAcceptableOrUnknown(
          data['place_hydration_state']!,
          _placeHydrationStateMeta,
        ),
      );
    }
    if (data.containsKey('places_hydrated_at')) {
      context.handle(
        _placesHydratedAtMeta,
        placesHydratedAt.isAcceptableOrUnknown(
          data['places_hydrated_at']!,
          _placesHydratedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Country map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Country(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}visited_at'],
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      placeHydrationState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place_hydration_state'],
      )!,
      placesHydratedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}places_hydrated_at'],
      ),
    );
  }

  @override
  $CountriesTable createAlias(String alias) {
    return $CountriesTable(attachedDatabase, alias);
  }
}

class Country extends DataClass implements Insertable<Country> {
  final String id;
  final String name;
  final String status;
  final int? visitedAt;
  final double lat;
  final double lon;
  final String placeHydrationState;
  final int? placesHydratedAt;
  const Country({
    required this.id,
    required this.name,
    required this.status,
    this.visitedAt,
    required this.lat,
    required this.lon,
    required this.placeHydrationState,
    this.placesHydratedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || visitedAt != null) {
      map['visited_at'] = Variable<int>(visitedAt);
    }
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['place_hydration_state'] = Variable<String>(placeHydrationState);
    if (!nullToAbsent || placesHydratedAt != null) {
      map['places_hydrated_at'] = Variable<int>(placesHydratedAt);
    }
    return map;
  }

  CountriesCompanion toCompanion(bool nullToAbsent) {
    return CountriesCompanion(
      id: Value(id),
      name: Value(name),
      status: Value(status),
      visitedAt: visitedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(visitedAt),
      lat: Value(lat),
      lon: Value(lon),
      placeHydrationState: Value(placeHydrationState),
      placesHydratedAt: placesHydratedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(placesHydratedAt),
    );
  }

  factory Country.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Country(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      status: serializer.fromJson<String>(json['status']),
      visitedAt: serializer.fromJson<int?>(json['visitedAt']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      placeHydrationState: serializer.fromJson<String>(
        json['placeHydrationState'],
      ),
      placesHydratedAt: serializer.fromJson<int?>(json['placesHydratedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'status': serializer.toJson<String>(status),
      'visitedAt': serializer.toJson<int?>(visitedAt),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'placeHydrationState': serializer.toJson<String>(placeHydrationState),
      'placesHydratedAt': serializer.toJson<int?>(placesHydratedAt),
    };
  }

  Country copyWith({
    String? id,
    String? name,
    String? status,
    Value<int?> visitedAt = const Value.absent(),
    double? lat,
    double? lon,
    String? placeHydrationState,
    Value<int?> placesHydratedAt = const Value.absent(),
  }) => Country(
    id: id ?? this.id,
    name: name ?? this.name,
    status: status ?? this.status,
    visitedAt: visitedAt.present ? visitedAt.value : this.visitedAt,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    placeHydrationState: placeHydrationState ?? this.placeHydrationState,
    placesHydratedAt: placesHydratedAt.present
        ? placesHydratedAt.value
        : this.placesHydratedAt,
  );
  Country copyWithCompanion(CountriesCompanion data) {
    return Country(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      status: data.status.present ? data.status.value : this.status,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      placeHydrationState: data.placeHydrationState.present
          ? data.placeHydrationState.value
          : this.placeHydrationState,
      placesHydratedAt: data.placesHydratedAt.present
          ? data.placesHydratedAt.value
          : this.placesHydratedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Country(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('status: $status, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('placeHydrationState: $placeHydrationState, ')
          ..write('placesHydratedAt: $placesHydratedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    status,
    visitedAt,
    lat,
    lon,
    placeHydrationState,
    placesHydratedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Country &&
          other.id == this.id &&
          other.name == this.name &&
          other.status == this.status &&
          other.visitedAt == this.visitedAt &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.placeHydrationState == this.placeHydrationState &&
          other.placesHydratedAt == this.placesHydratedAt);
}

class CountriesCompanion extends UpdateCompanion<Country> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> status;
  final Value<int?> visitedAt;
  final Value<double> lat;
  final Value<double> lon;
  final Value<String> placeHydrationState;
  final Value<int?> placesHydratedAt;
  final Value<int> rowid;
  const CountriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.status = const Value.absent(),
    this.visitedAt = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.placeHydrationState = const Value.absent(),
    this.placesHydratedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CountriesCompanion.insert({
    required String id,
    required String name,
    this.status = const Value.absent(),
    this.visitedAt = const Value.absent(),
    required double lat,
    required double lon,
    this.placeHydrationState = const Value.absent(),
    this.placesHydratedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       lat = Value(lat),
       lon = Value(lon);
  static Insertable<Country> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? status,
    Expression<int>? visitedAt,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? placeHydrationState,
    Expression<int>? placesHydratedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (status != null) 'status': status,
      if (visitedAt != null) 'visited_at': visitedAt,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (placeHydrationState != null)
        'place_hydration_state': placeHydrationState,
      if (placesHydratedAt != null) 'places_hydrated_at': placesHydratedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CountriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? status,
    Value<int?>? visitedAt,
    Value<double>? lat,
    Value<double>? lon,
    Value<String>? placeHydrationState,
    Value<int?>? placesHydratedAt,
    Value<int>? rowid,
  }) {
    return CountriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      status: status ?? this.status,
      visitedAt: visitedAt ?? this.visitedAt,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      placeHydrationState: placeHydrationState ?? this.placeHydrationState,
      placesHydratedAt: placesHydratedAt ?? this.placesHydratedAt,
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
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<int>(visitedAt.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (placeHydrationState.present) {
      map['place_hydration_state'] = Variable<String>(
        placeHydrationState.value,
      );
    }
    if (placesHydratedAt.present) {
      map['places_hydrated_at'] = Variable<int>(placesHydratedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CountriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('status: $status, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('placeHydrationState: $placeHydrationState, ')
          ..write('placesHydratedAt: $placesHydratedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravelPlacesTable extends TravelPlaces
    with TableInfo<$TravelPlacesTable, TravelPlace> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravelPlacesTable(this.attachedDatabase, [this._alias]);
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES countries (id) ON DELETE CASCADE',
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _hydrationStateMeta = const VerificationMeta(
    'hydrationState',
  );
  @override
  late final GeneratedColumn<String> hydrationState = GeneratedColumn<String>(
    'hydration_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('stub'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('default'),
  );
  static const VerificationMeta _visitedAtMeta = const VerificationMeta(
    'visitedAt',
  );
  @override
  late final GeneratedColumn<int> visitedAt = GeneratedColumn<int>(
    'visited_at',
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
  static const VerificationMeta _geonameIdMeta = const VerificationMeta(
    'geonameId',
  );
  @override
  late final GeneratedColumn<String> geonameId = GeneratedColumn<String>(
    'geoname_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _featureCodeMeta = const VerificationMeta(
    'featureCode',
  );
  @override
  late final GeneratedColumn<String> featureCode = GeneratedColumn<String>(
    'feature_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PPL'),
  );
  static const VerificationMeta _adminLevelMeta = const VerificationMeta(
    'adminLevel',
  );
  @override
  late final GeneratedColumn<int> adminLevel = GeneratedColumn<int>(
    'admin_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _populationMeta = const VerificationMeta(
    'population',
  );
  @override
  late final GeneratedColumn<int> population = GeneratedColumn<int>(
    'population',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _importanceScoreMeta = const VerificationMeta(
    'importanceScore',
  );
  @override
  late final GeneratedColumn<double> importanceScore = GeneratedColumn<double>(
    'importance_score',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isLoadedMeta = const VerificationMeta(
    'isLoaded',
  );
  @override
  late final GeneratedColumn<bool> isLoaded = GeneratedColumn<bool>(
    'is_loaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_loaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastSeededAtMeta = const VerificationMeta(
    'lastSeededAt',
  );
  @override
  late final GeneratedColumn<int> lastSeededAt = GeneratedColumn<int>(
    'last_seeded_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _poiHydrationStateMeta = const VerificationMeta(
    'poiHydrationState',
  );
  @override
  late final GeneratedColumn<String> poiHydrationState =
      GeneratedColumn<String>(
        'poi_hydration_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('none'),
      );
  static const VerificationMeta _poisHydratedAtMeta = const VerificationMeta(
    'poisHydratedAt',
  );
  @override
  late final GeneratedColumn<int> poisHydratedAt = GeneratedColumn<int>(
    'pois_hydrated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCapitalMeta = const VerificationMeta(
    'isCapital',
  );
  @override
  late final GeneratedColumn<bool> isCapital = GeneratedColumn<bool>(
    'is_capital',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_capital" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _userPromotedMeta = const VerificationMeta(
    'userPromoted',
  );
  @override
  late final GeneratedColumn<bool> userPromoted = GeneratedColumn<bool>(
    'user_promoted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("user_promoted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    countryId,
    name,
    source,
    hydrationState,
    status,
    visitedAt,
    lat,
    lon,
    geonameId,
    featureCode,
    adminLevel,
    parentId,
    population,
    importanceScore,
    isLoaded,
    lastSeededAt,
    poiHydrationState,
    poisHydratedAt,
    isCapital,
    userPromoted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travel_places';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravelPlace> instance, {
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
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('hydration_state')) {
      context.handle(
        _hydrationStateMeta,
        hydrationState.isAcceptableOrUnknown(
          data['hydration_state']!,
          _hydrationStateMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('visited_at')) {
      context.handle(
        _visitedAtMeta,
        visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta),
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
    if (data.containsKey('geoname_id')) {
      context.handle(
        _geonameIdMeta,
        geonameId.isAcceptableOrUnknown(data['geoname_id']!, _geonameIdMeta),
      );
    }
    if (data.containsKey('feature_code')) {
      context.handle(
        _featureCodeMeta,
        featureCode.isAcceptableOrUnknown(
          data['feature_code']!,
          _featureCodeMeta,
        ),
      );
    }
    if (data.containsKey('admin_level')) {
      context.handle(
        _adminLevelMeta,
        adminLevel.isAcceptableOrUnknown(data['admin_level']!, _adminLevelMeta),
      );
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('population')) {
      context.handle(
        _populationMeta,
        population.isAcceptableOrUnknown(data['population']!, _populationMeta),
      );
    }
    if (data.containsKey('importance_score')) {
      context.handle(
        _importanceScoreMeta,
        importanceScore.isAcceptableOrUnknown(
          data['importance_score']!,
          _importanceScoreMeta,
        ),
      );
    }
    if (data.containsKey('is_loaded')) {
      context.handle(
        _isLoadedMeta,
        isLoaded.isAcceptableOrUnknown(data['is_loaded']!, _isLoadedMeta),
      );
    }
    if (data.containsKey('last_seeded_at')) {
      context.handle(
        _lastSeededAtMeta,
        lastSeededAt.isAcceptableOrUnknown(
          data['last_seeded_at']!,
          _lastSeededAtMeta,
        ),
      );
    }
    if (data.containsKey('poi_hydration_state')) {
      context.handle(
        _poiHydrationStateMeta,
        poiHydrationState.isAcceptableOrUnknown(
          data['poi_hydration_state']!,
          _poiHydrationStateMeta,
        ),
      );
    }
    if (data.containsKey('pois_hydrated_at')) {
      context.handle(
        _poisHydratedAtMeta,
        poisHydratedAt.isAcceptableOrUnknown(
          data['pois_hydrated_at']!,
          _poisHydratedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_capital')) {
      context.handle(
        _isCapitalMeta,
        isCapital.isAcceptableOrUnknown(data['is_capital']!, _isCapitalMeta),
      );
    }
    if (data.containsKey('user_promoted')) {
      context.handle(
        _userPromotedMeta,
        userPromoted.isAcceptableOrUnknown(
          data['user_promoted']!,
          _userPromotedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TravelPlace map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravelPlace(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      countryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      hydrationState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hydration_state'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}visited_at'],
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      geonameId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}geoname_id'],
      ),
      featureCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature_code'],
      )!,
      adminLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}admin_level'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      population: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}population'],
      )!,
      importanceScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}importance_score'],
      )!,
      isLoaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_loaded'],
      )!,
      lastSeededAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seeded_at'],
      ),
      poiHydrationState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poi_hydration_state'],
      )!,
      poisHydratedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pois_hydrated_at'],
      ),
      isCapital: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_capital'],
      )!,
      userPromoted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}user_promoted'],
      )!,
    );
  }

  @override
  $TravelPlacesTable createAlias(String alias) {
    return $TravelPlacesTable(attachedDatabase, alias);
  }
}

class TravelPlace extends DataClass implements Insertable<TravelPlace> {
  final String id;
  final String countryId;
  final String name;
  final String source;
  final String hydrationState;
  final String status;
  final int? visitedAt;
  final double lat;
  final double lon;
  final String? geonameId;
  final String featureCode;
  final int adminLevel;
  final String? parentId;
  final int population;
  final double importanceScore;
  final bool isLoaded;
  final int? lastSeededAt;
  final String poiHydrationState;
  final int? poisHydratedAt;
  final bool isCapital;
  final bool userPromoted;
  const TravelPlace({
    required this.id,
    required this.countryId,
    required this.name,
    required this.source,
    required this.hydrationState,
    required this.status,
    this.visitedAt,
    required this.lat,
    required this.lon,
    this.geonameId,
    required this.featureCode,
    required this.adminLevel,
    this.parentId,
    required this.population,
    required this.importanceScore,
    required this.isLoaded,
    this.lastSeededAt,
    required this.poiHydrationState,
    this.poisHydratedAt,
    required this.isCapital,
    required this.userPromoted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['country_id'] = Variable<String>(countryId);
    map['name'] = Variable<String>(name);
    map['source'] = Variable<String>(source);
    map['hydration_state'] = Variable<String>(hydrationState);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || visitedAt != null) {
      map['visited_at'] = Variable<int>(visitedAt);
    }
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    if (!nullToAbsent || geonameId != null) {
      map['geoname_id'] = Variable<String>(geonameId);
    }
    map['feature_code'] = Variable<String>(featureCode);
    map['admin_level'] = Variable<int>(adminLevel);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['population'] = Variable<int>(population);
    map['importance_score'] = Variable<double>(importanceScore);
    map['is_loaded'] = Variable<bool>(isLoaded);
    if (!nullToAbsent || lastSeededAt != null) {
      map['last_seeded_at'] = Variable<int>(lastSeededAt);
    }
    map['poi_hydration_state'] = Variable<String>(poiHydrationState);
    if (!nullToAbsent || poisHydratedAt != null) {
      map['pois_hydrated_at'] = Variable<int>(poisHydratedAt);
    }
    map['is_capital'] = Variable<bool>(isCapital);
    map['user_promoted'] = Variable<bool>(userPromoted);
    return map;
  }

  TravelPlacesCompanion toCompanion(bool nullToAbsent) {
    return TravelPlacesCompanion(
      id: Value(id),
      countryId: Value(countryId),
      name: Value(name),
      source: Value(source),
      hydrationState: Value(hydrationState),
      status: Value(status),
      visitedAt: visitedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(visitedAt),
      lat: Value(lat),
      lon: Value(lon),
      geonameId: geonameId == null && nullToAbsent
          ? const Value.absent()
          : Value(geonameId),
      featureCode: Value(featureCode),
      adminLevel: Value(adminLevel),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      population: Value(population),
      importanceScore: Value(importanceScore),
      isLoaded: Value(isLoaded),
      lastSeededAt: lastSeededAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSeededAt),
      poiHydrationState: Value(poiHydrationState),
      poisHydratedAt: poisHydratedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(poisHydratedAt),
      isCapital: Value(isCapital),
      userPromoted: Value(userPromoted),
    );
  }

  factory TravelPlace.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravelPlace(
      id: serializer.fromJson<String>(json['id']),
      countryId: serializer.fromJson<String>(json['countryId']),
      name: serializer.fromJson<String>(json['name']),
      source: serializer.fromJson<String>(json['source']),
      hydrationState: serializer.fromJson<String>(json['hydrationState']),
      status: serializer.fromJson<String>(json['status']),
      visitedAt: serializer.fromJson<int?>(json['visitedAt']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      geonameId: serializer.fromJson<String?>(json['geonameId']),
      featureCode: serializer.fromJson<String>(json['featureCode']),
      adminLevel: serializer.fromJson<int>(json['adminLevel']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      population: serializer.fromJson<int>(json['population']),
      importanceScore: serializer.fromJson<double>(json['importanceScore']),
      isLoaded: serializer.fromJson<bool>(json['isLoaded']),
      lastSeededAt: serializer.fromJson<int?>(json['lastSeededAt']),
      poiHydrationState: serializer.fromJson<String>(json['poiHydrationState']),
      poisHydratedAt: serializer.fromJson<int?>(json['poisHydratedAt']),
      isCapital: serializer.fromJson<bool>(json['isCapital']),
      userPromoted: serializer.fromJson<bool>(json['userPromoted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'countryId': serializer.toJson<String>(countryId),
      'name': serializer.toJson<String>(name),
      'source': serializer.toJson<String>(source),
      'hydrationState': serializer.toJson<String>(hydrationState),
      'status': serializer.toJson<String>(status),
      'visitedAt': serializer.toJson<int?>(visitedAt),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'geonameId': serializer.toJson<String?>(geonameId),
      'featureCode': serializer.toJson<String>(featureCode),
      'adminLevel': serializer.toJson<int>(adminLevel),
      'parentId': serializer.toJson<String?>(parentId),
      'population': serializer.toJson<int>(population),
      'importanceScore': serializer.toJson<double>(importanceScore),
      'isLoaded': serializer.toJson<bool>(isLoaded),
      'lastSeededAt': serializer.toJson<int?>(lastSeededAt),
      'poiHydrationState': serializer.toJson<String>(poiHydrationState),
      'poisHydratedAt': serializer.toJson<int?>(poisHydratedAt),
      'isCapital': serializer.toJson<bool>(isCapital),
      'userPromoted': serializer.toJson<bool>(userPromoted),
    };
  }

  TravelPlace copyWith({
    String? id,
    String? countryId,
    String? name,
    String? source,
    String? hydrationState,
    String? status,
    Value<int?> visitedAt = const Value.absent(),
    double? lat,
    double? lon,
    Value<String?> geonameId = const Value.absent(),
    String? featureCode,
    int? adminLevel,
    Value<String?> parentId = const Value.absent(),
    int? population,
    double? importanceScore,
    bool? isLoaded,
    Value<int?> lastSeededAt = const Value.absent(),
    String? poiHydrationState,
    Value<int?> poisHydratedAt = const Value.absent(),
    bool? isCapital,
    bool? userPromoted,
  }) => TravelPlace(
    id: id ?? this.id,
    countryId: countryId ?? this.countryId,
    name: name ?? this.name,
    source: source ?? this.source,
    hydrationState: hydrationState ?? this.hydrationState,
    status: status ?? this.status,
    visitedAt: visitedAt.present ? visitedAt.value : this.visitedAt,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    geonameId: geonameId.present ? geonameId.value : this.geonameId,
    featureCode: featureCode ?? this.featureCode,
    adminLevel: adminLevel ?? this.adminLevel,
    parentId: parentId.present ? parentId.value : this.parentId,
    population: population ?? this.population,
    importanceScore: importanceScore ?? this.importanceScore,
    isLoaded: isLoaded ?? this.isLoaded,
    lastSeededAt: lastSeededAt.present ? lastSeededAt.value : this.lastSeededAt,
    poiHydrationState: poiHydrationState ?? this.poiHydrationState,
    poisHydratedAt: poisHydratedAt.present
        ? poisHydratedAt.value
        : this.poisHydratedAt,
    isCapital: isCapital ?? this.isCapital,
    userPromoted: userPromoted ?? this.userPromoted,
  );
  TravelPlace copyWithCompanion(TravelPlacesCompanion data) {
    return TravelPlace(
      id: data.id.present ? data.id.value : this.id,
      countryId: data.countryId.present ? data.countryId.value : this.countryId,
      name: data.name.present ? data.name.value : this.name,
      source: data.source.present ? data.source.value : this.source,
      hydrationState: data.hydrationState.present
          ? data.hydrationState.value
          : this.hydrationState,
      status: data.status.present ? data.status.value : this.status,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      geonameId: data.geonameId.present ? data.geonameId.value : this.geonameId,
      featureCode: data.featureCode.present
          ? data.featureCode.value
          : this.featureCode,
      adminLevel: data.adminLevel.present
          ? data.adminLevel.value
          : this.adminLevel,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      population: data.population.present
          ? data.population.value
          : this.population,
      importanceScore: data.importanceScore.present
          ? data.importanceScore.value
          : this.importanceScore,
      isLoaded: data.isLoaded.present ? data.isLoaded.value : this.isLoaded,
      lastSeededAt: data.lastSeededAt.present
          ? data.lastSeededAt.value
          : this.lastSeededAt,
      poiHydrationState: data.poiHydrationState.present
          ? data.poiHydrationState.value
          : this.poiHydrationState,
      poisHydratedAt: data.poisHydratedAt.present
          ? data.poisHydratedAt.value
          : this.poisHydratedAt,
      isCapital: data.isCapital.present ? data.isCapital.value : this.isCapital,
      userPromoted: data.userPromoted.present
          ? data.userPromoted.value
          : this.userPromoted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravelPlace(')
          ..write('id: $id, ')
          ..write('countryId: $countryId, ')
          ..write('name: $name, ')
          ..write('source: $source, ')
          ..write('hydrationState: $hydrationState, ')
          ..write('status: $status, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('geonameId: $geonameId, ')
          ..write('featureCode: $featureCode, ')
          ..write('adminLevel: $adminLevel, ')
          ..write('parentId: $parentId, ')
          ..write('population: $population, ')
          ..write('importanceScore: $importanceScore, ')
          ..write('isLoaded: $isLoaded, ')
          ..write('lastSeededAt: $lastSeededAt, ')
          ..write('poiHydrationState: $poiHydrationState, ')
          ..write('poisHydratedAt: $poisHydratedAt, ')
          ..write('isCapital: $isCapital, ')
          ..write('userPromoted: $userPromoted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    countryId,
    name,
    source,
    hydrationState,
    status,
    visitedAt,
    lat,
    lon,
    geonameId,
    featureCode,
    adminLevel,
    parentId,
    population,
    importanceScore,
    isLoaded,
    lastSeededAt,
    poiHydrationState,
    poisHydratedAt,
    isCapital,
    userPromoted,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravelPlace &&
          other.id == this.id &&
          other.countryId == this.countryId &&
          other.name == this.name &&
          other.source == this.source &&
          other.hydrationState == this.hydrationState &&
          other.status == this.status &&
          other.visitedAt == this.visitedAt &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.geonameId == this.geonameId &&
          other.featureCode == this.featureCode &&
          other.adminLevel == this.adminLevel &&
          other.parentId == this.parentId &&
          other.population == this.population &&
          other.importanceScore == this.importanceScore &&
          other.isLoaded == this.isLoaded &&
          other.lastSeededAt == this.lastSeededAt &&
          other.poiHydrationState == this.poiHydrationState &&
          other.poisHydratedAt == this.poisHydratedAt &&
          other.isCapital == this.isCapital &&
          other.userPromoted == this.userPromoted);
}

class TravelPlacesCompanion extends UpdateCompanion<TravelPlace> {
  final Value<String> id;
  final Value<String> countryId;
  final Value<String> name;
  final Value<String> source;
  final Value<String> hydrationState;
  final Value<String> status;
  final Value<int?> visitedAt;
  final Value<double> lat;
  final Value<double> lon;
  final Value<String?> geonameId;
  final Value<String> featureCode;
  final Value<int> adminLevel;
  final Value<String?> parentId;
  final Value<int> population;
  final Value<double> importanceScore;
  final Value<bool> isLoaded;
  final Value<int?> lastSeededAt;
  final Value<String> poiHydrationState;
  final Value<int?> poisHydratedAt;
  final Value<bool> isCapital;
  final Value<bool> userPromoted;
  final Value<int> rowid;
  const TravelPlacesCompanion({
    this.id = const Value.absent(),
    this.countryId = const Value.absent(),
    this.name = const Value.absent(),
    this.source = const Value.absent(),
    this.hydrationState = const Value.absent(),
    this.status = const Value.absent(),
    this.visitedAt = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.geonameId = const Value.absent(),
    this.featureCode = const Value.absent(),
    this.adminLevel = const Value.absent(),
    this.parentId = const Value.absent(),
    this.population = const Value.absent(),
    this.importanceScore = const Value.absent(),
    this.isLoaded = const Value.absent(),
    this.lastSeededAt = const Value.absent(),
    this.poiHydrationState = const Value.absent(),
    this.poisHydratedAt = const Value.absent(),
    this.isCapital = const Value.absent(),
    this.userPromoted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TravelPlacesCompanion.insert({
    required String id,
    required String countryId,
    required String name,
    this.source = const Value.absent(),
    this.hydrationState = const Value.absent(),
    this.status = const Value.absent(),
    this.visitedAt = const Value.absent(),
    required double lat,
    required double lon,
    this.geonameId = const Value.absent(),
    this.featureCode = const Value.absent(),
    this.adminLevel = const Value.absent(),
    this.parentId = const Value.absent(),
    this.population = const Value.absent(),
    this.importanceScore = const Value.absent(),
    this.isLoaded = const Value.absent(),
    this.lastSeededAt = const Value.absent(),
    this.poiHydrationState = const Value.absent(),
    this.poisHydratedAt = const Value.absent(),
    this.isCapital = const Value.absent(),
    this.userPromoted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       countryId = Value(countryId),
       name = Value(name),
       lat = Value(lat),
       lon = Value(lon);
  static Insertable<TravelPlace> custom({
    Expression<String>? id,
    Expression<String>? countryId,
    Expression<String>? name,
    Expression<String>? source,
    Expression<String>? hydrationState,
    Expression<String>? status,
    Expression<int>? visitedAt,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? geonameId,
    Expression<String>? featureCode,
    Expression<int>? adminLevel,
    Expression<String>? parentId,
    Expression<int>? population,
    Expression<double>? importanceScore,
    Expression<bool>? isLoaded,
    Expression<int>? lastSeededAt,
    Expression<String>? poiHydrationState,
    Expression<int>? poisHydratedAt,
    Expression<bool>? isCapital,
    Expression<bool>? userPromoted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (countryId != null) 'country_id': countryId,
      if (name != null) 'name': name,
      if (source != null) 'source': source,
      if (hydrationState != null) 'hydration_state': hydrationState,
      if (status != null) 'status': status,
      if (visitedAt != null) 'visited_at': visitedAt,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (geonameId != null) 'geoname_id': geonameId,
      if (featureCode != null) 'feature_code': featureCode,
      if (adminLevel != null) 'admin_level': adminLevel,
      if (parentId != null) 'parent_id': parentId,
      if (population != null) 'population': population,
      if (importanceScore != null) 'importance_score': importanceScore,
      if (isLoaded != null) 'is_loaded': isLoaded,
      if (lastSeededAt != null) 'last_seeded_at': lastSeededAt,
      if (poiHydrationState != null) 'poi_hydration_state': poiHydrationState,
      if (poisHydratedAt != null) 'pois_hydrated_at': poisHydratedAt,
      if (isCapital != null) 'is_capital': isCapital,
      if (userPromoted != null) 'user_promoted': userPromoted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TravelPlacesCompanion copyWith({
    Value<String>? id,
    Value<String>? countryId,
    Value<String>? name,
    Value<String>? source,
    Value<String>? hydrationState,
    Value<String>? status,
    Value<int?>? visitedAt,
    Value<double>? lat,
    Value<double>? lon,
    Value<String?>? geonameId,
    Value<String>? featureCode,
    Value<int>? adminLevel,
    Value<String?>? parentId,
    Value<int>? population,
    Value<double>? importanceScore,
    Value<bool>? isLoaded,
    Value<int?>? lastSeededAt,
    Value<String>? poiHydrationState,
    Value<int?>? poisHydratedAt,
    Value<bool>? isCapital,
    Value<bool>? userPromoted,
    Value<int>? rowid,
  }) {
    return TravelPlacesCompanion(
      id: id ?? this.id,
      countryId: countryId ?? this.countryId,
      name: name ?? this.name,
      source: source ?? this.source,
      hydrationState: hydrationState ?? this.hydrationState,
      status: status ?? this.status,
      visitedAt: visitedAt ?? this.visitedAt,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      geonameId: geonameId ?? this.geonameId,
      featureCode: featureCode ?? this.featureCode,
      adminLevel: adminLevel ?? this.adminLevel,
      parentId: parentId ?? this.parentId,
      population: population ?? this.population,
      importanceScore: importanceScore ?? this.importanceScore,
      isLoaded: isLoaded ?? this.isLoaded,
      lastSeededAt: lastSeededAt ?? this.lastSeededAt,
      poiHydrationState: poiHydrationState ?? this.poiHydrationState,
      poisHydratedAt: poisHydratedAt ?? this.poisHydratedAt,
      isCapital: isCapital ?? this.isCapital,
      userPromoted: userPromoted ?? this.userPromoted,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (hydrationState.present) {
      map['hydration_state'] = Variable<String>(hydrationState.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<int>(visitedAt.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (geonameId.present) {
      map['geoname_id'] = Variable<String>(geonameId.value);
    }
    if (featureCode.present) {
      map['feature_code'] = Variable<String>(featureCode.value);
    }
    if (adminLevel.present) {
      map['admin_level'] = Variable<int>(adminLevel.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (population.present) {
      map['population'] = Variable<int>(population.value);
    }
    if (importanceScore.present) {
      map['importance_score'] = Variable<double>(importanceScore.value);
    }
    if (isLoaded.present) {
      map['is_loaded'] = Variable<bool>(isLoaded.value);
    }
    if (lastSeededAt.present) {
      map['last_seeded_at'] = Variable<int>(lastSeededAt.value);
    }
    if (poiHydrationState.present) {
      map['poi_hydration_state'] = Variable<String>(poiHydrationState.value);
    }
    if (poisHydratedAt.present) {
      map['pois_hydrated_at'] = Variable<int>(poisHydratedAt.value);
    }
    if (isCapital.present) {
      map['is_capital'] = Variable<bool>(isCapital.value);
    }
    if (userPromoted.present) {
      map['user_promoted'] = Variable<bool>(userPromoted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravelPlacesCompanion(')
          ..write('id: $id, ')
          ..write('countryId: $countryId, ')
          ..write('name: $name, ')
          ..write('source: $source, ')
          ..write('hydrationState: $hydrationState, ')
          ..write('status: $status, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('geonameId: $geonameId, ')
          ..write('featureCode: $featureCode, ')
          ..write('adminLevel: $adminLevel, ')
          ..write('parentId: $parentId, ')
          ..write('population: $population, ')
          ..write('importanceScore: $importanceScore, ')
          ..write('isLoaded: $isLoaded, ')
          ..write('lastSeededAt: $lastSeededAt, ')
          ..write('poiHydrationState: $poiHydrationState, ')
          ..write('poisHydratedAt: $poisHydratedAt, ')
          ..write('isCapital: $isCapital, ')
          ..write('userPromoted: $userPromoted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravelPlaceLocalizedNamesTable extends TravelPlaceLocalizedNames
    with TableInfo<$TravelPlaceLocalizedNamesTable, TravelPlaceLocalizedName> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravelPlaceLocalizedNamesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _travelPlaceIdMeta = const VerificationMeta(
    'travelPlaceId',
  );
  @override
  late final GeneratedColumn<String> travelPlaceId = GeneratedColumn<String>(
    'travel_place_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES travel_places (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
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
  static const VerificationMeta _normalizedNameMeta = const VerificationMeta(
    'normalizedName',
  );
  @override
  late final GeneratedColumn<String> normalizedName = GeneratedColumn<String>(
    'normalized_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isPrimaryMeta = const VerificationMeta(
    'isPrimary',
  );
  @override
  late final GeneratedColumn<bool> isPrimary = GeneratedColumn<bool>(
    'is_primary',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_primary" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<int> fetchedAt = GeneratedColumn<int>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    travelPlaceId,
    locale,
    name,
    normalizedName,
    isPrimary,
    source,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travel_place_localized_names';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravelPlaceLocalizedName> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('travel_place_id')) {
      context.handle(
        _travelPlaceIdMeta,
        travelPlaceId.isAcceptableOrUnknown(
          data['travel_place_id']!,
          _travelPlaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_travelPlaceIdMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('normalized_name')) {
      context.handle(
        _normalizedNameMeta,
        normalizedName.isAcceptableOrUnknown(
          data['normalized_name']!,
          _normalizedNameMeta,
        ),
      );
    }
    if (data.containsKey('is_primary')) {
      context.handle(
        _isPrimaryMeta,
        isPrimary.isAcceptableOrUnknown(data['is_primary']!, _isPrimaryMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TravelPlaceLocalizedName map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravelPlaceLocalizedName(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      travelPlaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}travel_place_id'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      normalizedName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_name'],
      )!,
      isPrimary: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_primary'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $TravelPlaceLocalizedNamesTable createAlias(String alias) {
    return $TravelPlaceLocalizedNamesTable(attachedDatabase, alias);
  }
}

class TravelPlaceLocalizedName extends DataClass
    implements Insertable<TravelPlaceLocalizedName> {
  final int id;
  final String travelPlaceId;
  final String locale;
  final String name;
  final String normalizedName;
  final bool isPrimary;
  final String source;
  final int fetchedAt;
  const TravelPlaceLocalizedName({
    required this.id,
    required this.travelPlaceId,
    required this.locale,
    required this.name,
    required this.normalizedName,
    required this.isPrimary,
    required this.source,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['travel_place_id'] = Variable<String>(travelPlaceId);
    map['locale'] = Variable<String>(locale);
    map['name'] = Variable<String>(name);
    map['normalized_name'] = Variable<String>(normalizedName);
    map['is_primary'] = Variable<bool>(isPrimary);
    map['source'] = Variable<String>(source);
    map['fetched_at'] = Variable<int>(fetchedAt);
    return map;
  }

  TravelPlaceLocalizedNamesCompanion toCompanion(bool nullToAbsent) {
    return TravelPlaceLocalizedNamesCompanion(
      id: Value(id),
      travelPlaceId: Value(travelPlaceId),
      locale: Value(locale),
      name: Value(name),
      normalizedName: Value(normalizedName),
      isPrimary: Value(isPrimary),
      source: Value(source),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory TravelPlaceLocalizedName.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravelPlaceLocalizedName(
      id: serializer.fromJson<int>(json['id']),
      travelPlaceId: serializer.fromJson<String>(json['travelPlaceId']),
      locale: serializer.fromJson<String>(json['locale']),
      name: serializer.fromJson<String>(json['name']),
      normalizedName: serializer.fromJson<String>(json['normalizedName']),
      isPrimary: serializer.fromJson<bool>(json['isPrimary']),
      source: serializer.fromJson<String>(json['source']),
      fetchedAt: serializer.fromJson<int>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'travelPlaceId': serializer.toJson<String>(travelPlaceId),
      'locale': serializer.toJson<String>(locale),
      'name': serializer.toJson<String>(name),
      'normalizedName': serializer.toJson<String>(normalizedName),
      'isPrimary': serializer.toJson<bool>(isPrimary),
      'source': serializer.toJson<String>(source),
      'fetchedAt': serializer.toJson<int>(fetchedAt),
    };
  }

  TravelPlaceLocalizedName copyWith({
    int? id,
    String? travelPlaceId,
    String? locale,
    String? name,
    String? normalizedName,
    bool? isPrimary,
    String? source,
    int? fetchedAt,
  }) => TravelPlaceLocalizedName(
    id: id ?? this.id,
    travelPlaceId: travelPlaceId ?? this.travelPlaceId,
    locale: locale ?? this.locale,
    name: name ?? this.name,
    normalizedName: normalizedName ?? this.normalizedName,
    isPrimary: isPrimary ?? this.isPrimary,
    source: source ?? this.source,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  TravelPlaceLocalizedName copyWithCompanion(
    TravelPlaceLocalizedNamesCompanion data,
  ) {
    return TravelPlaceLocalizedName(
      id: data.id.present ? data.id.value : this.id,
      travelPlaceId: data.travelPlaceId.present
          ? data.travelPlaceId.value
          : this.travelPlaceId,
      locale: data.locale.present ? data.locale.value : this.locale,
      name: data.name.present ? data.name.value : this.name,
      normalizedName: data.normalizedName.present
          ? data.normalizedName.value
          : this.normalizedName,
      isPrimary: data.isPrimary.present ? data.isPrimary.value : this.isPrimary,
      source: data.source.present ? data.source.value : this.source,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravelPlaceLocalizedName(')
          ..write('id: $id, ')
          ..write('travelPlaceId: $travelPlaceId, ')
          ..write('locale: $locale, ')
          ..write('name: $name, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    travelPlaceId,
    locale,
    name,
    normalizedName,
    isPrimary,
    source,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravelPlaceLocalizedName &&
          other.id == this.id &&
          other.travelPlaceId == this.travelPlaceId &&
          other.locale == this.locale &&
          other.name == this.name &&
          other.normalizedName == this.normalizedName &&
          other.isPrimary == this.isPrimary &&
          other.source == this.source &&
          other.fetchedAt == this.fetchedAt);
}

class TravelPlaceLocalizedNamesCompanion
    extends UpdateCompanion<TravelPlaceLocalizedName> {
  final Value<int> id;
  final Value<String> travelPlaceId;
  final Value<String> locale;
  final Value<String> name;
  final Value<String> normalizedName;
  final Value<bool> isPrimary;
  final Value<String> source;
  final Value<int> fetchedAt;
  const TravelPlaceLocalizedNamesCompanion({
    this.id = const Value.absent(),
    this.travelPlaceId = const Value.absent(),
    this.locale = const Value.absent(),
    this.name = const Value.absent(),
    this.normalizedName = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.source = const Value.absent(),
    this.fetchedAt = const Value.absent(),
  });
  TravelPlaceLocalizedNamesCompanion.insert({
    this.id = const Value.absent(),
    required String travelPlaceId,
    required String locale,
    required String name,
    this.normalizedName = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.source = const Value.absent(),
    required int fetchedAt,
  }) : travelPlaceId = Value(travelPlaceId),
       locale = Value(locale),
       name = Value(name),
       fetchedAt = Value(fetchedAt);
  static Insertable<TravelPlaceLocalizedName> custom({
    Expression<int>? id,
    Expression<String>? travelPlaceId,
    Expression<String>? locale,
    Expression<String>? name,
    Expression<String>? normalizedName,
    Expression<bool>? isPrimary,
    Expression<String>? source,
    Expression<int>? fetchedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (travelPlaceId != null) 'travel_place_id': travelPlaceId,
      if (locale != null) 'locale': locale,
      if (name != null) 'name': name,
      if (normalizedName != null) 'normalized_name': normalizedName,
      if (isPrimary != null) 'is_primary': isPrimary,
      if (source != null) 'source': source,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
    });
  }

  TravelPlaceLocalizedNamesCompanion copyWith({
    Value<int>? id,
    Value<String>? travelPlaceId,
    Value<String>? locale,
    Value<String>? name,
    Value<String>? normalizedName,
    Value<bool>? isPrimary,
    Value<String>? source,
    Value<int>? fetchedAt,
  }) {
    return TravelPlaceLocalizedNamesCompanion(
      id: id ?? this.id,
      travelPlaceId: travelPlaceId ?? this.travelPlaceId,
      locale: locale ?? this.locale,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      isPrimary: isPrimary ?? this.isPrimary,
      source: source ?? this.source,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (travelPlaceId.present) {
      map['travel_place_id'] = Variable<String>(travelPlaceId.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (normalizedName.present) {
      map['normalized_name'] = Variable<String>(normalizedName.value);
    }
    if (isPrimary.present) {
      map['is_primary'] = Variable<bool>(isPrimary.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(fetchedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravelPlaceLocalizedNamesCompanion(')
          ..write('id: $id, ')
          ..write('travelPlaceId: $travelPlaceId, ')
          ..write('locale: $locale, ')
          ..write('name: $name, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }
}

class $PoisTable extends Pois with TableInfo<$PoisTable, Poi> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PoisTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _travelPlaceIdMeta = const VerificationMeta(
    'travelPlaceId',
  );
  @override
  late final GeneratedColumn<String> travelPlaceId = GeneratedColumn<String>(
    'travel_place_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES travel_places (id) ON DELETE CASCADE',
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _hydrationStateMeta = const VerificationMeta(
    'hydrationState',
  );
  @override
  late final GeneratedColumn<String> hydrationState = GeneratedColumn<String>(
    'hydration_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('stub'),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('other'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('default'),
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
  static const VerificationMeta _isPredefinedMeta = const VerificationMeta(
    'isPredefined',
  );
  @override
  late final GeneratedColumn<bool> isPredefined = GeneratedColumn<bool>(
    'is_predefined',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_predefined" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isUserCreatedMeta = const VerificationMeta(
    'isUserCreated',
  );
  @override
  late final GeneratedColumn<bool> isUserCreated = GeneratedColumn<bool>(
    'is_user_created',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_user_created" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _otmXidMeta = const VerificationMeta('otmXid');
  @override
  late final GeneratedColumn<String> otmXid = GeneratedColumn<String>(
    'otm_xid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailsHydratedAtMeta = const VerificationMeta(
    'detailsHydratedAt',
  );
  @override
  late final GeneratedColumn<int> detailsHydratedAt = GeneratedColumn<int>(
    'details_hydrated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wikidataIdMeta = const VerificationMeta(
    'wikidataId',
  );
  @override
  late final GeneratedColumn<String> wikidataId = GeneratedColumn<String>(
    'wikidata_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastLocalizationFailedAtMeta =
      const VerificationMeta('lastLocalizationFailedAt');
  @override
  late final GeneratedColumn<int> lastLocalizationFailedAt =
      GeneratedColumn<int>(
        'last_localization_failed_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    travelPlaceId,
    name,
    source,
    hydrationState,
    type,
    status,
    lat,
    lon,
    isPredefined,
    isUserCreated,
    otmXid,
    description,
    imageUrl,
    detailsHydratedAt,
    wikidataId,
    lastLocalizationFailedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pois';
  @override
  VerificationContext validateIntegrity(
    Insertable<Poi> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('travel_place_id')) {
      context.handle(
        _travelPlaceIdMeta,
        travelPlaceId.isAcceptableOrUnknown(
          data['travel_place_id']!,
          _travelPlaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_travelPlaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('hydration_state')) {
      context.handle(
        _hydrationStateMeta,
        hydrationState.isAcceptableOrUnknown(
          data['hydration_state']!,
          _hydrationStateMeta,
        ),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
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
    if (data.containsKey('is_predefined')) {
      context.handle(
        _isPredefinedMeta,
        isPredefined.isAcceptableOrUnknown(
          data['is_predefined']!,
          _isPredefinedMeta,
        ),
      );
    }
    if (data.containsKey('is_user_created')) {
      context.handle(
        _isUserCreatedMeta,
        isUserCreated.isAcceptableOrUnknown(
          data['is_user_created']!,
          _isUserCreatedMeta,
        ),
      );
    }
    if (data.containsKey('otm_xid')) {
      context.handle(
        _otmXidMeta,
        otmXid.isAcceptableOrUnknown(data['otm_xid']!, _otmXidMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('details_hydrated_at')) {
      context.handle(
        _detailsHydratedAtMeta,
        detailsHydratedAt.isAcceptableOrUnknown(
          data['details_hydrated_at']!,
          _detailsHydratedAtMeta,
        ),
      );
    }
    if (data.containsKey('wikidata_id')) {
      context.handle(
        _wikidataIdMeta,
        wikidataId.isAcceptableOrUnknown(data['wikidata_id']!, _wikidataIdMeta),
      );
    }
    if (data.containsKey('last_localization_failed_at')) {
      context.handle(
        _lastLocalizationFailedAtMeta,
        lastLocalizationFailedAt.isAcceptableOrUnknown(
          data['last_localization_failed_at']!,
          _lastLocalizationFailedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Poi map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Poi(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      travelPlaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}travel_place_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      hydrationState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hydration_state'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      isPredefined: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_predefined'],
      )!,
      isUserCreated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_user_created'],
      )!,
      otmXid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}otm_xid'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      ),
      detailsHydratedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}details_hydrated_at'],
      ),
      wikidataId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wikidata_id'],
      ),
      lastLocalizationFailedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_localization_failed_at'],
      ),
    );
  }

  @override
  $PoisTable createAlias(String alias) {
    return $PoisTable(attachedDatabase, alias);
  }
}

class Poi extends DataClass implements Insertable<Poi> {
  final String id;
  final String travelPlaceId;
  final String name;
  final String source;
  final String hydrationState;
  final String type;
  final String status;
  final double lat;
  final double lon;
  final bool isPredefined;
  final bool isUserCreated;
  final String? otmXid;
  final String? description;
  final String? imageUrl;
  final int? detailsHydratedAt;
  final String? wikidataId;

  /// Epoch ms of last deterministic localization failure.
  /// Set only when SPARQL + Overpass + NameSearch all return 0 results
  /// (NOT set for network/timeout/rate-limit failures).
  /// Retry after 7 days.
  final int? lastLocalizationFailedAt;
  const Poi({
    required this.id,
    required this.travelPlaceId,
    required this.name,
    required this.source,
    required this.hydrationState,
    required this.type,
    required this.status,
    required this.lat,
    required this.lon,
    required this.isPredefined,
    required this.isUserCreated,
    this.otmXid,
    this.description,
    this.imageUrl,
    this.detailsHydratedAt,
    this.wikidataId,
    this.lastLocalizationFailedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['travel_place_id'] = Variable<String>(travelPlaceId);
    map['name'] = Variable<String>(name);
    map['source'] = Variable<String>(source);
    map['hydration_state'] = Variable<String>(hydrationState);
    map['type'] = Variable<String>(type);
    map['status'] = Variable<String>(status);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['is_predefined'] = Variable<bool>(isPredefined);
    map['is_user_created'] = Variable<bool>(isUserCreated);
    if (!nullToAbsent || otmXid != null) {
      map['otm_xid'] = Variable<String>(otmXid);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    if (!nullToAbsent || detailsHydratedAt != null) {
      map['details_hydrated_at'] = Variable<int>(detailsHydratedAt);
    }
    if (!nullToAbsent || wikidataId != null) {
      map['wikidata_id'] = Variable<String>(wikidataId);
    }
    if (!nullToAbsent || lastLocalizationFailedAt != null) {
      map['last_localization_failed_at'] = Variable<int>(
        lastLocalizationFailedAt,
      );
    }
    return map;
  }

  PoisCompanion toCompanion(bool nullToAbsent) {
    return PoisCompanion(
      id: Value(id),
      travelPlaceId: Value(travelPlaceId),
      name: Value(name),
      source: Value(source),
      hydrationState: Value(hydrationState),
      type: Value(type),
      status: Value(status),
      lat: Value(lat),
      lon: Value(lon),
      isPredefined: Value(isPredefined),
      isUserCreated: Value(isUserCreated),
      otmXid: otmXid == null && nullToAbsent
          ? const Value.absent()
          : Value(otmXid),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      imageUrl: imageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(imageUrl),
      detailsHydratedAt: detailsHydratedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(detailsHydratedAt),
      wikidataId: wikidataId == null && nullToAbsent
          ? const Value.absent()
          : Value(wikidataId),
      lastLocalizationFailedAt: lastLocalizationFailedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastLocalizationFailedAt),
    );
  }

  factory Poi.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Poi(
      id: serializer.fromJson<String>(json['id']),
      travelPlaceId: serializer.fromJson<String>(json['travelPlaceId']),
      name: serializer.fromJson<String>(json['name']),
      source: serializer.fromJson<String>(json['source']),
      hydrationState: serializer.fromJson<String>(json['hydrationState']),
      type: serializer.fromJson<String>(json['type']),
      status: serializer.fromJson<String>(json['status']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      isPredefined: serializer.fromJson<bool>(json['isPredefined']),
      isUserCreated: serializer.fromJson<bool>(json['isUserCreated']),
      otmXid: serializer.fromJson<String?>(json['otmXid']),
      description: serializer.fromJson<String?>(json['description']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      detailsHydratedAt: serializer.fromJson<int?>(json['detailsHydratedAt']),
      wikidataId: serializer.fromJson<String?>(json['wikidataId']),
      lastLocalizationFailedAt: serializer.fromJson<int?>(
        json['lastLocalizationFailedAt'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'travelPlaceId': serializer.toJson<String>(travelPlaceId),
      'name': serializer.toJson<String>(name),
      'source': serializer.toJson<String>(source),
      'hydrationState': serializer.toJson<String>(hydrationState),
      'type': serializer.toJson<String>(type),
      'status': serializer.toJson<String>(status),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'isPredefined': serializer.toJson<bool>(isPredefined),
      'isUserCreated': serializer.toJson<bool>(isUserCreated),
      'otmXid': serializer.toJson<String?>(otmXid),
      'description': serializer.toJson<String?>(description),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'detailsHydratedAt': serializer.toJson<int?>(detailsHydratedAt),
      'wikidataId': serializer.toJson<String?>(wikidataId),
      'lastLocalizationFailedAt': serializer.toJson<int?>(
        lastLocalizationFailedAt,
      ),
    };
  }

  Poi copyWith({
    String? id,
    String? travelPlaceId,
    String? name,
    String? source,
    String? hydrationState,
    String? type,
    String? status,
    double? lat,
    double? lon,
    bool? isPredefined,
    bool? isUserCreated,
    Value<String?> otmXid = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> imageUrl = const Value.absent(),
    Value<int?> detailsHydratedAt = const Value.absent(),
    Value<String?> wikidataId = const Value.absent(),
    Value<int?> lastLocalizationFailedAt = const Value.absent(),
  }) => Poi(
    id: id ?? this.id,
    travelPlaceId: travelPlaceId ?? this.travelPlaceId,
    name: name ?? this.name,
    source: source ?? this.source,
    hydrationState: hydrationState ?? this.hydrationState,
    type: type ?? this.type,
    status: status ?? this.status,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    isPredefined: isPredefined ?? this.isPredefined,
    isUserCreated: isUserCreated ?? this.isUserCreated,
    otmXid: otmXid.present ? otmXid.value : this.otmXid,
    description: description.present ? description.value : this.description,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    detailsHydratedAt: detailsHydratedAt.present
        ? detailsHydratedAt.value
        : this.detailsHydratedAt,
    wikidataId: wikidataId.present ? wikidataId.value : this.wikidataId,
    lastLocalizationFailedAt: lastLocalizationFailedAt.present
        ? lastLocalizationFailedAt.value
        : this.lastLocalizationFailedAt,
  );
  Poi copyWithCompanion(PoisCompanion data) {
    return Poi(
      id: data.id.present ? data.id.value : this.id,
      travelPlaceId: data.travelPlaceId.present
          ? data.travelPlaceId.value
          : this.travelPlaceId,
      name: data.name.present ? data.name.value : this.name,
      source: data.source.present ? data.source.value : this.source,
      hydrationState: data.hydrationState.present
          ? data.hydrationState.value
          : this.hydrationState,
      type: data.type.present ? data.type.value : this.type,
      status: data.status.present ? data.status.value : this.status,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      isPredefined: data.isPredefined.present
          ? data.isPredefined.value
          : this.isPredefined,
      isUserCreated: data.isUserCreated.present
          ? data.isUserCreated.value
          : this.isUserCreated,
      otmXid: data.otmXid.present ? data.otmXid.value : this.otmXid,
      description: data.description.present
          ? data.description.value
          : this.description,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      detailsHydratedAt: data.detailsHydratedAt.present
          ? data.detailsHydratedAt.value
          : this.detailsHydratedAt,
      wikidataId: data.wikidataId.present
          ? data.wikidataId.value
          : this.wikidataId,
      lastLocalizationFailedAt: data.lastLocalizationFailedAt.present
          ? data.lastLocalizationFailedAt.value
          : this.lastLocalizationFailedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Poi(')
          ..write('id: $id, ')
          ..write('travelPlaceId: $travelPlaceId, ')
          ..write('name: $name, ')
          ..write('source: $source, ')
          ..write('hydrationState: $hydrationState, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('isPredefined: $isPredefined, ')
          ..write('isUserCreated: $isUserCreated, ')
          ..write('otmXid: $otmXid, ')
          ..write('description: $description, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('detailsHydratedAt: $detailsHydratedAt, ')
          ..write('wikidataId: $wikidataId, ')
          ..write('lastLocalizationFailedAt: $lastLocalizationFailedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    travelPlaceId,
    name,
    source,
    hydrationState,
    type,
    status,
    lat,
    lon,
    isPredefined,
    isUserCreated,
    otmXid,
    description,
    imageUrl,
    detailsHydratedAt,
    wikidataId,
    lastLocalizationFailedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Poi &&
          other.id == this.id &&
          other.travelPlaceId == this.travelPlaceId &&
          other.name == this.name &&
          other.source == this.source &&
          other.hydrationState == this.hydrationState &&
          other.type == this.type &&
          other.status == this.status &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.isPredefined == this.isPredefined &&
          other.isUserCreated == this.isUserCreated &&
          other.otmXid == this.otmXid &&
          other.description == this.description &&
          other.imageUrl == this.imageUrl &&
          other.detailsHydratedAt == this.detailsHydratedAt &&
          other.wikidataId == this.wikidataId &&
          other.lastLocalizationFailedAt == this.lastLocalizationFailedAt);
}

class PoisCompanion extends UpdateCompanion<Poi> {
  final Value<String> id;
  final Value<String> travelPlaceId;
  final Value<String> name;
  final Value<String> source;
  final Value<String> hydrationState;
  final Value<String> type;
  final Value<String> status;
  final Value<double> lat;
  final Value<double> lon;
  final Value<bool> isPredefined;
  final Value<bool> isUserCreated;
  final Value<String?> otmXid;
  final Value<String?> description;
  final Value<String?> imageUrl;
  final Value<int?> detailsHydratedAt;
  final Value<String?> wikidataId;
  final Value<int?> lastLocalizationFailedAt;
  final Value<int> rowid;
  const PoisCompanion({
    this.id = const Value.absent(),
    this.travelPlaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.source = const Value.absent(),
    this.hydrationState = const Value.absent(),
    this.type = const Value.absent(),
    this.status = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.isPredefined = const Value.absent(),
    this.isUserCreated = const Value.absent(),
    this.otmXid = const Value.absent(),
    this.description = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.detailsHydratedAt = const Value.absent(),
    this.wikidataId = const Value.absent(),
    this.lastLocalizationFailedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PoisCompanion.insert({
    required String id,
    required String travelPlaceId,
    required String name,
    this.source = const Value.absent(),
    this.hydrationState = const Value.absent(),
    this.type = const Value.absent(),
    this.status = const Value.absent(),
    required double lat,
    required double lon,
    this.isPredefined = const Value.absent(),
    this.isUserCreated = const Value.absent(),
    this.otmXid = const Value.absent(),
    this.description = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.detailsHydratedAt = const Value.absent(),
    this.wikidataId = const Value.absent(),
    this.lastLocalizationFailedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       travelPlaceId = Value(travelPlaceId),
       name = Value(name),
       lat = Value(lat),
       lon = Value(lon);
  static Insertable<Poi> custom({
    Expression<String>? id,
    Expression<String>? travelPlaceId,
    Expression<String>? name,
    Expression<String>? source,
    Expression<String>? hydrationState,
    Expression<String>? type,
    Expression<String>? status,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<bool>? isPredefined,
    Expression<bool>? isUserCreated,
    Expression<String>? otmXid,
    Expression<String>? description,
    Expression<String>? imageUrl,
    Expression<int>? detailsHydratedAt,
    Expression<String>? wikidataId,
    Expression<int>? lastLocalizationFailedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (travelPlaceId != null) 'travel_place_id': travelPlaceId,
      if (name != null) 'name': name,
      if (source != null) 'source': source,
      if (hydrationState != null) 'hydration_state': hydrationState,
      if (type != null) 'type': type,
      if (status != null) 'status': status,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (isPredefined != null) 'is_predefined': isPredefined,
      if (isUserCreated != null) 'is_user_created': isUserCreated,
      if (otmXid != null) 'otm_xid': otmXid,
      if (description != null) 'description': description,
      if (imageUrl != null) 'image_url': imageUrl,
      if (detailsHydratedAt != null) 'details_hydrated_at': detailsHydratedAt,
      if (wikidataId != null) 'wikidata_id': wikidataId,
      if (lastLocalizationFailedAt != null)
        'last_localization_failed_at': lastLocalizationFailedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PoisCompanion copyWith({
    Value<String>? id,
    Value<String>? travelPlaceId,
    Value<String>? name,
    Value<String>? source,
    Value<String>? hydrationState,
    Value<String>? type,
    Value<String>? status,
    Value<double>? lat,
    Value<double>? lon,
    Value<bool>? isPredefined,
    Value<bool>? isUserCreated,
    Value<String?>? otmXid,
    Value<String?>? description,
    Value<String?>? imageUrl,
    Value<int?>? detailsHydratedAt,
    Value<String?>? wikidataId,
    Value<int?>? lastLocalizationFailedAt,
    Value<int>? rowid,
  }) {
    return PoisCompanion(
      id: id ?? this.id,
      travelPlaceId: travelPlaceId ?? this.travelPlaceId,
      name: name ?? this.name,
      source: source ?? this.source,
      hydrationState: hydrationState ?? this.hydrationState,
      type: type ?? this.type,
      status: status ?? this.status,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      isPredefined: isPredefined ?? this.isPredefined,
      isUserCreated: isUserCreated ?? this.isUserCreated,
      otmXid: otmXid ?? this.otmXid,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      detailsHydratedAt: detailsHydratedAt ?? this.detailsHydratedAt,
      wikidataId: wikidataId ?? this.wikidataId,
      lastLocalizationFailedAt:
          lastLocalizationFailedAt ?? this.lastLocalizationFailedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (travelPlaceId.present) {
      map['travel_place_id'] = Variable<String>(travelPlaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (hydrationState.present) {
      map['hydration_state'] = Variable<String>(hydrationState.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (isPredefined.present) {
      map['is_predefined'] = Variable<bool>(isPredefined.value);
    }
    if (isUserCreated.present) {
      map['is_user_created'] = Variable<bool>(isUserCreated.value);
    }
    if (otmXid.present) {
      map['otm_xid'] = Variable<String>(otmXid.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (detailsHydratedAt.present) {
      map['details_hydrated_at'] = Variable<int>(detailsHydratedAt.value);
    }
    if (wikidataId.present) {
      map['wikidata_id'] = Variable<String>(wikidataId.value);
    }
    if (lastLocalizationFailedAt.present) {
      map['last_localization_failed_at'] = Variable<int>(
        lastLocalizationFailedAt.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PoisCompanion(')
          ..write('id: $id, ')
          ..write('travelPlaceId: $travelPlaceId, ')
          ..write('name: $name, ')
          ..write('source: $source, ')
          ..write('hydrationState: $hydrationState, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('isPredefined: $isPredefined, ')
          ..write('isUserCreated: $isUserCreated, ')
          ..write('otmXid: $otmXid, ')
          ..write('description: $description, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('detailsHydratedAt: $detailsHydratedAt, ')
          ..write('wikidataId: $wikidataId, ')
          ..write('lastLocalizationFailedAt: $lastLocalizationFailedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PoiLocalizedNamesTable extends PoiLocalizedNames
    with TableInfo<$PoiLocalizedNamesTable, PoiLocalizedName> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PoiLocalizedNamesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _poiIdMeta = const VerificationMeta('poiId');
  @override
  late final GeneratedColumn<String> poiId = GeneratedColumn<String>(
    'poi_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pois (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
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
  static const VerificationMeta _normalizedNameMeta = const VerificationMeta(
    'normalizedName',
  );
  @override
  late final GeneratedColumn<String> normalizedName = GeneratedColumn<String>(
    'normalized_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isPrimaryMeta = const VerificationMeta(
    'isPrimary',
  );
  @override
  late final GeneratedColumn<bool> isPrimary = GeneratedColumn<bool>(
    'is_primary',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_primary" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<int> fetchedAt = GeneratedColumn<int>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    poiId,
    locale,
    name,
    normalizedName,
    isPrimary,
    source,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'poi_localized_names';
  @override
  VerificationContext validateIntegrity(
    Insertable<PoiLocalizedName> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('poi_id')) {
      context.handle(
        _poiIdMeta,
        poiId.isAcceptableOrUnknown(data['poi_id']!, _poiIdMeta),
      );
    } else if (isInserting) {
      context.missing(_poiIdMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('normalized_name')) {
      context.handle(
        _normalizedNameMeta,
        normalizedName.isAcceptableOrUnknown(
          data['normalized_name']!,
          _normalizedNameMeta,
        ),
      );
    }
    if (data.containsKey('is_primary')) {
      context.handle(
        _isPrimaryMeta,
        isPrimary.isAcceptableOrUnknown(data['is_primary']!, _isPrimaryMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PoiLocalizedName map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PoiLocalizedName(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      poiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poi_id'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      normalizedName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_name'],
      )!,
      isPrimary: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_primary'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $PoiLocalizedNamesTable createAlias(String alias) {
    return $PoiLocalizedNamesTable(attachedDatabase, alias);
  }
}

class PoiLocalizedName extends DataClass
    implements Insertable<PoiLocalizedName> {
  final int id;
  final String poiId;
  final String locale;
  final String name;
  final String normalizedName;
  final bool isPrimary;
  final String source;
  final int fetchedAt;
  const PoiLocalizedName({
    required this.id,
    required this.poiId,
    required this.locale,
    required this.name,
    required this.normalizedName,
    required this.isPrimary,
    required this.source,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['poi_id'] = Variable<String>(poiId);
    map['locale'] = Variable<String>(locale);
    map['name'] = Variable<String>(name);
    map['normalized_name'] = Variable<String>(normalizedName);
    map['is_primary'] = Variable<bool>(isPrimary);
    map['source'] = Variable<String>(source);
    map['fetched_at'] = Variable<int>(fetchedAt);
    return map;
  }

  PoiLocalizedNamesCompanion toCompanion(bool nullToAbsent) {
    return PoiLocalizedNamesCompanion(
      id: Value(id),
      poiId: Value(poiId),
      locale: Value(locale),
      name: Value(name),
      normalizedName: Value(normalizedName),
      isPrimary: Value(isPrimary),
      source: Value(source),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory PoiLocalizedName.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PoiLocalizedName(
      id: serializer.fromJson<int>(json['id']),
      poiId: serializer.fromJson<String>(json['poiId']),
      locale: serializer.fromJson<String>(json['locale']),
      name: serializer.fromJson<String>(json['name']),
      normalizedName: serializer.fromJson<String>(json['normalizedName']),
      isPrimary: serializer.fromJson<bool>(json['isPrimary']),
      source: serializer.fromJson<String>(json['source']),
      fetchedAt: serializer.fromJson<int>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'poiId': serializer.toJson<String>(poiId),
      'locale': serializer.toJson<String>(locale),
      'name': serializer.toJson<String>(name),
      'normalizedName': serializer.toJson<String>(normalizedName),
      'isPrimary': serializer.toJson<bool>(isPrimary),
      'source': serializer.toJson<String>(source),
      'fetchedAt': serializer.toJson<int>(fetchedAt),
    };
  }

  PoiLocalizedName copyWith({
    int? id,
    String? poiId,
    String? locale,
    String? name,
    String? normalizedName,
    bool? isPrimary,
    String? source,
    int? fetchedAt,
  }) => PoiLocalizedName(
    id: id ?? this.id,
    poiId: poiId ?? this.poiId,
    locale: locale ?? this.locale,
    name: name ?? this.name,
    normalizedName: normalizedName ?? this.normalizedName,
    isPrimary: isPrimary ?? this.isPrimary,
    source: source ?? this.source,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  PoiLocalizedName copyWithCompanion(PoiLocalizedNamesCompanion data) {
    return PoiLocalizedName(
      id: data.id.present ? data.id.value : this.id,
      poiId: data.poiId.present ? data.poiId.value : this.poiId,
      locale: data.locale.present ? data.locale.value : this.locale,
      name: data.name.present ? data.name.value : this.name,
      normalizedName: data.normalizedName.present
          ? data.normalizedName.value
          : this.normalizedName,
      isPrimary: data.isPrimary.present ? data.isPrimary.value : this.isPrimary,
      source: data.source.present ? data.source.value : this.source,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PoiLocalizedName(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('locale: $locale, ')
          ..write('name: $name, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    poiId,
    locale,
    name,
    normalizedName,
    isPrimary,
    source,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PoiLocalizedName &&
          other.id == this.id &&
          other.poiId == this.poiId &&
          other.locale == this.locale &&
          other.name == this.name &&
          other.normalizedName == this.normalizedName &&
          other.isPrimary == this.isPrimary &&
          other.source == this.source &&
          other.fetchedAt == this.fetchedAt);
}

class PoiLocalizedNamesCompanion extends UpdateCompanion<PoiLocalizedName> {
  final Value<int> id;
  final Value<String> poiId;
  final Value<String> locale;
  final Value<String> name;
  final Value<String> normalizedName;
  final Value<bool> isPrimary;
  final Value<String> source;
  final Value<int> fetchedAt;
  const PoiLocalizedNamesCompanion({
    this.id = const Value.absent(),
    this.poiId = const Value.absent(),
    this.locale = const Value.absent(),
    this.name = const Value.absent(),
    this.normalizedName = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.source = const Value.absent(),
    this.fetchedAt = const Value.absent(),
  });
  PoiLocalizedNamesCompanion.insert({
    this.id = const Value.absent(),
    required String poiId,
    required String locale,
    required String name,
    this.normalizedName = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.source = const Value.absent(),
    required int fetchedAt,
  }) : poiId = Value(poiId),
       locale = Value(locale),
       name = Value(name),
       fetchedAt = Value(fetchedAt);
  static Insertable<PoiLocalizedName> custom({
    Expression<int>? id,
    Expression<String>? poiId,
    Expression<String>? locale,
    Expression<String>? name,
    Expression<String>? normalizedName,
    Expression<bool>? isPrimary,
    Expression<String>? source,
    Expression<int>? fetchedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (poiId != null) 'poi_id': poiId,
      if (locale != null) 'locale': locale,
      if (name != null) 'name': name,
      if (normalizedName != null) 'normalized_name': normalizedName,
      if (isPrimary != null) 'is_primary': isPrimary,
      if (source != null) 'source': source,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
    });
  }

  PoiLocalizedNamesCompanion copyWith({
    Value<int>? id,
    Value<String>? poiId,
    Value<String>? locale,
    Value<String>? name,
    Value<String>? normalizedName,
    Value<bool>? isPrimary,
    Value<String>? source,
    Value<int>? fetchedAt,
  }) {
    return PoiLocalizedNamesCompanion(
      id: id ?? this.id,
      poiId: poiId ?? this.poiId,
      locale: locale ?? this.locale,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      isPrimary: isPrimary ?? this.isPrimary,
      source: source ?? this.source,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (poiId.present) {
      map['poi_id'] = Variable<String>(poiId.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (normalizedName.present) {
      map['normalized_name'] = Variable<String>(normalizedName.value);
    }
    if (isPrimary.present) {
      map['is_primary'] = Variable<bool>(isPrimary.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(fetchedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PoiLocalizedNamesCompanion(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('locale: $locale, ')
          ..write('name: $name, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }
}

class $PoiLocalizedContentsTable extends PoiLocalizedContents
    with TableInfo<$PoiLocalizedContentsTable, PoiLocalizedContent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PoiLocalizedContentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _poiIdMeta = const VerificationMeta('poiId');
  @override
  late final GeneratedColumn<String> poiId = GeneratedColumn<String>(
    'poi_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pois (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentTypeMeta = const VerificationMeta(
    'contentType',
  );
  @override
  late final GeneratedColumn<String> contentType = GeneratedColumn<String>(
    'content_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('description'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<int> fetchedAt = GeneratedColumn<int>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    poiId,
    locale,
    contentType,
    title,
    body,
    source,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'poi_localized_contents';
  @override
  VerificationContext validateIntegrity(
    Insertable<PoiLocalizedContent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('poi_id')) {
      context.handle(
        _poiIdMeta,
        poiId.isAcceptableOrUnknown(data['poi_id']!, _poiIdMeta),
      );
    } else if (isInserting) {
      context.missing(_poiIdMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('content_type')) {
      context.handle(
        _contentTypeMeta,
        contentType.isAcceptableOrUnknown(
          data['content_type']!,
          _contentTypeMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PoiLocalizedContent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PoiLocalizedContent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      poiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poi_id'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      contentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_type'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $PoiLocalizedContentsTable createAlias(String alias) {
    return $PoiLocalizedContentsTable(attachedDatabase, alias);
  }
}

class PoiLocalizedContent extends DataClass
    implements Insertable<PoiLocalizedContent> {
  final int id;
  final String poiId;
  final String locale;
  final String contentType;
  final String? title;
  final String? body;
  final String source;
  final int fetchedAt;
  const PoiLocalizedContent({
    required this.id,
    required this.poiId,
    required this.locale,
    required this.contentType,
    this.title,
    this.body,
    required this.source,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['poi_id'] = Variable<String>(poiId);
    map['locale'] = Variable<String>(locale);
    map['content_type'] = Variable<String>(contentType);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['source'] = Variable<String>(source);
    map['fetched_at'] = Variable<int>(fetchedAt);
    return map;
  }

  PoiLocalizedContentsCompanion toCompanion(bool nullToAbsent) {
    return PoiLocalizedContentsCompanion(
      id: Value(id),
      poiId: Value(poiId),
      locale: Value(locale),
      contentType: Value(contentType),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      source: Value(source),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory PoiLocalizedContent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PoiLocalizedContent(
      id: serializer.fromJson<int>(json['id']),
      poiId: serializer.fromJson<String>(json['poiId']),
      locale: serializer.fromJson<String>(json['locale']),
      contentType: serializer.fromJson<String>(json['contentType']),
      title: serializer.fromJson<String?>(json['title']),
      body: serializer.fromJson<String?>(json['body']),
      source: serializer.fromJson<String>(json['source']),
      fetchedAt: serializer.fromJson<int>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'poiId': serializer.toJson<String>(poiId),
      'locale': serializer.toJson<String>(locale),
      'contentType': serializer.toJson<String>(contentType),
      'title': serializer.toJson<String?>(title),
      'body': serializer.toJson<String?>(body),
      'source': serializer.toJson<String>(source),
      'fetchedAt': serializer.toJson<int>(fetchedAt),
    };
  }

  PoiLocalizedContent copyWith({
    int? id,
    String? poiId,
    String? locale,
    String? contentType,
    Value<String?> title = const Value.absent(),
    Value<String?> body = const Value.absent(),
    String? source,
    int? fetchedAt,
  }) => PoiLocalizedContent(
    id: id ?? this.id,
    poiId: poiId ?? this.poiId,
    locale: locale ?? this.locale,
    contentType: contentType ?? this.contentType,
    title: title.present ? title.value : this.title,
    body: body.present ? body.value : this.body,
    source: source ?? this.source,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  PoiLocalizedContent copyWithCompanion(PoiLocalizedContentsCompanion data) {
    return PoiLocalizedContent(
      id: data.id.present ? data.id.value : this.id,
      poiId: data.poiId.present ? data.poiId.value : this.poiId,
      locale: data.locale.present ? data.locale.value : this.locale,
      contentType: data.contentType.present
          ? data.contentType.value
          : this.contentType,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      source: data.source.present ? data.source.value : this.source,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PoiLocalizedContent(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('locale: $locale, ')
          ..write('contentType: $contentType, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    poiId,
    locale,
    contentType,
    title,
    body,
    source,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PoiLocalizedContent &&
          other.id == this.id &&
          other.poiId == this.poiId &&
          other.locale == this.locale &&
          other.contentType == this.contentType &&
          other.title == this.title &&
          other.body == this.body &&
          other.source == this.source &&
          other.fetchedAt == this.fetchedAt);
}

class PoiLocalizedContentsCompanion
    extends UpdateCompanion<PoiLocalizedContent> {
  final Value<int> id;
  final Value<String> poiId;
  final Value<String> locale;
  final Value<String> contentType;
  final Value<String?> title;
  final Value<String?> body;
  final Value<String> source;
  final Value<int> fetchedAt;
  const PoiLocalizedContentsCompanion({
    this.id = const Value.absent(),
    this.poiId = const Value.absent(),
    this.locale = const Value.absent(),
    this.contentType = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.source = const Value.absent(),
    this.fetchedAt = const Value.absent(),
  });
  PoiLocalizedContentsCompanion.insert({
    this.id = const Value.absent(),
    required String poiId,
    required String locale,
    this.contentType = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.source = const Value.absent(),
    required int fetchedAt,
  }) : poiId = Value(poiId),
       locale = Value(locale),
       fetchedAt = Value(fetchedAt);
  static Insertable<PoiLocalizedContent> custom({
    Expression<int>? id,
    Expression<String>? poiId,
    Expression<String>? locale,
    Expression<String>? contentType,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? source,
    Expression<int>? fetchedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (poiId != null) 'poi_id': poiId,
      if (locale != null) 'locale': locale,
      if (contentType != null) 'content_type': contentType,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (source != null) 'source': source,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
    });
  }

  PoiLocalizedContentsCompanion copyWith({
    Value<int>? id,
    Value<String>? poiId,
    Value<String>? locale,
    Value<String>? contentType,
    Value<String?>? title,
    Value<String?>? body,
    Value<String>? source,
    Value<int>? fetchedAt,
  }) {
    return PoiLocalizedContentsCompanion(
      id: id ?? this.id,
      poiId: poiId ?? this.poiId,
      locale: locale ?? this.locale,
      contentType: contentType ?? this.contentType,
      title: title ?? this.title,
      body: body ?? this.body,
      source: source ?? this.source,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (poiId.present) {
      map['poi_id'] = Variable<String>(poiId.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (contentType.present) {
      map['content_type'] = Variable<String>(contentType.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(fetchedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PoiLocalizedContentsCompanion(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('locale: $locale, ')
          ..write('contentType: $contentType, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }
}

class $TripsTable extends Trips with TableInfo<$TripsTable, Trip> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coverPhotoPathMeta = const VerificationMeta(
    'coverPhotoPath',
  );
  @override
  late final GeneratedColumn<String> coverPhotoPath = GeneratedColumn<String>(
    'cover_photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, coverPhotoPath, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trips';
  @override
  VerificationContext validateIntegrity(
    Insertable<Trip> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('cover_photo_path')) {
      context.handle(
        _coverPhotoPathMeta,
        coverPhotoPath.isAcceptableOrUnknown(
          data['cover_photo_path']!,
          _coverPhotoPathMeta,
        ),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Trip map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Trip(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      coverPhotoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_photo_path'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TripsTable createAlias(String alias) {
    return $TripsTable(attachedDatabase, alias);
  }
}

class Trip extends DataClass implements Insertable<Trip> {
  final String id;
  final String title;
  final String? coverPhotoPath;
  final int createdAt;
  const Trip({
    required this.id,
    required this.title,
    this.coverPhotoPath,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || coverPhotoPath != null) {
      map['cover_photo_path'] = Variable<String>(coverPhotoPath);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  TripsCompanion toCompanion(bool nullToAbsent) {
    return TripsCompanion(
      id: Value(id),
      title: Value(title),
      coverPhotoPath: coverPhotoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPhotoPath),
      createdAt: Value(createdAt),
    );
  }

  factory Trip.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Trip(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      coverPhotoPath: serializer.fromJson<String?>(json['coverPhotoPath']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'coverPhotoPath': serializer.toJson<String?>(coverPhotoPath),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  Trip copyWith({
    String? id,
    String? title,
    Value<String?> coverPhotoPath = const Value.absent(),
    int? createdAt,
  }) => Trip(
    id: id ?? this.id,
    title: title ?? this.title,
    coverPhotoPath: coverPhotoPath.present
        ? coverPhotoPath.value
        : this.coverPhotoPath,
    createdAt: createdAt ?? this.createdAt,
  );
  Trip copyWithCompanion(TripsCompanion data) {
    return Trip(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      coverPhotoPath: data.coverPhotoPath.present
          ? data.coverPhotoPath.value
          : this.coverPhotoPath,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Trip(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('coverPhotoPath: $coverPhotoPath, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, coverPhotoPath, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Trip &&
          other.id == this.id &&
          other.title == this.title &&
          other.coverPhotoPath == this.coverPhotoPath &&
          other.createdAt == this.createdAt);
}

class TripsCompanion extends UpdateCompanion<Trip> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> coverPhotoPath;
  final Value<int> createdAt;
  final Value<int> rowid;
  const TripsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.coverPhotoPath = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripsCompanion.insert({
    required String id,
    required String title,
    this.coverPhotoPath = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAt = Value(createdAt);
  static Insertable<Trip> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? coverPhotoPath,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (coverPhotoPath != null) 'cover_photo_path': coverPhotoPath,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? coverPhotoPath,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return TripsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      coverPhotoPath: coverPhotoPath ?? this.coverPhotoPath,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (coverPhotoPath.present) {
      map['cover_photo_path'] = Variable<String>(coverPhotoPath.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('coverPhotoPath: $coverPhotoPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MemoryEntriesTable extends MemoryEntries
    with TableInfo<$MemoryEntriesTable, MemoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MemoryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _poiIdMeta = const VerificationMeta('poiId');
  @override
  late final GeneratedColumn<String> poiId = GeneratedColumn<String>(
    'poi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _travelPlaceIdMeta = const VerificationMeta(
    'travelPlaceId',
  );
  @override
  late final GeneratedColumn<String> travelPlaceId = GeneratedColumn<String>(
    'travel_place_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES trips (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entryDateTimeMeta = const VerificationMeta(
    'entryDateTime',
  );
  @override
  late final GeneratedColumn<int> entryDateTime = GeneratedColumn<int>(
    'entry_date_time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    poiId,
    travelPlaceId,
    tripId,
    title,
    note,
    entryDateTime,
    rating,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'memory_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<MemoryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('poi_id')) {
      context.handle(
        _poiIdMeta,
        poiId.isAcceptableOrUnknown(data['poi_id']!, _poiIdMeta),
      );
    }
    if (data.containsKey('travel_place_id')) {
      context.handle(
        _travelPlaceIdMeta,
        travelPlaceId.isAcceptableOrUnknown(
          data['travel_place_id']!,
          _travelPlaceIdMeta,
        ),
      );
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('entry_date_time')) {
      context.handle(
        _entryDateTimeMeta,
        entryDateTime.isAcceptableOrUnknown(
          data['entry_date_time']!,
          _entryDateTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entryDateTimeMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MemoryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MemoryEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      poiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poi_id'],
      ),
      travelPlaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}travel_place_id'],
      ),
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      entryDateTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_date_time'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
    );
  }

  @override
  $MemoryEntriesTable createAlias(String alias) {
    return $MemoryEntriesTable(attachedDatabase, alias);
  }
}

class MemoryEntry extends DataClass implements Insertable<MemoryEntry> {
  final String id;
  final String? poiId;

  /// A memory is allowed to be POI-less, but it must retain its city/place
  /// context whenever that context was known at creation time.  This keeps a
  /// user unlinking an incorrect POI from silently removing the memory from
  /// its city, statistics and city-scoped lists.
  final String? travelPlaceId;
  final String? tripId;
  final String? title;
  final String? note;
  final int entryDateTime;
  final int? rating;
  const MemoryEntry({
    required this.id,
    this.poiId,
    this.travelPlaceId,
    this.tripId,
    this.title,
    this.note,
    required this.entryDateTime,
    this.rating,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || poiId != null) {
      map['poi_id'] = Variable<String>(poiId);
    }
    if (!nullToAbsent || travelPlaceId != null) {
      map['travel_place_id'] = Variable<String>(travelPlaceId);
    }
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['entry_date_time'] = Variable<int>(entryDateTime);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    return map;
  }

  MemoryEntriesCompanion toCompanion(bool nullToAbsent) {
    return MemoryEntriesCompanion(
      id: Value(id),
      poiId: poiId == null && nullToAbsent
          ? const Value.absent()
          : Value(poiId),
      travelPlaceId: travelPlaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(travelPlaceId),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      entryDateTime: Value(entryDateTime),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
    );
  }

  factory MemoryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MemoryEntry(
      id: serializer.fromJson<String>(json['id']),
      poiId: serializer.fromJson<String?>(json['poiId']),
      travelPlaceId: serializer.fromJson<String?>(json['travelPlaceId']),
      tripId: serializer.fromJson<String?>(json['tripId']),
      title: serializer.fromJson<String?>(json['title']),
      note: serializer.fromJson<String?>(json['note']),
      entryDateTime: serializer.fromJson<int>(json['entryDateTime']),
      rating: serializer.fromJson<int?>(json['rating']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'poiId': serializer.toJson<String?>(poiId),
      'travelPlaceId': serializer.toJson<String?>(travelPlaceId),
      'tripId': serializer.toJson<String?>(tripId),
      'title': serializer.toJson<String?>(title),
      'note': serializer.toJson<String?>(note),
      'entryDateTime': serializer.toJson<int>(entryDateTime),
      'rating': serializer.toJson<int?>(rating),
    };
  }

  MemoryEntry copyWith({
    String? id,
    Value<String?> poiId = const Value.absent(),
    Value<String?> travelPlaceId = const Value.absent(),
    Value<String?> tripId = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<String?> note = const Value.absent(),
    int? entryDateTime,
    Value<int?> rating = const Value.absent(),
  }) => MemoryEntry(
    id: id ?? this.id,
    poiId: poiId.present ? poiId.value : this.poiId,
    travelPlaceId: travelPlaceId.present
        ? travelPlaceId.value
        : this.travelPlaceId,
    tripId: tripId.present ? tripId.value : this.tripId,
    title: title.present ? title.value : this.title,
    note: note.present ? note.value : this.note,
    entryDateTime: entryDateTime ?? this.entryDateTime,
    rating: rating.present ? rating.value : this.rating,
  );
  MemoryEntry copyWithCompanion(MemoryEntriesCompanion data) {
    return MemoryEntry(
      id: data.id.present ? data.id.value : this.id,
      poiId: data.poiId.present ? data.poiId.value : this.poiId,
      travelPlaceId: data.travelPlaceId.present
          ? data.travelPlaceId.value
          : this.travelPlaceId,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      entryDateTime: data.entryDateTime.present
          ? data.entryDateTime.value
          : this.entryDateTime,
      rating: data.rating.present ? data.rating.value : this.rating,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MemoryEntry(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('travelPlaceId: $travelPlaceId, ')
          ..write('tripId: $tripId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('entryDateTime: $entryDateTime, ')
          ..write('rating: $rating')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    poiId,
    travelPlaceId,
    tripId,
    title,
    note,
    entryDateTime,
    rating,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MemoryEntry &&
          other.id == this.id &&
          other.poiId == this.poiId &&
          other.travelPlaceId == this.travelPlaceId &&
          other.tripId == this.tripId &&
          other.title == this.title &&
          other.note == this.note &&
          other.entryDateTime == this.entryDateTime &&
          other.rating == this.rating);
}

class MemoryEntriesCompanion extends UpdateCompanion<MemoryEntry> {
  final Value<String> id;
  final Value<String?> poiId;
  final Value<String?> travelPlaceId;
  final Value<String?> tripId;
  final Value<String?> title;
  final Value<String?> note;
  final Value<int> entryDateTime;
  final Value<int?> rating;
  final Value<int> rowid;
  const MemoryEntriesCompanion({
    this.id = const Value.absent(),
    this.poiId = const Value.absent(),
    this.travelPlaceId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.entryDateTime = const Value.absent(),
    this.rating = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MemoryEntriesCompanion.insert({
    required String id,
    this.poiId = const Value.absent(),
    this.travelPlaceId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    required int entryDateTime,
    this.rating = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entryDateTime = Value(entryDateTime);
  static Insertable<MemoryEntry> custom({
    Expression<String>? id,
    Expression<String>? poiId,
    Expression<String>? travelPlaceId,
    Expression<String>? tripId,
    Expression<String>? title,
    Expression<String>? note,
    Expression<int>? entryDateTime,
    Expression<int>? rating,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (poiId != null) 'poi_id': poiId,
      if (travelPlaceId != null) 'travel_place_id': travelPlaceId,
      if (tripId != null) 'trip_id': tripId,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (entryDateTime != null) 'entry_date_time': entryDateTime,
      if (rating != null) 'rating': rating,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MemoryEntriesCompanion copyWith({
    Value<String>? id,
    Value<String?>? poiId,
    Value<String?>? travelPlaceId,
    Value<String?>? tripId,
    Value<String?>? title,
    Value<String?>? note,
    Value<int>? entryDateTime,
    Value<int?>? rating,
    Value<int>? rowid,
  }) {
    return MemoryEntriesCompanion(
      id: id ?? this.id,
      poiId: poiId ?? this.poiId,
      travelPlaceId: travelPlaceId ?? this.travelPlaceId,
      tripId: tripId ?? this.tripId,
      title: title ?? this.title,
      note: note ?? this.note,
      entryDateTime: entryDateTime ?? this.entryDateTime,
      rating: rating ?? this.rating,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (poiId.present) {
      map['poi_id'] = Variable<String>(poiId.value);
    }
    if (travelPlaceId.present) {
      map['travel_place_id'] = Variable<String>(travelPlaceId.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (entryDateTime.present) {
      map['entry_date_time'] = Variable<int>(entryDateTime.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MemoryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('travelPlaceId: $travelPlaceId, ')
          ..write('tripId: $tripId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('entryDateTime: $entryDateTime, ')
          ..write('rating: $rating, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotosTable extends Photos with TableInfo<$PhotosTable, Photo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memoryEntryIdMeta = const VerificationMeta(
    'memoryEntryId',
  );
  @override
  late final GeneratedColumn<String> memoryEntryId = GeneratedColumn<String>(
    'memory_entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES memory_entries (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thumbnailPathMeta = const VerificationMeta(
    'thumbnailPath',
  );
  @override
  late final GeneratedColumn<String> thumbnailPath = GeneratedColumn<String>(
    'thumbnail_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exifDataMeta = const VerificationMeta(
    'exifData',
  );
  @override
  late final GeneratedColumn<String> exifData = GeneratedColumn<String>(
    'exif_data',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    memoryEntryId,
    localPath,
    thumbnailPath,
    createdAt,
    exifData,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Photo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('memory_entry_id')) {
      context.handle(
        _memoryEntryIdMeta,
        memoryEntryId.isAcceptableOrUnknown(
          data['memory_entry_id']!,
          _memoryEntryIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_memoryEntryIdMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('thumbnail_path')) {
      context.handle(
        _thumbnailPathMeta,
        thumbnailPath.isAcceptableOrUnknown(
          data['thumbnail_path']!,
          _thumbnailPathMeta,
        ),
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
    if (data.containsKey('exif_data')) {
      context.handle(
        _exifDataMeta,
        exifData.isAcceptableOrUnknown(data['exif_data']!, _exifDataMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Photo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Photo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      memoryEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memory_entry_id'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      )!,
      thumbnailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_path'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      exifData: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exif_data'],
      ),
    );
  }

  @override
  $PhotosTable createAlias(String alias) {
    return $PhotosTable(attachedDatabase, alias);
  }
}

class Photo extends DataClass implements Insertable<Photo> {
  final String id;
  final String memoryEntryId;
  final String localPath;
  final String? thumbnailPath;
  final int createdAt;
  final String? exifData;
  const Photo({
    required this.id,
    required this.memoryEntryId,
    required this.localPath,
    this.thumbnailPath,
    required this.createdAt,
    this.exifData,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['memory_entry_id'] = Variable<String>(memoryEntryId);
    map['local_path'] = Variable<String>(localPath);
    if (!nullToAbsent || thumbnailPath != null) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || exifData != null) {
      map['exif_data'] = Variable<String>(exifData);
    }
    return map;
  }

  PhotosCompanion toCompanion(bool nullToAbsent) {
    return PhotosCompanion(
      id: Value(id),
      memoryEntryId: Value(memoryEntryId),
      localPath: Value(localPath),
      thumbnailPath: thumbnailPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailPath),
      createdAt: Value(createdAt),
      exifData: exifData == null && nullToAbsent
          ? const Value.absent()
          : Value(exifData),
    );
  }

  factory Photo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Photo(
      id: serializer.fromJson<String>(json['id']),
      memoryEntryId: serializer.fromJson<String>(json['memoryEntryId']),
      localPath: serializer.fromJson<String>(json['localPath']),
      thumbnailPath: serializer.fromJson<String?>(json['thumbnailPath']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      exifData: serializer.fromJson<String?>(json['exifData']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'memoryEntryId': serializer.toJson<String>(memoryEntryId),
      'localPath': serializer.toJson<String>(localPath),
      'thumbnailPath': serializer.toJson<String?>(thumbnailPath),
      'createdAt': serializer.toJson<int>(createdAt),
      'exifData': serializer.toJson<String?>(exifData),
    };
  }

  Photo copyWith({
    String? id,
    String? memoryEntryId,
    String? localPath,
    Value<String?> thumbnailPath = const Value.absent(),
    int? createdAt,
    Value<String?> exifData = const Value.absent(),
  }) => Photo(
    id: id ?? this.id,
    memoryEntryId: memoryEntryId ?? this.memoryEntryId,
    localPath: localPath ?? this.localPath,
    thumbnailPath: thumbnailPath.present
        ? thumbnailPath.value
        : this.thumbnailPath,
    createdAt: createdAt ?? this.createdAt,
    exifData: exifData.present ? exifData.value : this.exifData,
  );
  Photo copyWithCompanion(PhotosCompanion data) {
    return Photo(
      id: data.id.present ? data.id.value : this.id,
      memoryEntryId: data.memoryEntryId.present
          ? data.memoryEntryId.value
          : this.memoryEntryId,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      thumbnailPath: data.thumbnailPath.present
          ? data.thumbnailPath.value
          : this.thumbnailPath,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      exifData: data.exifData.present ? data.exifData.value : this.exifData,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Photo(')
          ..write('id: $id, ')
          ..write('memoryEntryId: $memoryEntryId, ')
          ..write('localPath: $localPath, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('exifData: $exifData')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    memoryEntryId,
    localPath,
    thumbnailPath,
    createdAt,
    exifData,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Photo &&
          other.id == this.id &&
          other.memoryEntryId == this.memoryEntryId &&
          other.localPath == this.localPath &&
          other.thumbnailPath == this.thumbnailPath &&
          other.createdAt == this.createdAt &&
          other.exifData == this.exifData);
}

class PhotosCompanion extends UpdateCompanion<Photo> {
  final Value<String> id;
  final Value<String> memoryEntryId;
  final Value<String> localPath;
  final Value<String?> thumbnailPath;
  final Value<int> createdAt;
  final Value<String?> exifData;
  final Value<int> rowid;
  const PhotosCompanion({
    this.id = const Value.absent(),
    this.memoryEntryId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.exifData = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotosCompanion.insert({
    required String id,
    required String memoryEntryId,
    required String localPath,
    this.thumbnailPath = const Value.absent(),
    required int createdAt,
    this.exifData = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       memoryEntryId = Value(memoryEntryId),
       localPath = Value(localPath),
       createdAt = Value(createdAt);
  static Insertable<Photo> custom({
    Expression<String>? id,
    Expression<String>? memoryEntryId,
    Expression<String>? localPath,
    Expression<String>? thumbnailPath,
    Expression<int>? createdAt,
    Expression<String>? exifData,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (memoryEntryId != null) 'memory_entry_id': memoryEntryId,
      if (localPath != null) 'local_path': localPath,
      if (thumbnailPath != null) 'thumbnail_path': thumbnailPath,
      if (createdAt != null) 'created_at': createdAt,
      if (exifData != null) 'exif_data': exifData,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? memoryEntryId,
    Value<String>? localPath,
    Value<String?>? thumbnailPath,
    Value<int>? createdAt,
    Value<String?>? exifData,
    Value<int>? rowid,
  }) {
    return PhotosCompanion(
      id: id ?? this.id,
      memoryEntryId: memoryEntryId ?? this.memoryEntryId,
      localPath: localPath ?? this.localPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      createdAt: createdAt ?? this.createdAt,
      exifData: exifData ?? this.exifData,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (memoryEntryId.present) {
      map['memory_entry_id'] = Variable<String>(memoryEntryId.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (thumbnailPath.present) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (exifData.present) {
      map['exif_data'] = Variable<String>(exifData.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotosCompanion(')
          ..write('id: $id, ')
          ..write('memoryEntryId: $memoryEntryId, ')
          ..write('localPath: $localPath, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('exifData: $exifData, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NearbyCacheTable extends NearbyCache
    with TableInfo<$NearbyCacheTable, NearbyCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NearbyCacheTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _latGridMeta = const VerificationMeta(
    'latGrid',
  );
  @override
  late final GeneratedColumn<double> latGrid = GeneratedColumn<double>(
    'lat_grid',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonGridMeta = const VerificationMeta(
    'lonGrid',
  );
  @override
  late final GeneratedColumn<double> lonGrid = GeneratedColumn<double>(
    'lon_grid',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _radiusMMeta = const VerificationMeta(
    'radiusM',
  );
  @override
  late final GeneratedColumn<int> radiusM = GeneratedColumn<int>(
    'radius_m',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(5000),
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _responseJsonMeta = const VerificationMeta(
    'responseJson',
  );
  @override
  late final GeneratedColumn<String> responseJson = GeneratedColumn<String>(
    'response_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<int> fetchedAt = GeneratedColumn<int>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    latGrid,
    lonGrid,
    radiusM,
    locale,
    responseJson,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nearby_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<NearbyCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('lat_grid')) {
      context.handle(
        _latGridMeta,
        latGrid.isAcceptableOrUnknown(data['lat_grid']!, _latGridMeta),
      );
    } else if (isInserting) {
      context.missing(_latGridMeta);
    }
    if (data.containsKey('lon_grid')) {
      context.handle(
        _lonGridMeta,
        lonGrid.isAcceptableOrUnknown(data['lon_grid']!, _lonGridMeta),
      );
    } else if (isInserting) {
      context.missing(_lonGridMeta);
    }
    if (data.containsKey('radius_m')) {
      context.handle(
        _radiusMMeta,
        radiusM.isAcceptableOrUnknown(data['radius_m']!, _radiusMMeta),
      );
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    }
    if (data.containsKey('response_json')) {
      context.handle(
        _responseJsonMeta,
        responseJson.isAcceptableOrUnknown(
          data['response_json']!,
          _responseJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_responseJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NearbyCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NearbyCacheData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      latGrid: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat_grid'],
      )!,
      lonGrid: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon_grid'],
      )!,
      radiusM: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}radius_m'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      responseJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}response_json'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $NearbyCacheTable createAlias(String alias) {
    return $NearbyCacheTable(attachedDatabase, alias);
  }
}

class NearbyCacheData extends DataClass implements Insertable<NearbyCacheData> {
  final int id;
  final double latGrid;
  final double lonGrid;
  final int radiusM;
  final String locale;
  final String responseJson;
  final int fetchedAt;
  const NearbyCacheData({
    required this.id,
    required this.latGrid,
    required this.lonGrid,
    required this.radiusM,
    required this.locale,
    required this.responseJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['lat_grid'] = Variable<double>(latGrid);
    map['lon_grid'] = Variable<double>(lonGrid);
    map['radius_m'] = Variable<int>(radiusM);
    map['locale'] = Variable<String>(locale);
    map['response_json'] = Variable<String>(responseJson);
    map['fetched_at'] = Variable<int>(fetchedAt);
    return map;
  }

  NearbyCacheCompanion toCompanion(bool nullToAbsent) {
    return NearbyCacheCompanion(
      id: Value(id),
      latGrid: Value(latGrid),
      lonGrid: Value(lonGrid),
      radiusM: Value(radiusM),
      locale: Value(locale),
      responseJson: Value(responseJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory NearbyCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NearbyCacheData(
      id: serializer.fromJson<int>(json['id']),
      latGrid: serializer.fromJson<double>(json['latGrid']),
      lonGrid: serializer.fromJson<double>(json['lonGrid']),
      radiusM: serializer.fromJson<int>(json['radiusM']),
      locale: serializer.fromJson<String>(json['locale']),
      responseJson: serializer.fromJson<String>(json['responseJson']),
      fetchedAt: serializer.fromJson<int>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'latGrid': serializer.toJson<double>(latGrid),
      'lonGrid': serializer.toJson<double>(lonGrid),
      'radiusM': serializer.toJson<int>(radiusM),
      'locale': serializer.toJson<String>(locale),
      'responseJson': serializer.toJson<String>(responseJson),
      'fetchedAt': serializer.toJson<int>(fetchedAt),
    };
  }

  NearbyCacheData copyWith({
    int? id,
    double? latGrid,
    double? lonGrid,
    int? radiusM,
    String? locale,
    String? responseJson,
    int? fetchedAt,
  }) => NearbyCacheData(
    id: id ?? this.id,
    latGrid: latGrid ?? this.latGrid,
    lonGrid: lonGrid ?? this.lonGrid,
    radiusM: radiusM ?? this.radiusM,
    locale: locale ?? this.locale,
    responseJson: responseJson ?? this.responseJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  NearbyCacheData copyWithCompanion(NearbyCacheCompanion data) {
    return NearbyCacheData(
      id: data.id.present ? data.id.value : this.id,
      latGrid: data.latGrid.present ? data.latGrid.value : this.latGrid,
      lonGrid: data.lonGrid.present ? data.lonGrid.value : this.lonGrid,
      radiusM: data.radiusM.present ? data.radiusM.value : this.radiusM,
      locale: data.locale.present ? data.locale.value : this.locale,
      responseJson: data.responseJson.present
          ? data.responseJson.value
          : this.responseJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NearbyCacheData(')
          ..write('id: $id, ')
          ..write('latGrid: $latGrid, ')
          ..write('lonGrid: $lonGrid, ')
          ..write('radiusM: $radiusM, ')
          ..write('locale: $locale, ')
          ..write('responseJson: $responseJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    latGrid,
    lonGrid,
    radiusM,
    locale,
    responseJson,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NearbyCacheData &&
          other.id == this.id &&
          other.latGrid == this.latGrid &&
          other.lonGrid == this.lonGrid &&
          other.radiusM == this.radiusM &&
          other.locale == this.locale &&
          other.responseJson == this.responseJson &&
          other.fetchedAt == this.fetchedAt);
}

class NearbyCacheCompanion extends UpdateCompanion<NearbyCacheData> {
  final Value<int> id;
  final Value<double> latGrid;
  final Value<double> lonGrid;
  final Value<int> radiusM;
  final Value<String> locale;
  final Value<String> responseJson;
  final Value<int> fetchedAt;
  const NearbyCacheCompanion({
    this.id = const Value.absent(),
    this.latGrid = const Value.absent(),
    this.lonGrid = const Value.absent(),
    this.radiusM = const Value.absent(),
    this.locale = const Value.absent(),
    this.responseJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
  });
  NearbyCacheCompanion.insert({
    this.id = const Value.absent(),
    required double latGrid,
    required double lonGrid,
    this.radiusM = const Value.absent(),
    this.locale = const Value.absent(),
    required String responseJson,
    required int fetchedAt,
  }) : latGrid = Value(latGrid),
       lonGrid = Value(lonGrid),
       responseJson = Value(responseJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<NearbyCacheData> custom({
    Expression<int>? id,
    Expression<double>? latGrid,
    Expression<double>? lonGrid,
    Expression<int>? radiusM,
    Expression<String>? locale,
    Expression<String>? responseJson,
    Expression<int>? fetchedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (latGrid != null) 'lat_grid': latGrid,
      if (lonGrid != null) 'lon_grid': lonGrid,
      if (radiusM != null) 'radius_m': radiusM,
      if (locale != null) 'locale': locale,
      if (responseJson != null) 'response_json': responseJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
    });
  }

  NearbyCacheCompanion copyWith({
    Value<int>? id,
    Value<double>? latGrid,
    Value<double>? lonGrid,
    Value<int>? radiusM,
    Value<String>? locale,
    Value<String>? responseJson,
    Value<int>? fetchedAt,
  }) {
    return NearbyCacheCompanion(
      id: id ?? this.id,
      latGrid: latGrid ?? this.latGrid,
      lonGrid: lonGrid ?? this.lonGrid,
      radiusM: radiusM ?? this.radiusM,
      locale: locale ?? this.locale,
      responseJson: responseJson ?? this.responseJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (latGrid.present) {
      map['lat_grid'] = Variable<double>(latGrid.value);
    }
    if (lonGrid.present) {
      map['lon_grid'] = Variable<double>(lonGrid.value);
    }
    if (radiusM.present) {
      map['radius_m'] = Variable<int>(radiusM.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (responseJson.present) {
      map['response_json'] = Variable<String>(responseJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(fetchedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NearbyCacheCompanion(')
          ..write('id: $id, ')
          ..write('latGrid: $latGrid, ')
          ..write('lonGrid: $lonGrid, ')
          ..write('radiusM: $radiusM, ')
          ..write('locale: $locale, ')
          ..write('responseJson: $responseJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }
}

class $MemoryDraftsTable extends MemoryDrafts
    with TableInfo<$MemoryDraftsTable, MemoryDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MemoryDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _poiIdMeta = const VerificationMeta('poiId');
  @override
  late final GeneratedColumn<String> poiId = GeneratedColumn<String>(
    'poi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placeIdMeta = const VerificationMeta(
    'placeId',
  );
  @override
  late final GeneratedColumn<String> placeId = GeneratedColumn<String>(
    'place_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countryIdMeta = const VerificationMeta(
    'countryId',
  );
  @override
  late final GeneratedColumn<String> countryId = GeneratedColumn<String>(
    'country_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entryDateTimeMeta = const VerificationMeta(
    'entryDateTime',
  );
  @override
  late final GeneratedColumn<int> entryDateTime = GeneratedColumn<int>(
    'entry_date_time',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoTempPathsJsonMeta =
      const VerificationMeta('photoTempPathsJson');
  @override
  late final GeneratedColumn<String> photoTempPathsJson =
      GeneratedColumn<String>(
        'photo_temp_paths_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    poiId,
    placeId,
    countryId,
    tripId,
    title,
    note,
    entryDateTime,
    rating,
    photoTempPathsJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'memory_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<MemoryDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('poi_id')) {
      context.handle(
        _poiIdMeta,
        poiId.isAcceptableOrUnknown(data['poi_id']!, _poiIdMeta),
      );
    }
    if (data.containsKey('place_id')) {
      context.handle(
        _placeIdMeta,
        placeId.isAcceptableOrUnknown(data['place_id']!, _placeIdMeta),
      );
    }
    if (data.containsKey('country_id')) {
      context.handle(
        _countryIdMeta,
        countryId.isAcceptableOrUnknown(data['country_id']!, _countryIdMeta),
      );
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('entry_date_time')) {
      context.handle(
        _entryDateTimeMeta,
        entryDateTime.isAcceptableOrUnknown(
          data['entry_date_time']!,
          _entryDateTimeMeta,
        ),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('photo_temp_paths_json')) {
      context.handle(
        _photoTempPathsJsonMeta,
        photoTempPathsJson.isAcceptableOrUnknown(
          data['photo_temp_paths_json']!,
          _photoTempPathsJsonMeta,
        ),
      );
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
  MemoryDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MemoryDraft(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      poiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poi_id'],
      ),
      placeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place_id'],
      ),
      countryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_id'],
      ),
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      entryDateTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_date_time'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      photoTempPathsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_temp_paths_json'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MemoryDraftsTable createAlias(String alias) {
    return $MemoryDraftsTable(attachedDatabase, alias);
  }
}

class MemoryDraft extends DataClass implements Insertable<MemoryDraft> {
  final String id;
  final String? poiId;
  final String? placeId;
  final String? countryId;
  final String? tripId;
  final String? title;
  final String? note;
  final int? entryDateTime;
  final int? rating;
  final String? photoTempPathsJson;
  final int updatedAt;
  const MemoryDraft({
    required this.id,
    this.poiId,
    this.placeId,
    this.countryId,
    this.tripId,
    this.title,
    this.note,
    this.entryDateTime,
    this.rating,
    this.photoTempPathsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || poiId != null) {
      map['poi_id'] = Variable<String>(poiId);
    }
    if (!nullToAbsent || placeId != null) {
      map['place_id'] = Variable<String>(placeId);
    }
    if (!nullToAbsent || countryId != null) {
      map['country_id'] = Variable<String>(countryId);
    }
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || entryDateTime != null) {
      map['entry_date_time'] = Variable<int>(entryDateTime);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || photoTempPathsJson != null) {
      map['photo_temp_paths_json'] = Variable<String>(photoTempPathsJson);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MemoryDraftsCompanion toCompanion(bool nullToAbsent) {
    return MemoryDraftsCompanion(
      id: Value(id),
      poiId: poiId == null && nullToAbsent
          ? const Value.absent()
          : Value(poiId),
      placeId: placeId == null && nullToAbsent
          ? const Value.absent()
          : Value(placeId),
      countryId: countryId == null && nullToAbsent
          ? const Value.absent()
          : Value(countryId),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      entryDateTime: entryDateTime == null && nullToAbsent
          ? const Value.absent()
          : Value(entryDateTime),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      photoTempPathsJson: photoTempPathsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(photoTempPathsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory MemoryDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MemoryDraft(
      id: serializer.fromJson<String>(json['id']),
      poiId: serializer.fromJson<String?>(json['poiId']),
      placeId: serializer.fromJson<String?>(json['placeId']),
      countryId: serializer.fromJson<String?>(json['countryId']),
      tripId: serializer.fromJson<String?>(json['tripId']),
      title: serializer.fromJson<String?>(json['title']),
      note: serializer.fromJson<String?>(json['note']),
      entryDateTime: serializer.fromJson<int?>(json['entryDateTime']),
      rating: serializer.fromJson<int?>(json['rating']),
      photoTempPathsJson: serializer.fromJson<String?>(
        json['photoTempPathsJson'],
      ),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'poiId': serializer.toJson<String?>(poiId),
      'placeId': serializer.toJson<String?>(placeId),
      'countryId': serializer.toJson<String?>(countryId),
      'tripId': serializer.toJson<String?>(tripId),
      'title': serializer.toJson<String?>(title),
      'note': serializer.toJson<String?>(note),
      'entryDateTime': serializer.toJson<int?>(entryDateTime),
      'rating': serializer.toJson<int?>(rating),
      'photoTempPathsJson': serializer.toJson<String?>(photoTempPathsJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MemoryDraft copyWith({
    String? id,
    Value<String?> poiId = const Value.absent(),
    Value<String?> placeId = const Value.absent(),
    Value<String?> countryId = const Value.absent(),
    Value<String?> tripId = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<int?> entryDateTime = const Value.absent(),
    Value<int?> rating = const Value.absent(),
    Value<String?> photoTempPathsJson = const Value.absent(),
    int? updatedAt,
  }) => MemoryDraft(
    id: id ?? this.id,
    poiId: poiId.present ? poiId.value : this.poiId,
    placeId: placeId.present ? placeId.value : this.placeId,
    countryId: countryId.present ? countryId.value : this.countryId,
    tripId: tripId.present ? tripId.value : this.tripId,
    title: title.present ? title.value : this.title,
    note: note.present ? note.value : this.note,
    entryDateTime: entryDateTime.present
        ? entryDateTime.value
        : this.entryDateTime,
    rating: rating.present ? rating.value : this.rating,
    photoTempPathsJson: photoTempPathsJson.present
        ? photoTempPathsJson.value
        : this.photoTempPathsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MemoryDraft copyWithCompanion(MemoryDraftsCompanion data) {
    return MemoryDraft(
      id: data.id.present ? data.id.value : this.id,
      poiId: data.poiId.present ? data.poiId.value : this.poiId,
      placeId: data.placeId.present ? data.placeId.value : this.placeId,
      countryId: data.countryId.present ? data.countryId.value : this.countryId,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      entryDateTime: data.entryDateTime.present
          ? data.entryDateTime.value
          : this.entryDateTime,
      rating: data.rating.present ? data.rating.value : this.rating,
      photoTempPathsJson: data.photoTempPathsJson.present
          ? data.photoTempPathsJson.value
          : this.photoTempPathsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MemoryDraft(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('placeId: $placeId, ')
          ..write('countryId: $countryId, ')
          ..write('tripId: $tripId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('entryDateTime: $entryDateTime, ')
          ..write('rating: $rating, ')
          ..write('photoTempPathsJson: $photoTempPathsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    poiId,
    placeId,
    countryId,
    tripId,
    title,
    note,
    entryDateTime,
    rating,
    photoTempPathsJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MemoryDraft &&
          other.id == this.id &&
          other.poiId == this.poiId &&
          other.placeId == this.placeId &&
          other.countryId == this.countryId &&
          other.tripId == this.tripId &&
          other.title == this.title &&
          other.note == this.note &&
          other.entryDateTime == this.entryDateTime &&
          other.rating == this.rating &&
          other.photoTempPathsJson == this.photoTempPathsJson &&
          other.updatedAt == this.updatedAt);
}

class MemoryDraftsCompanion extends UpdateCompanion<MemoryDraft> {
  final Value<String> id;
  final Value<String?> poiId;
  final Value<String?> placeId;
  final Value<String?> countryId;
  final Value<String?> tripId;
  final Value<String?> title;
  final Value<String?> note;
  final Value<int?> entryDateTime;
  final Value<int?> rating;
  final Value<String?> photoTempPathsJson;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const MemoryDraftsCompanion({
    this.id = const Value.absent(),
    this.poiId = const Value.absent(),
    this.placeId = const Value.absent(),
    this.countryId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.entryDateTime = const Value.absent(),
    this.rating = const Value.absent(),
    this.photoTempPathsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MemoryDraftsCompanion.insert({
    required String id,
    this.poiId = const Value.absent(),
    this.placeId = const Value.absent(),
    this.countryId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.entryDateTime = const Value.absent(),
    this.rating = const Value.absent(),
    this.photoTempPathsJson = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt);
  static Insertable<MemoryDraft> custom({
    Expression<String>? id,
    Expression<String>? poiId,
    Expression<String>? placeId,
    Expression<String>? countryId,
    Expression<String>? tripId,
    Expression<String>? title,
    Expression<String>? note,
    Expression<int>? entryDateTime,
    Expression<int>? rating,
    Expression<String>? photoTempPathsJson,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (poiId != null) 'poi_id': poiId,
      if (placeId != null) 'place_id': placeId,
      if (countryId != null) 'country_id': countryId,
      if (tripId != null) 'trip_id': tripId,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (entryDateTime != null) 'entry_date_time': entryDateTime,
      if (rating != null) 'rating': rating,
      if (photoTempPathsJson != null)
        'photo_temp_paths_json': photoTempPathsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MemoryDraftsCompanion copyWith({
    Value<String>? id,
    Value<String?>? poiId,
    Value<String?>? placeId,
    Value<String?>? countryId,
    Value<String?>? tripId,
    Value<String?>? title,
    Value<String?>? note,
    Value<int?>? entryDateTime,
    Value<int?>? rating,
    Value<String?>? photoTempPathsJson,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return MemoryDraftsCompanion(
      id: id ?? this.id,
      poiId: poiId ?? this.poiId,
      placeId: placeId ?? this.placeId,
      countryId: countryId ?? this.countryId,
      tripId: tripId ?? this.tripId,
      title: title ?? this.title,
      note: note ?? this.note,
      entryDateTime: entryDateTime ?? this.entryDateTime,
      rating: rating ?? this.rating,
      photoTempPathsJson: photoTempPathsJson ?? this.photoTempPathsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (poiId.present) {
      map['poi_id'] = Variable<String>(poiId.value);
    }
    if (placeId.present) {
      map['place_id'] = Variable<String>(placeId.value);
    }
    if (countryId.present) {
      map['country_id'] = Variable<String>(countryId.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (entryDateTime.present) {
      map['entry_date_time'] = Variable<int>(entryDateTime.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (photoTempPathsJson.present) {
      map['photo_temp_paths_json'] = Variable<String>(photoTempPathsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MemoryDraftsCompanion(')
          ..write('id: $id, ')
          ..write('poiId: $poiId, ')
          ..write('placeId: $placeId, ')
          ..write('countryId: $countryId, ')
          ..write('tripId: $tripId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('entryDateTime: $entryDateTime, ')
          ..write('rating: $rating, ')
          ..write('photoTempPathsJson: $photoTempPathsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravelBookProjectsTable extends TravelBookProjects
    with TableInfo<$TravelBookProjectsTable, TravelBookProject> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravelBookProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceTripIdMeta = const VerificationMeta(
    'sourceTripId',
  );
  @override
  late final GeneratedColumn<String> sourceTripId = GeneratedColumn<String>(
    'source_trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES trips (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _sourceStateMeta = const VerificationMeta(
    'sourceState',
  );
  @override
  late final GeneratedColumn<String> sourceState = GeneratedColumn<String>(
    'source_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('linked'),
  );
  static const VerificationMeta _sourceSnapshotJsonMeta =
      const VerificationMeta('sourceSnapshotJson');
  @override
  late final GeneratedColumn<String> sourceSnapshotJson =
      GeneratedColumn<String>(
        'source_snapshot_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  @override
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _themeIdMeta = const VerificationMeta(
    'themeId',
  );
  @override
  late final GeneratedColumn<String> themeId = GeneratedColumn<String>(
    'theme_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatIdMeta = const VerificationMeta(
    'formatId',
  );
  @override
  late final GeneratedColumn<String> formatId = GeneratedColumn<String>(
    'format_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('polarstepsLandscape297x210'),
  );
  static const VerificationMeta _themeColorIdMeta = const VerificationMeta(
    'themeColorId',
  );
  @override
  late final GeneratedColumn<String> themeColorId = GeneratedColumn<String>(
    'theme_color_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('oceanBlue'),
  );
  static const VerificationMeta _coverPhotoIdMeta = const VerificationMeta(
    'coverPhotoId',
  );
  @override
  late final GeneratedColumn<String> coverPhotoId = GeneratedColumn<String>(
    'cover_photo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverStyleMeta = const VerificationMeta(
    'coverStyle',
  );
  @override
  late final GeneratedColumn<String> coverStyle = GeneratedColumn<String>(
    'cover_style',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('hero'),
  );
  static const VerificationMeta _titleAlignmentMeta = const VerificationMeta(
    'titleAlignment',
  );
  @override
  late final GeneratedColumn<String> titleAlignment = GeneratedColumn<String>(
    'title_alignment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('left'),
  );
  static const VerificationMeta _coverTitlePositionMeta =
      const VerificationMeta('coverTitlePosition');
  @override
  late final GeneratedColumn<String> coverTitlePosition =
      GeneratedColumn<String>(
        'cover_title_position',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('centerBottom'),
      );
  static const VerificationMeta _bookAuthorMeta = const VerificationMeta(
    'bookAuthor',
  );
  @override
  late final GeneratedColumn<String> bookAuthor = GeneratedColumn<String>(
    'book_author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titlePagePhotoIdMeta = const VerificationMeta(
    'titlePagePhotoId',
  );
  @override
  late final GeneratedColumn<String> titlePagePhotoId = GeneratedColumn<String>(
    'title_page_photo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localeTagMeta = const VerificationMeta(
    'localeTag',
  );
  @override
  late final GeneratedColumn<String> localeTag = GeneratedColumn<String>(
    'locale_tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mapPagesEnabledMeta = const VerificationMeta(
    'mapPagesEnabled',
  );
  @override
  late final GeneratedColumn<bool> mapPagesEnabled = GeneratedColumn<bool>(
    'map_pages_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("map_pages_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _showStepTextMeta = const VerificationMeta(
    'showStepText',
  );
  @override
  late final GeneratedColumn<bool> showStepText = GeneratedColumn<bool>(
    'show_step_text',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_step_text" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _editorStateJsonMeta = const VerificationMeta(
    'editorStateJson',
  );
  @override
  late final GeneratedColumn<String> editorStateJson = GeneratedColumn<String>(
    'editor_state_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editorStateVersionMeta =
      const VerificationMeta('editorStateVersion');
  @override
  late final GeneratedColumn<int> editorStateVersion = GeneratedColumn<int>(
    'editor_state_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _generatorVersionMeta = const VerificationMeta(
    'generatorVersion',
  );
  @override
  late final GeneratedColumn<int> generatorVersion = GeneratedColumn<int>(
    'generator_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _layoutEngineVersionMeta =
      const VerificationMeta('layoutEngineVersion');
  @override
  late final GeneratedColumn<int> layoutEngineVersion = GeneratedColumn<int>(
    'layout_engine_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _draftRevisionMeta = const VerificationMeta(
    'draftRevision',
  );
  @override
  late final GeneratedColumn<int> draftRevision = GeneratedColumn<int>(
    'draft_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _generatedRevisionMeta = const VerificationMeta(
    'generatedRevision',
  );
  @override
  late final GeneratedColumn<int> generatedRevision = GeneratedColumn<int>(
    'generated_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _exportedRevisionMeta = const VerificationMeta(
    'exportedRevision',
  );
  @override
  late final GeneratedColumn<int> exportedRevision = GeneratedColumn<int>(
    'exported_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastGeneratedSpecJsonHashMeta =
      const VerificationMeta('lastGeneratedSpecJsonHash');
  @override
  late final GeneratedColumn<String> lastGeneratedSpecJsonHash =
      GeneratedColumn<String>(
        'last_generated_spec_json_hash',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _previewStateMeta = const VerificationMeta(
    'previewState',
  );
  @override
  late final GeneratedColumn<String> previewState = GeneratedColumn<String>(
    'preview_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('empty'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('draft'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastGeneratedAtMeta = const VerificationMeta(
    'lastGeneratedAt',
  );
  @override
  late final GeneratedColumn<int> lastGeneratedAt = GeneratedColumn<int>(
    'last_generated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceTripId,
    sourceState,
    sourceSnapshotJson,
    title,
    subtitle,
    themeId,
    formatId,
    themeColorId,
    coverPhotoId,
    coverStyle,
    titleAlignment,
    coverTitlePosition,
    bookAuthor,
    titlePagePhotoId,
    localeTag,
    mapPagesEnabled,
    showStepText,
    editorStateJson,
    editorStateVersion,
    generatorVersion,
    layoutEngineVersion,
    draftRevision,
    generatedRevision,
    exportedRevision,
    lastGeneratedSpecJsonHash,
    previewState,
    status,
    createdAt,
    updatedAt,
    lastGeneratedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travel_book_projects';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravelBookProject> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_trip_id')) {
      context.handle(
        _sourceTripIdMeta,
        sourceTripId.isAcceptableOrUnknown(
          data['source_trip_id']!,
          _sourceTripIdMeta,
        ),
      );
    }
    if (data.containsKey('source_state')) {
      context.handle(
        _sourceStateMeta,
        sourceState.isAcceptableOrUnknown(
          data['source_state']!,
          _sourceStateMeta,
        ),
      );
    }
    if (data.containsKey('source_snapshot_json')) {
      context.handle(
        _sourceSnapshotJsonMeta,
        sourceSnapshotJson.isAcceptableOrUnknown(
          data['source_snapshot_json']!,
          _sourceSnapshotJsonMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    }
    if (data.containsKey('theme_id')) {
      context.handle(
        _themeIdMeta,
        themeId.isAcceptableOrUnknown(data['theme_id']!, _themeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_themeIdMeta);
    }
    if (data.containsKey('format_id')) {
      context.handle(
        _formatIdMeta,
        formatId.isAcceptableOrUnknown(data['format_id']!, _formatIdMeta),
      );
    }
    if (data.containsKey('theme_color_id')) {
      context.handle(
        _themeColorIdMeta,
        themeColorId.isAcceptableOrUnknown(
          data['theme_color_id']!,
          _themeColorIdMeta,
        ),
      );
    }
    if (data.containsKey('cover_photo_id')) {
      context.handle(
        _coverPhotoIdMeta,
        coverPhotoId.isAcceptableOrUnknown(
          data['cover_photo_id']!,
          _coverPhotoIdMeta,
        ),
      );
    }
    if (data.containsKey('cover_style')) {
      context.handle(
        _coverStyleMeta,
        coverStyle.isAcceptableOrUnknown(data['cover_style']!, _coverStyleMeta),
      );
    }
    if (data.containsKey('title_alignment')) {
      context.handle(
        _titleAlignmentMeta,
        titleAlignment.isAcceptableOrUnknown(
          data['title_alignment']!,
          _titleAlignmentMeta,
        ),
      );
    }
    if (data.containsKey('cover_title_position')) {
      context.handle(
        _coverTitlePositionMeta,
        coverTitlePosition.isAcceptableOrUnknown(
          data['cover_title_position']!,
          _coverTitlePositionMeta,
        ),
      );
    }
    if (data.containsKey('book_author')) {
      context.handle(
        _bookAuthorMeta,
        bookAuthor.isAcceptableOrUnknown(data['book_author']!, _bookAuthorMeta),
      );
    }
    if (data.containsKey('title_page_photo_id')) {
      context.handle(
        _titlePagePhotoIdMeta,
        titlePagePhotoId.isAcceptableOrUnknown(
          data['title_page_photo_id']!,
          _titlePagePhotoIdMeta,
        ),
      );
    }
    if (data.containsKey('locale_tag')) {
      context.handle(
        _localeTagMeta,
        localeTag.isAcceptableOrUnknown(data['locale_tag']!, _localeTagMeta),
      );
    } else if (isInserting) {
      context.missing(_localeTagMeta);
    }
    if (data.containsKey('map_pages_enabled')) {
      context.handle(
        _mapPagesEnabledMeta,
        mapPagesEnabled.isAcceptableOrUnknown(
          data['map_pages_enabled']!,
          _mapPagesEnabledMeta,
        ),
      );
    }
    if (data.containsKey('show_step_text')) {
      context.handle(
        _showStepTextMeta,
        showStepText.isAcceptableOrUnknown(
          data['show_step_text']!,
          _showStepTextMeta,
        ),
      );
    }
    if (data.containsKey('editor_state_json')) {
      context.handle(
        _editorStateJsonMeta,
        editorStateJson.isAcceptableOrUnknown(
          data['editor_state_json']!,
          _editorStateJsonMeta,
        ),
      );
    }
    if (data.containsKey('editor_state_version')) {
      context.handle(
        _editorStateVersionMeta,
        editorStateVersion.isAcceptableOrUnknown(
          data['editor_state_version']!,
          _editorStateVersionMeta,
        ),
      );
    }
    if (data.containsKey('generator_version')) {
      context.handle(
        _generatorVersionMeta,
        generatorVersion.isAcceptableOrUnknown(
          data['generator_version']!,
          _generatorVersionMeta,
        ),
      );
    }
    if (data.containsKey('layout_engine_version')) {
      context.handle(
        _layoutEngineVersionMeta,
        layoutEngineVersion.isAcceptableOrUnknown(
          data['layout_engine_version']!,
          _layoutEngineVersionMeta,
        ),
      );
    }
    if (data.containsKey('draft_revision')) {
      context.handle(
        _draftRevisionMeta,
        draftRevision.isAcceptableOrUnknown(
          data['draft_revision']!,
          _draftRevisionMeta,
        ),
      );
    }
    if (data.containsKey('generated_revision')) {
      context.handle(
        _generatedRevisionMeta,
        generatedRevision.isAcceptableOrUnknown(
          data['generated_revision']!,
          _generatedRevisionMeta,
        ),
      );
    }
    if (data.containsKey('exported_revision')) {
      context.handle(
        _exportedRevisionMeta,
        exportedRevision.isAcceptableOrUnknown(
          data['exported_revision']!,
          _exportedRevisionMeta,
        ),
      );
    }
    if (data.containsKey('last_generated_spec_json_hash')) {
      context.handle(
        _lastGeneratedSpecJsonHashMeta,
        lastGeneratedSpecJsonHash.isAcceptableOrUnknown(
          data['last_generated_spec_json_hash']!,
          _lastGeneratedSpecJsonHashMeta,
        ),
      );
    }
    if (data.containsKey('preview_state')) {
      context.handle(
        _previewStateMeta,
        previewState.isAcceptableOrUnknown(
          data['preview_state']!,
          _previewStateMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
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
    if (data.containsKey('last_generated_at')) {
      context.handle(
        _lastGeneratedAtMeta,
        lastGeneratedAt.isAcceptableOrUnknown(
          data['last_generated_at']!,
          _lastGeneratedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TravelBookProject map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravelBookProject(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceTripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_trip_id'],
      ),
      sourceState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_state'],
      )!,
      sourceSnapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_snapshot_json'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      ),
      themeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_id'],
      )!,
      formatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format_id'],
      )!,
      themeColorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_color_id'],
      )!,
      coverPhotoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_photo_id'],
      ),
      coverStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_style'],
      )!,
      titleAlignment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_alignment'],
      )!,
      coverTitlePosition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_title_position'],
      )!,
      bookAuthor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_author'],
      ),
      titlePagePhotoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_page_photo_id'],
      ),
      localeTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale_tag'],
      )!,
      mapPagesEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}map_pages_enabled'],
      )!,
      showStepText: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_step_text'],
      )!,
      editorStateJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}editor_state_json'],
      ),
      editorStateVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}editor_state_version'],
      )!,
      generatorVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generator_version'],
      )!,
      layoutEngineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}layout_engine_version'],
      )!,
      draftRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}draft_revision'],
      )!,
      generatedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generated_revision'],
      )!,
      exportedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}exported_revision'],
      )!,
      lastGeneratedSpecJsonHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_generated_spec_json_hash'],
      ),
      previewState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preview_state'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      lastGeneratedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_generated_at'],
      ),
    );
  }

  @override
  $TravelBookProjectsTable createAlias(String alias) {
    return $TravelBookProjectsTable(attachedDatabase, alias);
  }
}

class TravelBookProject extends DataClass
    implements Insertable<TravelBookProject> {
  final String id;
  final String? sourceTripId;
  final String sourceState;
  final String? sourceSnapshotJson;
  final String title;
  final String? subtitle;
  final String themeId;
  final String formatId;
  final String themeColorId;
  final String? coverPhotoId;
  final String coverStyle;
  final String titleAlignment;
  final String coverTitlePosition;
  final String? bookAuthor;
  final String? titlePagePhotoId;
  final String localeTag;
  final bool mapPagesEnabled;
  final bool showStepText;
  final String? editorStateJson;
  final int editorStateVersion;
  final int generatorVersion;
  final int layoutEngineVersion;
  final int draftRevision;
  final int generatedRevision;
  final int exportedRevision;
  final String? lastGeneratedSpecJsonHash;
  final String previewState;
  final String status;
  final int createdAt;
  final int updatedAt;
  final int? lastGeneratedAt;
  const TravelBookProject({
    required this.id,
    this.sourceTripId,
    required this.sourceState,
    this.sourceSnapshotJson,
    required this.title,
    this.subtitle,
    required this.themeId,
    required this.formatId,
    required this.themeColorId,
    this.coverPhotoId,
    required this.coverStyle,
    required this.titleAlignment,
    required this.coverTitlePosition,
    this.bookAuthor,
    this.titlePagePhotoId,
    required this.localeTag,
    required this.mapPagesEnabled,
    required this.showStepText,
    this.editorStateJson,
    required this.editorStateVersion,
    required this.generatorVersion,
    required this.layoutEngineVersion,
    required this.draftRevision,
    required this.generatedRevision,
    required this.exportedRevision,
    this.lastGeneratedSpecJsonHash,
    required this.previewState,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.lastGeneratedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || sourceTripId != null) {
      map['source_trip_id'] = Variable<String>(sourceTripId);
    }
    map['source_state'] = Variable<String>(sourceState);
    if (!nullToAbsent || sourceSnapshotJson != null) {
      map['source_snapshot_json'] = Variable<String>(sourceSnapshotJson);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || subtitle != null) {
      map['subtitle'] = Variable<String>(subtitle);
    }
    map['theme_id'] = Variable<String>(themeId);
    map['format_id'] = Variable<String>(formatId);
    map['theme_color_id'] = Variable<String>(themeColorId);
    if (!nullToAbsent || coverPhotoId != null) {
      map['cover_photo_id'] = Variable<String>(coverPhotoId);
    }
    map['cover_style'] = Variable<String>(coverStyle);
    map['title_alignment'] = Variable<String>(titleAlignment);
    map['cover_title_position'] = Variable<String>(coverTitlePosition);
    if (!nullToAbsent || bookAuthor != null) {
      map['book_author'] = Variable<String>(bookAuthor);
    }
    if (!nullToAbsent || titlePagePhotoId != null) {
      map['title_page_photo_id'] = Variable<String>(titlePagePhotoId);
    }
    map['locale_tag'] = Variable<String>(localeTag);
    map['map_pages_enabled'] = Variable<bool>(mapPagesEnabled);
    map['show_step_text'] = Variable<bool>(showStepText);
    if (!nullToAbsent || editorStateJson != null) {
      map['editor_state_json'] = Variable<String>(editorStateJson);
    }
    map['editor_state_version'] = Variable<int>(editorStateVersion);
    map['generator_version'] = Variable<int>(generatorVersion);
    map['layout_engine_version'] = Variable<int>(layoutEngineVersion);
    map['draft_revision'] = Variable<int>(draftRevision);
    map['generated_revision'] = Variable<int>(generatedRevision);
    map['exported_revision'] = Variable<int>(exportedRevision);
    if (!nullToAbsent || lastGeneratedSpecJsonHash != null) {
      map['last_generated_spec_json_hash'] = Variable<String>(
        lastGeneratedSpecJsonHash,
      );
    }
    map['preview_state'] = Variable<String>(previewState);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || lastGeneratedAt != null) {
      map['last_generated_at'] = Variable<int>(lastGeneratedAt);
    }
    return map;
  }

  TravelBookProjectsCompanion toCompanion(bool nullToAbsent) {
    return TravelBookProjectsCompanion(
      id: Value(id),
      sourceTripId: sourceTripId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceTripId),
      sourceState: Value(sourceState),
      sourceSnapshotJson: sourceSnapshotJson == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceSnapshotJson),
      title: Value(title),
      subtitle: subtitle == null && nullToAbsent
          ? const Value.absent()
          : Value(subtitle),
      themeId: Value(themeId),
      formatId: Value(formatId),
      themeColorId: Value(themeColorId),
      coverPhotoId: coverPhotoId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPhotoId),
      coverStyle: Value(coverStyle),
      titleAlignment: Value(titleAlignment),
      coverTitlePosition: Value(coverTitlePosition),
      bookAuthor: bookAuthor == null && nullToAbsent
          ? const Value.absent()
          : Value(bookAuthor),
      titlePagePhotoId: titlePagePhotoId == null && nullToAbsent
          ? const Value.absent()
          : Value(titlePagePhotoId),
      localeTag: Value(localeTag),
      mapPagesEnabled: Value(mapPagesEnabled),
      showStepText: Value(showStepText),
      editorStateJson: editorStateJson == null && nullToAbsent
          ? const Value.absent()
          : Value(editorStateJson),
      editorStateVersion: Value(editorStateVersion),
      generatorVersion: Value(generatorVersion),
      layoutEngineVersion: Value(layoutEngineVersion),
      draftRevision: Value(draftRevision),
      generatedRevision: Value(generatedRevision),
      exportedRevision: Value(exportedRevision),
      lastGeneratedSpecJsonHash:
          lastGeneratedSpecJsonHash == null && nullToAbsent
          ? const Value.absent()
          : Value(lastGeneratedSpecJsonHash),
      previewState: Value(previewState),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastGeneratedAt: lastGeneratedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastGeneratedAt),
    );
  }

  factory TravelBookProject.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravelBookProject(
      id: serializer.fromJson<String>(json['id']),
      sourceTripId: serializer.fromJson<String?>(json['sourceTripId']),
      sourceState: serializer.fromJson<String>(json['sourceState']),
      sourceSnapshotJson: serializer.fromJson<String?>(
        json['sourceSnapshotJson'],
      ),
      title: serializer.fromJson<String>(json['title']),
      subtitle: serializer.fromJson<String?>(json['subtitle']),
      themeId: serializer.fromJson<String>(json['themeId']),
      formatId: serializer.fromJson<String>(json['formatId']),
      themeColorId: serializer.fromJson<String>(json['themeColorId']),
      coverPhotoId: serializer.fromJson<String?>(json['coverPhotoId']),
      coverStyle: serializer.fromJson<String>(json['coverStyle']),
      titleAlignment: serializer.fromJson<String>(json['titleAlignment']),
      coverTitlePosition: serializer.fromJson<String>(
        json['coverTitlePosition'],
      ),
      bookAuthor: serializer.fromJson<String?>(json['bookAuthor']),
      titlePagePhotoId: serializer.fromJson<String?>(json['titlePagePhotoId']),
      localeTag: serializer.fromJson<String>(json['localeTag']),
      mapPagesEnabled: serializer.fromJson<bool>(json['mapPagesEnabled']),
      showStepText: serializer.fromJson<bool>(json['showStepText']),
      editorStateJson: serializer.fromJson<String?>(json['editorStateJson']),
      editorStateVersion: serializer.fromJson<int>(json['editorStateVersion']),
      generatorVersion: serializer.fromJson<int>(json['generatorVersion']),
      layoutEngineVersion: serializer.fromJson<int>(
        json['layoutEngineVersion'],
      ),
      draftRevision: serializer.fromJson<int>(json['draftRevision']),
      generatedRevision: serializer.fromJson<int>(json['generatedRevision']),
      exportedRevision: serializer.fromJson<int>(json['exportedRevision']),
      lastGeneratedSpecJsonHash: serializer.fromJson<String?>(
        json['lastGeneratedSpecJsonHash'],
      ),
      previewState: serializer.fromJson<String>(json['previewState']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastGeneratedAt: serializer.fromJson<int?>(json['lastGeneratedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceTripId': serializer.toJson<String?>(sourceTripId),
      'sourceState': serializer.toJson<String>(sourceState),
      'sourceSnapshotJson': serializer.toJson<String?>(sourceSnapshotJson),
      'title': serializer.toJson<String>(title),
      'subtitle': serializer.toJson<String?>(subtitle),
      'themeId': serializer.toJson<String>(themeId),
      'formatId': serializer.toJson<String>(formatId),
      'themeColorId': serializer.toJson<String>(themeColorId),
      'coverPhotoId': serializer.toJson<String?>(coverPhotoId),
      'coverStyle': serializer.toJson<String>(coverStyle),
      'titleAlignment': serializer.toJson<String>(titleAlignment),
      'coverTitlePosition': serializer.toJson<String>(coverTitlePosition),
      'bookAuthor': serializer.toJson<String?>(bookAuthor),
      'titlePagePhotoId': serializer.toJson<String?>(titlePagePhotoId),
      'localeTag': serializer.toJson<String>(localeTag),
      'mapPagesEnabled': serializer.toJson<bool>(mapPagesEnabled),
      'showStepText': serializer.toJson<bool>(showStepText),
      'editorStateJson': serializer.toJson<String?>(editorStateJson),
      'editorStateVersion': serializer.toJson<int>(editorStateVersion),
      'generatorVersion': serializer.toJson<int>(generatorVersion),
      'layoutEngineVersion': serializer.toJson<int>(layoutEngineVersion),
      'draftRevision': serializer.toJson<int>(draftRevision),
      'generatedRevision': serializer.toJson<int>(generatedRevision),
      'exportedRevision': serializer.toJson<int>(exportedRevision),
      'lastGeneratedSpecJsonHash': serializer.toJson<String?>(
        lastGeneratedSpecJsonHash,
      ),
      'previewState': serializer.toJson<String>(previewState),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastGeneratedAt': serializer.toJson<int?>(lastGeneratedAt),
    };
  }

  TravelBookProject copyWith({
    String? id,
    Value<String?> sourceTripId = const Value.absent(),
    String? sourceState,
    Value<String?> sourceSnapshotJson = const Value.absent(),
    String? title,
    Value<String?> subtitle = const Value.absent(),
    String? themeId,
    String? formatId,
    String? themeColorId,
    Value<String?> coverPhotoId = const Value.absent(),
    String? coverStyle,
    String? titleAlignment,
    String? coverTitlePosition,
    Value<String?> bookAuthor = const Value.absent(),
    Value<String?> titlePagePhotoId = const Value.absent(),
    String? localeTag,
    bool? mapPagesEnabled,
    bool? showStepText,
    Value<String?> editorStateJson = const Value.absent(),
    int? editorStateVersion,
    int? generatorVersion,
    int? layoutEngineVersion,
    int? draftRevision,
    int? generatedRevision,
    int? exportedRevision,
    Value<String?> lastGeneratedSpecJsonHash = const Value.absent(),
    String? previewState,
    String? status,
    int? createdAt,
    int? updatedAt,
    Value<int?> lastGeneratedAt = const Value.absent(),
  }) => TravelBookProject(
    id: id ?? this.id,
    sourceTripId: sourceTripId.present ? sourceTripId.value : this.sourceTripId,
    sourceState: sourceState ?? this.sourceState,
    sourceSnapshotJson: sourceSnapshotJson.present
        ? sourceSnapshotJson.value
        : this.sourceSnapshotJson,
    title: title ?? this.title,
    subtitle: subtitle.present ? subtitle.value : this.subtitle,
    themeId: themeId ?? this.themeId,
    formatId: formatId ?? this.formatId,
    themeColorId: themeColorId ?? this.themeColorId,
    coverPhotoId: coverPhotoId.present ? coverPhotoId.value : this.coverPhotoId,
    coverStyle: coverStyle ?? this.coverStyle,
    titleAlignment: titleAlignment ?? this.titleAlignment,
    coverTitlePosition: coverTitlePosition ?? this.coverTitlePosition,
    bookAuthor: bookAuthor.present ? bookAuthor.value : this.bookAuthor,
    titlePagePhotoId: titlePagePhotoId.present
        ? titlePagePhotoId.value
        : this.titlePagePhotoId,
    localeTag: localeTag ?? this.localeTag,
    mapPagesEnabled: mapPagesEnabled ?? this.mapPagesEnabled,
    showStepText: showStepText ?? this.showStepText,
    editorStateJson: editorStateJson.present
        ? editorStateJson.value
        : this.editorStateJson,
    editorStateVersion: editorStateVersion ?? this.editorStateVersion,
    generatorVersion: generatorVersion ?? this.generatorVersion,
    layoutEngineVersion: layoutEngineVersion ?? this.layoutEngineVersion,
    draftRevision: draftRevision ?? this.draftRevision,
    generatedRevision: generatedRevision ?? this.generatedRevision,
    exportedRevision: exportedRevision ?? this.exportedRevision,
    lastGeneratedSpecJsonHash: lastGeneratedSpecJsonHash.present
        ? lastGeneratedSpecJsonHash.value
        : this.lastGeneratedSpecJsonHash,
    previewState: previewState ?? this.previewState,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastGeneratedAt: lastGeneratedAt.present
        ? lastGeneratedAt.value
        : this.lastGeneratedAt,
  );
  TravelBookProject copyWithCompanion(TravelBookProjectsCompanion data) {
    return TravelBookProject(
      id: data.id.present ? data.id.value : this.id,
      sourceTripId: data.sourceTripId.present
          ? data.sourceTripId.value
          : this.sourceTripId,
      sourceState: data.sourceState.present
          ? data.sourceState.value
          : this.sourceState,
      sourceSnapshotJson: data.sourceSnapshotJson.present
          ? data.sourceSnapshotJson.value
          : this.sourceSnapshotJson,
      title: data.title.present ? data.title.value : this.title,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      themeId: data.themeId.present ? data.themeId.value : this.themeId,
      formatId: data.formatId.present ? data.formatId.value : this.formatId,
      themeColorId: data.themeColorId.present
          ? data.themeColorId.value
          : this.themeColorId,
      coverPhotoId: data.coverPhotoId.present
          ? data.coverPhotoId.value
          : this.coverPhotoId,
      coverStyle: data.coverStyle.present
          ? data.coverStyle.value
          : this.coverStyle,
      titleAlignment: data.titleAlignment.present
          ? data.titleAlignment.value
          : this.titleAlignment,
      coverTitlePosition: data.coverTitlePosition.present
          ? data.coverTitlePosition.value
          : this.coverTitlePosition,
      bookAuthor: data.bookAuthor.present
          ? data.bookAuthor.value
          : this.bookAuthor,
      titlePagePhotoId: data.titlePagePhotoId.present
          ? data.titlePagePhotoId.value
          : this.titlePagePhotoId,
      localeTag: data.localeTag.present ? data.localeTag.value : this.localeTag,
      mapPagesEnabled: data.mapPagesEnabled.present
          ? data.mapPagesEnabled.value
          : this.mapPagesEnabled,
      showStepText: data.showStepText.present
          ? data.showStepText.value
          : this.showStepText,
      editorStateJson: data.editorStateJson.present
          ? data.editorStateJson.value
          : this.editorStateJson,
      editorStateVersion: data.editorStateVersion.present
          ? data.editorStateVersion.value
          : this.editorStateVersion,
      generatorVersion: data.generatorVersion.present
          ? data.generatorVersion.value
          : this.generatorVersion,
      layoutEngineVersion: data.layoutEngineVersion.present
          ? data.layoutEngineVersion.value
          : this.layoutEngineVersion,
      draftRevision: data.draftRevision.present
          ? data.draftRevision.value
          : this.draftRevision,
      generatedRevision: data.generatedRevision.present
          ? data.generatedRevision.value
          : this.generatedRevision,
      exportedRevision: data.exportedRevision.present
          ? data.exportedRevision.value
          : this.exportedRevision,
      lastGeneratedSpecJsonHash: data.lastGeneratedSpecJsonHash.present
          ? data.lastGeneratedSpecJsonHash.value
          : this.lastGeneratedSpecJsonHash,
      previewState: data.previewState.present
          ? data.previewState.value
          : this.previewState,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastGeneratedAt: data.lastGeneratedAt.present
          ? data.lastGeneratedAt.value
          : this.lastGeneratedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookProject(')
          ..write('id: $id, ')
          ..write('sourceTripId: $sourceTripId, ')
          ..write('sourceState: $sourceState, ')
          ..write('sourceSnapshotJson: $sourceSnapshotJson, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('themeId: $themeId, ')
          ..write('formatId: $formatId, ')
          ..write('themeColorId: $themeColorId, ')
          ..write('coverPhotoId: $coverPhotoId, ')
          ..write('coverStyle: $coverStyle, ')
          ..write('titleAlignment: $titleAlignment, ')
          ..write('coverTitlePosition: $coverTitlePosition, ')
          ..write('bookAuthor: $bookAuthor, ')
          ..write('titlePagePhotoId: $titlePagePhotoId, ')
          ..write('localeTag: $localeTag, ')
          ..write('mapPagesEnabled: $mapPagesEnabled, ')
          ..write('showStepText: $showStepText, ')
          ..write('editorStateJson: $editorStateJson, ')
          ..write('editorStateVersion: $editorStateVersion, ')
          ..write('generatorVersion: $generatorVersion, ')
          ..write('layoutEngineVersion: $layoutEngineVersion, ')
          ..write('draftRevision: $draftRevision, ')
          ..write('generatedRevision: $generatedRevision, ')
          ..write('exportedRevision: $exportedRevision, ')
          ..write('lastGeneratedSpecJsonHash: $lastGeneratedSpecJsonHash, ')
          ..write('previewState: $previewState, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastGeneratedAt: $lastGeneratedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sourceTripId,
    sourceState,
    sourceSnapshotJson,
    title,
    subtitle,
    themeId,
    formatId,
    themeColorId,
    coverPhotoId,
    coverStyle,
    titleAlignment,
    coverTitlePosition,
    bookAuthor,
    titlePagePhotoId,
    localeTag,
    mapPagesEnabled,
    showStepText,
    editorStateJson,
    editorStateVersion,
    generatorVersion,
    layoutEngineVersion,
    draftRevision,
    generatedRevision,
    exportedRevision,
    lastGeneratedSpecJsonHash,
    previewState,
    status,
    createdAt,
    updatedAt,
    lastGeneratedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravelBookProject &&
          other.id == this.id &&
          other.sourceTripId == this.sourceTripId &&
          other.sourceState == this.sourceState &&
          other.sourceSnapshotJson == this.sourceSnapshotJson &&
          other.title == this.title &&
          other.subtitle == this.subtitle &&
          other.themeId == this.themeId &&
          other.formatId == this.formatId &&
          other.themeColorId == this.themeColorId &&
          other.coverPhotoId == this.coverPhotoId &&
          other.coverStyle == this.coverStyle &&
          other.titleAlignment == this.titleAlignment &&
          other.coverTitlePosition == this.coverTitlePosition &&
          other.bookAuthor == this.bookAuthor &&
          other.titlePagePhotoId == this.titlePagePhotoId &&
          other.localeTag == this.localeTag &&
          other.mapPagesEnabled == this.mapPagesEnabled &&
          other.showStepText == this.showStepText &&
          other.editorStateJson == this.editorStateJson &&
          other.editorStateVersion == this.editorStateVersion &&
          other.generatorVersion == this.generatorVersion &&
          other.layoutEngineVersion == this.layoutEngineVersion &&
          other.draftRevision == this.draftRevision &&
          other.generatedRevision == this.generatedRevision &&
          other.exportedRevision == this.exportedRevision &&
          other.lastGeneratedSpecJsonHash == this.lastGeneratedSpecJsonHash &&
          other.previewState == this.previewState &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastGeneratedAt == this.lastGeneratedAt);
}

class TravelBookProjectsCompanion extends UpdateCompanion<TravelBookProject> {
  final Value<String> id;
  final Value<String?> sourceTripId;
  final Value<String> sourceState;
  final Value<String?> sourceSnapshotJson;
  final Value<String> title;
  final Value<String?> subtitle;
  final Value<String> themeId;
  final Value<String> formatId;
  final Value<String> themeColorId;
  final Value<String?> coverPhotoId;
  final Value<String> coverStyle;
  final Value<String> titleAlignment;
  final Value<String> coverTitlePosition;
  final Value<String?> bookAuthor;
  final Value<String?> titlePagePhotoId;
  final Value<String> localeTag;
  final Value<bool> mapPagesEnabled;
  final Value<bool> showStepText;
  final Value<String?> editorStateJson;
  final Value<int> editorStateVersion;
  final Value<int> generatorVersion;
  final Value<int> layoutEngineVersion;
  final Value<int> draftRevision;
  final Value<int> generatedRevision;
  final Value<int> exportedRevision;
  final Value<String?> lastGeneratedSpecJsonHash;
  final Value<String> previewState;
  final Value<String> status;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> lastGeneratedAt;
  final Value<int> rowid;
  const TravelBookProjectsCompanion({
    this.id = const Value.absent(),
    this.sourceTripId = const Value.absent(),
    this.sourceState = const Value.absent(),
    this.sourceSnapshotJson = const Value.absent(),
    this.title = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.themeId = const Value.absent(),
    this.formatId = const Value.absent(),
    this.themeColorId = const Value.absent(),
    this.coverPhotoId = const Value.absent(),
    this.coverStyle = const Value.absent(),
    this.titleAlignment = const Value.absent(),
    this.coverTitlePosition = const Value.absent(),
    this.bookAuthor = const Value.absent(),
    this.titlePagePhotoId = const Value.absent(),
    this.localeTag = const Value.absent(),
    this.mapPagesEnabled = const Value.absent(),
    this.showStepText = const Value.absent(),
    this.editorStateJson = const Value.absent(),
    this.editorStateVersion = const Value.absent(),
    this.generatorVersion = const Value.absent(),
    this.layoutEngineVersion = const Value.absent(),
    this.draftRevision = const Value.absent(),
    this.generatedRevision = const Value.absent(),
    this.exportedRevision = const Value.absent(),
    this.lastGeneratedSpecJsonHash = const Value.absent(),
    this.previewState = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastGeneratedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TravelBookProjectsCompanion.insert({
    required String id,
    this.sourceTripId = const Value.absent(),
    this.sourceState = const Value.absent(),
    this.sourceSnapshotJson = const Value.absent(),
    required String title,
    this.subtitle = const Value.absent(),
    required String themeId,
    this.formatId = const Value.absent(),
    this.themeColorId = const Value.absent(),
    this.coverPhotoId = const Value.absent(),
    this.coverStyle = const Value.absent(),
    this.titleAlignment = const Value.absent(),
    this.coverTitlePosition = const Value.absent(),
    this.bookAuthor = const Value.absent(),
    this.titlePagePhotoId = const Value.absent(),
    required String localeTag,
    this.mapPagesEnabled = const Value.absent(),
    this.showStepText = const Value.absent(),
    this.editorStateJson = const Value.absent(),
    this.editorStateVersion = const Value.absent(),
    this.generatorVersion = const Value.absent(),
    this.layoutEngineVersion = const Value.absent(),
    this.draftRevision = const Value.absent(),
    this.generatedRevision = const Value.absent(),
    this.exportedRevision = const Value.absent(),
    this.lastGeneratedSpecJsonHash = const Value.absent(),
    this.previewState = const Value.absent(),
    this.status = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.lastGeneratedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       themeId = Value(themeId),
       localeTag = Value(localeTag),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TravelBookProject> custom({
    Expression<String>? id,
    Expression<String>? sourceTripId,
    Expression<String>? sourceState,
    Expression<String>? sourceSnapshotJson,
    Expression<String>? title,
    Expression<String>? subtitle,
    Expression<String>? themeId,
    Expression<String>? formatId,
    Expression<String>? themeColorId,
    Expression<String>? coverPhotoId,
    Expression<String>? coverStyle,
    Expression<String>? titleAlignment,
    Expression<String>? coverTitlePosition,
    Expression<String>? bookAuthor,
    Expression<String>? titlePagePhotoId,
    Expression<String>? localeTag,
    Expression<bool>? mapPagesEnabled,
    Expression<bool>? showStepText,
    Expression<String>? editorStateJson,
    Expression<int>? editorStateVersion,
    Expression<int>? generatorVersion,
    Expression<int>? layoutEngineVersion,
    Expression<int>? draftRevision,
    Expression<int>? generatedRevision,
    Expression<int>? exportedRevision,
    Expression<String>? lastGeneratedSpecJsonHash,
    Expression<String>? previewState,
    Expression<String>? status,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? lastGeneratedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceTripId != null) 'source_trip_id': sourceTripId,
      if (sourceState != null) 'source_state': sourceState,
      if (sourceSnapshotJson != null)
        'source_snapshot_json': sourceSnapshotJson,
      if (title != null) 'title': title,
      if (subtitle != null) 'subtitle': subtitle,
      if (themeId != null) 'theme_id': themeId,
      if (formatId != null) 'format_id': formatId,
      if (themeColorId != null) 'theme_color_id': themeColorId,
      if (coverPhotoId != null) 'cover_photo_id': coverPhotoId,
      if (coverStyle != null) 'cover_style': coverStyle,
      if (titleAlignment != null) 'title_alignment': titleAlignment,
      if (coverTitlePosition != null)
        'cover_title_position': coverTitlePosition,
      if (bookAuthor != null) 'book_author': bookAuthor,
      if (titlePagePhotoId != null) 'title_page_photo_id': titlePagePhotoId,
      if (localeTag != null) 'locale_tag': localeTag,
      if (mapPagesEnabled != null) 'map_pages_enabled': mapPagesEnabled,
      if (showStepText != null) 'show_step_text': showStepText,
      if (editorStateJson != null) 'editor_state_json': editorStateJson,
      if (editorStateVersion != null)
        'editor_state_version': editorStateVersion,
      if (generatorVersion != null) 'generator_version': generatorVersion,
      if (layoutEngineVersion != null)
        'layout_engine_version': layoutEngineVersion,
      if (draftRevision != null) 'draft_revision': draftRevision,
      if (generatedRevision != null) 'generated_revision': generatedRevision,
      if (exportedRevision != null) 'exported_revision': exportedRevision,
      if (lastGeneratedSpecJsonHash != null)
        'last_generated_spec_json_hash': lastGeneratedSpecJsonHash,
      if (previewState != null) 'preview_state': previewState,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastGeneratedAt != null) 'last_generated_at': lastGeneratedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TravelBookProjectsCompanion copyWith({
    Value<String>? id,
    Value<String?>? sourceTripId,
    Value<String>? sourceState,
    Value<String?>? sourceSnapshotJson,
    Value<String>? title,
    Value<String?>? subtitle,
    Value<String>? themeId,
    Value<String>? formatId,
    Value<String>? themeColorId,
    Value<String?>? coverPhotoId,
    Value<String>? coverStyle,
    Value<String>? titleAlignment,
    Value<String>? coverTitlePosition,
    Value<String?>? bookAuthor,
    Value<String?>? titlePagePhotoId,
    Value<String>? localeTag,
    Value<bool>? mapPagesEnabled,
    Value<bool>? showStepText,
    Value<String?>? editorStateJson,
    Value<int>? editorStateVersion,
    Value<int>? generatorVersion,
    Value<int>? layoutEngineVersion,
    Value<int>? draftRevision,
    Value<int>? generatedRevision,
    Value<int>? exportedRevision,
    Value<String?>? lastGeneratedSpecJsonHash,
    Value<String>? previewState,
    Value<String>? status,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? lastGeneratedAt,
    Value<int>? rowid,
  }) {
    return TravelBookProjectsCompanion(
      id: id ?? this.id,
      sourceTripId: sourceTripId ?? this.sourceTripId,
      sourceState: sourceState ?? this.sourceState,
      sourceSnapshotJson: sourceSnapshotJson ?? this.sourceSnapshotJson,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      themeId: themeId ?? this.themeId,
      formatId: formatId ?? this.formatId,
      themeColorId: themeColorId ?? this.themeColorId,
      coverPhotoId: coverPhotoId ?? this.coverPhotoId,
      coverStyle: coverStyle ?? this.coverStyle,
      titleAlignment: titleAlignment ?? this.titleAlignment,
      coverTitlePosition: coverTitlePosition ?? this.coverTitlePosition,
      bookAuthor: bookAuthor ?? this.bookAuthor,
      titlePagePhotoId: titlePagePhotoId ?? this.titlePagePhotoId,
      localeTag: localeTag ?? this.localeTag,
      mapPagesEnabled: mapPagesEnabled ?? this.mapPagesEnabled,
      showStepText: showStepText ?? this.showStepText,
      editorStateJson: editorStateJson ?? this.editorStateJson,
      editorStateVersion: editorStateVersion ?? this.editorStateVersion,
      generatorVersion: generatorVersion ?? this.generatorVersion,
      layoutEngineVersion: layoutEngineVersion ?? this.layoutEngineVersion,
      draftRevision: draftRevision ?? this.draftRevision,
      generatedRevision: generatedRevision ?? this.generatedRevision,
      exportedRevision: exportedRevision ?? this.exportedRevision,
      lastGeneratedSpecJsonHash:
          lastGeneratedSpecJsonHash ?? this.lastGeneratedSpecJsonHash,
      previewState: previewState ?? this.previewState,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastGeneratedAt: lastGeneratedAt ?? this.lastGeneratedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceTripId.present) {
      map['source_trip_id'] = Variable<String>(sourceTripId.value);
    }
    if (sourceState.present) {
      map['source_state'] = Variable<String>(sourceState.value);
    }
    if (sourceSnapshotJson.present) {
      map['source_snapshot_json'] = Variable<String>(sourceSnapshotJson.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (themeId.present) {
      map['theme_id'] = Variable<String>(themeId.value);
    }
    if (formatId.present) {
      map['format_id'] = Variable<String>(formatId.value);
    }
    if (themeColorId.present) {
      map['theme_color_id'] = Variable<String>(themeColorId.value);
    }
    if (coverPhotoId.present) {
      map['cover_photo_id'] = Variable<String>(coverPhotoId.value);
    }
    if (coverStyle.present) {
      map['cover_style'] = Variable<String>(coverStyle.value);
    }
    if (titleAlignment.present) {
      map['title_alignment'] = Variable<String>(titleAlignment.value);
    }
    if (coverTitlePosition.present) {
      map['cover_title_position'] = Variable<String>(coverTitlePosition.value);
    }
    if (bookAuthor.present) {
      map['book_author'] = Variable<String>(bookAuthor.value);
    }
    if (titlePagePhotoId.present) {
      map['title_page_photo_id'] = Variable<String>(titlePagePhotoId.value);
    }
    if (localeTag.present) {
      map['locale_tag'] = Variable<String>(localeTag.value);
    }
    if (mapPagesEnabled.present) {
      map['map_pages_enabled'] = Variable<bool>(mapPagesEnabled.value);
    }
    if (showStepText.present) {
      map['show_step_text'] = Variable<bool>(showStepText.value);
    }
    if (editorStateJson.present) {
      map['editor_state_json'] = Variable<String>(editorStateJson.value);
    }
    if (editorStateVersion.present) {
      map['editor_state_version'] = Variable<int>(editorStateVersion.value);
    }
    if (generatorVersion.present) {
      map['generator_version'] = Variable<int>(generatorVersion.value);
    }
    if (layoutEngineVersion.present) {
      map['layout_engine_version'] = Variable<int>(layoutEngineVersion.value);
    }
    if (draftRevision.present) {
      map['draft_revision'] = Variable<int>(draftRevision.value);
    }
    if (generatedRevision.present) {
      map['generated_revision'] = Variable<int>(generatedRevision.value);
    }
    if (exportedRevision.present) {
      map['exported_revision'] = Variable<int>(exportedRevision.value);
    }
    if (lastGeneratedSpecJsonHash.present) {
      map['last_generated_spec_json_hash'] = Variable<String>(
        lastGeneratedSpecJsonHash.value,
      );
    }
    if (previewState.present) {
      map['preview_state'] = Variable<String>(previewState.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastGeneratedAt.present) {
      map['last_generated_at'] = Variable<int>(lastGeneratedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookProjectsCompanion(')
          ..write('id: $id, ')
          ..write('sourceTripId: $sourceTripId, ')
          ..write('sourceState: $sourceState, ')
          ..write('sourceSnapshotJson: $sourceSnapshotJson, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('themeId: $themeId, ')
          ..write('formatId: $formatId, ')
          ..write('themeColorId: $themeColorId, ')
          ..write('coverPhotoId: $coverPhotoId, ')
          ..write('coverStyle: $coverStyle, ')
          ..write('titleAlignment: $titleAlignment, ')
          ..write('coverTitlePosition: $coverTitlePosition, ')
          ..write('bookAuthor: $bookAuthor, ')
          ..write('titlePagePhotoId: $titlePagePhotoId, ')
          ..write('localeTag: $localeTag, ')
          ..write('mapPagesEnabled: $mapPagesEnabled, ')
          ..write('showStepText: $showStepText, ')
          ..write('editorStateJson: $editorStateJson, ')
          ..write('editorStateVersion: $editorStateVersion, ')
          ..write('generatorVersion: $generatorVersion, ')
          ..write('layoutEngineVersion: $layoutEngineVersion, ')
          ..write('draftRevision: $draftRevision, ')
          ..write('generatedRevision: $generatedRevision, ')
          ..write('exportedRevision: $exportedRevision, ')
          ..write('lastGeneratedSpecJsonHash: $lastGeneratedSpecJsonHash, ')
          ..write('previewState: $previewState, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastGeneratedAt: $lastGeneratedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravelBookMemorySelectionsTable extends TravelBookMemorySelections
    with
        TableInfo<$TravelBookMemorySelectionsTable, TravelBookMemorySelection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravelBookMemorySelectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES travel_book_projects (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _memoryIdMeta = const VerificationMeta(
    'memoryId',
  );
  @override
  late final GeneratedColumn<String> memoryId = GeneratedColumn<String>(
    'memory_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES memory_entries (id)',
    ),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isIncludedMeta = const VerificationMeta(
    'isIncluded',
  );
  @override
  late final GeneratedColumn<bool> isIncluded = GeneratedColumn<bool>(
    'is_included',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_included" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    projectId,
    memoryId,
    sortOrder,
    isIncluded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travel_book_memory_selections';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravelBookMemorySelection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('memory_id')) {
      context.handle(
        _memoryIdMeta,
        memoryId.isAcceptableOrUnknown(data['memory_id']!, _memoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memoryIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_included')) {
      context.handle(
        _isIncludedMeta,
        isIncluded.isAcceptableOrUnknown(data['is_included']!, _isIncludedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {projectId, memoryId};
  @override
  TravelBookMemorySelection map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravelBookMemorySelection(
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      memoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memory_id'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isIncluded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_included'],
      )!,
    );
  }

  @override
  $TravelBookMemorySelectionsTable createAlias(String alias) {
    return $TravelBookMemorySelectionsTable(attachedDatabase, alias);
  }
}

class TravelBookMemorySelection extends DataClass
    implements Insertable<TravelBookMemorySelection> {
  final String projectId;
  final String memoryId;
  final int sortOrder;
  final bool isIncluded;
  const TravelBookMemorySelection({
    required this.projectId,
    required this.memoryId,
    required this.sortOrder,
    required this.isIncluded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['project_id'] = Variable<String>(projectId);
    map['memory_id'] = Variable<String>(memoryId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_included'] = Variable<bool>(isIncluded);
    return map;
  }

  TravelBookMemorySelectionsCompanion toCompanion(bool nullToAbsent) {
    return TravelBookMemorySelectionsCompanion(
      projectId: Value(projectId),
      memoryId: Value(memoryId),
      sortOrder: Value(sortOrder),
      isIncluded: Value(isIncluded),
    );
  }

  factory TravelBookMemorySelection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravelBookMemorySelection(
      projectId: serializer.fromJson<String>(json['projectId']),
      memoryId: serializer.fromJson<String>(json['memoryId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isIncluded: serializer.fromJson<bool>(json['isIncluded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'projectId': serializer.toJson<String>(projectId),
      'memoryId': serializer.toJson<String>(memoryId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isIncluded': serializer.toJson<bool>(isIncluded),
    };
  }

  TravelBookMemorySelection copyWith({
    String? projectId,
    String? memoryId,
    int? sortOrder,
    bool? isIncluded,
  }) => TravelBookMemorySelection(
    projectId: projectId ?? this.projectId,
    memoryId: memoryId ?? this.memoryId,
    sortOrder: sortOrder ?? this.sortOrder,
    isIncluded: isIncluded ?? this.isIncluded,
  );
  TravelBookMemorySelection copyWithCompanion(
    TravelBookMemorySelectionsCompanion data,
  ) {
    return TravelBookMemorySelection(
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      memoryId: data.memoryId.present ? data.memoryId.value : this.memoryId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isIncluded: data.isIncluded.present
          ? data.isIncluded.value
          : this.isIncluded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookMemorySelection(')
          ..write('projectId: $projectId, ')
          ..write('memoryId: $memoryId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isIncluded: $isIncluded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(projectId, memoryId, sortOrder, isIncluded);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravelBookMemorySelection &&
          other.projectId == this.projectId &&
          other.memoryId == this.memoryId &&
          other.sortOrder == this.sortOrder &&
          other.isIncluded == this.isIncluded);
}

class TravelBookMemorySelectionsCompanion
    extends UpdateCompanion<TravelBookMemorySelection> {
  final Value<String> projectId;
  final Value<String> memoryId;
  final Value<int> sortOrder;
  final Value<bool> isIncluded;
  final Value<int> rowid;
  const TravelBookMemorySelectionsCompanion({
    this.projectId = const Value.absent(),
    this.memoryId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isIncluded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TravelBookMemorySelectionsCompanion.insert({
    required String projectId,
    required String memoryId,
    required int sortOrder,
    this.isIncluded = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : projectId = Value(projectId),
       memoryId = Value(memoryId),
       sortOrder = Value(sortOrder);
  static Insertable<TravelBookMemorySelection> custom({
    Expression<String>? projectId,
    Expression<String>? memoryId,
    Expression<int>? sortOrder,
    Expression<bool>? isIncluded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (projectId != null) 'project_id': projectId,
      if (memoryId != null) 'memory_id': memoryId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isIncluded != null) 'is_included': isIncluded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TravelBookMemorySelectionsCompanion copyWith({
    Value<String>? projectId,
    Value<String>? memoryId,
    Value<int>? sortOrder,
    Value<bool>? isIncluded,
    Value<int>? rowid,
  }) {
    return TravelBookMemorySelectionsCompanion(
      projectId: projectId ?? this.projectId,
      memoryId: memoryId ?? this.memoryId,
      sortOrder: sortOrder ?? this.sortOrder,
      isIncluded: isIncluded ?? this.isIncluded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (memoryId.present) {
      map['memory_id'] = Variable<String>(memoryId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isIncluded.present) {
      map['is_included'] = Variable<bool>(isIncluded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookMemorySelectionsCompanion(')
          ..write('projectId: $projectId, ')
          ..write('memoryId: $memoryId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isIncluded: $isIncluded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravelBookPagesTable extends TravelBookPages
    with TableInfo<$TravelBookPagesTable, TravelBookPage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravelBookPagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES travel_book_projects (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageNumberMeta = const VerificationMeta(
    'pageNumber',
  );
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
    'page_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageKindMeta = const VerificationMeta(
    'pageKind',
  );
  @override
  late final GeneratedColumn<String> pageKind = GeneratedColumn<String>(
    'page_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memoryIdMeta = const VerificationMeta(
    'memoryId',
  );
  @override
  late final GeneratedColumn<String> memoryId = GeneratedColumn<String>(
    'memory_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES memory_entries (id)',
    ),
  );
  static const VerificationMeta _isManualMeta = const VerificationMeta(
    'isManual',
  );
  @override
  late final GeneratedColumn<bool> isManual = GeneratedColumn<bool>(
    'is_manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_manual" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _specJsonMeta = const VerificationMeta(
    'specJson',
  );
  @override
  late final GeneratedColumn<String> specJson = GeneratedColumn<String>(
    'spec_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    projectId,
    pageNumber,
    pageKind,
    templateId,
    memoryId,
    isManual,
    specJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travel_book_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravelBookPage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
        _pageNumberMeta,
        pageNumber.isAcceptableOrUnknown(data['page_number']!, _pageNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('page_kind')) {
      context.handle(
        _pageKindMeta,
        pageKind.isAcceptableOrUnknown(data['page_kind']!, _pageKindMeta),
      );
    } else if (isInserting) {
      context.missing(_pageKindMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('memory_id')) {
      context.handle(
        _memoryIdMeta,
        memoryId.isAcceptableOrUnknown(data['memory_id']!, _memoryIdMeta),
      );
    }
    if (data.containsKey('is_manual')) {
      context.handle(
        _isManualMeta,
        isManual.isAcceptableOrUnknown(data['is_manual']!, _isManualMeta),
      );
    }
    if (data.containsKey('spec_json')) {
      context.handle(
        _specJsonMeta,
        specJson.isAcceptableOrUnknown(data['spec_json']!, _specJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_specJsonMeta);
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
  TravelBookPage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravelBookPage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      pageNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_number'],
      )!,
      pageKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_kind'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      memoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memory_id'],
      ),
      isManual: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_manual'],
      )!,
      specJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spec_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TravelBookPagesTable createAlias(String alias) {
    return $TravelBookPagesTable(attachedDatabase, alias);
  }
}

class TravelBookPage extends DataClass implements Insertable<TravelBookPage> {
  final String id;
  final String projectId;
  final int pageNumber;
  final String pageKind;
  final String templateId;
  final String? memoryId;
  final bool isManual;
  final String specJson;
  final int createdAt;
  final int updatedAt;
  const TravelBookPage({
    required this.id,
    required this.projectId,
    required this.pageNumber,
    required this.pageKind,
    required this.templateId,
    this.memoryId,
    required this.isManual,
    required this.specJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['project_id'] = Variable<String>(projectId);
    map['page_number'] = Variable<int>(pageNumber);
    map['page_kind'] = Variable<String>(pageKind);
    map['template_id'] = Variable<String>(templateId);
    if (!nullToAbsent || memoryId != null) {
      map['memory_id'] = Variable<String>(memoryId);
    }
    map['is_manual'] = Variable<bool>(isManual);
    map['spec_json'] = Variable<String>(specJson);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TravelBookPagesCompanion toCompanion(bool nullToAbsent) {
    return TravelBookPagesCompanion(
      id: Value(id),
      projectId: Value(projectId),
      pageNumber: Value(pageNumber),
      pageKind: Value(pageKind),
      templateId: Value(templateId),
      memoryId: memoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(memoryId),
      isManual: Value(isManual),
      specJson: Value(specJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TravelBookPage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravelBookPage(
      id: serializer.fromJson<String>(json['id']),
      projectId: serializer.fromJson<String>(json['projectId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      pageKind: serializer.fromJson<String>(json['pageKind']),
      templateId: serializer.fromJson<String>(json['templateId']),
      memoryId: serializer.fromJson<String?>(json['memoryId']),
      isManual: serializer.fromJson<bool>(json['isManual']),
      specJson: serializer.fromJson<String>(json['specJson']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'projectId': serializer.toJson<String>(projectId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'pageKind': serializer.toJson<String>(pageKind),
      'templateId': serializer.toJson<String>(templateId),
      'memoryId': serializer.toJson<String?>(memoryId),
      'isManual': serializer.toJson<bool>(isManual),
      'specJson': serializer.toJson<String>(specJson),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TravelBookPage copyWith({
    String? id,
    String? projectId,
    int? pageNumber,
    String? pageKind,
    String? templateId,
    Value<String?> memoryId = const Value.absent(),
    bool? isManual,
    String? specJson,
    int? createdAt,
    int? updatedAt,
  }) => TravelBookPage(
    id: id ?? this.id,
    projectId: projectId ?? this.projectId,
    pageNumber: pageNumber ?? this.pageNumber,
    pageKind: pageKind ?? this.pageKind,
    templateId: templateId ?? this.templateId,
    memoryId: memoryId.present ? memoryId.value : this.memoryId,
    isManual: isManual ?? this.isManual,
    specJson: specJson ?? this.specJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TravelBookPage copyWithCompanion(TravelBookPagesCompanion data) {
    return TravelBookPage(
      id: data.id.present ? data.id.value : this.id,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      pageNumber: data.pageNumber.present
          ? data.pageNumber.value
          : this.pageNumber,
      pageKind: data.pageKind.present ? data.pageKind.value : this.pageKind,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      memoryId: data.memoryId.present ? data.memoryId.value : this.memoryId,
      isManual: data.isManual.present ? data.isManual.value : this.isManual,
      specJson: data.specJson.present ? data.specJson.value : this.specJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookPage(')
          ..write('id: $id, ')
          ..write('projectId: $projectId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('pageKind: $pageKind, ')
          ..write('templateId: $templateId, ')
          ..write('memoryId: $memoryId, ')
          ..write('isManual: $isManual, ')
          ..write('specJson: $specJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    projectId,
    pageNumber,
    pageKind,
    templateId,
    memoryId,
    isManual,
    specJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravelBookPage &&
          other.id == this.id &&
          other.projectId == this.projectId &&
          other.pageNumber == this.pageNumber &&
          other.pageKind == this.pageKind &&
          other.templateId == this.templateId &&
          other.memoryId == this.memoryId &&
          other.isManual == this.isManual &&
          other.specJson == this.specJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TravelBookPagesCompanion extends UpdateCompanion<TravelBookPage> {
  final Value<String> id;
  final Value<String> projectId;
  final Value<int> pageNumber;
  final Value<String> pageKind;
  final Value<String> templateId;
  final Value<String?> memoryId;
  final Value<bool> isManual;
  final Value<String> specJson;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TravelBookPagesCompanion({
    this.id = const Value.absent(),
    this.projectId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.pageKind = const Value.absent(),
    this.templateId = const Value.absent(),
    this.memoryId = const Value.absent(),
    this.isManual = const Value.absent(),
    this.specJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TravelBookPagesCompanion.insert({
    required String id,
    required String projectId,
    required int pageNumber,
    required String pageKind,
    required String templateId,
    this.memoryId = const Value.absent(),
    this.isManual = const Value.absent(),
    required String specJson,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       projectId = Value(projectId),
       pageNumber = Value(pageNumber),
       pageKind = Value(pageKind),
       templateId = Value(templateId),
       specJson = Value(specJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TravelBookPage> custom({
    Expression<String>? id,
    Expression<String>? projectId,
    Expression<int>? pageNumber,
    Expression<String>? pageKind,
    Expression<String>? templateId,
    Expression<String>? memoryId,
    Expression<bool>? isManual,
    Expression<String>? specJson,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (projectId != null) 'project_id': projectId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (pageKind != null) 'page_kind': pageKind,
      if (templateId != null) 'template_id': templateId,
      if (memoryId != null) 'memory_id': memoryId,
      if (isManual != null) 'is_manual': isManual,
      if (specJson != null) 'spec_json': specJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TravelBookPagesCompanion copyWith({
    Value<String>? id,
    Value<String>? projectId,
    Value<int>? pageNumber,
    Value<String>? pageKind,
    Value<String>? templateId,
    Value<String?>? memoryId,
    Value<bool>? isManual,
    Value<String>? specJson,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TravelBookPagesCompanion(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      pageNumber: pageNumber ?? this.pageNumber,
      pageKind: pageKind ?? this.pageKind,
      templateId: templateId ?? this.templateId,
      memoryId: memoryId ?? this.memoryId,
      isManual: isManual ?? this.isManual,
      specJson: specJson ?? this.specJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (pageKind.present) {
      map['page_kind'] = Variable<String>(pageKind.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (memoryId.present) {
      map['memory_id'] = Variable<String>(memoryId.value);
    }
    if (isManual.present) {
      map['is_manual'] = Variable<bool>(isManual.value);
    }
    if (specJson.present) {
      map['spec_json'] = Variable<String>(specJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookPagesCompanion(')
          ..write('id: $id, ')
          ..write('projectId: $projectId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('pageKind: $pageKind, ')
          ..write('templateId: $templateId, ')
          ..write('memoryId: $memoryId, ')
          ..write('isManual: $isManual, ')
          ..write('specJson: $specJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravelBookPhotoMetricsTable extends TravelBookPhotoMetrics
    with TableInfo<$TravelBookPhotoMetricsTable, TravelBookPhotoMetric> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravelBookPhotoMetricsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _photoIdMeta = const VerificationMeta(
    'photoId',
  );
  @override
  late final GeneratedColumn<String> photoId = GeneratedColumn<String>(
    'photo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES photos (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _orientationMeta = const VerificationMeta(
    'orientation',
  );
  @override
  late final GeneratedColumn<String> orientation = GeneratedColumn<String>(
    'orientation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dominantColorHexMeta = const VerificationMeta(
    'dominantColorHex',
  );
  @override
  late final GeneratedColumn<String> dominantColorHex = GeneratedColumn<String>(
    'dominant_color_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    photoId,
    width,
    height,
    orientation,
    dominantColorHex,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travel_book_photo_metrics';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravelBookPhotoMetric> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('photo_id')) {
      context.handle(
        _photoIdMeta,
        photoId.isAcceptableOrUnknown(data['photo_id']!, _photoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_photoIdMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('orientation')) {
      context.handle(
        _orientationMeta,
        orientation.isAcceptableOrUnknown(
          data['orientation']!,
          _orientationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orientationMeta);
    }
    if (data.containsKey('dominant_color_hex')) {
      context.handle(
        _dominantColorHexMeta,
        dominantColorHex.isAcceptableOrUnknown(
          data['dominant_color_hex']!,
          _dominantColorHexMeta,
        ),
      );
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
  Set<GeneratedColumn> get $primaryKey => {photoId};
  @override
  TravelBookPhotoMetric map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravelBookPhotoMetric(
      photoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_id'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      orientation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orientation'],
      )!,
      dominantColorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dominant_color_hex'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TravelBookPhotoMetricsTable createAlias(String alias) {
    return $TravelBookPhotoMetricsTable(attachedDatabase, alias);
  }
}

class TravelBookPhotoMetric extends DataClass
    implements Insertable<TravelBookPhotoMetric> {
  final String photoId;
  final int width;
  final int height;
  final String orientation;
  final String? dominantColorHex;
  final int updatedAt;
  const TravelBookPhotoMetric({
    required this.photoId,
    required this.width,
    required this.height,
    required this.orientation,
    this.dominantColorHex,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['photo_id'] = Variable<String>(photoId);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    map['orientation'] = Variable<String>(orientation);
    if (!nullToAbsent || dominantColorHex != null) {
      map['dominant_color_hex'] = Variable<String>(dominantColorHex);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TravelBookPhotoMetricsCompanion toCompanion(bool nullToAbsent) {
    return TravelBookPhotoMetricsCompanion(
      photoId: Value(photoId),
      width: Value(width),
      height: Value(height),
      orientation: Value(orientation),
      dominantColorHex: dominantColorHex == null && nullToAbsent
          ? const Value.absent()
          : Value(dominantColorHex),
      updatedAt: Value(updatedAt),
    );
  }

  factory TravelBookPhotoMetric.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravelBookPhotoMetric(
      photoId: serializer.fromJson<String>(json['photoId']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      orientation: serializer.fromJson<String>(json['orientation']),
      dominantColorHex: serializer.fromJson<String?>(json['dominantColorHex']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'photoId': serializer.toJson<String>(photoId),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'orientation': serializer.toJson<String>(orientation),
      'dominantColorHex': serializer.toJson<String?>(dominantColorHex),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TravelBookPhotoMetric copyWith({
    String? photoId,
    int? width,
    int? height,
    String? orientation,
    Value<String?> dominantColorHex = const Value.absent(),
    int? updatedAt,
  }) => TravelBookPhotoMetric(
    photoId: photoId ?? this.photoId,
    width: width ?? this.width,
    height: height ?? this.height,
    orientation: orientation ?? this.orientation,
    dominantColorHex: dominantColorHex.present
        ? dominantColorHex.value
        : this.dominantColorHex,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TravelBookPhotoMetric copyWithCompanion(
    TravelBookPhotoMetricsCompanion data,
  ) {
    return TravelBookPhotoMetric(
      photoId: data.photoId.present ? data.photoId.value : this.photoId,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      orientation: data.orientation.present
          ? data.orientation.value
          : this.orientation,
      dominantColorHex: data.dominantColorHex.present
          ? data.dominantColorHex.value
          : this.dominantColorHex,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookPhotoMetric(')
          ..write('photoId: $photoId, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('orientation: $orientation, ')
          ..write('dominantColorHex: $dominantColorHex, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    photoId,
    width,
    height,
    orientation,
    dominantColorHex,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravelBookPhotoMetric &&
          other.photoId == this.photoId &&
          other.width == this.width &&
          other.height == this.height &&
          other.orientation == this.orientation &&
          other.dominantColorHex == this.dominantColorHex &&
          other.updatedAt == this.updatedAt);
}

class TravelBookPhotoMetricsCompanion
    extends UpdateCompanion<TravelBookPhotoMetric> {
  final Value<String> photoId;
  final Value<int> width;
  final Value<int> height;
  final Value<String> orientation;
  final Value<String?> dominantColorHex;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TravelBookPhotoMetricsCompanion({
    this.photoId = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.orientation = const Value.absent(),
    this.dominantColorHex = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TravelBookPhotoMetricsCompanion.insert({
    required String photoId,
    required int width,
    required int height,
    required String orientation,
    this.dominantColorHex = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : photoId = Value(photoId),
       width = Value(width),
       height = Value(height),
       orientation = Value(orientation),
       updatedAt = Value(updatedAt);
  static Insertable<TravelBookPhotoMetric> custom({
    Expression<String>? photoId,
    Expression<int>? width,
    Expression<int>? height,
    Expression<String>? orientation,
    Expression<String>? dominantColorHex,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (photoId != null) 'photo_id': photoId,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (orientation != null) 'orientation': orientation,
      if (dominantColorHex != null) 'dominant_color_hex': dominantColorHex,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TravelBookPhotoMetricsCompanion copyWith({
    Value<String>? photoId,
    Value<int>? width,
    Value<int>? height,
    Value<String>? orientation,
    Value<String?>? dominantColorHex,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TravelBookPhotoMetricsCompanion(
      photoId: photoId ?? this.photoId,
      width: width ?? this.width,
      height: height ?? this.height,
      orientation: orientation ?? this.orientation,
      dominantColorHex: dominantColorHex ?? this.dominantColorHex,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (photoId.present) {
      map['photo_id'] = Variable<String>(photoId.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (orientation.present) {
      map['orientation'] = Variable<String>(orientation.value);
    }
    if (dominantColorHex.present) {
      map['dominant_color_hex'] = Variable<String>(dominantColorHex.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravelBookPhotoMetricsCompanion(')
          ..write('photoId: $photoId, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('orientation: $orientation, ')
          ..write('dominantColorHex: $dominantColorHex, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OfflineCityRegionsTable extends OfflineCityRegions
    with TableInfo<$OfflineCityRegionsTable, OfflineCityRegion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OfflineCityRegionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _logicalRegionIdMeta = const VerificationMeta(
    'logicalRegionId',
  );
  @override
  late final GeneratedColumn<String> logicalRegionId = GeneratedColumn<String>(
    'logical_region_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destinationIdMeta = const VerificationMeta(
    'destinationId',
  );
  @override
  late final GeneratedColumn<String> destinationId = GeneratedColumn<String>(
    'city_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destinationNameMeta = const VerificationMeta(
    'destinationName',
  );
  @override
  late final GeneratedColumn<String> destinationName = GeneratedColumn<String>(
    'city_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _southMeta = const VerificationMeta('south');
  @override
  late final GeneratedColumn<double> south = GeneratedColumn<double>(
    'south',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _westMeta = const VerificationMeta('west');
  @override
  late final GeneratedColumn<double> west = GeneratedColumn<double>(
    'west',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _northMeta = const VerificationMeta('north');
  @override
  late final GeneratedColumn<double> north = GeneratedColumn<double>(
    'north',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _eastMeta = const VerificationMeta('east');
  @override
  late final GeneratedColumn<double> east = GeneratedColumn<double>(
    'east',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _boundsJsonMeta = const VerificationMeta(
    'boundsJson',
  );
  @override
  late final GeneratedColumn<String> boundsJson = GeneratedColumn<String>(
    'bounds_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _boundsHashMeta = const VerificationMeta(
    'boundsHash',
  );
  @override
  late final GeneratedColumn<String> boundsHash = GeneratedColumn<String>(
    'bounds_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minZoomMeta = const VerificationMeta(
    'minZoom',
  );
  @override
  late final GeneratedColumn<double> minZoom = GeneratedColumn<double>(
    'min_zoom',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxZoomMeta = const VerificationMeta(
    'maxZoom',
  );
  @override
  late final GeneratedColumn<double> maxZoom = GeneratedColumn<double>(
    'max_zoom',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lightNativeRegionIdMeta =
      const VerificationMeta('lightNativeRegionId');
  @override
  late final GeneratedColumn<int> lightNativeRegionId = GeneratedColumn<int>(
    'light_native_region_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _darkNativeRegionIdMeta =
      const VerificationMeta('darkNativeRegionId');
  @override
  late final GeneratedColumn<int> darkNativeRegionId = GeneratedColumn<int>(
    'dark_native_region_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('notDownloaded'),
  );
  static const VerificationMeta _estimatedMinBytesMeta = const VerificationMeta(
    'estimatedMinBytes',
  );
  @override
  late final GeneratedColumn<int> estimatedMinBytes = GeneratedColumn<int>(
    'estimated_min_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _estimatedMaxBytesMeta = const VerificationMeta(
    'estimatedMaxBytes',
  );
  @override
  late final GeneratedColumn<int> estimatedMaxBytes = GeneratedColumn<int>(
    'estimated_max_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualBytesMeta = const VerificationMeta(
    'actualBytes',
  );
  @override
  late final GeneratedColumn<int> actualBytes = GeneratedColumn<int>(
    'actual_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _tileCountMeta = const VerificationMeta(
    'tileCount',
  );
  @override
  late final GeneratedColumn<int> tileCount = GeneratedColumn<int>(
    'tile_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerVersionMeta = const VerificationMeta(
    'providerVersion',
  );
  @override
  late final GeneratedColumn<String> providerVersion = GeneratedColumn<String>(
    'provider_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lightStyleVersionMeta = const VerificationMeta(
    'lightStyleVersion',
  );
  @override
  late final GeneratedColumn<String> lightStyleVersion =
      GeneratedColumn<String>(
        'light_style_version',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _darkStyleVersionMeta = const VerificationMeta(
    'darkStyleVersion',
  );
  @override
  late final GeneratedColumn<String> darkStyleVersion = GeneratedColumn<String>(
    'dark_style_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastValidatedAtMeta = const VerificationMeta(
    'lastValidatedAt',
  );
  @override
  late final GeneratedColumn<int> lastValidatedAt = GeneratedColumn<int>(
    'last_validated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failureCodeMeta = const VerificationMeta(
    'failureCode',
  );
  @override
  late final GeneratedColumn<String> failureCode = GeneratedColumn<String>(
    'failure_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeThemeMeta = const VerificationMeta(
    'activeTheme',
  );
  @override
  late final GeneratedColumn<String> activeTheme = GeneratedColumn<String>(
    'active_theme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _themeSelectionMeta = const VerificationMeta(
    'themeSelection',
  );
  @override
  late final GeneratedColumn<String> themeSelection = GeneratedColumn<String>(
    'theme_selection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('both'),
  );
  static const VerificationMeta _includeIdeographsMeta = const VerificationMeta(
    'includeIdeographs',
  );
  @override
  late final GeneratedColumn<bool> includeIdeographs = GeneratedColumn<bool>(
    'include_ideographs',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include_ideographs" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    logicalRegionId,
    destinationId,
    destinationName,
    south,
    west,
    north,
    east,
    boundsJson,
    boundsHash,
    minZoom,
    maxZoom,
    lightNativeRegionId,
    darkNativeRegionId,
    state,
    estimatedMinBytes,
    estimatedMaxBytes,
    actualBytes,
    tileCount,
    provider,
    providerVersion,
    lightStyleVersion,
    darkStyleVersion,
    createdAt,
    updatedAt,
    completedAt,
    lastValidatedAt,
    failureCode,
    activeTheme,
    themeSelection,
    includeIdeographs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'offline_city_regions';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfflineCityRegion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('logical_region_id')) {
      context.handle(
        _logicalRegionIdMeta,
        logicalRegionId.isAcceptableOrUnknown(
          data['logical_region_id']!,
          _logicalRegionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_logicalRegionIdMeta);
    }
    if (data.containsKey('city_id')) {
      context.handle(
        _destinationIdMeta,
        destinationId.isAcceptableOrUnknown(
          data['city_id']!,
          _destinationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationIdMeta);
    }
    if (data.containsKey('city_name')) {
      context.handle(
        _destinationNameMeta,
        destinationName.isAcceptableOrUnknown(
          data['city_name']!,
          _destinationNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationNameMeta);
    }
    if (data.containsKey('south')) {
      context.handle(
        _southMeta,
        south.isAcceptableOrUnknown(data['south']!, _southMeta),
      );
    }
    if (data.containsKey('west')) {
      context.handle(
        _westMeta,
        west.isAcceptableOrUnknown(data['west']!, _westMeta),
      );
    }
    if (data.containsKey('north')) {
      context.handle(
        _northMeta,
        north.isAcceptableOrUnknown(data['north']!, _northMeta),
      );
    }
    if (data.containsKey('east')) {
      context.handle(
        _eastMeta,
        east.isAcceptableOrUnknown(data['east']!, _eastMeta),
      );
    }
    if (data.containsKey('bounds_json')) {
      context.handle(
        _boundsJsonMeta,
        boundsJson.isAcceptableOrUnknown(data['bounds_json']!, _boundsJsonMeta),
      );
    }
    if (data.containsKey('bounds_hash')) {
      context.handle(
        _boundsHashMeta,
        boundsHash.isAcceptableOrUnknown(data['bounds_hash']!, _boundsHashMeta),
      );
    } else if (isInserting) {
      context.missing(_boundsHashMeta);
    }
    if (data.containsKey('min_zoom')) {
      context.handle(
        _minZoomMeta,
        minZoom.isAcceptableOrUnknown(data['min_zoom']!, _minZoomMeta),
      );
    } else if (isInserting) {
      context.missing(_minZoomMeta);
    }
    if (data.containsKey('max_zoom')) {
      context.handle(
        _maxZoomMeta,
        maxZoom.isAcceptableOrUnknown(data['max_zoom']!, _maxZoomMeta),
      );
    } else if (isInserting) {
      context.missing(_maxZoomMeta);
    }
    if (data.containsKey('light_native_region_id')) {
      context.handle(
        _lightNativeRegionIdMeta,
        lightNativeRegionId.isAcceptableOrUnknown(
          data['light_native_region_id']!,
          _lightNativeRegionIdMeta,
        ),
      );
    }
    if (data.containsKey('dark_native_region_id')) {
      context.handle(
        _darkNativeRegionIdMeta,
        darkNativeRegionId.isAcceptableOrUnknown(
          data['dark_native_region_id']!,
          _darkNativeRegionIdMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('estimated_min_bytes')) {
      context.handle(
        _estimatedMinBytesMeta,
        estimatedMinBytes.isAcceptableOrUnknown(
          data['estimated_min_bytes']!,
          _estimatedMinBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estimatedMinBytesMeta);
    }
    if (data.containsKey('estimated_max_bytes')) {
      context.handle(
        _estimatedMaxBytesMeta,
        estimatedMaxBytes.isAcceptableOrUnknown(
          data['estimated_max_bytes']!,
          _estimatedMaxBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estimatedMaxBytesMeta);
    }
    if (data.containsKey('actual_bytes')) {
      context.handle(
        _actualBytesMeta,
        actualBytes.isAcceptableOrUnknown(
          data['actual_bytes']!,
          _actualBytesMeta,
        ),
      );
    }
    if (data.containsKey('tile_count')) {
      context.handle(
        _tileCountMeta,
        tileCount.isAcceptableOrUnknown(data['tile_count']!, _tileCountMeta),
      );
    } else if (isInserting) {
      context.missing(_tileCountMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    if (data.containsKey('provider_version')) {
      context.handle(
        _providerVersionMeta,
        providerVersion.isAcceptableOrUnknown(
          data['provider_version']!,
          _providerVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerVersionMeta);
    }
    if (data.containsKey('light_style_version')) {
      context.handle(
        _lightStyleVersionMeta,
        lightStyleVersion.isAcceptableOrUnknown(
          data['light_style_version']!,
          _lightStyleVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lightStyleVersionMeta);
    }
    if (data.containsKey('dark_style_version')) {
      context.handle(
        _darkStyleVersionMeta,
        darkStyleVersion.isAcceptableOrUnknown(
          data['dark_style_version']!,
          _darkStyleVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_darkStyleVersionMeta);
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
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_validated_at')) {
      context.handle(
        _lastValidatedAtMeta,
        lastValidatedAt.isAcceptableOrUnknown(
          data['last_validated_at']!,
          _lastValidatedAtMeta,
        ),
      );
    }
    if (data.containsKey('failure_code')) {
      context.handle(
        _failureCodeMeta,
        failureCode.isAcceptableOrUnknown(
          data['failure_code']!,
          _failureCodeMeta,
        ),
      );
    }
    if (data.containsKey('active_theme')) {
      context.handle(
        _activeThemeMeta,
        activeTheme.isAcceptableOrUnknown(
          data['active_theme']!,
          _activeThemeMeta,
        ),
      );
    }
    if (data.containsKey('theme_selection')) {
      context.handle(
        _themeSelectionMeta,
        themeSelection.isAcceptableOrUnknown(
          data['theme_selection']!,
          _themeSelectionMeta,
        ),
      );
    }
    if (data.containsKey('include_ideographs')) {
      context.handle(
        _includeIdeographsMeta,
        includeIdeographs.isAcceptableOrUnknown(
          data['include_ideographs']!,
          _includeIdeographsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {logicalRegionId};
  @override
  OfflineCityRegion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfflineCityRegion(
      logicalRegionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logical_region_id'],
      )!,
      destinationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_id'],
      )!,
      destinationName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_name'],
      )!,
      south: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}south'],
      )!,
      west: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}west'],
      )!,
      north: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}north'],
      )!,
      east: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}east'],
      )!,
      boundsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bounds_json'],
      )!,
      boundsHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bounds_hash'],
      )!,
      minZoom: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min_zoom'],
      )!,
      maxZoom: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_zoom'],
      )!,
      lightNativeRegionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}light_native_region_id'],
      ),
      darkNativeRegionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dark_native_region_id'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      estimatedMinBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_min_bytes'],
      )!,
      estimatedMaxBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_max_bytes'],
      )!,
      actualBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_bytes'],
      )!,
      tileCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tile_count'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
      providerVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_version'],
      )!,
      lightStyleVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}light_style_version'],
      )!,
      darkStyleVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dark_style_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at'],
      ),
      lastValidatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_validated_at'],
      ),
      failureCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure_code'],
      ),
      activeTheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_theme'],
      )!,
      themeSelection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_selection'],
      )!,
      includeIdeographs: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include_ideographs'],
      )!,
    );
  }

  @override
  $OfflineCityRegionsTable createAlias(String alias) {
    return $OfflineCityRegionsTable(attachedDatabase, alias);
  }
}

class OfflineCityRegion extends DataClass
    implements Insertable<OfflineCityRegion> {
  final String logicalRegionId;
  final String destinationId;
  final String destinationName;
  final double south;
  final double west;
  final double north;
  final double east;
  final String boundsJson;
  final String boundsHash;
  final double minZoom;
  final double maxZoom;
  final int? lightNativeRegionId;
  final int? darkNativeRegionId;
  final String state;
  final int estimatedMinBytes;
  final int estimatedMaxBytes;
  final int actualBytes;
  final int tileCount;
  final String provider;
  final String providerVersion;
  final String lightStyleVersion;
  final String darkStyleVersion;
  final int createdAt;
  final int updatedAt;
  final int? completedAt;
  final int? lastValidatedAt;
  final String? failureCode;
  final String activeTheme;
  final String themeSelection;
  final bool includeIdeographs;
  const OfflineCityRegion({
    required this.logicalRegionId,
    required this.destinationId,
    required this.destinationName,
    required this.south,
    required this.west,
    required this.north,
    required this.east,
    required this.boundsJson,
    required this.boundsHash,
    required this.minZoom,
    required this.maxZoom,
    this.lightNativeRegionId,
    this.darkNativeRegionId,
    required this.state,
    required this.estimatedMinBytes,
    required this.estimatedMaxBytes,
    required this.actualBytes,
    required this.tileCount,
    required this.provider,
    required this.providerVersion,
    required this.lightStyleVersion,
    required this.darkStyleVersion,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.lastValidatedAt,
    this.failureCode,
    required this.activeTheme,
    required this.themeSelection,
    required this.includeIdeographs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['logical_region_id'] = Variable<String>(logicalRegionId);
    map['city_id'] = Variable<String>(destinationId);
    map['city_name'] = Variable<String>(destinationName);
    map['south'] = Variable<double>(south);
    map['west'] = Variable<double>(west);
    map['north'] = Variable<double>(north);
    map['east'] = Variable<double>(east);
    map['bounds_json'] = Variable<String>(boundsJson);
    map['bounds_hash'] = Variable<String>(boundsHash);
    map['min_zoom'] = Variable<double>(minZoom);
    map['max_zoom'] = Variable<double>(maxZoom);
    if (!nullToAbsent || lightNativeRegionId != null) {
      map['light_native_region_id'] = Variable<int>(lightNativeRegionId);
    }
    if (!nullToAbsent || darkNativeRegionId != null) {
      map['dark_native_region_id'] = Variable<int>(darkNativeRegionId);
    }
    map['state'] = Variable<String>(state);
    map['estimated_min_bytes'] = Variable<int>(estimatedMinBytes);
    map['estimated_max_bytes'] = Variable<int>(estimatedMaxBytes);
    map['actual_bytes'] = Variable<int>(actualBytes);
    map['tile_count'] = Variable<int>(tileCount);
    map['provider'] = Variable<String>(provider);
    map['provider_version'] = Variable<String>(providerVersion);
    map['light_style_version'] = Variable<String>(lightStyleVersion);
    map['dark_style_version'] = Variable<String>(darkStyleVersion);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    if (!nullToAbsent || lastValidatedAt != null) {
      map['last_validated_at'] = Variable<int>(lastValidatedAt);
    }
    if (!nullToAbsent || failureCode != null) {
      map['failure_code'] = Variable<String>(failureCode);
    }
    map['active_theme'] = Variable<String>(activeTheme);
    map['theme_selection'] = Variable<String>(themeSelection);
    map['include_ideographs'] = Variable<bool>(includeIdeographs);
    return map;
  }

  OfflineCityRegionsCompanion toCompanion(bool nullToAbsent) {
    return OfflineCityRegionsCompanion(
      logicalRegionId: Value(logicalRegionId),
      destinationId: Value(destinationId),
      destinationName: Value(destinationName),
      south: Value(south),
      west: Value(west),
      north: Value(north),
      east: Value(east),
      boundsJson: Value(boundsJson),
      boundsHash: Value(boundsHash),
      minZoom: Value(minZoom),
      maxZoom: Value(maxZoom),
      lightNativeRegionId: lightNativeRegionId == null && nullToAbsent
          ? const Value.absent()
          : Value(lightNativeRegionId),
      darkNativeRegionId: darkNativeRegionId == null && nullToAbsent
          ? const Value.absent()
          : Value(darkNativeRegionId),
      state: Value(state),
      estimatedMinBytes: Value(estimatedMinBytes),
      estimatedMaxBytes: Value(estimatedMaxBytes),
      actualBytes: Value(actualBytes),
      tileCount: Value(tileCount),
      provider: Value(provider),
      providerVersion: Value(providerVersion),
      lightStyleVersion: Value(lightStyleVersion),
      darkStyleVersion: Value(darkStyleVersion),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      lastValidatedAt: lastValidatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastValidatedAt),
      failureCode: failureCode == null && nullToAbsent
          ? const Value.absent()
          : Value(failureCode),
      activeTheme: Value(activeTheme),
      themeSelection: Value(themeSelection),
      includeIdeographs: Value(includeIdeographs),
    );
  }

  factory OfflineCityRegion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfflineCityRegion(
      logicalRegionId: serializer.fromJson<String>(json['logicalRegionId']),
      destinationId: serializer.fromJson<String>(json['destinationId']),
      destinationName: serializer.fromJson<String>(json['destinationName']),
      south: serializer.fromJson<double>(json['south']),
      west: serializer.fromJson<double>(json['west']),
      north: serializer.fromJson<double>(json['north']),
      east: serializer.fromJson<double>(json['east']),
      boundsJson: serializer.fromJson<String>(json['boundsJson']),
      boundsHash: serializer.fromJson<String>(json['boundsHash']),
      minZoom: serializer.fromJson<double>(json['minZoom']),
      maxZoom: serializer.fromJson<double>(json['maxZoom']),
      lightNativeRegionId: serializer.fromJson<int?>(
        json['lightNativeRegionId'],
      ),
      darkNativeRegionId: serializer.fromJson<int?>(json['darkNativeRegionId']),
      state: serializer.fromJson<String>(json['state']),
      estimatedMinBytes: serializer.fromJson<int>(json['estimatedMinBytes']),
      estimatedMaxBytes: serializer.fromJson<int>(json['estimatedMaxBytes']),
      actualBytes: serializer.fromJson<int>(json['actualBytes']),
      tileCount: serializer.fromJson<int>(json['tileCount']),
      provider: serializer.fromJson<String>(json['provider']),
      providerVersion: serializer.fromJson<String>(json['providerVersion']),
      lightStyleVersion: serializer.fromJson<String>(json['lightStyleVersion']),
      darkStyleVersion: serializer.fromJson<String>(json['darkStyleVersion']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
      lastValidatedAt: serializer.fromJson<int?>(json['lastValidatedAt']),
      failureCode: serializer.fromJson<String?>(json['failureCode']),
      activeTheme: serializer.fromJson<String>(json['activeTheme']),
      themeSelection: serializer.fromJson<String>(json['themeSelection']),
      includeIdeographs: serializer.fromJson<bool>(json['includeIdeographs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'logicalRegionId': serializer.toJson<String>(logicalRegionId),
      'destinationId': serializer.toJson<String>(destinationId),
      'destinationName': serializer.toJson<String>(destinationName),
      'south': serializer.toJson<double>(south),
      'west': serializer.toJson<double>(west),
      'north': serializer.toJson<double>(north),
      'east': serializer.toJson<double>(east),
      'boundsJson': serializer.toJson<String>(boundsJson),
      'boundsHash': serializer.toJson<String>(boundsHash),
      'minZoom': serializer.toJson<double>(minZoom),
      'maxZoom': serializer.toJson<double>(maxZoom),
      'lightNativeRegionId': serializer.toJson<int?>(lightNativeRegionId),
      'darkNativeRegionId': serializer.toJson<int?>(darkNativeRegionId),
      'state': serializer.toJson<String>(state),
      'estimatedMinBytes': serializer.toJson<int>(estimatedMinBytes),
      'estimatedMaxBytes': serializer.toJson<int>(estimatedMaxBytes),
      'actualBytes': serializer.toJson<int>(actualBytes),
      'tileCount': serializer.toJson<int>(tileCount),
      'provider': serializer.toJson<String>(provider),
      'providerVersion': serializer.toJson<String>(providerVersion),
      'lightStyleVersion': serializer.toJson<String>(lightStyleVersion),
      'darkStyleVersion': serializer.toJson<String>(darkStyleVersion),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'completedAt': serializer.toJson<int?>(completedAt),
      'lastValidatedAt': serializer.toJson<int?>(lastValidatedAt),
      'failureCode': serializer.toJson<String?>(failureCode),
      'activeTheme': serializer.toJson<String>(activeTheme),
      'themeSelection': serializer.toJson<String>(themeSelection),
      'includeIdeographs': serializer.toJson<bool>(includeIdeographs),
    };
  }

  OfflineCityRegion copyWith({
    String? logicalRegionId,
    String? destinationId,
    String? destinationName,
    double? south,
    double? west,
    double? north,
    double? east,
    String? boundsJson,
    String? boundsHash,
    double? minZoom,
    double? maxZoom,
    Value<int?> lightNativeRegionId = const Value.absent(),
    Value<int?> darkNativeRegionId = const Value.absent(),
    String? state,
    int? estimatedMinBytes,
    int? estimatedMaxBytes,
    int? actualBytes,
    int? tileCount,
    String? provider,
    String? providerVersion,
    String? lightStyleVersion,
    String? darkStyleVersion,
    int? createdAt,
    int? updatedAt,
    Value<int?> completedAt = const Value.absent(),
    Value<int?> lastValidatedAt = const Value.absent(),
    Value<String?> failureCode = const Value.absent(),
    String? activeTheme,
    String? themeSelection,
    bool? includeIdeographs,
  }) => OfflineCityRegion(
    logicalRegionId: logicalRegionId ?? this.logicalRegionId,
    destinationId: destinationId ?? this.destinationId,
    destinationName: destinationName ?? this.destinationName,
    south: south ?? this.south,
    west: west ?? this.west,
    north: north ?? this.north,
    east: east ?? this.east,
    boundsJson: boundsJson ?? this.boundsJson,
    boundsHash: boundsHash ?? this.boundsHash,
    minZoom: minZoom ?? this.minZoom,
    maxZoom: maxZoom ?? this.maxZoom,
    lightNativeRegionId: lightNativeRegionId.present
        ? lightNativeRegionId.value
        : this.lightNativeRegionId,
    darkNativeRegionId: darkNativeRegionId.present
        ? darkNativeRegionId.value
        : this.darkNativeRegionId,
    state: state ?? this.state,
    estimatedMinBytes: estimatedMinBytes ?? this.estimatedMinBytes,
    estimatedMaxBytes: estimatedMaxBytes ?? this.estimatedMaxBytes,
    actualBytes: actualBytes ?? this.actualBytes,
    tileCount: tileCount ?? this.tileCount,
    provider: provider ?? this.provider,
    providerVersion: providerVersion ?? this.providerVersion,
    lightStyleVersion: lightStyleVersion ?? this.lightStyleVersion,
    darkStyleVersion: darkStyleVersion ?? this.darkStyleVersion,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    lastValidatedAt: lastValidatedAt.present
        ? lastValidatedAt.value
        : this.lastValidatedAt,
    failureCode: failureCode.present ? failureCode.value : this.failureCode,
    activeTheme: activeTheme ?? this.activeTheme,
    themeSelection: themeSelection ?? this.themeSelection,
    includeIdeographs: includeIdeographs ?? this.includeIdeographs,
  );
  OfflineCityRegion copyWithCompanion(OfflineCityRegionsCompanion data) {
    return OfflineCityRegion(
      logicalRegionId: data.logicalRegionId.present
          ? data.logicalRegionId.value
          : this.logicalRegionId,
      destinationId: data.destinationId.present
          ? data.destinationId.value
          : this.destinationId,
      destinationName: data.destinationName.present
          ? data.destinationName.value
          : this.destinationName,
      south: data.south.present ? data.south.value : this.south,
      west: data.west.present ? data.west.value : this.west,
      north: data.north.present ? data.north.value : this.north,
      east: data.east.present ? data.east.value : this.east,
      boundsJson: data.boundsJson.present
          ? data.boundsJson.value
          : this.boundsJson,
      boundsHash: data.boundsHash.present
          ? data.boundsHash.value
          : this.boundsHash,
      minZoom: data.minZoom.present ? data.minZoom.value : this.minZoom,
      maxZoom: data.maxZoom.present ? data.maxZoom.value : this.maxZoom,
      lightNativeRegionId: data.lightNativeRegionId.present
          ? data.lightNativeRegionId.value
          : this.lightNativeRegionId,
      darkNativeRegionId: data.darkNativeRegionId.present
          ? data.darkNativeRegionId.value
          : this.darkNativeRegionId,
      state: data.state.present ? data.state.value : this.state,
      estimatedMinBytes: data.estimatedMinBytes.present
          ? data.estimatedMinBytes.value
          : this.estimatedMinBytes,
      estimatedMaxBytes: data.estimatedMaxBytes.present
          ? data.estimatedMaxBytes.value
          : this.estimatedMaxBytes,
      actualBytes: data.actualBytes.present
          ? data.actualBytes.value
          : this.actualBytes,
      tileCount: data.tileCount.present ? data.tileCount.value : this.tileCount,
      provider: data.provider.present ? data.provider.value : this.provider,
      providerVersion: data.providerVersion.present
          ? data.providerVersion.value
          : this.providerVersion,
      lightStyleVersion: data.lightStyleVersion.present
          ? data.lightStyleVersion.value
          : this.lightStyleVersion,
      darkStyleVersion: data.darkStyleVersion.present
          ? data.darkStyleVersion.value
          : this.darkStyleVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      lastValidatedAt: data.lastValidatedAt.present
          ? data.lastValidatedAt.value
          : this.lastValidatedAt,
      failureCode: data.failureCode.present
          ? data.failureCode.value
          : this.failureCode,
      activeTheme: data.activeTheme.present
          ? data.activeTheme.value
          : this.activeTheme,
      themeSelection: data.themeSelection.present
          ? data.themeSelection.value
          : this.themeSelection,
      includeIdeographs: data.includeIdeographs.present
          ? data.includeIdeographs.value
          : this.includeIdeographs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfflineCityRegion(')
          ..write('logicalRegionId: $logicalRegionId, ')
          ..write('destinationId: $destinationId, ')
          ..write('destinationName: $destinationName, ')
          ..write('south: $south, ')
          ..write('west: $west, ')
          ..write('north: $north, ')
          ..write('east: $east, ')
          ..write('boundsJson: $boundsJson, ')
          ..write('boundsHash: $boundsHash, ')
          ..write('minZoom: $minZoom, ')
          ..write('maxZoom: $maxZoom, ')
          ..write('lightNativeRegionId: $lightNativeRegionId, ')
          ..write('darkNativeRegionId: $darkNativeRegionId, ')
          ..write('state: $state, ')
          ..write('estimatedMinBytes: $estimatedMinBytes, ')
          ..write('estimatedMaxBytes: $estimatedMaxBytes, ')
          ..write('actualBytes: $actualBytes, ')
          ..write('tileCount: $tileCount, ')
          ..write('provider: $provider, ')
          ..write('providerVersion: $providerVersion, ')
          ..write('lightStyleVersion: $lightStyleVersion, ')
          ..write('darkStyleVersion: $darkStyleVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('lastValidatedAt: $lastValidatedAt, ')
          ..write('failureCode: $failureCode, ')
          ..write('activeTheme: $activeTheme, ')
          ..write('themeSelection: $themeSelection, ')
          ..write('includeIdeographs: $includeIdeographs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    logicalRegionId,
    destinationId,
    destinationName,
    south,
    west,
    north,
    east,
    boundsJson,
    boundsHash,
    minZoom,
    maxZoom,
    lightNativeRegionId,
    darkNativeRegionId,
    state,
    estimatedMinBytes,
    estimatedMaxBytes,
    actualBytes,
    tileCount,
    provider,
    providerVersion,
    lightStyleVersion,
    darkStyleVersion,
    createdAt,
    updatedAt,
    completedAt,
    lastValidatedAt,
    failureCode,
    activeTheme,
    themeSelection,
    includeIdeographs,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfflineCityRegion &&
          other.logicalRegionId == this.logicalRegionId &&
          other.destinationId == this.destinationId &&
          other.destinationName == this.destinationName &&
          other.south == this.south &&
          other.west == this.west &&
          other.north == this.north &&
          other.east == this.east &&
          other.boundsJson == this.boundsJson &&
          other.boundsHash == this.boundsHash &&
          other.minZoom == this.minZoom &&
          other.maxZoom == this.maxZoom &&
          other.lightNativeRegionId == this.lightNativeRegionId &&
          other.darkNativeRegionId == this.darkNativeRegionId &&
          other.state == this.state &&
          other.estimatedMinBytes == this.estimatedMinBytes &&
          other.estimatedMaxBytes == this.estimatedMaxBytes &&
          other.actualBytes == this.actualBytes &&
          other.tileCount == this.tileCount &&
          other.provider == this.provider &&
          other.providerVersion == this.providerVersion &&
          other.lightStyleVersion == this.lightStyleVersion &&
          other.darkStyleVersion == this.darkStyleVersion &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.completedAt == this.completedAt &&
          other.lastValidatedAt == this.lastValidatedAt &&
          other.failureCode == this.failureCode &&
          other.activeTheme == this.activeTheme &&
          other.themeSelection == this.themeSelection &&
          other.includeIdeographs == this.includeIdeographs);
}

class OfflineCityRegionsCompanion extends UpdateCompanion<OfflineCityRegion> {
  final Value<String> logicalRegionId;
  final Value<String> destinationId;
  final Value<String> destinationName;
  final Value<double> south;
  final Value<double> west;
  final Value<double> north;
  final Value<double> east;
  final Value<String> boundsJson;
  final Value<String> boundsHash;
  final Value<double> minZoom;
  final Value<double> maxZoom;
  final Value<int?> lightNativeRegionId;
  final Value<int?> darkNativeRegionId;
  final Value<String> state;
  final Value<int> estimatedMinBytes;
  final Value<int> estimatedMaxBytes;
  final Value<int> actualBytes;
  final Value<int> tileCount;
  final Value<String> provider;
  final Value<String> providerVersion;
  final Value<String> lightStyleVersion;
  final Value<String> darkStyleVersion;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> completedAt;
  final Value<int?> lastValidatedAt;
  final Value<String?> failureCode;
  final Value<String> activeTheme;
  final Value<String> themeSelection;
  final Value<bool> includeIdeographs;
  final Value<int> rowid;
  const OfflineCityRegionsCompanion({
    this.logicalRegionId = const Value.absent(),
    this.destinationId = const Value.absent(),
    this.destinationName = const Value.absent(),
    this.south = const Value.absent(),
    this.west = const Value.absent(),
    this.north = const Value.absent(),
    this.east = const Value.absent(),
    this.boundsJson = const Value.absent(),
    this.boundsHash = const Value.absent(),
    this.minZoom = const Value.absent(),
    this.maxZoom = const Value.absent(),
    this.lightNativeRegionId = const Value.absent(),
    this.darkNativeRegionId = const Value.absent(),
    this.state = const Value.absent(),
    this.estimatedMinBytes = const Value.absent(),
    this.estimatedMaxBytes = const Value.absent(),
    this.actualBytes = const Value.absent(),
    this.tileCount = const Value.absent(),
    this.provider = const Value.absent(),
    this.providerVersion = const Value.absent(),
    this.lightStyleVersion = const Value.absent(),
    this.darkStyleVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.lastValidatedAt = const Value.absent(),
    this.failureCode = const Value.absent(),
    this.activeTheme = const Value.absent(),
    this.themeSelection = const Value.absent(),
    this.includeIdeographs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OfflineCityRegionsCompanion.insert({
    required String logicalRegionId,
    required String destinationId,
    required String destinationName,
    this.south = const Value.absent(),
    this.west = const Value.absent(),
    this.north = const Value.absent(),
    this.east = const Value.absent(),
    this.boundsJson = const Value.absent(),
    required String boundsHash,
    required double minZoom,
    required double maxZoom,
    this.lightNativeRegionId = const Value.absent(),
    this.darkNativeRegionId = const Value.absent(),
    this.state = const Value.absent(),
    required int estimatedMinBytes,
    required int estimatedMaxBytes,
    this.actualBytes = const Value.absent(),
    required int tileCount,
    required String provider,
    required String providerVersion,
    required String lightStyleVersion,
    required String darkStyleVersion,
    required int createdAt,
    required int updatedAt,
    this.completedAt = const Value.absent(),
    this.lastValidatedAt = const Value.absent(),
    this.failureCode = const Value.absent(),
    this.activeTheme = const Value.absent(),
    this.themeSelection = const Value.absent(),
    this.includeIdeographs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : logicalRegionId = Value(logicalRegionId),
       destinationId = Value(destinationId),
       destinationName = Value(destinationName),
       boundsHash = Value(boundsHash),
       minZoom = Value(minZoom),
       maxZoom = Value(maxZoom),
       estimatedMinBytes = Value(estimatedMinBytes),
       estimatedMaxBytes = Value(estimatedMaxBytes),
       tileCount = Value(tileCount),
       provider = Value(provider),
       providerVersion = Value(providerVersion),
       lightStyleVersion = Value(lightStyleVersion),
       darkStyleVersion = Value(darkStyleVersion),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<OfflineCityRegion> custom({
    Expression<String>? logicalRegionId,
    Expression<String>? destinationId,
    Expression<String>? destinationName,
    Expression<double>? south,
    Expression<double>? west,
    Expression<double>? north,
    Expression<double>? east,
    Expression<String>? boundsJson,
    Expression<String>? boundsHash,
    Expression<double>? minZoom,
    Expression<double>? maxZoom,
    Expression<int>? lightNativeRegionId,
    Expression<int>? darkNativeRegionId,
    Expression<String>? state,
    Expression<int>? estimatedMinBytes,
    Expression<int>? estimatedMaxBytes,
    Expression<int>? actualBytes,
    Expression<int>? tileCount,
    Expression<String>? provider,
    Expression<String>? providerVersion,
    Expression<String>? lightStyleVersion,
    Expression<String>? darkStyleVersion,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? completedAt,
    Expression<int>? lastValidatedAt,
    Expression<String>? failureCode,
    Expression<String>? activeTheme,
    Expression<String>? themeSelection,
    Expression<bool>? includeIdeographs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (logicalRegionId != null) 'logical_region_id': logicalRegionId,
      if (destinationId != null) 'city_id': destinationId,
      if (destinationName != null) 'city_name': destinationName,
      if (south != null) 'south': south,
      if (west != null) 'west': west,
      if (north != null) 'north': north,
      if (east != null) 'east': east,
      if (boundsJson != null) 'bounds_json': boundsJson,
      if (boundsHash != null) 'bounds_hash': boundsHash,
      if (minZoom != null) 'min_zoom': minZoom,
      if (maxZoom != null) 'max_zoom': maxZoom,
      if (lightNativeRegionId != null)
        'light_native_region_id': lightNativeRegionId,
      if (darkNativeRegionId != null)
        'dark_native_region_id': darkNativeRegionId,
      if (state != null) 'state': state,
      if (estimatedMinBytes != null) 'estimated_min_bytes': estimatedMinBytes,
      if (estimatedMaxBytes != null) 'estimated_max_bytes': estimatedMaxBytes,
      if (actualBytes != null) 'actual_bytes': actualBytes,
      if (tileCount != null) 'tile_count': tileCount,
      if (provider != null) 'provider': provider,
      if (providerVersion != null) 'provider_version': providerVersion,
      if (lightStyleVersion != null) 'light_style_version': lightStyleVersion,
      if (darkStyleVersion != null) 'dark_style_version': darkStyleVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (lastValidatedAt != null) 'last_validated_at': lastValidatedAt,
      if (failureCode != null) 'failure_code': failureCode,
      if (activeTheme != null) 'active_theme': activeTheme,
      if (themeSelection != null) 'theme_selection': themeSelection,
      if (includeIdeographs != null) 'include_ideographs': includeIdeographs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OfflineCityRegionsCompanion copyWith({
    Value<String>? logicalRegionId,
    Value<String>? destinationId,
    Value<String>? destinationName,
    Value<double>? south,
    Value<double>? west,
    Value<double>? north,
    Value<double>? east,
    Value<String>? boundsJson,
    Value<String>? boundsHash,
    Value<double>? minZoom,
    Value<double>? maxZoom,
    Value<int?>? lightNativeRegionId,
    Value<int?>? darkNativeRegionId,
    Value<String>? state,
    Value<int>? estimatedMinBytes,
    Value<int>? estimatedMaxBytes,
    Value<int>? actualBytes,
    Value<int>? tileCount,
    Value<String>? provider,
    Value<String>? providerVersion,
    Value<String>? lightStyleVersion,
    Value<String>? darkStyleVersion,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? completedAt,
    Value<int?>? lastValidatedAt,
    Value<String?>? failureCode,
    Value<String>? activeTheme,
    Value<String>? themeSelection,
    Value<bool>? includeIdeographs,
    Value<int>? rowid,
  }) {
    return OfflineCityRegionsCompanion(
      logicalRegionId: logicalRegionId ?? this.logicalRegionId,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      south: south ?? this.south,
      west: west ?? this.west,
      north: north ?? this.north,
      east: east ?? this.east,
      boundsJson: boundsJson ?? this.boundsJson,
      boundsHash: boundsHash ?? this.boundsHash,
      minZoom: minZoom ?? this.minZoom,
      maxZoom: maxZoom ?? this.maxZoom,
      lightNativeRegionId: lightNativeRegionId ?? this.lightNativeRegionId,
      darkNativeRegionId: darkNativeRegionId ?? this.darkNativeRegionId,
      state: state ?? this.state,
      estimatedMinBytes: estimatedMinBytes ?? this.estimatedMinBytes,
      estimatedMaxBytes: estimatedMaxBytes ?? this.estimatedMaxBytes,
      actualBytes: actualBytes ?? this.actualBytes,
      tileCount: tileCount ?? this.tileCount,
      provider: provider ?? this.provider,
      providerVersion: providerVersion ?? this.providerVersion,
      lightStyleVersion: lightStyleVersion ?? this.lightStyleVersion,
      darkStyleVersion: darkStyleVersion ?? this.darkStyleVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      lastValidatedAt: lastValidatedAt ?? this.lastValidatedAt,
      failureCode: failureCode ?? this.failureCode,
      activeTheme: activeTheme ?? this.activeTheme,
      themeSelection: themeSelection ?? this.themeSelection,
      includeIdeographs: includeIdeographs ?? this.includeIdeographs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (logicalRegionId.present) {
      map['logical_region_id'] = Variable<String>(logicalRegionId.value);
    }
    if (destinationId.present) {
      map['city_id'] = Variable<String>(destinationId.value);
    }
    if (destinationName.present) {
      map['city_name'] = Variable<String>(destinationName.value);
    }
    if (south.present) {
      map['south'] = Variable<double>(south.value);
    }
    if (west.present) {
      map['west'] = Variable<double>(west.value);
    }
    if (north.present) {
      map['north'] = Variable<double>(north.value);
    }
    if (east.present) {
      map['east'] = Variable<double>(east.value);
    }
    if (boundsJson.present) {
      map['bounds_json'] = Variable<String>(boundsJson.value);
    }
    if (boundsHash.present) {
      map['bounds_hash'] = Variable<String>(boundsHash.value);
    }
    if (minZoom.present) {
      map['min_zoom'] = Variable<double>(minZoom.value);
    }
    if (maxZoom.present) {
      map['max_zoom'] = Variable<double>(maxZoom.value);
    }
    if (lightNativeRegionId.present) {
      map['light_native_region_id'] = Variable<int>(lightNativeRegionId.value);
    }
    if (darkNativeRegionId.present) {
      map['dark_native_region_id'] = Variable<int>(darkNativeRegionId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (estimatedMinBytes.present) {
      map['estimated_min_bytes'] = Variable<int>(estimatedMinBytes.value);
    }
    if (estimatedMaxBytes.present) {
      map['estimated_max_bytes'] = Variable<int>(estimatedMaxBytes.value);
    }
    if (actualBytes.present) {
      map['actual_bytes'] = Variable<int>(actualBytes.value);
    }
    if (tileCount.present) {
      map['tile_count'] = Variable<int>(tileCount.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (providerVersion.present) {
      map['provider_version'] = Variable<String>(providerVersion.value);
    }
    if (lightStyleVersion.present) {
      map['light_style_version'] = Variable<String>(lightStyleVersion.value);
    }
    if (darkStyleVersion.present) {
      map['dark_style_version'] = Variable<String>(darkStyleVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (lastValidatedAt.present) {
      map['last_validated_at'] = Variable<int>(lastValidatedAt.value);
    }
    if (failureCode.present) {
      map['failure_code'] = Variable<String>(failureCode.value);
    }
    if (activeTheme.present) {
      map['active_theme'] = Variable<String>(activeTheme.value);
    }
    if (themeSelection.present) {
      map['theme_selection'] = Variable<String>(themeSelection.value);
    }
    if (includeIdeographs.present) {
      map['include_ideographs'] = Variable<bool>(includeIdeographs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfflineCityRegionsCompanion(')
          ..write('logicalRegionId: $logicalRegionId, ')
          ..write('destinationId: $destinationId, ')
          ..write('destinationName: $destinationName, ')
          ..write('south: $south, ')
          ..write('west: $west, ')
          ..write('north: $north, ')
          ..write('east: $east, ')
          ..write('boundsJson: $boundsJson, ')
          ..write('boundsHash: $boundsHash, ')
          ..write('minZoom: $minZoom, ')
          ..write('maxZoom: $maxZoom, ')
          ..write('lightNativeRegionId: $lightNativeRegionId, ')
          ..write('darkNativeRegionId: $darkNativeRegionId, ')
          ..write('state: $state, ')
          ..write('estimatedMinBytes: $estimatedMinBytes, ')
          ..write('estimatedMaxBytes: $estimatedMaxBytes, ')
          ..write('actualBytes: $actualBytes, ')
          ..write('tileCount: $tileCount, ')
          ..write('provider: $provider, ')
          ..write('providerVersion: $providerVersion, ')
          ..write('lightStyleVersion: $lightStyleVersion, ')
          ..write('darkStyleVersion: $darkStyleVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('lastValidatedAt: $lastValidatedAt, ')
          ..write('failureCode: $failureCode, ')
          ..write('activeTheme: $activeTheme, ')
          ..write('themeSelection: $themeSelection, ')
          ..write('includeIdeographs: $includeIdeographs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CountriesTable countries = $CountriesTable(this);
  late final $TravelPlacesTable travelPlaces = $TravelPlacesTable(this);
  late final $TravelPlaceLocalizedNamesTable travelPlaceLocalizedNames =
      $TravelPlaceLocalizedNamesTable(this);
  late final $PoisTable pois = $PoisTable(this);
  late final $PoiLocalizedNamesTable poiLocalizedNames =
      $PoiLocalizedNamesTable(this);
  late final $PoiLocalizedContentsTable poiLocalizedContents =
      $PoiLocalizedContentsTable(this);
  late final $TripsTable trips = $TripsTable(this);
  late final $MemoryEntriesTable memoryEntries = $MemoryEntriesTable(this);
  late final $PhotosTable photos = $PhotosTable(this);
  late final $NearbyCacheTable nearbyCache = $NearbyCacheTable(this);
  late final $MemoryDraftsTable memoryDrafts = $MemoryDraftsTable(this);
  late final $TravelBookProjectsTable travelBookProjects =
      $TravelBookProjectsTable(this);
  late final $TravelBookMemorySelectionsTable travelBookMemorySelections =
      $TravelBookMemorySelectionsTable(this);
  late final $TravelBookPagesTable travelBookPages = $TravelBookPagesTable(
    this,
  );
  late final $TravelBookPhotoMetricsTable travelBookPhotoMetrics =
      $TravelBookPhotoMetricsTable(this);
  late final $OfflineCityRegionsTable offlineCityRegions =
      $OfflineCityRegionsTable(this);
  late final MemoryDao memoryDao = MemoryDao(this as AppDatabase);
  late final TripDao tripDao = TripDao(this as AppDatabase);
  late final TravelBookDao travelBookDao = TravelBookDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    trips,
    memoryEntries,
    photos,
    memoryDrafts,
    travelBookProjects,
    travelBookMemorySelections,
    travelBookPages,
    travelBookPhotoMetrics,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'trips',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('memory_entries', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'memory_entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('photos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'trips',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('travel_book_projects', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'travel_book_projects',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('travel_book_memory_selections', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'travel_book_projects',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('travel_book_pages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'photos',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('travel_book_photo_metrics', kind: UpdateKind.delete),
      ],
    ),
  ]);
}

typedef $$CountriesTableCreateCompanionBuilder =
    CountriesCompanion Function({
      required String id,
      required String name,
      Value<String> status,
      Value<int?> visitedAt,
      required double lat,
      required double lon,
      Value<String> placeHydrationState,
      Value<int?> placesHydratedAt,
      Value<int> rowid,
    });
typedef $$CountriesTableUpdateCompanionBuilder =
    CountriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> status,
      Value<int?> visitedAt,
      Value<double> lat,
      Value<double> lon,
      Value<String> placeHydrationState,
      Value<int?> placesHydratedAt,
      Value<int> rowid,
    });

final class $$CountriesTableReferences
    extends BaseReferences<_$AppDatabase, $CountriesTable, Country> {
  $$CountriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TravelPlacesTable, List<TravelPlace>>
  _travelPlacesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.travelPlaces,
    aliasName: $_aliasNameGenerator(db.countries.id, db.travelPlaces.countryId),
  );

  $$TravelPlacesTableProcessedTableManager get travelPlacesRefs {
    final manager = $$TravelPlacesTableTableManager(
      $_db,
      $_db.travelPlaces,
    ).filter((f) => f.countryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_travelPlacesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CountriesTableFilterComposer
    extends Composer<_$AppDatabase, $CountriesTable> {
  $$CountriesTableFilterComposer({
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

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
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

  ColumnFilters<String> get placeHydrationState => $composableBuilder(
    column: $table.placeHydrationState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get placesHydratedAt => $composableBuilder(
    column: $table.placesHydratedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> travelPlacesRefs(
    Expression<bool> Function($$TravelPlacesTableFilterComposer f) f,
  ) {
    final $$TravelPlacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.countryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableFilterComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CountriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CountriesTable> {
  $$CountriesTableOrderingComposer({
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

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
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

  ColumnOrderings<String> get placeHydrationState => $composableBuilder(
    column: $table.placeHydrationState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get placesHydratedAt => $composableBuilder(
    column: $table.placesHydratedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CountriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CountriesTable> {
  $$CountriesTableAnnotationComposer({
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

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get placeHydrationState => $composableBuilder(
    column: $table.placeHydrationState,
    builder: (column) => column,
  );

  GeneratedColumn<int> get placesHydratedAt => $composableBuilder(
    column: $table.placesHydratedAt,
    builder: (column) => column,
  );

  Expression<T> travelPlacesRefs<T extends Object>(
    Expression<T> Function($$TravelPlacesTableAnnotationComposer a) f,
  ) {
    final $$TravelPlacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.countryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableAnnotationComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CountriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CountriesTable,
          Country,
          $$CountriesTableFilterComposer,
          $$CountriesTableOrderingComposer,
          $$CountriesTableAnnotationComposer,
          $$CountriesTableCreateCompanionBuilder,
          $$CountriesTableUpdateCompanionBuilder,
          (Country, $$CountriesTableReferences),
          Country,
          PrefetchHooks Function({bool travelPlacesRefs})
        > {
  $$CountriesTableTableManager(_$AppDatabase db, $CountriesTable table)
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
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> visitedAt = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<String> placeHydrationState = const Value.absent(),
                Value<int?> placesHydratedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CountriesCompanion(
                id: id,
                name: name,
                status: status,
                visitedAt: visitedAt,
                lat: lat,
                lon: lon,
                placeHydrationState: placeHydrationState,
                placesHydratedAt: placesHydratedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> status = const Value.absent(),
                Value<int?> visitedAt = const Value.absent(),
                required double lat,
                required double lon,
                Value<String> placeHydrationState = const Value.absent(),
                Value<int?> placesHydratedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CountriesCompanion.insert(
                id: id,
                name: name,
                status: status,
                visitedAt: visitedAt,
                lat: lat,
                lon: lon,
                placeHydrationState: placeHydrationState,
                placesHydratedAt: placesHydratedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CountriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({travelPlacesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (travelPlacesRefs) db.travelPlaces],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (travelPlacesRefs)
                    await $_getPrefetchedData<
                      Country,
                      $CountriesTable,
                      TravelPlace
                    >(
                      currentTable: table,
                      referencedTable: $$CountriesTableReferences
                          ._travelPlacesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CountriesTableReferences(
                            db,
                            table,
                            p0,
                          ).travelPlacesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.countryId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CountriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CountriesTable,
      Country,
      $$CountriesTableFilterComposer,
      $$CountriesTableOrderingComposer,
      $$CountriesTableAnnotationComposer,
      $$CountriesTableCreateCompanionBuilder,
      $$CountriesTableUpdateCompanionBuilder,
      (Country, $$CountriesTableReferences),
      Country,
      PrefetchHooks Function({bool travelPlacesRefs})
    >;
typedef $$TravelPlacesTableCreateCompanionBuilder =
    TravelPlacesCompanion Function({
      required String id,
      required String countryId,
      required String name,
      Value<String> source,
      Value<String> hydrationState,
      Value<String> status,
      Value<int?> visitedAt,
      required double lat,
      required double lon,
      Value<String?> geonameId,
      Value<String> featureCode,
      Value<int> adminLevel,
      Value<String?> parentId,
      Value<int> population,
      Value<double> importanceScore,
      Value<bool> isLoaded,
      Value<int?> lastSeededAt,
      Value<String> poiHydrationState,
      Value<int?> poisHydratedAt,
      Value<bool> isCapital,
      Value<bool> userPromoted,
      Value<int> rowid,
    });
typedef $$TravelPlacesTableUpdateCompanionBuilder =
    TravelPlacesCompanion Function({
      Value<String> id,
      Value<String> countryId,
      Value<String> name,
      Value<String> source,
      Value<String> hydrationState,
      Value<String> status,
      Value<int?> visitedAt,
      Value<double> lat,
      Value<double> lon,
      Value<String?> geonameId,
      Value<String> featureCode,
      Value<int> adminLevel,
      Value<String?> parentId,
      Value<int> population,
      Value<double> importanceScore,
      Value<bool> isLoaded,
      Value<int?> lastSeededAt,
      Value<String> poiHydrationState,
      Value<int?> poisHydratedAt,
      Value<bool> isCapital,
      Value<bool> userPromoted,
      Value<int> rowid,
    });

final class $$TravelPlacesTableReferences
    extends BaseReferences<_$AppDatabase, $TravelPlacesTable, TravelPlace> {
  $$TravelPlacesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CountriesTable _countryIdTable(_$AppDatabase db) =>
      db.countries.createAlias(
        $_aliasNameGenerator(db.travelPlaces.countryId, db.countries.id),
      );

  $$CountriesTableProcessedTableManager get countryId {
    final $_column = $_itemColumn<String>('country_id')!;

    final manager = $$CountriesTableTableManager(
      $_db,
      $_db.countries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_countryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $TravelPlaceLocalizedNamesTable,
    List<TravelPlaceLocalizedName>
  >
  _travelPlaceLocalizedNamesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.travelPlaceLocalizedNames,
        aliasName: $_aliasNameGenerator(
          db.travelPlaces.id,
          db.travelPlaceLocalizedNames.travelPlaceId,
        ),
      );

  $$TravelPlaceLocalizedNamesTableProcessedTableManager
  get travelPlaceLocalizedNamesRefs {
    final manager = $$TravelPlaceLocalizedNamesTableTableManager(
      $_db,
      $_db.travelPlaceLocalizedNames,
    ).filter((f) => f.travelPlaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelPlaceLocalizedNamesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PoisTable, List<Poi>> _poisRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.pois,
    aliasName: $_aliasNameGenerator(db.travelPlaces.id, db.pois.travelPlaceId),
  );

  $$PoisTableProcessedTableManager get poisRefs {
    final manager = $$PoisTableTableManager(
      $_db,
      $_db.pois,
    ).filter((f) => f.travelPlaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_poisRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MemoryEntriesTable, List<MemoryEntry>>
  _memoryEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.memoryEntries,
    aliasName: $_aliasNameGenerator(
      db.travelPlaces.id,
      db.memoryEntries.travelPlaceId,
    ),
  );

  $$MemoryEntriesTableProcessedTableManager get memoryEntriesRefs {
    final manager = $$MemoryEntriesTableTableManager(
      $_db,
      $_db.memoryEntries,
    ).filter((f) => f.travelPlaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_memoryEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TravelPlacesTableFilterComposer
    extends Composer<_$AppDatabase, $TravelPlacesTable> {
  $$TravelPlacesTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hydrationState => $composableBuilder(
    column: $table.hydrationState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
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

  ColumnFilters<String> get geonameId => $composableBuilder(
    column: $table.geonameId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get featureCode => $composableBuilder(
    column: $table.featureCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get adminLevel => $composableBuilder(
    column: $table.adminLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get population => $composableBuilder(
    column: $table.population,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get importanceScore => $composableBuilder(
    column: $table.importanceScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isLoaded => $composableBuilder(
    column: $table.isLoaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeededAt => $composableBuilder(
    column: $table.lastSeededAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get poiHydrationState => $composableBuilder(
    column: $table.poiHydrationState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get poisHydratedAt => $composableBuilder(
    column: $table.poisHydratedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCapital => $composableBuilder(
    column: $table.isCapital,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get userPromoted => $composableBuilder(
    column: $table.userPromoted,
    builder: (column) => ColumnFilters(column),
  );

  $$CountriesTableFilterComposer get countryId {
    final $$CountriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.countryId,
      referencedTable: $db.countries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CountriesTableFilterComposer(
            $db: $db,
            $table: $db.countries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> travelPlaceLocalizedNamesRefs(
    Expression<bool> Function($$TravelPlaceLocalizedNamesTableFilterComposer f)
    f,
  ) {
    final $$TravelPlaceLocalizedNamesTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelPlaceLocalizedNames,
          getReferencedColumn: (t) => t.travelPlaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelPlaceLocalizedNamesTableFilterComposer(
                $db: $db,
                $table: $db.travelPlaceLocalizedNames,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> poisRefs(
    Expression<bool> Function($$PoisTableFilterComposer f) f,
  ) {
    final $$PoisTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.travelPlaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableFilterComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> memoryEntriesRefs(
    Expression<bool> Function($$MemoryEntriesTableFilterComposer f) f,
  ) {
    final $$MemoryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.travelPlaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TravelPlacesTableOrderingComposer
    extends Composer<_$AppDatabase, $TravelPlacesTable> {
  $$TravelPlacesTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hydrationState => $composableBuilder(
    column: $table.hydrationState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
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

  ColumnOrderings<String> get geonameId => $composableBuilder(
    column: $table.geonameId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get featureCode => $composableBuilder(
    column: $table.featureCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get adminLevel => $composableBuilder(
    column: $table.adminLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get population => $composableBuilder(
    column: $table.population,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get importanceScore => $composableBuilder(
    column: $table.importanceScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isLoaded => $composableBuilder(
    column: $table.isLoaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeededAt => $composableBuilder(
    column: $table.lastSeededAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get poiHydrationState => $composableBuilder(
    column: $table.poiHydrationState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get poisHydratedAt => $composableBuilder(
    column: $table.poisHydratedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCapital => $composableBuilder(
    column: $table.isCapital,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get userPromoted => $composableBuilder(
    column: $table.userPromoted,
    builder: (column) => ColumnOrderings(column),
  );

  $$CountriesTableOrderingComposer get countryId {
    final $$CountriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.countryId,
      referencedTable: $db.countries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CountriesTableOrderingComposer(
            $db: $db,
            $table: $db.countries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelPlacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravelPlacesTable> {
  $$TravelPlacesTableAnnotationComposer({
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

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get hydrationState => $composableBuilder(
    column: $table.hydrationState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get geonameId =>
      $composableBuilder(column: $table.geonameId, builder: (column) => column);

  GeneratedColumn<String> get featureCode => $composableBuilder(
    column: $table.featureCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get adminLevel => $composableBuilder(
    column: $table.adminLevel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<int> get population => $composableBuilder(
    column: $table.population,
    builder: (column) => column,
  );

  GeneratedColumn<double> get importanceScore => $composableBuilder(
    column: $table.importanceScore,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isLoaded =>
      $composableBuilder(column: $table.isLoaded, builder: (column) => column);

  GeneratedColumn<int> get lastSeededAt => $composableBuilder(
    column: $table.lastSeededAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get poiHydrationState => $composableBuilder(
    column: $table.poiHydrationState,
    builder: (column) => column,
  );

  GeneratedColumn<int> get poisHydratedAt => $composableBuilder(
    column: $table.poisHydratedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isCapital =>
      $composableBuilder(column: $table.isCapital, builder: (column) => column);

  GeneratedColumn<bool> get userPromoted => $composableBuilder(
    column: $table.userPromoted,
    builder: (column) => column,
  );

  $$CountriesTableAnnotationComposer get countryId {
    final $$CountriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.countryId,
      referencedTable: $db.countries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CountriesTableAnnotationComposer(
            $db: $db,
            $table: $db.countries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> travelPlaceLocalizedNamesRefs<T extends Object>(
    Expression<T> Function($$TravelPlaceLocalizedNamesTableAnnotationComposer a)
    f,
  ) {
    final $$TravelPlaceLocalizedNamesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelPlaceLocalizedNames,
          getReferencedColumn: (t) => t.travelPlaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelPlaceLocalizedNamesTableAnnotationComposer(
                $db: $db,
                $table: $db.travelPlaceLocalizedNames,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> poisRefs<T extends Object>(
    Expression<T> Function($$PoisTableAnnotationComposer a) f,
  ) {
    final $$PoisTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.travelPlaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableAnnotationComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> memoryEntriesRefs<T extends Object>(
    Expression<T> Function($$MemoryEntriesTableAnnotationComposer a) f,
  ) {
    final $$MemoryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.travelPlaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TravelPlacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravelPlacesTable,
          TravelPlace,
          $$TravelPlacesTableFilterComposer,
          $$TravelPlacesTableOrderingComposer,
          $$TravelPlacesTableAnnotationComposer,
          $$TravelPlacesTableCreateCompanionBuilder,
          $$TravelPlacesTableUpdateCompanionBuilder,
          (TravelPlace, $$TravelPlacesTableReferences),
          TravelPlace,
          PrefetchHooks Function({
            bool countryId,
            bool travelPlaceLocalizedNamesRefs,
            bool poisRefs,
            bool memoryEntriesRefs,
          })
        > {
  $$TravelPlacesTableTableManager(_$AppDatabase db, $TravelPlacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravelPlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TravelPlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TravelPlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> countryId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> hydrationState = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> visitedAt = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<String?> geonameId = const Value.absent(),
                Value<String> featureCode = const Value.absent(),
                Value<int> adminLevel = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> population = const Value.absent(),
                Value<double> importanceScore = const Value.absent(),
                Value<bool> isLoaded = const Value.absent(),
                Value<int?> lastSeededAt = const Value.absent(),
                Value<String> poiHydrationState = const Value.absent(),
                Value<int?> poisHydratedAt = const Value.absent(),
                Value<bool> isCapital = const Value.absent(),
                Value<bool> userPromoted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelPlacesCompanion(
                id: id,
                countryId: countryId,
                name: name,
                source: source,
                hydrationState: hydrationState,
                status: status,
                visitedAt: visitedAt,
                lat: lat,
                lon: lon,
                geonameId: geonameId,
                featureCode: featureCode,
                adminLevel: adminLevel,
                parentId: parentId,
                population: population,
                importanceScore: importanceScore,
                isLoaded: isLoaded,
                lastSeededAt: lastSeededAt,
                poiHydrationState: poiHydrationState,
                poisHydratedAt: poisHydratedAt,
                isCapital: isCapital,
                userPromoted: userPromoted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String countryId,
                required String name,
                Value<String> source = const Value.absent(),
                Value<String> hydrationState = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> visitedAt = const Value.absent(),
                required double lat,
                required double lon,
                Value<String?> geonameId = const Value.absent(),
                Value<String> featureCode = const Value.absent(),
                Value<int> adminLevel = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> population = const Value.absent(),
                Value<double> importanceScore = const Value.absent(),
                Value<bool> isLoaded = const Value.absent(),
                Value<int?> lastSeededAt = const Value.absent(),
                Value<String> poiHydrationState = const Value.absent(),
                Value<int?> poisHydratedAt = const Value.absent(),
                Value<bool> isCapital = const Value.absent(),
                Value<bool> userPromoted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelPlacesCompanion.insert(
                id: id,
                countryId: countryId,
                name: name,
                source: source,
                hydrationState: hydrationState,
                status: status,
                visitedAt: visitedAt,
                lat: lat,
                lon: lon,
                geonameId: geonameId,
                featureCode: featureCode,
                adminLevel: adminLevel,
                parentId: parentId,
                population: population,
                importanceScore: importanceScore,
                isLoaded: isLoaded,
                lastSeededAt: lastSeededAt,
                poiHydrationState: poiHydrationState,
                poisHydratedAt: poisHydratedAt,
                isCapital: isCapital,
                userPromoted: userPromoted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TravelPlacesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                countryId = false,
                travelPlaceLocalizedNamesRefs = false,
                poisRefs = false,
                memoryEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (travelPlaceLocalizedNamesRefs)
                      db.travelPlaceLocalizedNames,
                    if (poisRefs) db.pois,
                    if (memoryEntriesRefs) db.memoryEntries,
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
                        if (countryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.countryId,
                                    referencedTable:
                                        $$TravelPlacesTableReferences
                                            ._countryIdTable(db),
                                    referencedColumn:
                                        $$TravelPlacesTableReferences
                                            ._countryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (travelPlaceLocalizedNamesRefs)
                        await $_getPrefetchedData<
                          TravelPlace,
                          $TravelPlacesTable,
                          TravelPlaceLocalizedName
                        >(
                          currentTable: table,
                          referencedTable: $$TravelPlacesTableReferences
                              ._travelPlaceLocalizedNamesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TravelPlacesTableReferences(
                                db,
                                table,
                                p0,
                              ).travelPlaceLocalizedNamesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.travelPlaceId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (poisRefs)
                        await $_getPrefetchedData<
                          TravelPlace,
                          $TravelPlacesTable,
                          Poi
                        >(
                          currentTable: table,
                          referencedTable: $$TravelPlacesTableReferences
                              ._poisRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TravelPlacesTableReferences(
                                db,
                                table,
                                p0,
                              ).poisRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.travelPlaceId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (memoryEntriesRefs)
                        await $_getPrefetchedData<
                          TravelPlace,
                          $TravelPlacesTable,
                          MemoryEntry
                        >(
                          currentTable: table,
                          referencedTable: $$TravelPlacesTableReferences
                              ._memoryEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TravelPlacesTableReferences(
                                db,
                                table,
                                p0,
                              ).memoryEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.travelPlaceId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TravelPlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravelPlacesTable,
      TravelPlace,
      $$TravelPlacesTableFilterComposer,
      $$TravelPlacesTableOrderingComposer,
      $$TravelPlacesTableAnnotationComposer,
      $$TravelPlacesTableCreateCompanionBuilder,
      $$TravelPlacesTableUpdateCompanionBuilder,
      (TravelPlace, $$TravelPlacesTableReferences),
      TravelPlace,
      PrefetchHooks Function({
        bool countryId,
        bool travelPlaceLocalizedNamesRefs,
        bool poisRefs,
        bool memoryEntriesRefs,
      })
    >;
typedef $$TravelPlaceLocalizedNamesTableCreateCompanionBuilder =
    TravelPlaceLocalizedNamesCompanion Function({
      Value<int> id,
      required String travelPlaceId,
      required String locale,
      required String name,
      Value<String> normalizedName,
      Value<bool> isPrimary,
      Value<String> source,
      required int fetchedAt,
    });
typedef $$TravelPlaceLocalizedNamesTableUpdateCompanionBuilder =
    TravelPlaceLocalizedNamesCompanion Function({
      Value<int> id,
      Value<String> travelPlaceId,
      Value<String> locale,
      Value<String> name,
      Value<String> normalizedName,
      Value<bool> isPrimary,
      Value<String> source,
      Value<int> fetchedAt,
    });

final class $$TravelPlaceLocalizedNamesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TravelPlaceLocalizedNamesTable,
          TravelPlaceLocalizedName
        > {
  $$TravelPlaceLocalizedNamesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TravelPlacesTable _travelPlaceIdTable(_$AppDatabase db) =>
      db.travelPlaces.createAlias(
        $_aliasNameGenerator(
          db.travelPlaceLocalizedNames.travelPlaceId,
          db.travelPlaces.id,
        ),
      );

  $$TravelPlacesTableProcessedTableManager get travelPlaceId {
    final $_column = $_itemColumn<String>('travel_place_id')!;

    final manager = $$TravelPlacesTableTableManager(
      $_db,
      $_db.travelPlaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_travelPlaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TravelPlaceLocalizedNamesTableFilterComposer
    extends Composer<_$AppDatabase, $TravelPlaceLocalizedNamesTable> {
  $$TravelPlaceLocalizedNamesTableFilterComposer({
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

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TravelPlacesTableFilterComposer get travelPlaceId {
    final $$TravelPlacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableFilterComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelPlaceLocalizedNamesTableOrderingComposer
    extends Composer<_$AppDatabase, $TravelPlaceLocalizedNamesTable> {
  $$TravelPlaceLocalizedNamesTableOrderingComposer({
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

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TravelPlacesTableOrderingComposer get travelPlaceId {
    final $$TravelPlacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableOrderingComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelPlaceLocalizedNamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravelPlaceLocalizedNamesTable> {
  $$TravelPlaceLocalizedNamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPrimary =>
      $composableBuilder(column: $table.isPrimary, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  $$TravelPlacesTableAnnotationComposer get travelPlaceId {
    final $$TravelPlacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableAnnotationComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelPlaceLocalizedNamesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravelPlaceLocalizedNamesTable,
          TravelPlaceLocalizedName,
          $$TravelPlaceLocalizedNamesTableFilterComposer,
          $$TravelPlaceLocalizedNamesTableOrderingComposer,
          $$TravelPlaceLocalizedNamesTableAnnotationComposer,
          $$TravelPlaceLocalizedNamesTableCreateCompanionBuilder,
          $$TravelPlaceLocalizedNamesTableUpdateCompanionBuilder,
          (
            TravelPlaceLocalizedName,
            $$TravelPlaceLocalizedNamesTableReferences,
          ),
          TravelPlaceLocalizedName,
          PrefetchHooks Function({bool travelPlaceId})
        > {
  $$TravelPlaceLocalizedNamesTableTableManager(
    _$AppDatabase db,
    $TravelPlaceLocalizedNamesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravelPlaceLocalizedNamesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$TravelPlaceLocalizedNamesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TravelPlaceLocalizedNamesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> travelPlaceId = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> normalizedName = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> fetchedAt = const Value.absent(),
              }) => TravelPlaceLocalizedNamesCompanion(
                id: id,
                travelPlaceId: travelPlaceId,
                locale: locale,
                name: name,
                normalizedName: normalizedName,
                isPrimary: isPrimary,
                source: source,
                fetchedAt: fetchedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String travelPlaceId,
                required String locale,
                required String name,
                Value<String> normalizedName = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<String> source = const Value.absent(),
                required int fetchedAt,
              }) => TravelPlaceLocalizedNamesCompanion.insert(
                id: id,
                travelPlaceId: travelPlaceId,
                locale: locale,
                name: name,
                normalizedName: normalizedName,
                isPrimary: isPrimary,
                source: source,
                fetchedAt: fetchedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TravelPlaceLocalizedNamesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({travelPlaceId = false}) {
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
                    if (travelPlaceId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.travelPlaceId,
                                referencedTable:
                                    $$TravelPlaceLocalizedNamesTableReferences
                                        ._travelPlaceIdTable(db),
                                referencedColumn:
                                    $$TravelPlaceLocalizedNamesTableReferences
                                        ._travelPlaceIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$TravelPlaceLocalizedNamesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravelPlaceLocalizedNamesTable,
      TravelPlaceLocalizedName,
      $$TravelPlaceLocalizedNamesTableFilterComposer,
      $$TravelPlaceLocalizedNamesTableOrderingComposer,
      $$TravelPlaceLocalizedNamesTableAnnotationComposer,
      $$TravelPlaceLocalizedNamesTableCreateCompanionBuilder,
      $$TravelPlaceLocalizedNamesTableUpdateCompanionBuilder,
      (TravelPlaceLocalizedName, $$TravelPlaceLocalizedNamesTableReferences),
      TravelPlaceLocalizedName,
      PrefetchHooks Function({bool travelPlaceId})
    >;
typedef $$PoisTableCreateCompanionBuilder =
    PoisCompanion Function({
      required String id,
      required String travelPlaceId,
      required String name,
      Value<String> source,
      Value<String> hydrationState,
      Value<String> type,
      Value<String> status,
      required double lat,
      required double lon,
      Value<bool> isPredefined,
      Value<bool> isUserCreated,
      Value<String?> otmXid,
      Value<String?> description,
      Value<String?> imageUrl,
      Value<int?> detailsHydratedAt,
      Value<String?> wikidataId,
      Value<int?> lastLocalizationFailedAt,
      Value<int> rowid,
    });
typedef $$PoisTableUpdateCompanionBuilder =
    PoisCompanion Function({
      Value<String> id,
      Value<String> travelPlaceId,
      Value<String> name,
      Value<String> source,
      Value<String> hydrationState,
      Value<String> type,
      Value<String> status,
      Value<double> lat,
      Value<double> lon,
      Value<bool> isPredefined,
      Value<bool> isUserCreated,
      Value<String?> otmXid,
      Value<String?> description,
      Value<String?> imageUrl,
      Value<int?> detailsHydratedAt,
      Value<String?> wikidataId,
      Value<int?> lastLocalizationFailedAt,
      Value<int> rowid,
    });

final class $$PoisTableReferences
    extends BaseReferences<_$AppDatabase, $PoisTable, Poi> {
  $$PoisTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TravelPlacesTable _travelPlaceIdTable(_$AppDatabase db) =>
      db.travelPlaces.createAlias(
        $_aliasNameGenerator(db.pois.travelPlaceId, db.travelPlaces.id),
      );

  $$TravelPlacesTableProcessedTableManager get travelPlaceId {
    final $_column = $_itemColumn<String>('travel_place_id')!;

    final manager = $$TravelPlacesTableTableManager(
      $_db,
      $_db.travelPlaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_travelPlaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PoiLocalizedNamesTable, List<PoiLocalizedName>>
  _poiLocalizedNamesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.poiLocalizedNames,
        aliasName: $_aliasNameGenerator(db.pois.id, db.poiLocalizedNames.poiId),
      );

  $$PoiLocalizedNamesTableProcessedTableManager get poiLocalizedNamesRefs {
    final manager = $$PoiLocalizedNamesTableTableManager(
      $_db,
      $_db.poiLocalizedNames,
    ).filter((f) => f.poiId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _poiLocalizedNamesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $PoiLocalizedContentsTable,
    List<PoiLocalizedContent>
  >
  _poiLocalizedContentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.poiLocalizedContents,
        aliasName: $_aliasNameGenerator(
          db.pois.id,
          db.poiLocalizedContents.poiId,
        ),
      );

  $$PoiLocalizedContentsTableProcessedTableManager
  get poiLocalizedContentsRefs {
    final manager = $$PoiLocalizedContentsTableTableManager(
      $_db,
      $_db.poiLocalizedContents,
    ).filter((f) => f.poiId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _poiLocalizedContentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MemoryEntriesTable, List<MemoryEntry>>
  _memoryEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.memoryEntries,
    aliasName: $_aliasNameGenerator(db.pois.id, db.memoryEntries.poiId),
  );

  $$MemoryEntriesTableProcessedTableManager get memoryEntriesRefs {
    final manager = $$MemoryEntriesTableTableManager(
      $_db,
      $_db.memoryEntries,
    ).filter((f) => f.poiId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_memoryEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PoisTableFilterComposer extends Composer<_$AppDatabase, $PoisTable> {
  $$PoisTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hydrationState => $composableBuilder(
    column: $table.hydrationState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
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

  ColumnFilters<bool> get isPredefined => $composableBuilder(
    column: $table.isPredefined,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isUserCreated => $composableBuilder(
    column: $table.isUserCreated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otmXid => $composableBuilder(
    column: $table.otmXid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get detailsHydratedAt => $composableBuilder(
    column: $table.detailsHydratedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wikidataId => $composableBuilder(
    column: $table.wikidataId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastLocalizationFailedAt => $composableBuilder(
    column: $table.lastLocalizationFailedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TravelPlacesTableFilterComposer get travelPlaceId {
    final $$TravelPlacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableFilterComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> poiLocalizedNamesRefs(
    Expression<bool> Function($$PoiLocalizedNamesTableFilterComposer f) f,
  ) {
    final $$PoiLocalizedNamesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.poiLocalizedNames,
      getReferencedColumn: (t) => t.poiId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoiLocalizedNamesTableFilterComposer(
            $db: $db,
            $table: $db.poiLocalizedNames,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> poiLocalizedContentsRefs(
    Expression<bool> Function($$PoiLocalizedContentsTableFilterComposer f) f,
  ) {
    final $$PoiLocalizedContentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.poiLocalizedContents,
      getReferencedColumn: (t) => t.poiId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoiLocalizedContentsTableFilterComposer(
            $db: $db,
            $table: $db.poiLocalizedContents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> memoryEntriesRefs(
    Expression<bool> Function($$MemoryEntriesTableFilterComposer f) f,
  ) {
    final $$MemoryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.poiId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PoisTableOrderingComposer extends Composer<_$AppDatabase, $PoisTable> {
  $$PoisTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hydrationState => $composableBuilder(
    column: $table.hydrationState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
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

  ColumnOrderings<bool> get isPredefined => $composableBuilder(
    column: $table.isPredefined,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isUserCreated => $composableBuilder(
    column: $table.isUserCreated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otmXid => $composableBuilder(
    column: $table.otmXid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get detailsHydratedAt => $composableBuilder(
    column: $table.detailsHydratedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wikidataId => $composableBuilder(
    column: $table.wikidataId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastLocalizationFailedAt => $composableBuilder(
    column: $table.lastLocalizationFailedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TravelPlacesTableOrderingComposer get travelPlaceId {
    final $$TravelPlacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableOrderingComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoisTableAnnotationComposer
    extends Composer<_$AppDatabase, $PoisTable> {
  $$PoisTableAnnotationComposer({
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

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get hydrationState => $composableBuilder(
    column: $table.hydrationState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<bool> get isPredefined => $composableBuilder(
    column: $table.isPredefined,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isUserCreated => $composableBuilder(
    column: $table.isUserCreated,
    builder: (column) => column,
  );

  GeneratedColumn<String> get otmXid =>
      $composableBuilder(column: $table.otmXid, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<int> get detailsHydratedAt => $composableBuilder(
    column: $table.detailsHydratedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get wikidataId => $composableBuilder(
    column: $table.wikidataId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastLocalizationFailedAt => $composableBuilder(
    column: $table.lastLocalizationFailedAt,
    builder: (column) => column,
  );

  $$TravelPlacesTableAnnotationComposer get travelPlaceId {
    final $$TravelPlacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableAnnotationComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> poiLocalizedNamesRefs<T extends Object>(
    Expression<T> Function($$PoiLocalizedNamesTableAnnotationComposer a) f,
  ) {
    final $$PoiLocalizedNamesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.poiLocalizedNames,
          getReferencedColumn: (t) => t.poiId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PoiLocalizedNamesTableAnnotationComposer(
                $db: $db,
                $table: $db.poiLocalizedNames,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> poiLocalizedContentsRefs<T extends Object>(
    Expression<T> Function($$PoiLocalizedContentsTableAnnotationComposer a) f,
  ) {
    final $$PoiLocalizedContentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.poiLocalizedContents,
          getReferencedColumn: (t) => t.poiId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PoiLocalizedContentsTableAnnotationComposer(
                $db: $db,
                $table: $db.poiLocalizedContents,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> memoryEntriesRefs<T extends Object>(
    Expression<T> Function($$MemoryEntriesTableAnnotationComposer a) f,
  ) {
    final $$MemoryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.poiId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PoisTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PoisTable,
          Poi,
          $$PoisTableFilterComposer,
          $$PoisTableOrderingComposer,
          $$PoisTableAnnotationComposer,
          $$PoisTableCreateCompanionBuilder,
          $$PoisTableUpdateCompanionBuilder,
          (Poi, $$PoisTableReferences),
          Poi,
          PrefetchHooks Function({
            bool travelPlaceId,
            bool poiLocalizedNamesRefs,
            bool poiLocalizedContentsRefs,
            bool memoryEntriesRefs,
          })
        > {
  $$PoisTableTableManager(_$AppDatabase db, $PoisTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PoisTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PoisTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PoisTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> travelPlaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> hydrationState = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<bool> isPredefined = const Value.absent(),
                Value<bool> isUserCreated = const Value.absent(),
                Value<String?> otmXid = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<int?> detailsHydratedAt = const Value.absent(),
                Value<String?> wikidataId = const Value.absent(),
                Value<int?> lastLocalizationFailedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PoisCompanion(
                id: id,
                travelPlaceId: travelPlaceId,
                name: name,
                source: source,
                hydrationState: hydrationState,
                type: type,
                status: status,
                lat: lat,
                lon: lon,
                isPredefined: isPredefined,
                isUserCreated: isUserCreated,
                otmXid: otmXid,
                description: description,
                imageUrl: imageUrl,
                detailsHydratedAt: detailsHydratedAt,
                wikidataId: wikidataId,
                lastLocalizationFailedAt: lastLocalizationFailedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String travelPlaceId,
                required String name,
                Value<String> source = const Value.absent(),
                Value<String> hydrationState = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> status = const Value.absent(),
                required double lat,
                required double lon,
                Value<bool> isPredefined = const Value.absent(),
                Value<bool> isUserCreated = const Value.absent(),
                Value<String?> otmXid = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<int?> detailsHydratedAt = const Value.absent(),
                Value<String?> wikidataId = const Value.absent(),
                Value<int?> lastLocalizationFailedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PoisCompanion.insert(
                id: id,
                travelPlaceId: travelPlaceId,
                name: name,
                source: source,
                hydrationState: hydrationState,
                type: type,
                status: status,
                lat: lat,
                lon: lon,
                isPredefined: isPredefined,
                isUserCreated: isUserCreated,
                otmXid: otmXid,
                description: description,
                imageUrl: imageUrl,
                detailsHydratedAt: detailsHydratedAt,
                wikidataId: wikidataId,
                lastLocalizationFailedAt: lastLocalizationFailedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$PoisTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                travelPlaceId = false,
                poiLocalizedNamesRefs = false,
                poiLocalizedContentsRefs = false,
                memoryEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (poiLocalizedNamesRefs) db.poiLocalizedNames,
                    if (poiLocalizedContentsRefs) db.poiLocalizedContents,
                    if (memoryEntriesRefs) db.memoryEntries,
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
                        if (travelPlaceId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.travelPlaceId,
                                    referencedTable: $$PoisTableReferences
                                        ._travelPlaceIdTable(db),
                                    referencedColumn: $$PoisTableReferences
                                        ._travelPlaceIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (poiLocalizedNamesRefs)
                        await $_getPrefetchedData<
                          Poi,
                          $PoisTable,
                          PoiLocalizedName
                        >(
                          currentTable: table,
                          referencedTable: $$PoisTableReferences
                              ._poiLocalizedNamesRefsTable(db),
                          managerFromTypedResult: (p0) => $$PoisTableReferences(
                            db,
                            table,
                            p0,
                          ).poiLocalizedNamesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.poiId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (poiLocalizedContentsRefs)
                        await $_getPrefetchedData<
                          Poi,
                          $PoisTable,
                          PoiLocalizedContent
                        >(
                          currentTable: table,
                          referencedTable: $$PoisTableReferences
                              ._poiLocalizedContentsRefsTable(db),
                          managerFromTypedResult: (p0) => $$PoisTableReferences(
                            db,
                            table,
                            p0,
                          ).poiLocalizedContentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.poiId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (memoryEntriesRefs)
                        await $_getPrefetchedData<Poi, $PoisTable, MemoryEntry>(
                          currentTable: table,
                          referencedTable: $$PoisTableReferences
                              ._memoryEntriesRefsTable(db),
                          managerFromTypedResult: (p0) => $$PoisTableReferences(
                            db,
                            table,
                            p0,
                          ).memoryEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.poiId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PoisTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PoisTable,
      Poi,
      $$PoisTableFilterComposer,
      $$PoisTableOrderingComposer,
      $$PoisTableAnnotationComposer,
      $$PoisTableCreateCompanionBuilder,
      $$PoisTableUpdateCompanionBuilder,
      (Poi, $$PoisTableReferences),
      Poi,
      PrefetchHooks Function({
        bool travelPlaceId,
        bool poiLocalizedNamesRefs,
        bool poiLocalizedContentsRefs,
        bool memoryEntriesRefs,
      })
    >;
typedef $$PoiLocalizedNamesTableCreateCompanionBuilder =
    PoiLocalizedNamesCompanion Function({
      Value<int> id,
      required String poiId,
      required String locale,
      required String name,
      Value<String> normalizedName,
      Value<bool> isPrimary,
      Value<String> source,
      required int fetchedAt,
    });
typedef $$PoiLocalizedNamesTableUpdateCompanionBuilder =
    PoiLocalizedNamesCompanion Function({
      Value<int> id,
      Value<String> poiId,
      Value<String> locale,
      Value<String> name,
      Value<String> normalizedName,
      Value<bool> isPrimary,
      Value<String> source,
      Value<int> fetchedAt,
    });

final class $$PoiLocalizedNamesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PoiLocalizedNamesTable,
          PoiLocalizedName
        > {
  $$PoiLocalizedNamesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PoisTable _poiIdTable(_$AppDatabase db) => db.pois.createAlias(
    $_aliasNameGenerator(db.poiLocalizedNames.poiId, db.pois.id),
  );

  $$PoisTableProcessedTableManager get poiId {
    final $_column = $_itemColumn<String>('poi_id')!;

    final manager = $$PoisTableTableManager(
      $_db,
      $_db.pois,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_poiIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PoiLocalizedNamesTableFilterComposer
    extends Composer<_$AppDatabase, $PoiLocalizedNamesTable> {
  $$PoiLocalizedNamesTableFilterComposer({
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

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PoisTableFilterComposer get poiId {
    final $$PoisTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableFilterComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoiLocalizedNamesTableOrderingComposer
    extends Composer<_$AppDatabase, $PoiLocalizedNamesTable> {
  $$PoiLocalizedNamesTableOrderingComposer({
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

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PoisTableOrderingComposer get poiId {
    final $$PoisTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableOrderingComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoiLocalizedNamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PoiLocalizedNamesTable> {
  $$PoiLocalizedNamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPrimary =>
      $composableBuilder(column: $table.isPrimary, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  $$PoisTableAnnotationComposer get poiId {
    final $$PoisTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableAnnotationComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoiLocalizedNamesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PoiLocalizedNamesTable,
          PoiLocalizedName,
          $$PoiLocalizedNamesTableFilterComposer,
          $$PoiLocalizedNamesTableOrderingComposer,
          $$PoiLocalizedNamesTableAnnotationComposer,
          $$PoiLocalizedNamesTableCreateCompanionBuilder,
          $$PoiLocalizedNamesTableUpdateCompanionBuilder,
          (PoiLocalizedName, $$PoiLocalizedNamesTableReferences),
          PoiLocalizedName,
          PrefetchHooks Function({bool poiId})
        > {
  $$PoiLocalizedNamesTableTableManager(
    _$AppDatabase db,
    $PoiLocalizedNamesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PoiLocalizedNamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PoiLocalizedNamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PoiLocalizedNamesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> poiId = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> normalizedName = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> fetchedAt = const Value.absent(),
              }) => PoiLocalizedNamesCompanion(
                id: id,
                poiId: poiId,
                locale: locale,
                name: name,
                normalizedName: normalizedName,
                isPrimary: isPrimary,
                source: source,
                fetchedAt: fetchedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String poiId,
                required String locale,
                required String name,
                Value<String> normalizedName = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<String> source = const Value.absent(),
                required int fetchedAt,
              }) => PoiLocalizedNamesCompanion.insert(
                id: id,
                poiId: poiId,
                locale: locale,
                name: name,
                normalizedName: normalizedName,
                isPrimary: isPrimary,
                source: source,
                fetchedAt: fetchedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PoiLocalizedNamesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({poiId = false}) {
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
                    if (poiId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.poiId,
                                referencedTable:
                                    $$PoiLocalizedNamesTableReferences
                                        ._poiIdTable(db),
                                referencedColumn:
                                    $$PoiLocalizedNamesTableReferences
                                        ._poiIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$PoiLocalizedNamesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PoiLocalizedNamesTable,
      PoiLocalizedName,
      $$PoiLocalizedNamesTableFilterComposer,
      $$PoiLocalizedNamesTableOrderingComposer,
      $$PoiLocalizedNamesTableAnnotationComposer,
      $$PoiLocalizedNamesTableCreateCompanionBuilder,
      $$PoiLocalizedNamesTableUpdateCompanionBuilder,
      (PoiLocalizedName, $$PoiLocalizedNamesTableReferences),
      PoiLocalizedName,
      PrefetchHooks Function({bool poiId})
    >;
typedef $$PoiLocalizedContentsTableCreateCompanionBuilder =
    PoiLocalizedContentsCompanion Function({
      Value<int> id,
      required String poiId,
      required String locale,
      Value<String> contentType,
      Value<String?> title,
      Value<String?> body,
      Value<String> source,
      required int fetchedAt,
    });
typedef $$PoiLocalizedContentsTableUpdateCompanionBuilder =
    PoiLocalizedContentsCompanion Function({
      Value<int> id,
      Value<String> poiId,
      Value<String> locale,
      Value<String> contentType,
      Value<String?> title,
      Value<String?> body,
      Value<String> source,
      Value<int> fetchedAt,
    });

final class $$PoiLocalizedContentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PoiLocalizedContentsTable,
          PoiLocalizedContent
        > {
  $$PoiLocalizedContentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PoisTable _poiIdTable(_$AppDatabase db) => db.pois.createAlias(
    $_aliasNameGenerator(db.poiLocalizedContents.poiId, db.pois.id),
  );

  $$PoisTableProcessedTableManager get poiId {
    final $_column = $_itemColumn<String>('poi_id')!;

    final manager = $$PoisTableTableManager(
      $_db,
      $_db.pois,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_poiIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PoiLocalizedContentsTableFilterComposer
    extends Composer<_$AppDatabase, $PoiLocalizedContentsTable> {
  $$PoiLocalizedContentsTableFilterComposer({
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

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentType => $composableBuilder(
    column: $table.contentType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PoisTableFilterComposer get poiId {
    final $$PoisTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableFilterComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoiLocalizedContentsTableOrderingComposer
    extends Composer<_$AppDatabase, $PoiLocalizedContentsTable> {
  $$PoiLocalizedContentsTableOrderingComposer({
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

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentType => $composableBuilder(
    column: $table.contentType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PoisTableOrderingComposer get poiId {
    final $$PoisTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableOrderingComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoiLocalizedContentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PoiLocalizedContentsTable> {
  $$PoiLocalizedContentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get contentType => $composableBuilder(
    column: $table.contentType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  $$PoisTableAnnotationComposer get poiId {
    final $$PoisTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableAnnotationComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PoiLocalizedContentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PoiLocalizedContentsTable,
          PoiLocalizedContent,
          $$PoiLocalizedContentsTableFilterComposer,
          $$PoiLocalizedContentsTableOrderingComposer,
          $$PoiLocalizedContentsTableAnnotationComposer,
          $$PoiLocalizedContentsTableCreateCompanionBuilder,
          $$PoiLocalizedContentsTableUpdateCompanionBuilder,
          (PoiLocalizedContent, $$PoiLocalizedContentsTableReferences),
          PoiLocalizedContent,
          PrefetchHooks Function({bool poiId})
        > {
  $$PoiLocalizedContentsTableTableManager(
    _$AppDatabase db,
    $PoiLocalizedContentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PoiLocalizedContentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PoiLocalizedContentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PoiLocalizedContentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> poiId = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> contentType = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> fetchedAt = const Value.absent(),
              }) => PoiLocalizedContentsCompanion(
                id: id,
                poiId: poiId,
                locale: locale,
                contentType: contentType,
                title: title,
                body: body,
                source: source,
                fetchedAt: fetchedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String poiId,
                required String locale,
                Value<String> contentType = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<String> source = const Value.absent(),
                required int fetchedAt,
              }) => PoiLocalizedContentsCompanion.insert(
                id: id,
                poiId: poiId,
                locale: locale,
                contentType: contentType,
                title: title,
                body: body,
                source: source,
                fetchedAt: fetchedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PoiLocalizedContentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({poiId = false}) {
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
                    if (poiId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.poiId,
                                referencedTable:
                                    $$PoiLocalizedContentsTableReferences
                                        ._poiIdTable(db),
                                referencedColumn:
                                    $$PoiLocalizedContentsTableReferences
                                        ._poiIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$PoiLocalizedContentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PoiLocalizedContentsTable,
      PoiLocalizedContent,
      $$PoiLocalizedContentsTableFilterComposer,
      $$PoiLocalizedContentsTableOrderingComposer,
      $$PoiLocalizedContentsTableAnnotationComposer,
      $$PoiLocalizedContentsTableCreateCompanionBuilder,
      $$PoiLocalizedContentsTableUpdateCompanionBuilder,
      (PoiLocalizedContent, $$PoiLocalizedContentsTableReferences),
      PoiLocalizedContent,
      PrefetchHooks Function({bool poiId})
    >;
typedef $$TripsTableCreateCompanionBuilder =
    TripsCompanion Function({
      required String id,
      required String title,
      Value<String?> coverPhotoPath,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$TripsTableUpdateCompanionBuilder =
    TripsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> coverPhotoPath,
      Value<int> createdAt,
      Value<int> rowid,
    });

final class $$TripsTableReferences
    extends BaseReferences<_$AppDatabase, $TripsTable, Trip> {
  $$TripsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MemoryEntriesTable, List<MemoryEntry>>
  _memoryEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.memoryEntries,
    aliasName: $_aliasNameGenerator(db.trips.id, db.memoryEntries.tripId),
  );

  $$MemoryEntriesTableProcessedTableManager get memoryEntriesRefs {
    final manager = $$MemoryEntriesTableTableManager(
      $_db,
      $_db.memoryEntries,
    ).filter((f) => f.tripId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_memoryEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TravelBookProjectsTable, List<TravelBookProject>>
  _travelBookProjectsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.travelBookProjects,
        aliasName: $_aliasNameGenerator(
          db.trips.id,
          db.travelBookProjects.sourceTripId,
        ),
      );

  $$TravelBookProjectsTableProcessedTableManager get travelBookProjectsRefs {
    final manager = $$TravelBookProjectsTableTableManager(
      $_db,
      $_db.travelBookProjects,
    ).filter((f) => f.sourceTripId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelBookProjectsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TripsTableFilterComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPhotoPath => $composableBuilder(
    column: $table.coverPhotoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> memoryEntriesRefs(
    Expression<bool> Function($$MemoryEntriesTableFilterComposer f) f,
  ) {
    final $$MemoryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.tripId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> travelBookProjectsRefs(
    Expression<bool> Function($$TravelBookProjectsTableFilterComposer f) f,
  ) {
    final $$TravelBookProjectsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelBookProjects,
      getReferencedColumn: (t) => t.sourceTripId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookProjectsTableFilterComposer(
            $db: $db,
            $table: $db.travelBookProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TripsTableOrderingComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPhotoPath => $composableBuilder(
    column: $table.coverPhotoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TripsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get coverPhotoPath => $composableBuilder(
    column: $table.coverPhotoPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> memoryEntriesRefs<T extends Object>(
    Expression<T> Function($$MemoryEntriesTableAnnotationComposer a) f,
  ) {
    final $$MemoryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.tripId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> travelBookProjectsRefs<T extends Object>(
    Expression<T> Function($$TravelBookProjectsTableAnnotationComposer a) f,
  ) {
    final $$TravelBookProjectsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookProjects,
          getReferencedColumn: (t) => t.sourceTripId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookProjectsTableAnnotationComposer(
                $db: $db,
                $table: $db.travelBookProjects,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TripsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TripsTable,
          Trip,
          $$TripsTableFilterComposer,
          $$TripsTableOrderingComposer,
          $$TripsTableAnnotationComposer,
          $$TripsTableCreateCompanionBuilder,
          $$TripsTableUpdateCompanionBuilder,
          (Trip, $$TripsTableReferences),
          Trip,
          PrefetchHooks Function({
            bool memoryEntriesRefs,
            bool travelBookProjectsRefs,
          })
        > {
  $$TripsTableTableManager(_$AppDatabase db, $TripsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> coverPhotoPath = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion(
                id: id,
                title: title,
                coverPhotoPath: coverPhotoPath,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> coverPhotoPath = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion.insert(
                id: id,
                title: title,
                coverPhotoPath: coverPhotoPath,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$TripsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({memoryEntriesRefs = false, travelBookProjectsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (memoryEntriesRefs) db.memoryEntries,
                    if (travelBookProjectsRefs) db.travelBookProjects,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (memoryEntriesRefs)
                        await $_getPrefetchedData<
                          Trip,
                          $TripsTable,
                          MemoryEntry
                        >(
                          currentTable: table,
                          referencedTable: $$TripsTableReferences
                              ._memoryEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TripsTableReferences(
                                db,
                                table,
                                p0,
                              ).memoryEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.tripId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (travelBookProjectsRefs)
                        await $_getPrefetchedData<
                          Trip,
                          $TripsTable,
                          TravelBookProject
                        >(
                          currentTable: table,
                          referencedTable: $$TripsTableReferences
                              ._travelBookProjectsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TripsTableReferences(
                                db,
                                table,
                                p0,
                              ).travelBookProjectsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sourceTripId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TripsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TripsTable,
      Trip,
      $$TripsTableFilterComposer,
      $$TripsTableOrderingComposer,
      $$TripsTableAnnotationComposer,
      $$TripsTableCreateCompanionBuilder,
      $$TripsTableUpdateCompanionBuilder,
      (Trip, $$TripsTableReferences),
      Trip,
      PrefetchHooks Function({
        bool memoryEntriesRefs,
        bool travelBookProjectsRefs,
      })
    >;
typedef $$MemoryEntriesTableCreateCompanionBuilder =
    MemoryEntriesCompanion Function({
      required String id,
      Value<String?> poiId,
      Value<String?> travelPlaceId,
      Value<String?> tripId,
      Value<String?> title,
      Value<String?> note,
      required int entryDateTime,
      Value<int?> rating,
      Value<int> rowid,
    });
typedef $$MemoryEntriesTableUpdateCompanionBuilder =
    MemoryEntriesCompanion Function({
      Value<String> id,
      Value<String?> poiId,
      Value<String?> travelPlaceId,
      Value<String?> tripId,
      Value<String?> title,
      Value<String?> note,
      Value<int> entryDateTime,
      Value<int?> rating,
      Value<int> rowid,
    });

final class $$MemoryEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $MemoryEntriesTable, MemoryEntry> {
  $$MemoryEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PoisTable _poiIdTable(_$AppDatabase db) => db.pois.createAlias(
    $_aliasNameGenerator(db.memoryEntries.poiId, db.pois.id),
  );

  $$PoisTableProcessedTableManager? get poiId {
    final $_column = $_itemColumn<String>('poi_id');
    if ($_column == null) return null;
    final manager = $$PoisTableTableManager(
      $_db,
      $_db.pois,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_poiIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TravelPlacesTable _travelPlaceIdTable(_$AppDatabase db) =>
      db.travelPlaces.createAlias(
        $_aliasNameGenerator(
          db.memoryEntries.travelPlaceId,
          db.travelPlaces.id,
        ),
      );

  $$TravelPlacesTableProcessedTableManager? get travelPlaceId {
    final $_column = $_itemColumn<String>('travel_place_id');
    if ($_column == null) return null;
    final manager = $$TravelPlacesTableTableManager(
      $_db,
      $_db.travelPlaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_travelPlaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TripsTable _tripIdTable(_$AppDatabase db) => db.trips.createAlias(
    $_aliasNameGenerator(db.memoryEntries.tripId, db.trips.id),
  );

  $$TripsTableProcessedTableManager? get tripId {
    final $_column = $_itemColumn<String>('trip_id');
    if ($_column == null) return null;
    final manager = $$TripsTableTableManager(
      $_db,
      $_db.trips,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tripIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PhotosTable, List<Photo>> _photosRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.photos,
    aliasName: $_aliasNameGenerator(
      db.memoryEntries.id,
      db.photos.memoryEntryId,
    ),
  );

  $$PhotosTableProcessedTableManager get photosRefs {
    final manager = $$PhotosTableTableManager(
      $_db,
      $_db.photos,
    ).filter((f) => f.memoryEntryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_photosRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $TravelBookMemorySelectionsTable,
    List<TravelBookMemorySelection>
  >
  _travelBookMemorySelectionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.travelBookMemorySelections,
        aliasName: $_aliasNameGenerator(
          db.memoryEntries.id,
          db.travelBookMemorySelections.memoryId,
        ),
      );

  $$TravelBookMemorySelectionsTableProcessedTableManager
  get travelBookMemorySelectionsRefs {
    final manager = $$TravelBookMemorySelectionsTableTableManager(
      $_db,
      $_db.travelBookMemorySelections,
    ).filter((f) => f.memoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelBookMemorySelectionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TravelBookPagesTable, List<TravelBookPage>>
  _travelBookPagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.travelBookPages,
    aliasName: $_aliasNameGenerator(
      db.memoryEntries.id,
      db.travelBookPages.memoryId,
    ),
  );

  $$TravelBookPagesTableProcessedTableManager get travelBookPagesRefs {
    final manager = $$TravelBookPagesTableTableManager(
      $_db,
      $_db.travelBookPages,
    ).filter((f) => f.memoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelBookPagesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MemoryEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $MemoryEntriesTable> {
  $$MemoryEntriesTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get entryDateTime => $composableBuilder(
    column: $table.entryDateTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  $$PoisTableFilterComposer get poiId {
    final $$PoisTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableFilterComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TravelPlacesTableFilterComposer get travelPlaceId {
    final $$TravelPlacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableFilterComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TripsTableFilterComposer get tripId {
    final $$TripsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tripId,
      referencedTable: $db.trips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TripsTableFilterComposer(
            $db: $db,
            $table: $db.trips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> photosRefs(
    Expression<bool> Function($$PhotosTableFilterComposer f) f,
  ) {
    final $$PhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.memoryEntryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotosTableFilterComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> travelBookMemorySelectionsRefs(
    Expression<bool> Function($$TravelBookMemorySelectionsTableFilterComposer f)
    f,
  ) {
    final $$TravelBookMemorySelectionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookMemorySelections,
          getReferencedColumn: (t) => t.memoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookMemorySelectionsTableFilterComposer(
                $db: $db,
                $table: $db.travelBookMemorySelections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> travelBookPagesRefs(
    Expression<bool> Function($$TravelBookPagesTableFilterComposer f) f,
  ) {
    final $$TravelBookPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelBookPages,
      getReferencedColumn: (t) => t.memoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookPagesTableFilterComposer(
            $db: $db,
            $table: $db.travelBookPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MemoryEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $MemoryEntriesTable> {
  $$MemoryEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get entryDateTime => $composableBuilder(
    column: $table.entryDateTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  $$PoisTableOrderingComposer get poiId {
    final $$PoisTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableOrderingComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TravelPlacesTableOrderingComposer get travelPlaceId {
    final $$TravelPlacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableOrderingComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TripsTableOrderingComposer get tripId {
    final $$TripsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tripId,
      referencedTable: $db.trips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TripsTableOrderingComposer(
            $db: $db,
            $table: $db.trips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MemoryEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MemoryEntriesTable> {
  $$MemoryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get entryDateTime => $composableBuilder(
    column: $table.entryDateTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  $$PoisTableAnnotationComposer get poiId {
    final $$PoisTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poiId,
      referencedTable: $db.pois,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PoisTableAnnotationComposer(
            $db: $db,
            $table: $db.pois,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TravelPlacesTableAnnotationComposer get travelPlaceId {
    final $$TravelPlacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.travelPlaceId,
      referencedTable: $db.travelPlaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelPlacesTableAnnotationComposer(
            $db: $db,
            $table: $db.travelPlaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TripsTableAnnotationComposer get tripId {
    final $$TripsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tripId,
      referencedTable: $db.trips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TripsTableAnnotationComposer(
            $db: $db,
            $table: $db.trips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> photosRefs<T extends Object>(
    Expression<T> Function($$PhotosTableAnnotationComposer a) f,
  ) {
    final $$PhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.memoryEntryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> travelBookMemorySelectionsRefs<T extends Object>(
    Expression<T> Function(
      $$TravelBookMemorySelectionsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$TravelBookMemorySelectionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookMemorySelections,
          getReferencedColumn: (t) => t.memoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookMemorySelectionsTableAnnotationComposer(
                $db: $db,
                $table: $db.travelBookMemorySelections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> travelBookPagesRefs<T extends Object>(
    Expression<T> Function($$TravelBookPagesTableAnnotationComposer a) f,
  ) {
    final $$TravelBookPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelBookPages,
      getReferencedColumn: (t) => t.memoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.travelBookPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MemoryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MemoryEntriesTable,
          MemoryEntry,
          $$MemoryEntriesTableFilterComposer,
          $$MemoryEntriesTableOrderingComposer,
          $$MemoryEntriesTableAnnotationComposer,
          $$MemoryEntriesTableCreateCompanionBuilder,
          $$MemoryEntriesTableUpdateCompanionBuilder,
          (MemoryEntry, $$MemoryEntriesTableReferences),
          MemoryEntry,
          PrefetchHooks Function({
            bool poiId,
            bool travelPlaceId,
            bool tripId,
            bool photosRefs,
            bool travelBookMemorySelectionsRefs,
            bool travelBookPagesRefs,
          })
        > {
  $$MemoryEntriesTableTableManager(_$AppDatabase db, $MemoryEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MemoryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MemoryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MemoryEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> poiId = const Value.absent(),
                Value<String?> travelPlaceId = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> entryDateTime = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MemoryEntriesCompanion(
                id: id,
                poiId: poiId,
                travelPlaceId: travelPlaceId,
                tripId: tripId,
                title: title,
                note: note,
                entryDateTime: entryDateTime,
                rating: rating,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> poiId = const Value.absent(),
                Value<String?> travelPlaceId = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required int entryDateTime,
                Value<int?> rating = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MemoryEntriesCompanion.insert(
                id: id,
                poiId: poiId,
                travelPlaceId: travelPlaceId,
                tripId: tripId,
                title: title,
                note: note,
                entryDateTime: entryDateTime,
                rating: rating,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MemoryEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                poiId = false,
                travelPlaceId = false,
                tripId = false,
                photosRefs = false,
                travelBookMemorySelectionsRefs = false,
                travelBookPagesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (photosRefs) db.photos,
                    if (travelBookMemorySelectionsRefs)
                      db.travelBookMemorySelections,
                    if (travelBookPagesRefs) db.travelBookPages,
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
                        if (poiId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.poiId,
                                    referencedTable:
                                        $$MemoryEntriesTableReferences
                                            ._poiIdTable(db),
                                    referencedColumn:
                                        $$MemoryEntriesTableReferences
                                            ._poiIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (travelPlaceId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.travelPlaceId,
                                    referencedTable:
                                        $$MemoryEntriesTableReferences
                                            ._travelPlaceIdTable(db),
                                    referencedColumn:
                                        $$MemoryEntriesTableReferences
                                            ._travelPlaceIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (tripId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.tripId,
                                    referencedTable:
                                        $$MemoryEntriesTableReferences
                                            ._tripIdTable(db),
                                    referencedColumn:
                                        $$MemoryEntriesTableReferences
                                            ._tripIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (photosRefs)
                        await $_getPrefetchedData<
                          MemoryEntry,
                          $MemoryEntriesTable,
                          Photo
                        >(
                          currentTable: table,
                          referencedTable: $$MemoryEntriesTableReferences
                              ._photosRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MemoryEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).photosRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.memoryEntryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (travelBookMemorySelectionsRefs)
                        await $_getPrefetchedData<
                          MemoryEntry,
                          $MemoryEntriesTable,
                          TravelBookMemorySelection
                        >(
                          currentTable: table,
                          referencedTable: $$MemoryEntriesTableReferences
                              ._travelBookMemorySelectionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MemoryEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).travelBookMemorySelectionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.memoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (travelBookPagesRefs)
                        await $_getPrefetchedData<
                          MemoryEntry,
                          $MemoryEntriesTable,
                          TravelBookPage
                        >(
                          currentTable: table,
                          referencedTable: $$MemoryEntriesTableReferences
                              ._travelBookPagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MemoryEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).travelBookPagesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.memoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MemoryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MemoryEntriesTable,
      MemoryEntry,
      $$MemoryEntriesTableFilterComposer,
      $$MemoryEntriesTableOrderingComposer,
      $$MemoryEntriesTableAnnotationComposer,
      $$MemoryEntriesTableCreateCompanionBuilder,
      $$MemoryEntriesTableUpdateCompanionBuilder,
      (MemoryEntry, $$MemoryEntriesTableReferences),
      MemoryEntry,
      PrefetchHooks Function({
        bool poiId,
        bool travelPlaceId,
        bool tripId,
        bool photosRefs,
        bool travelBookMemorySelectionsRefs,
        bool travelBookPagesRefs,
      })
    >;
typedef $$PhotosTableCreateCompanionBuilder =
    PhotosCompanion Function({
      required String id,
      required String memoryEntryId,
      required String localPath,
      Value<String?> thumbnailPath,
      required int createdAt,
      Value<String?> exifData,
      Value<int> rowid,
    });
typedef $$PhotosTableUpdateCompanionBuilder =
    PhotosCompanion Function({
      Value<String> id,
      Value<String> memoryEntryId,
      Value<String> localPath,
      Value<String?> thumbnailPath,
      Value<int> createdAt,
      Value<String?> exifData,
      Value<int> rowid,
    });

final class $$PhotosTableReferences
    extends BaseReferences<_$AppDatabase, $PhotosTable, Photo> {
  $$PhotosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MemoryEntriesTable _memoryEntryIdTable(_$AppDatabase db) =>
      db.memoryEntries.createAlias(
        $_aliasNameGenerator(db.photos.memoryEntryId, db.memoryEntries.id),
      );

  $$MemoryEntriesTableProcessedTableManager get memoryEntryId {
    final $_column = $_itemColumn<String>('memory_entry_id')!;

    final manager = $$MemoryEntriesTableTableManager(
      $_db,
      $_db.memoryEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_memoryEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $TravelBookPhotoMetricsTable,
    List<TravelBookPhotoMetric>
  >
  _travelBookPhotoMetricsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.travelBookPhotoMetrics,
        aliasName: $_aliasNameGenerator(
          db.photos.id,
          db.travelBookPhotoMetrics.photoId,
        ),
      );

  $$TravelBookPhotoMetricsTableProcessedTableManager
  get travelBookPhotoMetricsRefs {
    final manager = $$TravelBookPhotoMetricsTableTableManager(
      $_db,
      $_db.travelBookPhotoMetrics,
    ).filter((f) => f.photoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelBookPhotoMetricsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PhotosTableFilterComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableFilterComposer({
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

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exifData => $composableBuilder(
    column: $table.exifData,
    builder: (column) => ColumnFilters(column),
  );

  $$MemoryEntriesTableFilterComposer get memoryEntryId {
    final $$MemoryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryEntryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> travelBookPhotoMetricsRefs(
    Expression<bool> Function($$TravelBookPhotoMetricsTableFilterComposer f) f,
  ) {
    final $$TravelBookPhotoMetricsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookPhotoMetrics,
          getReferencedColumn: (t) => t.photoId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookPhotoMetricsTableFilterComposer(
                $db: $db,
                $table: $db.travelBookPhotoMetrics,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableOrderingComposer({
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

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exifData => $composableBuilder(
    column: $table.exifData,
    builder: (column) => ColumnOrderings(column),
  );

  $$MemoryEntriesTableOrderingComposer get memoryEntryId {
    final $$MemoryEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryEntryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get exifData =>
      $composableBuilder(column: $table.exifData, builder: (column) => column);

  $$MemoryEntriesTableAnnotationComposer get memoryEntryId {
    final $$MemoryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryEntryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> travelBookPhotoMetricsRefs<T extends Object>(
    Expression<T> Function($$TravelBookPhotoMetricsTableAnnotationComposer a) f,
  ) {
    final $$TravelBookPhotoMetricsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookPhotoMetrics,
          getReferencedColumn: (t) => t.photoId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookPhotoMetricsTableAnnotationComposer(
                $db: $db,
                $table: $db.travelBookPhotoMetrics,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PhotosTable,
          Photo,
          $$PhotosTableFilterComposer,
          $$PhotosTableOrderingComposer,
          $$PhotosTableAnnotationComposer,
          $$PhotosTableCreateCompanionBuilder,
          $$PhotosTableUpdateCompanionBuilder,
          (Photo, $$PhotosTableReferences),
          Photo,
          PrefetchHooks Function({
            bool memoryEntryId,
            bool travelBookPhotoMetricsRefs,
          })
        > {
  $$PhotosTableTableManager(_$AppDatabase db, $PhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> memoryEntryId = const Value.absent(),
                Value<String> localPath = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String?> exifData = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion(
                id: id,
                memoryEntryId: memoryEntryId,
                localPath: localPath,
                thumbnailPath: thumbnailPath,
                createdAt: createdAt,
                exifData: exifData,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String memoryEntryId,
                required String localPath,
                Value<String?> thumbnailPath = const Value.absent(),
                required int createdAt,
                Value<String?> exifData = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion.insert(
                id: id,
                memoryEntryId: memoryEntryId,
                localPath: localPath,
                thumbnailPath: thumbnailPath,
                createdAt: createdAt,
                exifData: exifData,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$PhotosTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({memoryEntryId = false, travelBookPhotoMetricsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (travelBookPhotoMetricsRefs) db.travelBookPhotoMetrics,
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
                        if (memoryEntryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.memoryEntryId,
                                    referencedTable: $$PhotosTableReferences
                                        ._memoryEntryIdTable(db),
                                    referencedColumn: $$PhotosTableReferences
                                        ._memoryEntryIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (travelBookPhotoMetricsRefs)
                        await $_getPrefetchedData<
                          Photo,
                          $PhotosTable,
                          TravelBookPhotoMetric
                        >(
                          currentTable: table,
                          referencedTable: $$PhotosTableReferences
                              ._travelBookPhotoMetricsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PhotosTableReferences(
                                db,
                                table,
                                p0,
                              ).travelBookPhotoMetricsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.photoId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PhotosTable,
      Photo,
      $$PhotosTableFilterComposer,
      $$PhotosTableOrderingComposer,
      $$PhotosTableAnnotationComposer,
      $$PhotosTableCreateCompanionBuilder,
      $$PhotosTableUpdateCompanionBuilder,
      (Photo, $$PhotosTableReferences),
      Photo,
      PrefetchHooks Function({
        bool memoryEntryId,
        bool travelBookPhotoMetricsRefs,
      })
    >;
typedef $$NearbyCacheTableCreateCompanionBuilder =
    NearbyCacheCompanion Function({
      Value<int> id,
      required double latGrid,
      required double lonGrid,
      Value<int> radiusM,
      Value<String> locale,
      required String responseJson,
      required int fetchedAt,
    });
typedef $$NearbyCacheTableUpdateCompanionBuilder =
    NearbyCacheCompanion Function({
      Value<int> id,
      Value<double> latGrid,
      Value<double> lonGrid,
      Value<int> radiusM,
      Value<String> locale,
      Value<String> responseJson,
      Value<int> fetchedAt,
    });

class $$NearbyCacheTableFilterComposer
    extends Composer<_$AppDatabase, $NearbyCacheTable> {
  $$NearbyCacheTableFilterComposer({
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

  ColumnFilters<double> get latGrid => $composableBuilder(
    column: $table.latGrid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lonGrid => $composableBuilder(
    column: $table.lonGrid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get radiusM => $composableBuilder(
    column: $table.radiusM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get responseJson => $composableBuilder(
    column: $table.responseJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NearbyCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $NearbyCacheTable> {
  $$NearbyCacheTableOrderingComposer({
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

  ColumnOrderings<double> get latGrid => $composableBuilder(
    column: $table.latGrid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lonGrid => $composableBuilder(
    column: $table.lonGrid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get radiusM => $composableBuilder(
    column: $table.radiusM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get responseJson => $composableBuilder(
    column: $table.responseJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NearbyCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $NearbyCacheTable> {
  $$NearbyCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get latGrid =>
      $composableBuilder(column: $table.latGrid, builder: (column) => column);

  GeneratedColumn<double> get lonGrid =>
      $composableBuilder(column: $table.lonGrid, builder: (column) => column);

  GeneratedColumn<int> get radiusM =>
      $composableBuilder(column: $table.radiusM, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get responseJson => $composableBuilder(
    column: $table.responseJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$NearbyCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NearbyCacheTable,
          NearbyCacheData,
          $$NearbyCacheTableFilterComposer,
          $$NearbyCacheTableOrderingComposer,
          $$NearbyCacheTableAnnotationComposer,
          $$NearbyCacheTableCreateCompanionBuilder,
          $$NearbyCacheTableUpdateCompanionBuilder,
          (
            NearbyCacheData,
            BaseReferences<_$AppDatabase, $NearbyCacheTable, NearbyCacheData>,
          ),
          NearbyCacheData,
          PrefetchHooks Function()
        > {
  $$NearbyCacheTableTableManager(_$AppDatabase db, $NearbyCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NearbyCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NearbyCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NearbyCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<double> latGrid = const Value.absent(),
                Value<double> lonGrid = const Value.absent(),
                Value<int> radiusM = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> responseJson = const Value.absent(),
                Value<int> fetchedAt = const Value.absent(),
              }) => NearbyCacheCompanion(
                id: id,
                latGrid: latGrid,
                lonGrid: lonGrid,
                radiusM: radiusM,
                locale: locale,
                responseJson: responseJson,
                fetchedAt: fetchedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required double latGrid,
                required double lonGrid,
                Value<int> radiusM = const Value.absent(),
                Value<String> locale = const Value.absent(),
                required String responseJson,
                required int fetchedAt,
              }) => NearbyCacheCompanion.insert(
                id: id,
                latGrid: latGrid,
                lonGrid: lonGrid,
                radiusM: radiusM,
                locale: locale,
                responseJson: responseJson,
                fetchedAt: fetchedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NearbyCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NearbyCacheTable,
      NearbyCacheData,
      $$NearbyCacheTableFilterComposer,
      $$NearbyCacheTableOrderingComposer,
      $$NearbyCacheTableAnnotationComposer,
      $$NearbyCacheTableCreateCompanionBuilder,
      $$NearbyCacheTableUpdateCompanionBuilder,
      (
        NearbyCacheData,
        BaseReferences<_$AppDatabase, $NearbyCacheTable, NearbyCacheData>,
      ),
      NearbyCacheData,
      PrefetchHooks Function()
    >;
typedef $$MemoryDraftsTableCreateCompanionBuilder =
    MemoryDraftsCompanion Function({
      required String id,
      Value<String?> poiId,
      Value<String?> placeId,
      Value<String?> countryId,
      Value<String?> tripId,
      Value<String?> title,
      Value<String?> note,
      Value<int?> entryDateTime,
      Value<int?> rating,
      Value<String?> photoTempPathsJson,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$MemoryDraftsTableUpdateCompanionBuilder =
    MemoryDraftsCompanion Function({
      Value<String> id,
      Value<String?> poiId,
      Value<String?> placeId,
      Value<String?> countryId,
      Value<String?> tripId,
      Value<String?> title,
      Value<String?> note,
      Value<int?> entryDateTime,
      Value<int?> rating,
      Value<String?> photoTempPathsJson,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$MemoryDraftsTableFilterComposer
    extends Composer<_$AppDatabase, $MemoryDraftsTable> {
  $$MemoryDraftsTableFilterComposer({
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

  ColumnFilters<String> get poiId => $composableBuilder(
    column: $table.poiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get placeId => $composableBuilder(
    column: $table.placeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryId => $composableBuilder(
    column: $table.countryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get entryDateTime => $composableBuilder(
    column: $table.entryDateTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoTempPathsJson => $composableBuilder(
    column: $table.photoTempPathsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MemoryDraftsTableOrderingComposer
    extends Composer<_$AppDatabase, $MemoryDraftsTable> {
  $$MemoryDraftsTableOrderingComposer({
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

  ColumnOrderings<String> get poiId => $composableBuilder(
    column: $table.poiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get placeId => $composableBuilder(
    column: $table.placeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryId => $composableBuilder(
    column: $table.countryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get entryDateTime => $composableBuilder(
    column: $table.entryDateTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoTempPathsJson => $composableBuilder(
    column: $table.photoTempPathsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MemoryDraftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MemoryDraftsTable> {
  $$MemoryDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get poiId =>
      $composableBuilder(column: $table.poiId, builder: (column) => column);

  GeneratedColumn<String> get placeId =>
      $composableBuilder(column: $table.placeId, builder: (column) => column);

  GeneratedColumn<String> get countryId =>
      $composableBuilder(column: $table.countryId, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get entryDateTime => $composableBuilder(
    column: $table.entryDateTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get photoTempPathsJson => $composableBuilder(
    column: $table.photoTempPathsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MemoryDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MemoryDraftsTable,
          MemoryDraft,
          $$MemoryDraftsTableFilterComposer,
          $$MemoryDraftsTableOrderingComposer,
          $$MemoryDraftsTableAnnotationComposer,
          $$MemoryDraftsTableCreateCompanionBuilder,
          $$MemoryDraftsTableUpdateCompanionBuilder,
          (
            MemoryDraft,
            BaseReferences<_$AppDatabase, $MemoryDraftsTable, MemoryDraft>,
          ),
          MemoryDraft,
          PrefetchHooks Function()
        > {
  $$MemoryDraftsTableTableManager(_$AppDatabase db, $MemoryDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MemoryDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MemoryDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MemoryDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> poiId = const Value.absent(),
                Value<String?> placeId = const Value.absent(),
                Value<String?> countryId = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> entryDateTime = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> photoTempPathsJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MemoryDraftsCompanion(
                id: id,
                poiId: poiId,
                placeId: placeId,
                countryId: countryId,
                tripId: tripId,
                title: title,
                note: note,
                entryDateTime: entryDateTime,
                rating: rating,
                photoTempPathsJson: photoTempPathsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> poiId = const Value.absent(),
                Value<String?> placeId = const Value.absent(),
                Value<String?> countryId = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> entryDateTime = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> photoTempPathsJson = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MemoryDraftsCompanion.insert(
                id: id,
                poiId: poiId,
                placeId: placeId,
                countryId: countryId,
                tripId: tripId,
                title: title,
                note: note,
                entryDateTime: entryDateTime,
                rating: rating,
                photoTempPathsJson: photoTempPathsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MemoryDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MemoryDraftsTable,
      MemoryDraft,
      $$MemoryDraftsTableFilterComposer,
      $$MemoryDraftsTableOrderingComposer,
      $$MemoryDraftsTableAnnotationComposer,
      $$MemoryDraftsTableCreateCompanionBuilder,
      $$MemoryDraftsTableUpdateCompanionBuilder,
      (
        MemoryDraft,
        BaseReferences<_$AppDatabase, $MemoryDraftsTable, MemoryDraft>,
      ),
      MemoryDraft,
      PrefetchHooks Function()
    >;
typedef $$TravelBookProjectsTableCreateCompanionBuilder =
    TravelBookProjectsCompanion Function({
      required String id,
      Value<String?> sourceTripId,
      Value<String> sourceState,
      Value<String?> sourceSnapshotJson,
      required String title,
      Value<String?> subtitle,
      required String themeId,
      Value<String> formatId,
      Value<String> themeColorId,
      Value<String?> coverPhotoId,
      Value<String> coverStyle,
      Value<String> titleAlignment,
      Value<String> coverTitlePosition,
      Value<String?> bookAuthor,
      Value<String?> titlePagePhotoId,
      required String localeTag,
      Value<bool> mapPagesEnabled,
      Value<bool> showStepText,
      Value<String?> editorStateJson,
      Value<int> editorStateVersion,
      Value<int> generatorVersion,
      Value<int> layoutEngineVersion,
      Value<int> draftRevision,
      Value<int> generatedRevision,
      Value<int> exportedRevision,
      Value<String?> lastGeneratedSpecJsonHash,
      Value<String> previewState,
      Value<String> status,
      required int createdAt,
      required int updatedAt,
      Value<int?> lastGeneratedAt,
      Value<int> rowid,
    });
typedef $$TravelBookProjectsTableUpdateCompanionBuilder =
    TravelBookProjectsCompanion Function({
      Value<String> id,
      Value<String?> sourceTripId,
      Value<String> sourceState,
      Value<String?> sourceSnapshotJson,
      Value<String> title,
      Value<String?> subtitle,
      Value<String> themeId,
      Value<String> formatId,
      Value<String> themeColorId,
      Value<String?> coverPhotoId,
      Value<String> coverStyle,
      Value<String> titleAlignment,
      Value<String> coverTitlePosition,
      Value<String?> bookAuthor,
      Value<String?> titlePagePhotoId,
      Value<String> localeTag,
      Value<bool> mapPagesEnabled,
      Value<bool> showStepText,
      Value<String?> editorStateJson,
      Value<int> editorStateVersion,
      Value<int> generatorVersion,
      Value<int> layoutEngineVersion,
      Value<int> draftRevision,
      Value<int> generatedRevision,
      Value<int> exportedRevision,
      Value<String?> lastGeneratedSpecJsonHash,
      Value<String> previewState,
      Value<String> status,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> lastGeneratedAt,
      Value<int> rowid,
    });

final class $$TravelBookProjectsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TravelBookProjectsTable,
          TravelBookProject
        > {
  $$TravelBookProjectsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TripsTable _sourceTripIdTable(_$AppDatabase db) =>
      db.trips.createAlias(
        $_aliasNameGenerator(db.travelBookProjects.sourceTripId, db.trips.id),
      );

  $$TripsTableProcessedTableManager? get sourceTripId {
    final $_column = $_itemColumn<String>('source_trip_id');
    if ($_column == null) return null;
    final manager = $$TripsTableTableManager(
      $_db,
      $_db.trips,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceTripIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $TravelBookMemorySelectionsTable,
    List<TravelBookMemorySelection>
  >
  _travelBookMemorySelectionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.travelBookMemorySelections,
        aliasName: $_aliasNameGenerator(
          db.travelBookProjects.id,
          db.travelBookMemorySelections.projectId,
        ),
      );

  $$TravelBookMemorySelectionsTableProcessedTableManager
  get travelBookMemorySelectionsRefs {
    final manager = $$TravelBookMemorySelectionsTableTableManager(
      $_db,
      $_db.travelBookMemorySelections,
    ).filter((f) => f.projectId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelBookMemorySelectionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TravelBookPagesTable, List<TravelBookPage>>
  _travelBookPagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.travelBookPages,
    aliasName: $_aliasNameGenerator(
      db.travelBookProjects.id,
      db.travelBookPages.projectId,
    ),
  );

  $$TravelBookPagesTableProcessedTableManager get travelBookPagesRefs {
    final manager = $$TravelBookPagesTableTableManager(
      $_db,
      $_db.travelBookPages,
    ).filter((f) => f.projectId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _travelBookPagesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TravelBookProjectsTableFilterComposer
    extends Composer<_$AppDatabase, $TravelBookProjectsTable> {
  $$TravelBookProjectsTableFilterComposer({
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

  ColumnFilters<String> get sourceState => $composableBuilder(
    column: $table.sourceState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceSnapshotJson => $composableBuilder(
    column: $table.sourceSnapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeId => $composableBuilder(
    column: $table.themeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeColorId => $composableBuilder(
    column: $table.themeColorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPhotoId => $composableBuilder(
    column: $table.coverPhotoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverStyle => $composableBuilder(
    column: $table.coverStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleAlignment => $composableBuilder(
    column: $table.titleAlignment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverTitlePosition => $composableBuilder(
    column: $table.coverTitlePosition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookAuthor => $composableBuilder(
    column: $table.bookAuthor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titlePagePhotoId => $composableBuilder(
    column: $table.titlePagePhotoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localeTag => $composableBuilder(
    column: $table.localeTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mapPagesEnabled => $composableBuilder(
    column: $table.mapPagesEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showStepText => $composableBuilder(
    column: $table.showStepText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editorStateJson => $composableBuilder(
    column: $table.editorStateJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get editorStateVersion => $composableBuilder(
    column: $table.editorStateVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generatorVersion => $composableBuilder(
    column: $table.generatorVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get layoutEngineVersion => $composableBuilder(
    column: $table.layoutEngineVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get draftRevision => $composableBuilder(
    column: $table.draftRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generatedRevision => $composableBuilder(
    column: $table.generatedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get exportedRevision => $composableBuilder(
    column: $table.exportedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastGeneratedSpecJsonHash => $composableBuilder(
    column: $table.lastGeneratedSpecJsonHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previewState => $composableBuilder(
    column: $table.previewState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastGeneratedAt => $composableBuilder(
    column: $table.lastGeneratedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TripsTableFilterComposer get sourceTripId {
    final $$TripsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceTripId,
      referencedTable: $db.trips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TripsTableFilterComposer(
            $db: $db,
            $table: $db.trips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> travelBookMemorySelectionsRefs(
    Expression<bool> Function($$TravelBookMemorySelectionsTableFilterComposer f)
    f,
  ) {
    final $$TravelBookMemorySelectionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookMemorySelections,
          getReferencedColumn: (t) => t.projectId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookMemorySelectionsTableFilterComposer(
                $db: $db,
                $table: $db.travelBookMemorySelections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> travelBookPagesRefs(
    Expression<bool> Function($$TravelBookPagesTableFilterComposer f) f,
  ) {
    final $$TravelBookPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelBookPages,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookPagesTableFilterComposer(
            $db: $db,
            $table: $db.travelBookPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TravelBookProjectsTableOrderingComposer
    extends Composer<_$AppDatabase, $TravelBookProjectsTable> {
  $$TravelBookProjectsTableOrderingComposer({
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

  ColumnOrderings<String> get sourceState => $composableBuilder(
    column: $table.sourceState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceSnapshotJson => $composableBuilder(
    column: $table.sourceSnapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeId => $composableBuilder(
    column: $table.themeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeColorId => $composableBuilder(
    column: $table.themeColorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPhotoId => $composableBuilder(
    column: $table.coverPhotoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverStyle => $composableBuilder(
    column: $table.coverStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleAlignment => $composableBuilder(
    column: $table.titleAlignment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverTitlePosition => $composableBuilder(
    column: $table.coverTitlePosition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookAuthor => $composableBuilder(
    column: $table.bookAuthor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titlePagePhotoId => $composableBuilder(
    column: $table.titlePagePhotoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localeTag => $composableBuilder(
    column: $table.localeTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mapPagesEnabled => $composableBuilder(
    column: $table.mapPagesEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showStepText => $composableBuilder(
    column: $table.showStepText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editorStateJson => $composableBuilder(
    column: $table.editorStateJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get editorStateVersion => $composableBuilder(
    column: $table.editorStateVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generatorVersion => $composableBuilder(
    column: $table.generatorVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get layoutEngineVersion => $composableBuilder(
    column: $table.layoutEngineVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get draftRevision => $composableBuilder(
    column: $table.draftRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generatedRevision => $composableBuilder(
    column: $table.generatedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get exportedRevision => $composableBuilder(
    column: $table.exportedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastGeneratedSpecJsonHash => $composableBuilder(
    column: $table.lastGeneratedSpecJsonHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previewState => $composableBuilder(
    column: $table.previewState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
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

  ColumnOrderings<int> get lastGeneratedAt => $composableBuilder(
    column: $table.lastGeneratedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TripsTableOrderingComposer get sourceTripId {
    final $$TripsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceTripId,
      referencedTable: $db.trips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TripsTableOrderingComposer(
            $db: $db,
            $table: $db.trips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookProjectsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravelBookProjectsTable> {
  $$TravelBookProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceState => $composableBuilder(
    column: $table.sourceState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceSnapshotJson => $composableBuilder(
    column: $table.sourceSnapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get themeId =>
      $composableBuilder(column: $table.themeId, builder: (column) => column);

  GeneratedColumn<String> get formatId =>
      $composableBuilder(column: $table.formatId, builder: (column) => column);

  GeneratedColumn<String> get themeColorId => $composableBuilder(
    column: $table.themeColorId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverPhotoId => $composableBuilder(
    column: $table.coverPhotoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverStyle => $composableBuilder(
    column: $table.coverStyle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get titleAlignment => $composableBuilder(
    column: $table.titleAlignment,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverTitlePosition => $composableBuilder(
    column: $table.coverTitlePosition,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookAuthor => $composableBuilder(
    column: $table.bookAuthor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get titlePagePhotoId => $composableBuilder(
    column: $table.titlePagePhotoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localeTag =>
      $composableBuilder(column: $table.localeTag, builder: (column) => column);

  GeneratedColumn<bool> get mapPagesEnabled => $composableBuilder(
    column: $table.mapPagesEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showStepText => $composableBuilder(
    column: $table.showStepText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get editorStateJson => $composableBuilder(
    column: $table.editorStateJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get editorStateVersion => $composableBuilder(
    column: $table.editorStateVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get generatorVersion => $composableBuilder(
    column: $table.generatorVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get layoutEngineVersion => $composableBuilder(
    column: $table.layoutEngineVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get draftRevision => $composableBuilder(
    column: $table.draftRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get generatedRevision => $composableBuilder(
    column: $table.generatedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get exportedRevision => $composableBuilder(
    column: $table.exportedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastGeneratedSpecJsonHash => $composableBuilder(
    column: $table.lastGeneratedSpecJsonHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get previewState => $composableBuilder(
    column: $table.previewState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get lastGeneratedAt => $composableBuilder(
    column: $table.lastGeneratedAt,
    builder: (column) => column,
  );

  $$TripsTableAnnotationComposer get sourceTripId {
    final $$TripsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceTripId,
      referencedTable: $db.trips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TripsTableAnnotationComposer(
            $db: $db,
            $table: $db.trips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> travelBookMemorySelectionsRefs<T extends Object>(
    Expression<T> Function(
      $$TravelBookMemorySelectionsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$TravelBookMemorySelectionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.travelBookMemorySelections,
          getReferencedColumn: (t) => t.projectId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookMemorySelectionsTableAnnotationComposer(
                $db: $db,
                $table: $db.travelBookMemorySelections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> travelBookPagesRefs<T extends Object>(
    Expression<T> Function($$TravelBookPagesTableAnnotationComposer a) f,
  ) {
    final $$TravelBookPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.travelBookPages,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.travelBookPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TravelBookProjectsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravelBookProjectsTable,
          TravelBookProject,
          $$TravelBookProjectsTableFilterComposer,
          $$TravelBookProjectsTableOrderingComposer,
          $$TravelBookProjectsTableAnnotationComposer,
          $$TravelBookProjectsTableCreateCompanionBuilder,
          $$TravelBookProjectsTableUpdateCompanionBuilder,
          (TravelBookProject, $$TravelBookProjectsTableReferences),
          TravelBookProject,
          PrefetchHooks Function({
            bool sourceTripId,
            bool travelBookMemorySelectionsRefs,
            bool travelBookPagesRefs,
          })
        > {
  $$TravelBookProjectsTableTableManager(
    _$AppDatabase db,
    $TravelBookProjectsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravelBookProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TravelBookProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TravelBookProjectsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> sourceTripId = const Value.absent(),
                Value<String> sourceState = const Value.absent(),
                Value<String?> sourceSnapshotJson = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> subtitle = const Value.absent(),
                Value<String> themeId = const Value.absent(),
                Value<String> formatId = const Value.absent(),
                Value<String> themeColorId = const Value.absent(),
                Value<String?> coverPhotoId = const Value.absent(),
                Value<String> coverStyle = const Value.absent(),
                Value<String> titleAlignment = const Value.absent(),
                Value<String> coverTitlePosition = const Value.absent(),
                Value<String?> bookAuthor = const Value.absent(),
                Value<String?> titlePagePhotoId = const Value.absent(),
                Value<String> localeTag = const Value.absent(),
                Value<bool> mapPagesEnabled = const Value.absent(),
                Value<bool> showStepText = const Value.absent(),
                Value<String?> editorStateJson = const Value.absent(),
                Value<int> editorStateVersion = const Value.absent(),
                Value<int> generatorVersion = const Value.absent(),
                Value<int> layoutEngineVersion = const Value.absent(),
                Value<int> draftRevision = const Value.absent(),
                Value<int> generatedRevision = const Value.absent(),
                Value<int> exportedRevision = const Value.absent(),
                Value<String?> lastGeneratedSpecJsonHash = const Value.absent(),
                Value<String> previewState = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> lastGeneratedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelBookProjectsCompanion(
                id: id,
                sourceTripId: sourceTripId,
                sourceState: sourceState,
                sourceSnapshotJson: sourceSnapshotJson,
                title: title,
                subtitle: subtitle,
                themeId: themeId,
                formatId: formatId,
                themeColorId: themeColorId,
                coverPhotoId: coverPhotoId,
                coverStyle: coverStyle,
                titleAlignment: titleAlignment,
                coverTitlePosition: coverTitlePosition,
                bookAuthor: bookAuthor,
                titlePagePhotoId: titlePagePhotoId,
                localeTag: localeTag,
                mapPagesEnabled: mapPagesEnabled,
                showStepText: showStepText,
                editorStateJson: editorStateJson,
                editorStateVersion: editorStateVersion,
                generatorVersion: generatorVersion,
                layoutEngineVersion: layoutEngineVersion,
                draftRevision: draftRevision,
                generatedRevision: generatedRevision,
                exportedRevision: exportedRevision,
                lastGeneratedSpecJsonHash: lastGeneratedSpecJsonHash,
                previewState: previewState,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastGeneratedAt: lastGeneratedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> sourceTripId = const Value.absent(),
                Value<String> sourceState = const Value.absent(),
                Value<String?> sourceSnapshotJson = const Value.absent(),
                required String title,
                Value<String?> subtitle = const Value.absent(),
                required String themeId,
                Value<String> formatId = const Value.absent(),
                Value<String> themeColorId = const Value.absent(),
                Value<String?> coverPhotoId = const Value.absent(),
                Value<String> coverStyle = const Value.absent(),
                Value<String> titleAlignment = const Value.absent(),
                Value<String> coverTitlePosition = const Value.absent(),
                Value<String?> bookAuthor = const Value.absent(),
                Value<String?> titlePagePhotoId = const Value.absent(),
                required String localeTag,
                Value<bool> mapPagesEnabled = const Value.absent(),
                Value<bool> showStepText = const Value.absent(),
                Value<String?> editorStateJson = const Value.absent(),
                Value<int> editorStateVersion = const Value.absent(),
                Value<int> generatorVersion = const Value.absent(),
                Value<int> layoutEngineVersion = const Value.absent(),
                Value<int> draftRevision = const Value.absent(),
                Value<int> generatedRevision = const Value.absent(),
                Value<int> exportedRevision = const Value.absent(),
                Value<String?> lastGeneratedSpecJsonHash = const Value.absent(),
                Value<String> previewState = const Value.absent(),
                Value<String> status = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> lastGeneratedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelBookProjectsCompanion.insert(
                id: id,
                sourceTripId: sourceTripId,
                sourceState: sourceState,
                sourceSnapshotJson: sourceSnapshotJson,
                title: title,
                subtitle: subtitle,
                themeId: themeId,
                formatId: formatId,
                themeColorId: themeColorId,
                coverPhotoId: coverPhotoId,
                coverStyle: coverStyle,
                titleAlignment: titleAlignment,
                coverTitlePosition: coverTitlePosition,
                bookAuthor: bookAuthor,
                titlePagePhotoId: titlePagePhotoId,
                localeTag: localeTag,
                mapPagesEnabled: mapPagesEnabled,
                showStepText: showStepText,
                editorStateJson: editorStateJson,
                editorStateVersion: editorStateVersion,
                generatorVersion: generatorVersion,
                layoutEngineVersion: layoutEngineVersion,
                draftRevision: draftRevision,
                generatedRevision: generatedRevision,
                exportedRevision: exportedRevision,
                lastGeneratedSpecJsonHash: lastGeneratedSpecJsonHash,
                previewState: previewState,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastGeneratedAt: lastGeneratedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TravelBookProjectsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sourceTripId = false,
                travelBookMemorySelectionsRefs = false,
                travelBookPagesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (travelBookMemorySelectionsRefs)
                      db.travelBookMemorySelections,
                    if (travelBookPagesRefs) db.travelBookPages,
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
                        if (sourceTripId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.sourceTripId,
                                    referencedTable:
                                        $$TravelBookProjectsTableReferences
                                            ._sourceTripIdTable(db),
                                    referencedColumn:
                                        $$TravelBookProjectsTableReferences
                                            ._sourceTripIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (travelBookMemorySelectionsRefs)
                        await $_getPrefetchedData<
                          TravelBookProject,
                          $TravelBookProjectsTable,
                          TravelBookMemorySelection
                        >(
                          currentTable: table,
                          referencedTable: $$TravelBookProjectsTableReferences
                              ._travelBookMemorySelectionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TravelBookProjectsTableReferences(
                                db,
                                table,
                                p0,
                              ).travelBookMemorySelectionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.projectId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (travelBookPagesRefs)
                        await $_getPrefetchedData<
                          TravelBookProject,
                          $TravelBookProjectsTable,
                          TravelBookPage
                        >(
                          currentTable: table,
                          referencedTable: $$TravelBookProjectsTableReferences
                              ._travelBookPagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TravelBookProjectsTableReferences(
                                db,
                                table,
                                p0,
                              ).travelBookPagesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.projectId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TravelBookProjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravelBookProjectsTable,
      TravelBookProject,
      $$TravelBookProjectsTableFilterComposer,
      $$TravelBookProjectsTableOrderingComposer,
      $$TravelBookProjectsTableAnnotationComposer,
      $$TravelBookProjectsTableCreateCompanionBuilder,
      $$TravelBookProjectsTableUpdateCompanionBuilder,
      (TravelBookProject, $$TravelBookProjectsTableReferences),
      TravelBookProject,
      PrefetchHooks Function({
        bool sourceTripId,
        bool travelBookMemorySelectionsRefs,
        bool travelBookPagesRefs,
      })
    >;
typedef $$TravelBookMemorySelectionsTableCreateCompanionBuilder =
    TravelBookMemorySelectionsCompanion Function({
      required String projectId,
      required String memoryId,
      required int sortOrder,
      Value<bool> isIncluded,
      Value<int> rowid,
    });
typedef $$TravelBookMemorySelectionsTableUpdateCompanionBuilder =
    TravelBookMemorySelectionsCompanion Function({
      Value<String> projectId,
      Value<String> memoryId,
      Value<int> sortOrder,
      Value<bool> isIncluded,
      Value<int> rowid,
    });

final class $$TravelBookMemorySelectionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TravelBookMemorySelectionsTable,
          TravelBookMemorySelection
        > {
  $$TravelBookMemorySelectionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TravelBookProjectsTable _projectIdTable(_$AppDatabase db) =>
      db.travelBookProjects.createAlias(
        $_aliasNameGenerator(
          db.travelBookMemorySelections.projectId,
          db.travelBookProjects.id,
        ),
      );

  $$TravelBookProjectsTableProcessedTableManager get projectId {
    final $_column = $_itemColumn<String>('project_id')!;

    final manager = $$TravelBookProjectsTableTableManager(
      $_db,
      $_db.travelBookProjects,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_projectIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MemoryEntriesTable _memoryIdTable(_$AppDatabase db) =>
      db.memoryEntries.createAlias(
        $_aliasNameGenerator(
          db.travelBookMemorySelections.memoryId,
          db.memoryEntries.id,
        ),
      );

  $$MemoryEntriesTableProcessedTableManager get memoryId {
    final $_column = $_itemColumn<String>('memory_id')!;

    final manager = $$MemoryEntriesTableTableManager(
      $_db,
      $_db.memoryEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_memoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TravelBookMemorySelectionsTableFilterComposer
    extends Composer<_$AppDatabase, $TravelBookMemorySelectionsTable> {
  $$TravelBookMemorySelectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isIncluded => $composableBuilder(
    column: $table.isIncluded,
    builder: (column) => ColumnFilters(column),
  );

  $$TravelBookProjectsTableFilterComposer get projectId {
    final $$TravelBookProjectsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.travelBookProjects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookProjectsTableFilterComposer(
            $db: $db,
            $table: $db.travelBookProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MemoryEntriesTableFilterComposer get memoryId {
    final $$MemoryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookMemorySelectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TravelBookMemorySelectionsTable> {
  $$TravelBookMemorySelectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isIncluded => $composableBuilder(
    column: $table.isIncluded,
    builder: (column) => ColumnOrderings(column),
  );

  $$TravelBookProjectsTableOrderingComposer get projectId {
    final $$TravelBookProjectsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.travelBookProjects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookProjectsTableOrderingComposer(
            $db: $db,
            $table: $db.travelBookProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MemoryEntriesTableOrderingComposer get memoryId {
    final $$MemoryEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookMemorySelectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravelBookMemorySelectionsTable> {
  $$TravelBookMemorySelectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isIncluded => $composableBuilder(
    column: $table.isIncluded,
    builder: (column) => column,
  );

  $$TravelBookProjectsTableAnnotationComposer get projectId {
    final $$TravelBookProjectsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.projectId,
          referencedTable: $db.travelBookProjects,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookProjectsTableAnnotationComposer(
                $db: $db,
                $table: $db.travelBookProjects,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MemoryEntriesTableAnnotationComposer get memoryId {
    final $$MemoryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookMemorySelectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravelBookMemorySelectionsTable,
          TravelBookMemorySelection,
          $$TravelBookMemorySelectionsTableFilterComposer,
          $$TravelBookMemorySelectionsTableOrderingComposer,
          $$TravelBookMemorySelectionsTableAnnotationComposer,
          $$TravelBookMemorySelectionsTableCreateCompanionBuilder,
          $$TravelBookMemorySelectionsTableUpdateCompanionBuilder,
          (
            TravelBookMemorySelection,
            $$TravelBookMemorySelectionsTableReferences,
          ),
          TravelBookMemorySelection,
          PrefetchHooks Function({bool projectId, bool memoryId})
        > {
  $$TravelBookMemorySelectionsTableTableManager(
    _$AppDatabase db,
    $TravelBookMemorySelectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravelBookMemorySelectionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$TravelBookMemorySelectionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TravelBookMemorySelectionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> projectId = const Value.absent(),
                Value<String> memoryId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isIncluded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelBookMemorySelectionsCompanion(
                projectId: projectId,
                memoryId: memoryId,
                sortOrder: sortOrder,
                isIncluded: isIncluded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String projectId,
                required String memoryId,
                required int sortOrder,
                Value<bool> isIncluded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelBookMemorySelectionsCompanion.insert(
                projectId: projectId,
                memoryId: memoryId,
                sortOrder: sortOrder,
                isIncluded: isIncluded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TravelBookMemorySelectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({projectId = false, memoryId = false}) {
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
                    if (projectId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.projectId,
                                referencedTable:
                                    $$TravelBookMemorySelectionsTableReferences
                                        ._projectIdTable(db),
                                referencedColumn:
                                    $$TravelBookMemorySelectionsTableReferences
                                        ._projectIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (memoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.memoryId,
                                referencedTable:
                                    $$TravelBookMemorySelectionsTableReferences
                                        ._memoryIdTable(db),
                                referencedColumn:
                                    $$TravelBookMemorySelectionsTableReferences
                                        ._memoryIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$TravelBookMemorySelectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravelBookMemorySelectionsTable,
      TravelBookMemorySelection,
      $$TravelBookMemorySelectionsTableFilterComposer,
      $$TravelBookMemorySelectionsTableOrderingComposer,
      $$TravelBookMemorySelectionsTableAnnotationComposer,
      $$TravelBookMemorySelectionsTableCreateCompanionBuilder,
      $$TravelBookMemorySelectionsTableUpdateCompanionBuilder,
      (TravelBookMemorySelection, $$TravelBookMemorySelectionsTableReferences),
      TravelBookMemorySelection,
      PrefetchHooks Function({bool projectId, bool memoryId})
    >;
typedef $$TravelBookPagesTableCreateCompanionBuilder =
    TravelBookPagesCompanion Function({
      required String id,
      required String projectId,
      required int pageNumber,
      required String pageKind,
      required String templateId,
      Value<String?> memoryId,
      Value<bool> isManual,
      required String specJson,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$TravelBookPagesTableUpdateCompanionBuilder =
    TravelBookPagesCompanion Function({
      Value<String> id,
      Value<String> projectId,
      Value<int> pageNumber,
      Value<String> pageKind,
      Value<String> templateId,
      Value<String?> memoryId,
      Value<bool> isManual,
      Value<String> specJson,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$TravelBookPagesTableReferences
    extends
        BaseReferences<_$AppDatabase, $TravelBookPagesTable, TravelBookPage> {
  $$TravelBookPagesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TravelBookProjectsTable _projectIdTable(_$AppDatabase db) =>
      db.travelBookProjects.createAlias(
        $_aliasNameGenerator(
          db.travelBookPages.projectId,
          db.travelBookProjects.id,
        ),
      );

  $$TravelBookProjectsTableProcessedTableManager get projectId {
    final $_column = $_itemColumn<String>('project_id')!;

    final manager = $$TravelBookProjectsTableTableManager(
      $_db,
      $_db.travelBookProjects,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_projectIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MemoryEntriesTable _memoryIdTable(_$AppDatabase db) =>
      db.memoryEntries.createAlias(
        $_aliasNameGenerator(db.travelBookPages.memoryId, db.memoryEntries.id),
      );

  $$MemoryEntriesTableProcessedTableManager? get memoryId {
    final $_column = $_itemColumn<String>('memory_id');
    if ($_column == null) return null;
    final manager = $$MemoryEntriesTableTableManager(
      $_db,
      $_db.memoryEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_memoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TravelBookPagesTableFilterComposer
    extends Composer<_$AppDatabase, $TravelBookPagesTable> {
  $$TravelBookPagesTableFilterComposer({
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

  ColumnFilters<int> get pageNumber => $composableBuilder(
    column: $table.pageNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageKind => $composableBuilder(
    column: $table.pageKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isManual => $composableBuilder(
    column: $table.isManual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get specJson => $composableBuilder(
    column: $table.specJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TravelBookProjectsTableFilterComposer get projectId {
    final $$TravelBookProjectsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.travelBookProjects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookProjectsTableFilterComposer(
            $db: $db,
            $table: $db.travelBookProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MemoryEntriesTableFilterComposer get memoryId {
    final $$MemoryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookPagesTableOrderingComposer
    extends Composer<_$AppDatabase, $TravelBookPagesTable> {
  $$TravelBookPagesTableOrderingComposer({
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

  ColumnOrderings<int> get pageNumber => $composableBuilder(
    column: $table.pageNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageKind => $composableBuilder(
    column: $table.pageKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isManual => $composableBuilder(
    column: $table.isManual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get specJson => $composableBuilder(
    column: $table.specJson,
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

  $$TravelBookProjectsTableOrderingComposer get projectId {
    final $$TravelBookProjectsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.travelBookProjects,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TravelBookProjectsTableOrderingComposer(
            $db: $db,
            $table: $db.travelBookProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MemoryEntriesTableOrderingComposer get memoryId {
    final $$MemoryEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookPagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravelBookPagesTable> {
  $$TravelBookPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
    column: $table.pageNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pageKind =>
      $composableBuilder(column: $table.pageKind, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isManual =>
      $composableBuilder(column: $table.isManual, builder: (column) => column);

  GeneratedColumn<String> get specJson =>
      $composableBuilder(column: $table.specJson, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TravelBookProjectsTableAnnotationComposer get projectId {
    final $$TravelBookProjectsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.projectId,
          referencedTable: $db.travelBookProjects,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TravelBookProjectsTableAnnotationComposer(
                $db: $db,
                $table: $db.travelBookProjects,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MemoryEntriesTableAnnotationComposer get memoryId {
    final $$MemoryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.memoryId,
      referencedTable: $db.memoryEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MemoryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.memoryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookPagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravelBookPagesTable,
          TravelBookPage,
          $$TravelBookPagesTableFilterComposer,
          $$TravelBookPagesTableOrderingComposer,
          $$TravelBookPagesTableAnnotationComposer,
          $$TravelBookPagesTableCreateCompanionBuilder,
          $$TravelBookPagesTableUpdateCompanionBuilder,
          (TravelBookPage, $$TravelBookPagesTableReferences),
          TravelBookPage,
          PrefetchHooks Function({bool projectId, bool memoryId})
        > {
  $$TravelBookPagesTableTableManager(
    _$AppDatabase db,
    $TravelBookPagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravelBookPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TravelBookPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TravelBookPagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> projectId = const Value.absent(),
                Value<int> pageNumber = const Value.absent(),
                Value<String> pageKind = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String?> memoryId = const Value.absent(),
                Value<bool> isManual = const Value.absent(),
                Value<String> specJson = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelBookPagesCompanion(
                id: id,
                projectId: projectId,
                pageNumber: pageNumber,
                pageKind: pageKind,
                templateId: templateId,
                memoryId: memoryId,
                isManual: isManual,
                specJson: specJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String projectId,
                required int pageNumber,
                required String pageKind,
                required String templateId,
                Value<String?> memoryId = const Value.absent(),
                Value<bool> isManual = const Value.absent(),
                required String specJson,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TravelBookPagesCompanion.insert(
                id: id,
                projectId: projectId,
                pageNumber: pageNumber,
                pageKind: pageKind,
                templateId: templateId,
                memoryId: memoryId,
                isManual: isManual,
                specJson: specJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TravelBookPagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({projectId = false, memoryId = false}) {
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
                    if (projectId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.projectId,
                                referencedTable:
                                    $$TravelBookPagesTableReferences
                                        ._projectIdTable(db),
                                referencedColumn:
                                    $$TravelBookPagesTableReferences
                                        ._projectIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (memoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.memoryId,
                                referencedTable:
                                    $$TravelBookPagesTableReferences
                                        ._memoryIdTable(db),
                                referencedColumn:
                                    $$TravelBookPagesTableReferences
                                        ._memoryIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$TravelBookPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravelBookPagesTable,
      TravelBookPage,
      $$TravelBookPagesTableFilterComposer,
      $$TravelBookPagesTableOrderingComposer,
      $$TravelBookPagesTableAnnotationComposer,
      $$TravelBookPagesTableCreateCompanionBuilder,
      $$TravelBookPagesTableUpdateCompanionBuilder,
      (TravelBookPage, $$TravelBookPagesTableReferences),
      TravelBookPage,
      PrefetchHooks Function({bool projectId, bool memoryId})
    >;
typedef $$TravelBookPhotoMetricsTableCreateCompanionBuilder =
    TravelBookPhotoMetricsCompanion Function({
      required String photoId,
      required int width,
      required int height,
      required String orientation,
      Value<String?> dominantColorHex,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$TravelBookPhotoMetricsTableUpdateCompanionBuilder =
    TravelBookPhotoMetricsCompanion Function({
      Value<String> photoId,
      Value<int> width,
      Value<int> height,
      Value<String> orientation,
      Value<String?> dominantColorHex,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$TravelBookPhotoMetricsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TravelBookPhotoMetricsTable,
          TravelBookPhotoMetric
        > {
  $$TravelBookPhotoMetricsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PhotosTable _photoIdTable(_$AppDatabase db) => db.photos.createAlias(
    $_aliasNameGenerator(db.travelBookPhotoMetrics.photoId, db.photos.id),
  );

  $$PhotosTableProcessedTableManager get photoId {
    final $_column = $_itemColumn<String>('photo_id')!;

    final manager = $$PhotosTableTableManager(
      $_db,
      $_db.photos,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_photoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TravelBookPhotoMetricsTableFilterComposer
    extends Composer<_$AppDatabase, $TravelBookPhotoMetricsTable> {
  $$TravelBookPhotoMetricsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dominantColorHex => $composableBuilder(
    column: $table.dominantColorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PhotosTableFilterComposer get photoId {
    final $$PhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotosTableFilterComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookPhotoMetricsTableOrderingComposer
    extends Composer<_$AppDatabase, $TravelBookPhotoMetricsTable> {
  $$TravelBookPhotoMetricsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dominantColorHex => $composableBuilder(
    column: $table.dominantColorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PhotosTableOrderingComposer get photoId {
    final $$PhotosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotosTableOrderingComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookPhotoMetricsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravelBookPhotoMetricsTable> {
  $$TravelBookPhotoMetricsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dominantColorHex => $composableBuilder(
    column: $table.dominantColorHex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$PhotosTableAnnotationComposer get photoId {
    final $$PhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TravelBookPhotoMetricsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravelBookPhotoMetricsTable,
          TravelBookPhotoMetric,
          $$TravelBookPhotoMetricsTableFilterComposer,
          $$TravelBookPhotoMetricsTableOrderingComposer,
          $$TravelBookPhotoMetricsTableAnnotationComposer,
          $$TravelBookPhotoMetricsTableCreateCompanionBuilder,
          $$TravelBookPhotoMetricsTableUpdateCompanionBuilder,
          (TravelBookPhotoMetric, $$TravelBookPhotoMetricsTableReferences),
          TravelBookPhotoMetric,
          PrefetchHooks Function({bool photoId})
        > {
  $$TravelBookPhotoMetricsTableTableManager(
    _$AppDatabase db,
    $TravelBookPhotoMetricsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravelBookPhotoMetricsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$TravelBookPhotoMetricsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TravelBookPhotoMetricsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> photoId = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<String> orientation = const Value.absent(),
                Value<String?> dominantColorHex = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravelBookPhotoMetricsCompanion(
                photoId: photoId,
                width: width,
                height: height,
                orientation: orientation,
                dominantColorHex: dominantColorHex,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String photoId,
                required int width,
                required int height,
                required String orientation,
                Value<String?> dominantColorHex = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TravelBookPhotoMetricsCompanion.insert(
                photoId: photoId,
                width: width,
                height: height,
                orientation: orientation,
                dominantColorHex: dominantColorHex,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TravelBookPhotoMetricsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({photoId = false}) {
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
                    if (photoId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.photoId,
                                referencedTable:
                                    $$TravelBookPhotoMetricsTableReferences
                                        ._photoIdTable(db),
                                referencedColumn:
                                    $$TravelBookPhotoMetricsTableReferences
                                        ._photoIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$TravelBookPhotoMetricsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravelBookPhotoMetricsTable,
      TravelBookPhotoMetric,
      $$TravelBookPhotoMetricsTableFilterComposer,
      $$TravelBookPhotoMetricsTableOrderingComposer,
      $$TravelBookPhotoMetricsTableAnnotationComposer,
      $$TravelBookPhotoMetricsTableCreateCompanionBuilder,
      $$TravelBookPhotoMetricsTableUpdateCompanionBuilder,
      (TravelBookPhotoMetric, $$TravelBookPhotoMetricsTableReferences),
      TravelBookPhotoMetric,
      PrefetchHooks Function({bool photoId})
    >;
typedef $$OfflineCityRegionsTableCreateCompanionBuilder =
    OfflineCityRegionsCompanion Function({
      required String logicalRegionId,
      required String destinationId,
      required String destinationName,
      Value<double> south,
      Value<double> west,
      Value<double> north,
      Value<double> east,
      Value<String> boundsJson,
      required String boundsHash,
      required double minZoom,
      required double maxZoom,
      Value<int?> lightNativeRegionId,
      Value<int?> darkNativeRegionId,
      Value<String> state,
      required int estimatedMinBytes,
      required int estimatedMaxBytes,
      Value<int> actualBytes,
      required int tileCount,
      required String provider,
      required String providerVersion,
      required String lightStyleVersion,
      required String darkStyleVersion,
      required int createdAt,
      required int updatedAt,
      Value<int?> completedAt,
      Value<int?> lastValidatedAt,
      Value<String?> failureCode,
      Value<String> activeTheme,
      Value<String> themeSelection,
      Value<bool> includeIdeographs,
      Value<int> rowid,
    });
typedef $$OfflineCityRegionsTableUpdateCompanionBuilder =
    OfflineCityRegionsCompanion Function({
      Value<String> logicalRegionId,
      Value<String> destinationId,
      Value<String> destinationName,
      Value<double> south,
      Value<double> west,
      Value<double> north,
      Value<double> east,
      Value<String> boundsJson,
      Value<String> boundsHash,
      Value<double> minZoom,
      Value<double> maxZoom,
      Value<int?> lightNativeRegionId,
      Value<int?> darkNativeRegionId,
      Value<String> state,
      Value<int> estimatedMinBytes,
      Value<int> estimatedMaxBytes,
      Value<int> actualBytes,
      Value<int> tileCount,
      Value<String> provider,
      Value<String> providerVersion,
      Value<String> lightStyleVersion,
      Value<String> darkStyleVersion,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> completedAt,
      Value<int?> lastValidatedAt,
      Value<String?> failureCode,
      Value<String> activeTheme,
      Value<String> themeSelection,
      Value<bool> includeIdeographs,
      Value<int> rowid,
    });

class $$OfflineCityRegionsTableFilterComposer
    extends Composer<_$AppDatabase, $OfflineCityRegionsTable> {
  $$OfflineCityRegionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get logicalRegionId => $composableBuilder(
    column: $table.logicalRegionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationId => $composableBuilder(
    column: $table.destinationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationName => $composableBuilder(
    column: $table.destinationName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get south => $composableBuilder(
    column: $table.south,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get west => $composableBuilder(
    column: $table.west,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get north => $composableBuilder(
    column: $table.north,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get east => $composableBuilder(
    column: $table.east,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get boundsJson => $composableBuilder(
    column: $table.boundsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get boundsHash => $composableBuilder(
    column: $table.boundsHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minZoom => $composableBuilder(
    column: $table.minZoom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxZoom => $composableBuilder(
    column: $table.maxZoom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lightNativeRegionId => $composableBuilder(
    column: $table.lightNativeRegionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get darkNativeRegionId => $composableBuilder(
    column: $table.darkNativeRegionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedMinBytes => $composableBuilder(
    column: $table.estimatedMinBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedMaxBytes => $composableBuilder(
    column: $table.estimatedMaxBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualBytes => $composableBuilder(
    column: $table.actualBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tileCount => $composableBuilder(
    column: $table.tileCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerVersion => $composableBuilder(
    column: $table.providerVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lightStyleVersion => $composableBuilder(
    column: $table.lightStyleVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get darkStyleVersion => $composableBuilder(
    column: $table.darkStyleVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastValidatedAt => $composableBuilder(
    column: $table.lastValidatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failureCode => $composableBuilder(
    column: $table.failureCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activeTheme => $composableBuilder(
    column: $table.activeTheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeSelection => $composableBuilder(
    column: $table.themeSelection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get includeIdeographs => $composableBuilder(
    column: $table.includeIdeographs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OfflineCityRegionsTableOrderingComposer
    extends Composer<_$AppDatabase, $OfflineCityRegionsTable> {
  $$OfflineCityRegionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get logicalRegionId => $composableBuilder(
    column: $table.logicalRegionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationId => $composableBuilder(
    column: $table.destinationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationName => $composableBuilder(
    column: $table.destinationName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get south => $composableBuilder(
    column: $table.south,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get west => $composableBuilder(
    column: $table.west,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get north => $composableBuilder(
    column: $table.north,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get east => $composableBuilder(
    column: $table.east,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get boundsJson => $composableBuilder(
    column: $table.boundsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get boundsHash => $composableBuilder(
    column: $table.boundsHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minZoom => $composableBuilder(
    column: $table.minZoom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxZoom => $composableBuilder(
    column: $table.maxZoom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lightNativeRegionId => $composableBuilder(
    column: $table.lightNativeRegionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get darkNativeRegionId => $composableBuilder(
    column: $table.darkNativeRegionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedMinBytes => $composableBuilder(
    column: $table.estimatedMinBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedMaxBytes => $composableBuilder(
    column: $table.estimatedMaxBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualBytes => $composableBuilder(
    column: $table.actualBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tileCount => $composableBuilder(
    column: $table.tileCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerVersion => $composableBuilder(
    column: $table.providerVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lightStyleVersion => $composableBuilder(
    column: $table.lightStyleVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get darkStyleVersion => $composableBuilder(
    column: $table.darkStyleVersion,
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

  ColumnOrderings<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastValidatedAt => $composableBuilder(
    column: $table.lastValidatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failureCode => $composableBuilder(
    column: $table.failureCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeTheme => $composableBuilder(
    column: $table.activeTheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeSelection => $composableBuilder(
    column: $table.themeSelection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get includeIdeographs => $composableBuilder(
    column: $table.includeIdeographs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OfflineCityRegionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OfflineCityRegionsTable> {
  $$OfflineCityRegionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get logicalRegionId => $composableBuilder(
    column: $table.logicalRegionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationId => $composableBuilder(
    column: $table.destinationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationName => $composableBuilder(
    column: $table.destinationName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get south =>
      $composableBuilder(column: $table.south, builder: (column) => column);

  GeneratedColumn<double> get west =>
      $composableBuilder(column: $table.west, builder: (column) => column);

  GeneratedColumn<double> get north =>
      $composableBuilder(column: $table.north, builder: (column) => column);

  GeneratedColumn<double> get east =>
      $composableBuilder(column: $table.east, builder: (column) => column);

  GeneratedColumn<String> get boundsJson => $composableBuilder(
    column: $table.boundsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get boundsHash => $composableBuilder(
    column: $table.boundsHash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get minZoom =>
      $composableBuilder(column: $table.minZoom, builder: (column) => column);

  GeneratedColumn<double> get maxZoom =>
      $composableBuilder(column: $table.maxZoom, builder: (column) => column);

  GeneratedColumn<int> get lightNativeRegionId => $composableBuilder(
    column: $table.lightNativeRegionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get darkNativeRegionId => $composableBuilder(
    column: $table.darkNativeRegionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get estimatedMinBytes => $composableBuilder(
    column: $table.estimatedMinBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get estimatedMaxBytes => $composableBuilder(
    column: $table.estimatedMaxBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actualBytes => $composableBuilder(
    column: $table.actualBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tileCount =>
      $composableBuilder(column: $table.tileCount, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get providerVersion => $composableBuilder(
    column: $table.providerVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lightStyleVersion => $composableBuilder(
    column: $table.lightStyleVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get darkStyleVersion => $composableBuilder(
    column: $table.darkStyleVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastValidatedAt => $composableBuilder(
    column: $table.lastValidatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get failureCode => $composableBuilder(
    column: $table.failureCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activeTheme => $composableBuilder(
    column: $table.activeTheme,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themeSelection => $composableBuilder(
    column: $table.themeSelection,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get includeIdeographs => $composableBuilder(
    column: $table.includeIdeographs,
    builder: (column) => column,
  );
}

class $$OfflineCityRegionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OfflineCityRegionsTable,
          OfflineCityRegion,
          $$OfflineCityRegionsTableFilterComposer,
          $$OfflineCityRegionsTableOrderingComposer,
          $$OfflineCityRegionsTableAnnotationComposer,
          $$OfflineCityRegionsTableCreateCompanionBuilder,
          $$OfflineCityRegionsTableUpdateCompanionBuilder,
          (
            OfflineCityRegion,
            BaseReferences<
              _$AppDatabase,
              $OfflineCityRegionsTable,
              OfflineCityRegion
            >,
          ),
          OfflineCityRegion,
          PrefetchHooks Function()
        > {
  $$OfflineCityRegionsTableTableManager(
    _$AppDatabase db,
    $OfflineCityRegionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OfflineCityRegionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OfflineCityRegionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OfflineCityRegionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> logicalRegionId = const Value.absent(),
                Value<String> destinationId = const Value.absent(),
                Value<String> destinationName = const Value.absent(),
                Value<double> south = const Value.absent(),
                Value<double> west = const Value.absent(),
                Value<double> north = const Value.absent(),
                Value<double> east = const Value.absent(),
                Value<String> boundsJson = const Value.absent(),
                Value<String> boundsHash = const Value.absent(),
                Value<double> minZoom = const Value.absent(),
                Value<double> maxZoom = const Value.absent(),
                Value<int?> lightNativeRegionId = const Value.absent(),
                Value<int?> darkNativeRegionId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> estimatedMinBytes = const Value.absent(),
                Value<int> estimatedMaxBytes = const Value.absent(),
                Value<int> actualBytes = const Value.absent(),
                Value<int> tileCount = const Value.absent(),
                Value<String> provider = const Value.absent(),
                Value<String> providerVersion = const Value.absent(),
                Value<String> lightStyleVersion = const Value.absent(),
                Value<String> darkStyleVersion = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> completedAt = const Value.absent(),
                Value<int?> lastValidatedAt = const Value.absent(),
                Value<String?> failureCode = const Value.absent(),
                Value<String> activeTheme = const Value.absent(),
                Value<String> themeSelection = const Value.absent(),
                Value<bool> includeIdeographs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineCityRegionsCompanion(
                logicalRegionId: logicalRegionId,
                destinationId: destinationId,
                destinationName: destinationName,
                south: south,
                west: west,
                north: north,
                east: east,
                boundsJson: boundsJson,
                boundsHash: boundsHash,
                minZoom: minZoom,
                maxZoom: maxZoom,
                lightNativeRegionId: lightNativeRegionId,
                darkNativeRegionId: darkNativeRegionId,
                state: state,
                estimatedMinBytes: estimatedMinBytes,
                estimatedMaxBytes: estimatedMaxBytes,
                actualBytes: actualBytes,
                tileCount: tileCount,
                provider: provider,
                providerVersion: providerVersion,
                lightStyleVersion: lightStyleVersion,
                darkStyleVersion: darkStyleVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                lastValidatedAt: lastValidatedAt,
                failureCode: failureCode,
                activeTheme: activeTheme,
                themeSelection: themeSelection,
                includeIdeographs: includeIdeographs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String logicalRegionId,
                required String destinationId,
                required String destinationName,
                Value<double> south = const Value.absent(),
                Value<double> west = const Value.absent(),
                Value<double> north = const Value.absent(),
                Value<double> east = const Value.absent(),
                Value<String> boundsJson = const Value.absent(),
                required String boundsHash,
                required double minZoom,
                required double maxZoom,
                Value<int?> lightNativeRegionId = const Value.absent(),
                Value<int?> darkNativeRegionId = const Value.absent(),
                Value<String> state = const Value.absent(),
                required int estimatedMinBytes,
                required int estimatedMaxBytes,
                Value<int> actualBytes = const Value.absent(),
                required int tileCount,
                required String provider,
                required String providerVersion,
                required String lightStyleVersion,
                required String darkStyleVersion,
                required int createdAt,
                required int updatedAt,
                Value<int?> completedAt = const Value.absent(),
                Value<int?> lastValidatedAt = const Value.absent(),
                Value<String?> failureCode = const Value.absent(),
                Value<String> activeTheme = const Value.absent(),
                Value<String> themeSelection = const Value.absent(),
                Value<bool> includeIdeographs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineCityRegionsCompanion.insert(
                logicalRegionId: logicalRegionId,
                destinationId: destinationId,
                destinationName: destinationName,
                south: south,
                west: west,
                north: north,
                east: east,
                boundsJson: boundsJson,
                boundsHash: boundsHash,
                minZoom: minZoom,
                maxZoom: maxZoom,
                lightNativeRegionId: lightNativeRegionId,
                darkNativeRegionId: darkNativeRegionId,
                state: state,
                estimatedMinBytes: estimatedMinBytes,
                estimatedMaxBytes: estimatedMaxBytes,
                actualBytes: actualBytes,
                tileCount: tileCount,
                provider: provider,
                providerVersion: providerVersion,
                lightStyleVersion: lightStyleVersion,
                darkStyleVersion: darkStyleVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                lastValidatedAt: lastValidatedAt,
                failureCode: failureCode,
                activeTheme: activeTheme,
                themeSelection: themeSelection,
                includeIdeographs: includeIdeographs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OfflineCityRegionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OfflineCityRegionsTable,
      OfflineCityRegion,
      $$OfflineCityRegionsTableFilterComposer,
      $$OfflineCityRegionsTableOrderingComposer,
      $$OfflineCityRegionsTableAnnotationComposer,
      $$OfflineCityRegionsTableCreateCompanionBuilder,
      $$OfflineCityRegionsTableUpdateCompanionBuilder,
      (
        OfflineCityRegion,
        BaseReferences<
          _$AppDatabase,
          $OfflineCityRegionsTable,
          OfflineCityRegion
        >,
      ),
      OfflineCityRegion,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CountriesTableTableManager get countries =>
      $$CountriesTableTableManager(_db, _db.countries);
  $$TravelPlacesTableTableManager get travelPlaces =>
      $$TravelPlacesTableTableManager(_db, _db.travelPlaces);
  $$TravelPlaceLocalizedNamesTableTableManager get travelPlaceLocalizedNames =>
      $$TravelPlaceLocalizedNamesTableTableManager(
        _db,
        _db.travelPlaceLocalizedNames,
      );
  $$PoisTableTableManager get pois => $$PoisTableTableManager(_db, _db.pois);
  $$PoiLocalizedNamesTableTableManager get poiLocalizedNames =>
      $$PoiLocalizedNamesTableTableManager(_db, _db.poiLocalizedNames);
  $$PoiLocalizedContentsTableTableManager get poiLocalizedContents =>
      $$PoiLocalizedContentsTableTableManager(_db, _db.poiLocalizedContents);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db, _db.trips);
  $$MemoryEntriesTableTableManager get memoryEntries =>
      $$MemoryEntriesTableTableManager(_db, _db.memoryEntries);
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db, _db.photos);
  $$NearbyCacheTableTableManager get nearbyCache =>
      $$NearbyCacheTableTableManager(_db, _db.nearbyCache);
  $$MemoryDraftsTableTableManager get memoryDrafts =>
      $$MemoryDraftsTableTableManager(_db, _db.memoryDrafts);
  $$TravelBookProjectsTableTableManager get travelBookProjects =>
      $$TravelBookProjectsTableTableManager(_db, _db.travelBookProjects);
  $$TravelBookMemorySelectionsTableTableManager
  get travelBookMemorySelections =>
      $$TravelBookMemorySelectionsTableTableManager(
        _db,
        _db.travelBookMemorySelections,
      );
  $$TravelBookPagesTableTableManager get travelBookPages =>
      $$TravelBookPagesTableTableManager(_db, _db.travelBookPages);
  $$TravelBookPhotoMetricsTableTableManager get travelBookPhotoMetrics =>
      $$TravelBookPhotoMetricsTableTableManager(
        _db,
        _db.travelBookPhotoMetrics,
      );
  $$OfflineCityRegionsTableTableManager get offlineCityRegions =>
      $$OfflineCityRegionsTableTableManager(_db, _db.offlineCityRegions);
}
