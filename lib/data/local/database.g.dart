// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $GamesTable extends Games with TableInfo<$GamesTable, GameRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamesTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<GameStatus, int> status =
      GeneratedColumn<int>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<GameStatus>($GamesTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> genres =
      GeneratedColumn<String>(
        'genres',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($GamesTable.$convertergenres);
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hoursMeta = const VerificationMeta('hours');
  @override
  late final GeneratedColumn<double> hours = GeneratedColumn<double>(
    'hours',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<int> progress = GeneratedColumn<int>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
  static const VerificationMeta _coverUrlMeta = const VerificationMeta(
    'coverUrl',
  );
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _igdbIdMeta = const VerificationMeta('igdbId');
  @override
  late final GeneratedColumn<int> igdbId = GeneratedColumn<int>(
    'igdb_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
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
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownedMeta = const VerificationMeta('owned');
  @override
  late final GeneratedColumn<bool> owned = GeneratedColumn<bool>(
    'owned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("owned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Camino?, String> camino =
      GeneratedColumn<String>(
        'camino',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Camino?>($GamesTable.$convertercamino);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, DateTime>?, String>
  logros = GeneratedColumn<String>(
    'logros',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Map<String, DateTime>?>($GamesTable.$converterlogros);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, int>?, String>
  hallados = GeneratedColumn<String>(
    'hallados',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Map<String, int>?>($GamesTable.$converterhallados);
  @override
  late final GeneratedColumnWithTypeConverter<Rango?, String> rango =
      GeneratedColumn<String>(
        'rango',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Rango?>($GamesTable.$converterrango);
  @override
  late final GeneratedColumnWithTypeConverter<Capsule?, String> capsule =
      GeneratedColumn<String>(
        'capsule',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Capsule?>($GamesTable.$convertercapsule);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    status,
    genres,
    platform,
    hours,
    progress,
    rating,
    notes,
    coverUrl,
    igdbId,
    addedAt,
    updatedAt,
    finishedAt,
    owned,
    camino,
    logros,
    hallados,
    rango,
    capsule,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'games';
  @override
  VerificationContext validateIntegrity(
    Insertable<GameRow> instance, {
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
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    }
    if (data.containsKey('hours')) {
      context.handle(
        _hoursMeta,
        hours.isAcceptableOrUnknown(data['hours']!, _hoursMeta),
      );
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('cover_url')) {
      context.handle(
        _coverUrlMeta,
        coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta),
      );
    }
    if (data.containsKey('igdb_id')) {
      context.handle(
        _igdbIdMeta,
        igdbId.isAcceptableOrUnknown(data['igdb_id']!, _igdbIdMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('owned')) {
      context.handle(
        _ownedMeta,
        owned.isAcceptableOrUnknown(data['owned']!, _ownedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GameRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GameRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      status: $GamesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}status'],
        )!,
      ),
      genres: $GamesTable.$convertergenres.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}genres'],
        )!,
      ),
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      ),
      hours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}hours'],
      )!,
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}progress'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      coverUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_url'],
      ),
      igdbId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}igdb_id'],
      ),
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      owned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}owned'],
      )!,
      camino: $GamesTable.$convertercamino.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}camino'],
        ),
      ),
      logros: $GamesTable.$converterlogros.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}logros'],
        ),
      ),
      hallados: $GamesTable.$converterhallados.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}hallados'],
        ),
      ),
      rango: $GamesTable.$converterrango.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rango'],
        ),
      ),
      capsule: $GamesTable.$convertercapsule.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}capsule'],
        ),
      ),
    );
  }

  @override
  $GamesTable createAlias(String alias) {
    return $GamesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GameStatus, int, int> $converterstatus =
      const EnumIndexConverter<GameStatus>(GameStatus.values);
  static TypeConverter<List<String>, String> $convertergenres =
      const StringListConverter();
  static TypeConverter<Camino?, String?> $convertercamino =
      const CaminoConverter();
  static TypeConverter<Map<String, DateTime>?, String?> $converterlogros =
      const LogrosConverter();
  static TypeConverter<Map<String, int>?, String?> $converterhallados =
      const HalladosConverter();
  static TypeConverter<Rango?, String?> $converterrango =
      const RangoConverter();
  static TypeConverter<Capsule?, String?> $convertercapsule =
      const CapsuleConverter();
}

class GameRow extends DataClass implements Insertable<GameRow> {
  final String id;
  final String title;
  final GameStatus status;
  final List<String> genres;
  final String? platform;
  final double hours;
  final int progress;
  final double? rating;
  final String? notes;
  final String? coverUrl;
  final int? igdbId;
  final DateTime addedAt;
  final DateTime updatedAt;
  final DateTime? finishedAt;
  final bool owned;
  final Camino? camino;
  final Map<String, DateTime>? logros;
  final Map<String, int>? hallados;
  final Rango? rango;
  final Capsule? capsule;
  const GameRow({
    required this.id,
    required this.title,
    required this.status,
    required this.genres,
    this.platform,
    required this.hours,
    required this.progress,
    this.rating,
    this.notes,
    this.coverUrl,
    this.igdbId,
    required this.addedAt,
    required this.updatedAt,
    this.finishedAt,
    required this.owned,
    this.camino,
    this.logros,
    this.hallados,
    this.rango,
    this.capsule,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    {
      map['status'] = Variable<int>($GamesTable.$converterstatus.toSql(status));
    }
    {
      map['genres'] = Variable<String>(
        $GamesTable.$convertergenres.toSql(genres),
      );
    }
    if (!nullToAbsent || platform != null) {
      map['platform'] = Variable<String>(platform);
    }
    map['hours'] = Variable<double>(hours);
    map['progress'] = Variable<int>(progress);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    if (!nullToAbsent || igdbId != null) {
      map['igdb_id'] = Variable<int>(igdbId);
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['owned'] = Variable<bool>(owned);
    if (!nullToAbsent || camino != null) {
      map['camino'] = Variable<String>(
        $GamesTable.$convertercamino.toSql(camino),
      );
    }
    if (!nullToAbsent || logros != null) {
      map['logros'] = Variable<String>(
        $GamesTable.$converterlogros.toSql(logros),
      );
    }
    if (!nullToAbsent || hallados != null) {
      map['hallados'] = Variable<String>(
        $GamesTable.$converterhallados.toSql(hallados),
      );
    }
    if (!nullToAbsent || rango != null) {
      map['rango'] = Variable<String>($GamesTable.$converterrango.toSql(rango));
    }
    if (!nullToAbsent || capsule != null) {
      map['capsule'] = Variable<String>(
        $GamesTable.$convertercapsule.toSql(capsule),
      );
    }
    return map;
  }

  GamesCompanion toCompanion(bool nullToAbsent) {
    return GamesCompanion(
      id: Value(id),
      title: Value(title),
      status: Value(status),
      genres: Value(genres),
      platform: platform == null && nullToAbsent
          ? const Value.absent()
          : Value(platform),
      hours: Value(hours),
      progress: Value(progress),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      coverUrl: coverUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(coverUrl),
      igdbId: igdbId == null && nullToAbsent
          ? const Value.absent()
          : Value(igdbId),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      owned: Value(owned),
      camino: camino == null && nullToAbsent
          ? const Value.absent()
          : Value(camino),
      logros: logros == null && nullToAbsent
          ? const Value.absent()
          : Value(logros),
      hallados: hallados == null && nullToAbsent
          ? const Value.absent()
          : Value(hallados),
      rango: rango == null && nullToAbsent
          ? const Value.absent()
          : Value(rango),
      capsule: capsule == null && nullToAbsent
          ? const Value.absent()
          : Value(capsule),
    );
  }

  factory GameRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GameRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      status: $GamesTable.$converterstatus.fromJson(
        serializer.fromJson<int>(json['status']),
      ),
      genres: serializer.fromJson<List<String>>(json['genres']),
      platform: serializer.fromJson<String?>(json['platform']),
      hours: serializer.fromJson<double>(json['hours']),
      progress: serializer.fromJson<int>(json['progress']),
      rating: serializer.fromJson<double?>(json['rating']),
      notes: serializer.fromJson<String?>(json['notes']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
      igdbId: serializer.fromJson<int?>(json['igdbId']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      owned: serializer.fromJson<bool>(json['owned']),
      camino: serializer.fromJson<Camino?>(json['camino']),
      logros: serializer.fromJson<Map<String, DateTime>?>(json['logros']),
      hallados: serializer.fromJson<Map<String, int>?>(json['hallados']),
      rango: serializer.fromJson<Rango?>(json['rango']),
      capsule: serializer.fromJson<Capsule?>(json['capsule']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'status': serializer.toJson<int>(
        $GamesTable.$converterstatus.toJson(status),
      ),
      'genres': serializer.toJson<List<String>>(genres),
      'platform': serializer.toJson<String?>(platform),
      'hours': serializer.toJson<double>(hours),
      'progress': serializer.toJson<int>(progress),
      'rating': serializer.toJson<double?>(rating),
      'notes': serializer.toJson<String?>(notes),
      'coverUrl': serializer.toJson<String?>(coverUrl),
      'igdbId': serializer.toJson<int?>(igdbId),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'owned': serializer.toJson<bool>(owned),
      'camino': serializer.toJson<Camino?>(camino),
      'logros': serializer.toJson<Map<String, DateTime>?>(logros),
      'hallados': serializer.toJson<Map<String, int>?>(hallados),
      'rango': serializer.toJson<Rango?>(rango),
      'capsule': serializer.toJson<Capsule?>(capsule),
    };
  }

  GameRow copyWith({
    String? id,
    String? title,
    GameStatus? status,
    List<String>? genres,
    Value<String?> platform = const Value.absent(),
    double? hours,
    int? progress,
    Value<double?> rating = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> coverUrl = const Value.absent(),
    Value<int?> igdbId = const Value.absent(),
    DateTime? addedAt,
    DateTime? updatedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
    bool? owned,
    Value<Camino?> camino = const Value.absent(),
    Value<Map<String, DateTime>?> logros = const Value.absent(),
    Value<Map<String, int>?> hallados = const Value.absent(),
    Value<Rango?> rango = const Value.absent(),
    Value<Capsule?> capsule = const Value.absent(),
  }) => GameRow(
    id: id ?? this.id,
    title: title ?? this.title,
    status: status ?? this.status,
    genres: genres ?? this.genres,
    platform: platform.present ? platform.value : this.platform,
    hours: hours ?? this.hours,
    progress: progress ?? this.progress,
    rating: rating.present ? rating.value : this.rating,
    notes: notes.present ? notes.value : this.notes,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
    igdbId: igdbId.present ? igdbId.value : this.igdbId,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    owned: owned ?? this.owned,
    camino: camino.present ? camino.value : this.camino,
    logros: logros.present ? logros.value : this.logros,
    hallados: hallados.present ? hallados.value : this.hallados,
    rango: rango.present ? rango.value : this.rango,
    capsule: capsule.present ? capsule.value : this.capsule,
  );
  GameRow copyWithCompanion(GamesCompanion data) {
    return GameRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      status: data.status.present ? data.status.value : this.status,
      genres: data.genres.present ? data.genres.value : this.genres,
      platform: data.platform.present ? data.platform.value : this.platform,
      hours: data.hours.present ? data.hours.value : this.hours,
      progress: data.progress.present ? data.progress.value : this.progress,
      rating: data.rating.present ? data.rating.value : this.rating,
      notes: data.notes.present ? data.notes.value : this.notes,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
      igdbId: data.igdbId.present ? data.igdbId.value : this.igdbId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      owned: data.owned.present ? data.owned.value : this.owned,
      camino: data.camino.present ? data.camino.value : this.camino,
      logros: data.logros.present ? data.logros.value : this.logros,
      hallados: data.hallados.present ? data.hallados.value : this.hallados,
      rango: data.rango.present ? data.rango.value : this.rango,
      capsule: data.capsule.present ? data.capsule.value : this.capsule,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GameRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('status: $status, ')
          ..write('genres: $genres, ')
          ..write('platform: $platform, ')
          ..write('hours: $hours, ')
          ..write('progress: $progress, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('igdbId: $igdbId, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('owned: $owned, ')
          ..write('camino: $camino, ')
          ..write('logros: $logros, ')
          ..write('hallados: $hallados, ')
          ..write('rango: $rango, ')
          ..write('capsule: $capsule')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    status,
    genres,
    platform,
    hours,
    progress,
    rating,
    notes,
    coverUrl,
    igdbId,
    addedAt,
    updatedAt,
    finishedAt,
    owned,
    camino,
    logros,
    hallados,
    rango,
    capsule,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GameRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.status == this.status &&
          other.genres == this.genres &&
          other.platform == this.platform &&
          other.hours == this.hours &&
          other.progress == this.progress &&
          other.rating == this.rating &&
          other.notes == this.notes &&
          other.coverUrl == this.coverUrl &&
          other.igdbId == this.igdbId &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt &&
          other.finishedAt == this.finishedAt &&
          other.owned == this.owned &&
          other.camino == this.camino &&
          other.logros == this.logros &&
          other.hallados == this.hallados &&
          other.rango == this.rango &&
          other.capsule == this.capsule);
}

class GamesCompanion extends UpdateCompanion<GameRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<GameStatus> status;
  final Value<List<String>> genres;
  final Value<String?> platform;
  final Value<double> hours;
  final Value<int> progress;
  final Value<double?> rating;
  final Value<String?> notes;
  final Value<String?> coverUrl;
  final Value<int?> igdbId;
  final Value<DateTime> addedAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> finishedAt;
  final Value<bool> owned;
  final Value<Camino?> camino;
  final Value<Map<String, DateTime>?> logros;
  final Value<Map<String, int>?> hallados;
  final Value<Rango?> rango;
  final Value<Capsule?> capsule;
  final Value<int> rowid;
  const GamesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.status = const Value.absent(),
    this.genres = const Value.absent(),
    this.platform = const Value.absent(),
    this.hours = const Value.absent(),
    this.progress = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.igdbId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.owned = const Value.absent(),
    this.camino = const Value.absent(),
    this.logros = const Value.absent(),
    this.hallados = const Value.absent(),
    this.rango = const Value.absent(),
    this.capsule = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GamesCompanion.insert({
    required String id,
    required String title,
    required GameStatus status,
    this.genres = const Value.absent(),
    this.platform = const Value.absent(),
    this.hours = const Value.absent(),
    this.progress = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.igdbId = const Value.absent(),
    required DateTime addedAt,
    required DateTime updatedAt,
    this.finishedAt = const Value.absent(),
    this.owned = const Value.absent(),
    this.camino = const Value.absent(),
    this.logros = const Value.absent(),
    this.hallados = const Value.absent(),
    this.rango = const Value.absent(),
    this.capsule = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       status = Value(status),
       addedAt = Value(addedAt),
       updatedAt = Value(updatedAt);
  static Insertable<GameRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<int>? status,
    Expression<String>? genres,
    Expression<String>? platform,
    Expression<double>? hours,
    Expression<int>? progress,
    Expression<double>? rating,
    Expression<String>? notes,
    Expression<String>? coverUrl,
    Expression<int>? igdbId,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? finishedAt,
    Expression<bool>? owned,
    Expression<String>? camino,
    Expression<String>? logros,
    Expression<String>? hallados,
    Expression<String>? rango,
    Expression<String>? capsule,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (status != null) 'status': status,
      if (genres != null) 'genres': genres,
      if (platform != null) 'platform': platform,
      if (hours != null) 'hours': hours,
      if (progress != null) 'progress': progress,
      if (rating != null) 'rating': rating,
      if (notes != null) 'notes': notes,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (igdbId != null) 'igdb_id': igdbId,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (owned != null) 'owned': owned,
      if (camino != null) 'camino': camino,
      if (logros != null) 'logros': logros,
      if (hallados != null) 'hallados': hallados,
      if (rango != null) 'rango': rango,
      if (capsule != null) 'capsule': capsule,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GamesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<GameStatus>? status,
    Value<List<String>>? genres,
    Value<String?>? platform,
    Value<double>? hours,
    Value<int>? progress,
    Value<double?>? rating,
    Value<String?>? notes,
    Value<String?>? coverUrl,
    Value<int?>? igdbId,
    Value<DateTime>? addedAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? finishedAt,
    Value<bool>? owned,
    Value<Camino?>? camino,
    Value<Map<String, DateTime>?>? logros,
    Value<Map<String, int>?>? hallados,
    Value<Rango?>? rango,
    Value<Capsule?>? capsule,
    Value<int>? rowid,
  }) {
    return GamesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      status: status ?? this.status,
      genres: genres ?? this.genres,
      platform: platform ?? this.platform,
      hours: hours ?? this.hours,
      progress: progress ?? this.progress,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      coverUrl: coverUrl ?? this.coverUrl,
      igdbId: igdbId ?? this.igdbId,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      owned: owned ?? this.owned,
      camino: camino ?? this.camino,
      logros: logros ?? this.logros,
      hallados: hallados ?? this.hallados,
      rango: rango ?? this.rango,
      capsule: capsule ?? this.capsule,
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
    if (status.present) {
      map['status'] = Variable<int>(
        $GamesTable.$converterstatus.toSql(status.value),
      );
    }
    if (genres.present) {
      map['genres'] = Variable<String>(
        $GamesTable.$convertergenres.toSql(genres.value),
      );
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (hours.present) {
      map['hours'] = Variable<double>(hours.value);
    }
    if (progress.present) {
      map['progress'] = Variable<int>(progress.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (igdbId.present) {
      map['igdb_id'] = Variable<int>(igdbId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (owned.present) {
      map['owned'] = Variable<bool>(owned.value);
    }
    if (camino.present) {
      map['camino'] = Variable<String>(
        $GamesTable.$convertercamino.toSql(camino.value),
      );
    }
    if (logros.present) {
      map['logros'] = Variable<String>(
        $GamesTable.$converterlogros.toSql(logros.value),
      );
    }
    if (hallados.present) {
      map['hallados'] = Variable<String>(
        $GamesTable.$converterhallados.toSql(hallados.value),
      );
    }
    if (rango.present) {
      map['rango'] = Variable<String>(
        $GamesTable.$converterrango.toSql(rango.value),
      );
    }
    if (capsule.present) {
      map['capsule'] = Variable<String>(
        $GamesTable.$convertercapsule.toSql(capsule.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('status: $status, ')
          ..write('genres: $genres, ')
          ..write('platform: $platform, ')
          ..write('hours: $hours, ')
          ..write('progress: $progress, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('igdbId: $igdbId, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('owned: $owned, ')
          ..write('camino: $camino, ')
          ..write('logros: $logros, ')
          ..write('hallados: $hallados, ')
          ..write('rango: $rango, ')
          ..write('capsule: $capsule, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeronEntriesTable extends SeronEntries
    with TableInfo<$SeronEntriesTable, SeronRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeronEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SeronSource, int> source =
      GeneratedColumn<int>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<SeronSource>($SeronEntriesTable.$convertersource);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, key, source, amount, title, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seron_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeronRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SeronRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeronRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      source: $SeronEntriesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}source'],
        )!,
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $SeronEntriesTable createAlias(String alias) {
    return $SeronEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SeronSource, int, int> $convertersource =
      const EnumIndexConverter<SeronSource>(SeronSource.values);
}

class SeronRow extends DataClass implements Insertable<SeronRow> {
  final int id;
  final String key;
  final SeronSource source;
  final int amount;
  final String title;
  final DateTime at;
  const SeronRow({
    required this.id,
    required this.key,
    required this.source,
    required this.amount,
    required this.title,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['key'] = Variable<String>(key);
    {
      map['source'] = Variable<int>(
        $SeronEntriesTable.$convertersource.toSql(source),
      );
    }
    map['amount'] = Variable<int>(amount);
    map['title'] = Variable<String>(title);
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  SeronEntriesCompanion toCompanion(bool nullToAbsent) {
    return SeronEntriesCompanion(
      id: Value(id),
      key: Value(key),
      source: Value(source),
      amount: Value(amount),
      title: Value(title),
      at: Value(at),
    );
  }

  factory SeronRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeronRow(
      id: serializer.fromJson<int>(json['id']),
      key: serializer.fromJson<String>(json['key']),
      source: $SeronEntriesTable.$convertersource.fromJson(
        serializer.fromJson<int>(json['source']),
      ),
      amount: serializer.fromJson<int>(json['amount']),
      title: serializer.fromJson<String>(json['title']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'key': serializer.toJson<String>(key),
      'source': serializer.toJson<int>(
        $SeronEntriesTable.$convertersource.toJson(source),
      ),
      'amount': serializer.toJson<int>(amount),
      'title': serializer.toJson<String>(title),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  SeronRow copyWith({
    int? id,
    String? key,
    SeronSource? source,
    int? amount,
    String? title,
    DateTime? at,
  }) => SeronRow(
    id: id ?? this.id,
    key: key ?? this.key,
    source: source ?? this.source,
    amount: amount ?? this.amount,
    title: title ?? this.title,
    at: at ?? this.at,
  );
  SeronRow copyWithCompanion(SeronEntriesCompanion data) {
    return SeronRow(
      id: data.id.present ? data.id.value : this.id,
      key: data.key.present ? data.key.value : this.key,
      source: data.source.present ? data.source.value : this.source,
      amount: data.amount.present ? data.amount.value : this.amount,
      title: data.title.present ? data.title.value : this.title,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeronRow(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('source: $source, ')
          ..write('amount: $amount, ')
          ..write('title: $title, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, key, source, amount, title, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeronRow &&
          other.id == this.id &&
          other.key == this.key &&
          other.source == this.source &&
          other.amount == this.amount &&
          other.title == this.title &&
          other.at == this.at);
}

class SeronEntriesCompanion extends UpdateCompanion<SeronRow> {
  final Value<int> id;
  final Value<String> key;
  final Value<SeronSource> source;
  final Value<int> amount;
  final Value<String> title;
  final Value<DateTime> at;
  const SeronEntriesCompanion({
    this.id = const Value.absent(),
    this.key = const Value.absent(),
    this.source = const Value.absent(),
    this.amount = const Value.absent(),
    this.title = const Value.absent(),
    this.at = const Value.absent(),
  });
  SeronEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String key,
    required SeronSource source,
    required int amount,
    required String title,
    required DateTime at,
  }) : key = Value(key),
       source = Value(source),
       amount = Value(amount),
       title = Value(title),
       at = Value(at);
  static Insertable<SeronRow> custom({
    Expression<int>? id,
    Expression<String>? key,
    Expression<int>? source,
    Expression<int>? amount,
    Expression<String>? title,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (key != null) 'key': key,
      if (source != null) 'source': source,
      if (amount != null) 'amount': amount,
      if (title != null) 'title': title,
      if (at != null) 'at': at,
    });
  }

  SeronEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? key,
    Value<SeronSource>? source,
    Value<int>? amount,
    Value<String>? title,
    Value<DateTime>? at,
  }) {
    return SeronEntriesCompanion(
      id: id ?? this.id,
      key: key ?? this.key,
      source: source ?? this.source,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (source.present) {
      map['source'] = Variable<int>(
        $SeronEntriesTable.$convertersource.toSql(source.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeronEntriesCompanion(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('source: $source, ')
          ..write('amount: $amount, ')
          ..write('title: $title, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $TrophiesTable extends Trophies
    with TableInfo<$TrophiesTable, TrophyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrophiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _earnedAtMeta = const VerificationMeta(
    'earnedAt',
  );
  @override
  late final GeneratedColumn<DateTime> earnedAt = GeneratedColumn<DateTime>(
    'earned_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<DateTime> seenAt = GeneratedColumn<DateTime>(
    'seen_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, earnedAt, seenAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trophies';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrophyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('earned_at')) {
      context.handle(
        _earnedAtMeta,
        earnedAt.isAcceptableOrUnknown(data['earned_at']!, _earnedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_earnedAtMeta);
    }
    if (data.containsKey('seen_at')) {
      context.handle(
        _seenAtMeta,
        seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrophyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrophyRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      earnedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}earned_at'],
      )!,
      seenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}seen_at'],
      ),
    );
  }

  @override
  $TrophiesTable createAlias(String alias) {
    return $TrophiesTable(attachedDatabase, alias);
  }
}

class TrophyRow extends DataClass implements Insertable<TrophyRow> {
  final String id;
  final DateTime earnedAt;
  final DateTime? seenAt;
  const TrophyRow({required this.id, required this.earnedAt, this.seenAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['earned_at'] = Variable<DateTime>(earnedAt);
    if (!nullToAbsent || seenAt != null) {
      map['seen_at'] = Variable<DateTime>(seenAt);
    }
    return map;
  }

  TrophiesCompanion toCompanion(bool nullToAbsent) {
    return TrophiesCompanion(
      id: Value(id),
      earnedAt: Value(earnedAt),
      seenAt: seenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(seenAt),
    );
  }

  factory TrophyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrophyRow(
      id: serializer.fromJson<String>(json['id']),
      earnedAt: serializer.fromJson<DateTime>(json['earnedAt']),
      seenAt: serializer.fromJson<DateTime?>(json['seenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'earnedAt': serializer.toJson<DateTime>(earnedAt),
      'seenAt': serializer.toJson<DateTime?>(seenAt),
    };
  }

  TrophyRow copyWith({
    String? id,
    DateTime? earnedAt,
    Value<DateTime?> seenAt = const Value.absent(),
  }) => TrophyRow(
    id: id ?? this.id,
    earnedAt: earnedAt ?? this.earnedAt,
    seenAt: seenAt.present ? seenAt.value : this.seenAt,
  );
  TrophyRow copyWithCompanion(TrophiesCompanion data) {
    return TrophyRow(
      id: data.id.present ? data.id.value : this.id,
      earnedAt: data.earnedAt.present ? data.earnedAt.value : this.earnedAt,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrophyRow(')
          ..write('id: $id, ')
          ..write('earnedAt: $earnedAt, ')
          ..write('seenAt: $seenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, earnedAt, seenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrophyRow &&
          other.id == this.id &&
          other.earnedAt == this.earnedAt &&
          other.seenAt == this.seenAt);
}

class TrophiesCompanion extends UpdateCompanion<TrophyRow> {
  final Value<String> id;
  final Value<DateTime> earnedAt;
  final Value<DateTime?> seenAt;
  final Value<int> rowid;
  const TrophiesCompanion({
    this.id = const Value.absent(),
    this.earnedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrophiesCompanion.insert({
    required String id,
    required DateTime earnedAt,
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       earnedAt = Value(earnedAt);
  static Insertable<TrophyRow> custom({
    Expression<String>? id,
    Expression<DateTime>? earnedAt,
    Expression<DateTime>? seenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (earnedAt != null) 'earned_at': earnedAt,
      if (seenAt != null) 'seen_at': seenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrophiesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? earnedAt,
    Value<DateTime?>? seenAt,
    Value<int>? rowid,
  }) {
    return TrophiesCompanion(
      id: id ?? this.id,
      earnedAt: earnedAt ?? this.earnedAt,
      seenAt: seenAt ?? this.seenAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (earnedAt.present) {
      map['earned_at'] = Variable<DateTime>(earnedAt.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<DateTime>(seenAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrophiesCompanion(')
          ..write('id: $id, ')
          ..write('earnedAt: $earnedAt, ')
          ..write('seenAt: $seenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrefsTable extends Prefs with TableInfo<$PrefsTable, PrefRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrefsTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrefRow> instance, {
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
  PrefRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrefRow(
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
  $PrefsTable createAlias(String alias) {
    return $PrefsTable(attachedDatabase, alias);
  }
}

class PrefRow extends DataClass implements Insertable<PrefRow> {
  final String key;
  final String value;
  const PrefRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  PrefsCompanion toCompanion(bool nullToAbsent) {
    return PrefsCompanion(key: Value(key), value: Value(value));
  }

  factory PrefRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrefRow(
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

  PrefRow copyWith({String? key, String? value}) =>
      PrefRow(key: key ?? this.key, value: value ?? this.value);
  PrefRow copyWithCompanion(PrefsCompanion data) {
    return PrefRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrefRow(')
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
      (other is PrefRow && other.key == this.key && other.value == this.value);
}

class PrefsCompanion extends UpdateCompanion<PrefRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const PrefsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrefsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<PrefRow> custom({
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

  PrefsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return PrefsCompanion(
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
    return (StringBuffer('PrefsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TravesiasTable extends Travesias
    with TableInfo<$TravesiasTable, TravesiaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TravesiasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TravesiaSpan, int> span =
      GeneratedColumn<int>(
        'span',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<TravesiaSpan>($TravesiasTable.$converterspan);
  @override
  late final GeneratedColumnWithTypeConverter<TravesiaKind, int> kind =
      GeneratedColumn<int>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<TravesiaKind>($TravesiasTable.$converterkind);
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<int> target = GeneratedColumn<int>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rewardMeta = const VerificationMeta('reward');
  @override
  late final GeneratedColumn<int> reward = GeneratedColumn<int>(
    'reward',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  @override
  late final GeneratedColumn<DateTime> startsAt = GeneratedColumn<DateTime>(
    'starts_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  @override
  late final GeneratedColumn<DateTime> endsAt = GeneratedColumn<DateTime>(
    'ends_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<DateTime> seenAt = GeneratedColumn<DateTime>(
    'seen_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    span,
    kind,
    target,
    reward,
    genre,
    startsAt,
    endsAt,
    completedAt,
    seenAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'travesias';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravesiaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('reward')) {
      context.handle(
        _rewardMeta,
        reward.isAcceptableOrUnknown(data['reward']!, _rewardMeta),
      );
    } else if (isInserting) {
      context.missing(_rewardMeta);
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startsAtMeta);
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_endsAtMeta);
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
    if (data.containsKey('seen_at')) {
      context.handle(
        _seenAtMeta,
        seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TravesiaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravesiaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      span: $TravesiasTable.$converterspan.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}span'],
        )!,
      ),
      kind: $TravesiasTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}kind'],
        )!,
      ),
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target'],
      )!,
      reward: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reward'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      ),
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}starts_at'],
      )!,
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ends_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      seenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}seen_at'],
      ),
    );
  }

  @override
  $TravesiasTable createAlias(String alias) {
    return $TravesiasTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TravesiaSpan, int, int> $converterspan =
      const EnumIndexConverter<TravesiaSpan>(TravesiaSpan.values);
  static JsonTypeConverter2<TravesiaKind, int, int> $converterkind =
      const EnumIndexConverter<TravesiaKind>(TravesiaKind.values);
}

class TravesiaRow extends DataClass implements Insertable<TravesiaRow> {
  final String id;
  final TravesiaSpan span;
  final TravesiaKind kind;
  final int target;
  final int reward;
  final String? genre;
  final DateTime startsAt;
  final DateTime endsAt;
  final DateTime? completedAt;
  final DateTime? seenAt;
  const TravesiaRow({
    required this.id,
    required this.span,
    required this.kind,
    required this.target,
    required this.reward,
    this.genre,
    required this.startsAt,
    required this.endsAt,
    this.completedAt,
    this.seenAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['span'] = Variable<int>($TravesiasTable.$converterspan.toSql(span));
    }
    {
      map['kind'] = Variable<int>($TravesiasTable.$converterkind.toSql(kind));
    }
    map['target'] = Variable<int>(target);
    map['reward'] = Variable<int>(reward);
    if (!nullToAbsent || genre != null) {
      map['genre'] = Variable<String>(genre);
    }
    map['starts_at'] = Variable<DateTime>(startsAt);
    map['ends_at'] = Variable<DateTime>(endsAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || seenAt != null) {
      map['seen_at'] = Variable<DateTime>(seenAt);
    }
    return map;
  }

  TravesiasCompanion toCompanion(bool nullToAbsent) {
    return TravesiasCompanion(
      id: Value(id),
      span: Value(span),
      kind: Value(kind),
      target: Value(target),
      reward: Value(reward),
      genre: genre == null && nullToAbsent
          ? const Value.absent()
          : Value(genre),
      startsAt: Value(startsAt),
      endsAt: Value(endsAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      seenAt: seenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(seenAt),
    );
  }

  factory TravesiaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravesiaRow(
      id: serializer.fromJson<String>(json['id']),
      span: $TravesiasTable.$converterspan.fromJson(
        serializer.fromJson<int>(json['span']),
      ),
      kind: $TravesiasTable.$converterkind.fromJson(
        serializer.fromJson<int>(json['kind']),
      ),
      target: serializer.fromJson<int>(json['target']),
      reward: serializer.fromJson<int>(json['reward']),
      genre: serializer.fromJson<String?>(json['genre']),
      startsAt: serializer.fromJson<DateTime>(json['startsAt']),
      endsAt: serializer.fromJson<DateTime>(json['endsAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      seenAt: serializer.fromJson<DateTime?>(json['seenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'span': serializer.toJson<int>(
        $TravesiasTable.$converterspan.toJson(span),
      ),
      'kind': serializer.toJson<int>(
        $TravesiasTable.$converterkind.toJson(kind),
      ),
      'target': serializer.toJson<int>(target),
      'reward': serializer.toJson<int>(reward),
      'genre': serializer.toJson<String?>(genre),
      'startsAt': serializer.toJson<DateTime>(startsAt),
      'endsAt': serializer.toJson<DateTime>(endsAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'seenAt': serializer.toJson<DateTime?>(seenAt),
    };
  }

  TravesiaRow copyWith({
    String? id,
    TravesiaSpan? span,
    TravesiaKind? kind,
    int? target,
    int? reward,
    Value<String?> genre = const Value.absent(),
    DateTime? startsAt,
    DateTime? endsAt,
    Value<DateTime?> completedAt = const Value.absent(),
    Value<DateTime?> seenAt = const Value.absent(),
  }) => TravesiaRow(
    id: id ?? this.id,
    span: span ?? this.span,
    kind: kind ?? this.kind,
    target: target ?? this.target,
    reward: reward ?? this.reward,
    genre: genre.present ? genre.value : this.genre,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    seenAt: seenAt.present ? seenAt.value : this.seenAt,
  );
  TravesiaRow copyWithCompanion(TravesiasCompanion data) {
    return TravesiaRow(
      id: data.id.present ? data.id.value : this.id,
      span: data.span.present ? data.span.value : this.span,
      kind: data.kind.present ? data.kind.value : this.kind,
      target: data.target.present ? data.target.value : this.target,
      reward: data.reward.present ? data.reward.value : this.reward,
      genre: data.genre.present ? data.genre.value : this.genre,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravesiaRow(')
          ..write('id: $id, ')
          ..write('span: $span, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('reward: $reward, ')
          ..write('genre: $genre, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('seenAt: $seenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    span,
    kind,
    target,
    reward,
    genre,
    startsAt,
    endsAt,
    completedAt,
    seenAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravesiaRow &&
          other.id == this.id &&
          other.span == this.span &&
          other.kind == this.kind &&
          other.target == this.target &&
          other.reward == this.reward &&
          other.genre == this.genre &&
          other.startsAt == this.startsAt &&
          other.endsAt == this.endsAt &&
          other.completedAt == this.completedAt &&
          other.seenAt == this.seenAt);
}

class TravesiasCompanion extends UpdateCompanion<TravesiaRow> {
  final Value<String> id;
  final Value<TravesiaSpan> span;
  final Value<TravesiaKind> kind;
  final Value<int> target;
  final Value<int> reward;
  final Value<String?> genre;
  final Value<DateTime> startsAt;
  final Value<DateTime> endsAt;
  final Value<DateTime?> completedAt;
  final Value<DateTime?> seenAt;
  final Value<int> rowid;
  const TravesiasCompanion({
    this.id = const Value.absent(),
    this.span = const Value.absent(),
    this.kind = const Value.absent(),
    this.target = const Value.absent(),
    this.reward = const Value.absent(),
    this.genre = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TravesiasCompanion.insert({
    required String id,
    required TravesiaSpan span,
    required TravesiaKind kind,
    required int target,
    required int reward,
    this.genre = const Value.absent(),
    required DateTime startsAt,
    required DateTime endsAt,
    this.completedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       span = Value(span),
       kind = Value(kind),
       target = Value(target),
       reward = Value(reward),
       startsAt = Value(startsAt),
       endsAt = Value(endsAt);
  static Insertable<TravesiaRow> custom({
    Expression<String>? id,
    Expression<int>? span,
    Expression<int>? kind,
    Expression<int>? target,
    Expression<int>? reward,
    Expression<String>? genre,
    Expression<DateTime>? startsAt,
    Expression<DateTime>? endsAt,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? seenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (span != null) 'span': span,
      if (kind != null) 'kind': kind,
      if (target != null) 'target': target,
      if (reward != null) 'reward': reward,
      if (genre != null) 'genre': genre,
      if (startsAt != null) 'starts_at': startsAt,
      if (endsAt != null) 'ends_at': endsAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (seenAt != null) 'seen_at': seenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TravesiasCompanion copyWith({
    Value<String>? id,
    Value<TravesiaSpan>? span,
    Value<TravesiaKind>? kind,
    Value<int>? target,
    Value<int>? reward,
    Value<String?>? genre,
    Value<DateTime>? startsAt,
    Value<DateTime>? endsAt,
    Value<DateTime?>? completedAt,
    Value<DateTime?>? seenAt,
    Value<int>? rowid,
  }) {
    return TravesiasCompanion(
      id: id ?? this.id,
      span: span ?? this.span,
      kind: kind ?? this.kind,
      target: target ?? this.target,
      reward: reward ?? this.reward,
      genre: genre ?? this.genre,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      completedAt: completedAt ?? this.completedAt,
      seenAt: seenAt ?? this.seenAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (span.present) {
      map['span'] = Variable<int>(
        $TravesiasTable.$converterspan.toSql(span.value),
      );
    }
    if (kind.present) {
      map['kind'] = Variable<int>(
        $TravesiasTable.$converterkind.toSql(kind.value),
      );
    }
    if (target.present) {
      map['target'] = Variable<int>(target.value);
    }
    if (reward.present) {
      map['reward'] = Variable<int>(reward.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<DateTime>(startsAt.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<DateTime>(endsAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<DateTime>(seenAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TravesiasCompanion(')
          ..write('id: $id, ')
          ..write('span: $span, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('reward: $reward, ')
          ..write('genre: $genre, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('seenAt: $seenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GameEventsTable extends GameEvents
    with TableInfo<$GameEventsTable, GameEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GameEventsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _gameIdMeta = const VerificationMeta('gameId');
  @override
  late final GeneratedColumn<String> gameId = GeneratedColumn<String>(
    'game_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GameEventKind, int> kind =
      GeneratedColumn<int>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<GameEventKind>($GameEventsTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<GameStatus?, int> status =
      GeneratedColumn<int>(
        'status',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<GameStatus?>($GameEventsTable.$converterstatusn);
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _editedAtMeta = const VerificationMeta(
    'editedAt',
  );
  @override
  late final GeneratedColumn<DateTime> editedAt = GeneratedColumn<DateTime>(
    'edited_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gameId,
    kind,
    status,
    rating,
    body,
    at,
    editedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'game_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<GameEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('game_id')) {
      context.handle(
        _gameIdMeta,
        gameId.isAcceptableOrUnknown(data['game_id']!, _gameIdMeta),
      );
    } else if (isInserting) {
      context.missing(_gameIdMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('edited_at')) {
      context.handle(
        _editedAtMeta,
        editedAt.isAcceptableOrUnknown(data['edited_at']!, _editedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GameEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GameEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      gameId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_id'],
      )!,
      kind: $GameEventsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}kind'],
        )!,
      ),
      status: $GameEventsTable.$converterstatusn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}status'],
        ),
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      editedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}edited_at'],
      ),
    );
  }

  @override
  $GameEventsTable createAlias(String alias) {
    return $GameEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GameEventKind, int, int> $converterkind =
      const EnumIndexConverter<GameEventKind>(GameEventKind.values);
  static JsonTypeConverter2<GameStatus, int, int> $converterstatus =
      const EnumIndexConverter<GameStatus>(GameStatus.values);
  static JsonTypeConverter2<GameStatus?, int?, int?> $converterstatusn =
      JsonTypeConverter2.asNullable($converterstatus);
}

class GameEventRow extends DataClass implements Insertable<GameEventRow> {
  final int id;
  final String gameId;
  final GameEventKind kind;
  final GameStatus? status;
  final double? rating;
  final String? body;
  final DateTime at;
  final DateTime? editedAt;
  const GameEventRow({
    required this.id,
    required this.gameId,
    required this.kind,
    this.status,
    this.rating,
    this.body,
    required this.at,
    this.editedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['game_id'] = Variable<String>(gameId);
    {
      map['kind'] = Variable<int>($GameEventsTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<int>(
        $GameEventsTable.$converterstatusn.toSql(status),
      );
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['at'] = Variable<DateTime>(at);
    if (!nullToAbsent || editedAt != null) {
      map['edited_at'] = Variable<DateTime>(editedAt);
    }
    return map;
  }

  GameEventsCompanion toCompanion(bool nullToAbsent) {
    return GameEventsCompanion(
      id: Value(id),
      gameId: Value(gameId),
      kind: Value(kind),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      at: Value(at),
      editedAt: editedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(editedAt),
    );
  }

  factory GameEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GameEventRow(
      id: serializer.fromJson<int>(json['id']),
      gameId: serializer.fromJson<String>(json['gameId']),
      kind: $GameEventsTable.$converterkind.fromJson(
        serializer.fromJson<int>(json['kind']),
      ),
      status: $GameEventsTable.$converterstatusn.fromJson(
        serializer.fromJson<int?>(json['status']),
      ),
      rating: serializer.fromJson<double?>(json['rating']),
      body: serializer.fromJson<String?>(json['body']),
      at: serializer.fromJson<DateTime>(json['at']),
      editedAt: serializer.fromJson<DateTime?>(json['editedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'gameId': serializer.toJson<String>(gameId),
      'kind': serializer.toJson<int>(
        $GameEventsTable.$converterkind.toJson(kind),
      ),
      'status': serializer.toJson<int?>(
        $GameEventsTable.$converterstatusn.toJson(status),
      ),
      'rating': serializer.toJson<double?>(rating),
      'body': serializer.toJson<String?>(body),
      'at': serializer.toJson<DateTime>(at),
      'editedAt': serializer.toJson<DateTime?>(editedAt),
    };
  }

  GameEventRow copyWith({
    int? id,
    String? gameId,
    GameEventKind? kind,
    Value<GameStatus?> status = const Value.absent(),
    Value<double?> rating = const Value.absent(),
    Value<String?> body = const Value.absent(),
    DateTime? at,
    Value<DateTime?> editedAt = const Value.absent(),
  }) => GameEventRow(
    id: id ?? this.id,
    gameId: gameId ?? this.gameId,
    kind: kind ?? this.kind,
    status: status.present ? status.value : this.status,
    rating: rating.present ? rating.value : this.rating,
    body: body.present ? body.value : this.body,
    at: at ?? this.at,
    editedAt: editedAt.present ? editedAt.value : this.editedAt,
  );
  GameEventRow copyWithCompanion(GameEventsCompanion data) {
    return GameEventRow(
      id: data.id.present ? data.id.value : this.id,
      gameId: data.gameId.present ? data.gameId.value : this.gameId,
      kind: data.kind.present ? data.kind.value : this.kind,
      status: data.status.present ? data.status.value : this.status,
      rating: data.rating.present ? data.rating.value : this.rating,
      body: data.body.present ? data.body.value : this.body,
      at: data.at.present ? data.at.value : this.at,
      editedAt: data.editedAt.present ? data.editedAt.value : this.editedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GameEventRow(')
          ..write('id: $id, ')
          ..write('gameId: $gameId, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('rating: $rating, ')
          ..write('body: $body, ')
          ..write('at: $at, ')
          ..write('editedAt: $editedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, gameId, kind, status, rating, body, at, editedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GameEventRow &&
          other.id == this.id &&
          other.gameId == this.gameId &&
          other.kind == this.kind &&
          other.status == this.status &&
          other.rating == this.rating &&
          other.body == this.body &&
          other.at == this.at &&
          other.editedAt == this.editedAt);
}

class GameEventsCompanion extends UpdateCompanion<GameEventRow> {
  final Value<int> id;
  final Value<String> gameId;
  final Value<GameEventKind> kind;
  final Value<GameStatus?> status;
  final Value<double?> rating;
  final Value<String?> body;
  final Value<DateTime> at;
  final Value<DateTime?> editedAt;
  const GameEventsCompanion({
    this.id = const Value.absent(),
    this.gameId = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.rating = const Value.absent(),
    this.body = const Value.absent(),
    this.at = const Value.absent(),
    this.editedAt = const Value.absent(),
  });
  GameEventsCompanion.insert({
    this.id = const Value.absent(),
    required String gameId,
    required GameEventKind kind,
    this.status = const Value.absent(),
    this.rating = const Value.absent(),
    this.body = const Value.absent(),
    required DateTime at,
    this.editedAt = const Value.absent(),
  }) : gameId = Value(gameId),
       kind = Value(kind),
       at = Value(at);
  static Insertable<GameEventRow> custom({
    Expression<int>? id,
    Expression<String>? gameId,
    Expression<int>? kind,
    Expression<int>? status,
    Expression<double>? rating,
    Expression<String>? body,
    Expression<DateTime>? at,
    Expression<DateTime>? editedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gameId != null) 'game_id': gameId,
      if (kind != null) 'kind': kind,
      if (status != null) 'status': status,
      if (rating != null) 'rating': rating,
      if (body != null) 'body': body,
      if (at != null) 'at': at,
      if (editedAt != null) 'edited_at': editedAt,
    });
  }

  GameEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? gameId,
    Value<GameEventKind>? kind,
    Value<GameStatus?>? status,
    Value<double?>? rating,
    Value<String?>? body,
    Value<DateTime>? at,
    Value<DateTime?>? editedAt,
  }) {
    return GameEventsCompanion(
      id: id ?? this.id,
      gameId: gameId ?? this.gameId,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      body: body ?? this.body,
      at: at ?? this.at,
      editedAt: editedAt ?? this.editedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (gameId.present) {
      map['game_id'] = Variable<String>(gameId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<int>(
        $GameEventsTable.$converterkind.toSql(kind.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<int>(
        $GameEventsTable.$converterstatusn.toSql(status.value),
      );
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (editedAt.present) {
      map['edited_at'] = Variable<DateTime>(editedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GameEventsCompanion(')
          ..write('id: $id, ')
          ..write('gameId: $gameId, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('rating: $rating, ')
          ..write('body: $body, ')
          ..write('at: $at, ')
          ..write('editedAt: $editedAt')
          ..write(')'))
        .toString();
  }
}

class $BovedasTable extends Bovedas with TableInfo<$BovedasTable, BovedaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BovedasTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> gameIds =
      GeneratedColumn<String>(
        'game_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($BovedasTable.$convertergameIds);
  static const VerificationMeta _isPublicMeta = const VerificationMeta(
    'isPublic',
  );
  @override
  late final GeneratedColumn<bool> isPublic = GeneratedColumn<bool>(
    'is_public',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_public" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
  static const VerificationMeta _coverIdMeta = const VerificationMeta(
    'coverId',
  );
  @override
  late final GeneratedColumn<String> coverId = GeneratedColumn<String>(
    'cover_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    gameIds,
    isPublic,
    note,
    coverId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bovedas';
  @override
  VerificationContext validateIntegrity(
    Insertable<BovedaRow> instance, {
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
    if (data.containsKey('is_public')) {
      context.handle(
        _isPublicMeta,
        isPublic.isAcceptableOrUnknown(data['is_public']!, _isPublicMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('cover_id')) {
      context.handle(
        _coverIdMeta,
        coverId.isAcceptableOrUnknown(data['cover_id']!, _coverIdMeta),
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
  BovedaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BovedaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      gameIds: $BovedasTable.$convertergameIds.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}game_ids'],
        )!,
      ),
      isPublic: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_public'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      coverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_id'],
      ),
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
  $BovedasTable createAlias(String alias) {
    return $BovedasTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $convertergameIds =
      const StringListConverter();
}

class BovedaRow extends DataClass implements Insertable<BovedaRow> {
  final String id;
  final String name;
  final List<String> gameIds;
  final bool isPublic;
  final String? note;
  final String? coverId;
  final DateTime createdAt;
  final DateTime updatedAt;
  const BovedaRow({
    required this.id,
    required this.name,
    required this.gameIds,
    required this.isPublic,
    this.note,
    this.coverId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['game_ids'] = Variable<String>(
        $BovedasTable.$convertergameIds.toSql(gameIds),
      );
    }
    map['is_public'] = Variable<bool>(isPublic);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || coverId != null) {
      map['cover_id'] = Variable<String>(coverId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BovedasCompanion toCompanion(bool nullToAbsent) {
    return BovedasCompanion(
      id: Value(id),
      name: Value(name),
      gameIds: Value(gameIds),
      isPublic: Value(isPublic),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      coverId: coverId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BovedaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BovedaRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      gameIds: serializer.fromJson<List<String>>(json['gameIds']),
      isPublic: serializer.fromJson<bool>(json['isPublic']),
      note: serializer.fromJson<String?>(json['note']),
      coverId: serializer.fromJson<String?>(json['coverId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'gameIds': serializer.toJson<List<String>>(gameIds),
      'isPublic': serializer.toJson<bool>(isPublic),
      'note': serializer.toJson<String?>(note),
      'coverId': serializer.toJson<String?>(coverId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BovedaRow copyWith({
    String? id,
    String? name,
    List<String>? gameIds,
    bool? isPublic,
    Value<String?> note = const Value.absent(),
    Value<String?> coverId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => BovedaRow(
    id: id ?? this.id,
    name: name ?? this.name,
    gameIds: gameIds ?? this.gameIds,
    isPublic: isPublic ?? this.isPublic,
    note: note.present ? note.value : this.note,
    coverId: coverId.present ? coverId.value : this.coverId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BovedaRow copyWithCompanion(BovedasCompanion data) {
    return BovedaRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      gameIds: data.gameIds.present ? data.gameIds.value : this.gameIds,
      isPublic: data.isPublic.present ? data.isPublic.value : this.isPublic,
      note: data.note.present ? data.note.value : this.note,
      coverId: data.coverId.present ? data.coverId.value : this.coverId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BovedaRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('gameIds: $gameIds, ')
          ..write('isPublic: $isPublic, ')
          ..write('note: $note, ')
          ..write('coverId: $coverId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    gameIds,
    isPublic,
    note,
    coverId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BovedaRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.gameIds == this.gameIds &&
          other.isPublic == this.isPublic &&
          other.note == this.note &&
          other.coverId == this.coverId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BovedasCompanion extends UpdateCompanion<BovedaRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<List<String>> gameIds;
  final Value<bool> isPublic;
  final Value<String?> note;
  final Value<String?> coverId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const BovedasCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.gameIds = const Value.absent(),
    this.isPublic = const Value.absent(),
    this.note = const Value.absent(),
    this.coverId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BovedasCompanion.insert({
    required String id,
    required String name,
    this.gameIds = const Value.absent(),
    this.isPublic = const Value.absent(),
    this.note = const Value.absent(),
    this.coverId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BovedaRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? gameIds,
    Expression<bool>? isPublic,
    Expression<String>? note,
    Expression<String>? coverId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (gameIds != null) 'game_ids': gameIds,
      if (isPublic != null) 'is_public': isPublic,
      if (note != null) 'note': note,
      if (coverId != null) 'cover_id': coverId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BovedasCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<List<String>>? gameIds,
    Value<bool>? isPublic,
    Value<String?>? note,
    Value<String?>? coverId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return BovedasCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      gameIds: gameIds ?? this.gameIds,
      isPublic: isPublic ?? this.isPublic,
      note: note ?? this.note,
      coverId: coverId ?? this.coverId,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (gameIds.present) {
      map['game_ids'] = Variable<String>(
        $BovedasTable.$convertergameIds.toSql(gameIds.value),
      );
    }
    if (isPublic.present) {
      map['is_public'] = Variable<bool>(isPublic.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (coverId.present) {
      map['cover_id'] = Variable<String>(coverId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BovedasCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('gameIds: $gameIds, ')
          ..write('isPublic: $isPublic, ')
          ..write('note: $note, ')
          ..write('coverId: $coverId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MoviesTable extends Movies with TableInfo<$MoviesTable, MovieRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MoviesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tmdbIdMeta = const VerificationMeta('tmdbId');
  @override
  late final GeneratedColumn<int> tmdbId = GeneratedColumn<int>(
    'tmdb_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
  static const VerificationMeta _originalTitleMeta = const VerificationMeta(
    'originalTitle',
  );
  @override
  late final GeneratedColumn<String> originalTitle = GeneratedColumn<String>(
    'original_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _posterMeta = const VerificationMeta('poster');
  @override
  late final GeneratedColumn<String> poster = GeneratedColumn<String>(
    'poster',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backdropMeta = const VerificationMeta(
    'backdrop',
  );
  @override
  late final GeneratedColumn<String> backdrop = GeneratedColumn<String>(
    'backdrop',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> genres =
      GeneratedColumn<String>(
        'genres',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($MoviesTable.$convertergenres);
  static const VerificationMeta _runtimeMeta = const VerificationMeta(
    'runtime',
  );
  @override
  late final GeneratedColumn<int> runtime = GeneratedColumn<int>(
    'runtime',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> directors =
      GeneratedColumn<String>(
        'directors',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($MoviesTable.$converterdirectors);
  static const VerificationMeta _imdbIdMeta = const VerificationMeta('imdbId');
  @override
  late final GeneratedColumn<String> imdbId = GeneratedColumn<String>(
    'imdb_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MovieStatus, int> status =
      GeneratedColumn<int>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<MovieStatus>($MoviesTable.$converterstatus);
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewMeta = const VerificationMeta('review');
  @override
  late final GeneratedColumn<String> review = GeneratedColumn<String>(
    'review',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<DateTime>, String> viewings =
      GeneratedColumn<String>(
        'viewings',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<DateTime>>($MoviesTable.$converterviewings);
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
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
  static const VerificationMeta _isSeriesMeta = const VerificationMeta(
    'isSeries',
  );
  @override
  late final GeneratedColumn<bool> isSeries = GeneratedColumn<bool>(
    'is_series',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_series" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _seasonsMeta = const VerificationMeta(
    'seasons',
  );
  @override
  late final GeneratedColumn<int> seasons = GeneratedColumn<int>(
    'seasons',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _episodesMeta = const VerificationMeta(
    'episodes',
  );
  @override
  late final GeneratedColumn<int> episodes = GeneratedColumn<int>(
    'episodes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _episodesSeenMeta = const VerificationMeta(
    'episodesSeen',
  );
  @override
  late final GeneratedColumn<int> episodesSeen = GeneratedColumn<int>(
    'episodes_seen',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _episodesAtMeta = const VerificationMeta(
    'episodesAt',
  );
  @override
  late final GeneratedColumn<DateTime> episodesAt = GeneratedColumn<DateTime>(
    'episodes_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<int, String>, String>
  viewingNotes = GeneratedColumn<String>(
    'viewing_notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  ).withConverter<Map<int, String>>($MoviesTable.$converterviewingNotes);
  static const VerificationMeta _againMeta = const VerificationMeta('again');
  @override
  late final GeneratedColumn<bool> again = GeneratedColumn<bool>(
    'again',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("again" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Capsule?, String> capsule =
      GeneratedColumn<String>(
        'capsule',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Capsule?>($MoviesTable.$convertercapsule);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tmdbId,
    title,
    originalTitle,
    year,
    poster,
    backdrop,
    genres,
    runtime,
    directors,
    imdbId,
    status,
    rating,
    review,
    viewings,
    addedAt,
    updatedAt,
    isSeries,
    seasons,
    episodes,
    episodesSeen,
    episodesAt,
    viewingNotes,
    again,
    capsule,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'movies';
  @override
  VerificationContext validateIntegrity(
    Insertable<MovieRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tmdb_id')) {
      context.handle(
        _tmdbIdMeta,
        tmdbId.isAcceptableOrUnknown(data['tmdb_id']!, _tmdbIdMeta),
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
    if (data.containsKey('original_title')) {
      context.handle(
        _originalTitleMeta,
        originalTitle.isAcceptableOrUnknown(
          data['original_title']!,
          _originalTitleMeta,
        ),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('poster')) {
      context.handle(
        _posterMeta,
        poster.isAcceptableOrUnknown(data['poster']!, _posterMeta),
      );
    }
    if (data.containsKey('backdrop')) {
      context.handle(
        _backdropMeta,
        backdrop.isAcceptableOrUnknown(data['backdrop']!, _backdropMeta),
      );
    }
    if (data.containsKey('runtime')) {
      context.handle(
        _runtimeMeta,
        runtime.isAcceptableOrUnknown(data['runtime']!, _runtimeMeta),
      );
    }
    if (data.containsKey('imdb_id')) {
      context.handle(
        _imdbIdMeta,
        imdbId.isAcceptableOrUnknown(data['imdb_id']!, _imdbIdMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('review')) {
      context.handle(
        _reviewMeta,
        review.isAcceptableOrUnknown(data['review']!, _reviewMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_series')) {
      context.handle(
        _isSeriesMeta,
        isSeries.isAcceptableOrUnknown(data['is_series']!, _isSeriesMeta),
      );
    }
    if (data.containsKey('seasons')) {
      context.handle(
        _seasonsMeta,
        seasons.isAcceptableOrUnknown(data['seasons']!, _seasonsMeta),
      );
    }
    if (data.containsKey('episodes')) {
      context.handle(
        _episodesMeta,
        episodes.isAcceptableOrUnknown(data['episodes']!, _episodesMeta),
      );
    }
    if (data.containsKey('episodes_seen')) {
      context.handle(
        _episodesSeenMeta,
        episodesSeen.isAcceptableOrUnknown(
          data['episodes_seen']!,
          _episodesSeenMeta,
        ),
      );
    }
    if (data.containsKey('episodes_at')) {
      context.handle(
        _episodesAtMeta,
        episodesAt.isAcceptableOrUnknown(data['episodes_at']!, _episodesAtMeta),
      );
    }
    if (data.containsKey('again')) {
      context.handle(
        _againMeta,
        again.isAcceptableOrUnknown(data['again']!, _againMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MovieRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MovieRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tmdbId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tmdb_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      originalTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_title'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      poster: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poster'],
      ),
      backdrop: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backdrop'],
      ),
      genres: $MoviesTable.$convertergenres.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}genres'],
        )!,
      ),
      runtime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}runtime'],
      ),
      directors: $MoviesTable.$converterdirectors.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}directors'],
        )!,
      ),
      imdbId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}imdb_id'],
      ),
      status: $MoviesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}status'],
        )!,
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      review: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review'],
      ),
      viewings: $MoviesTable.$converterviewings.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}viewings'],
        )!,
      ),
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isSeries: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_series'],
      )!,
      seasons: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seasons'],
      ),
      episodes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}episodes'],
      ),
      episodesSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}episodes_seen'],
      )!,
      episodesAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}episodes_at'],
      ),
      viewingNotes: $MoviesTable.$converterviewingNotes.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}viewing_notes'],
        )!,
      ),
      again: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}again'],
      )!,
      capsule: $MoviesTable.$convertercapsule.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}capsule'],
        ),
      ),
    );
  }

  @override
  $MoviesTable createAlias(String alias) {
    return $MoviesTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $convertergenres =
      const StringListConverter();
  static TypeConverter<List<String>, String> $converterdirectors =
      const StringListConverter();
  static JsonTypeConverter2<MovieStatus, int, int> $converterstatus =
      const EnumIndexConverter<MovieStatus>(MovieStatus.values);
  static TypeConverter<List<DateTime>, String> $converterviewings =
      const DateListConverter();
  static TypeConverter<Map<int, String>, String> $converterviewingNotes =
      const NotesConverter();
  static TypeConverter<Capsule?, String?> $convertercapsule =
      const CapsuleConverter();
}

class MovieRow extends DataClass implements Insertable<MovieRow> {
  final String id;
  final int? tmdbId;
  final String title;
  final String? originalTitle;
  final int? year;
  final String? poster;
  final String? backdrop;
  final List<String> genres;
  final int? runtime;
  final List<String> directors;
  final String? imdbId;
  final MovieStatus status;
  final double? rating;
  final String? review;
  final List<DateTime> viewings;
  final DateTime addedAt;
  final DateTime updatedAt;
  final bool isSeries;
  final int? seasons;
  final int? episodes;
  final int episodesSeen;
  final DateTime? episodesAt;
  final Map<int, String> viewingNotes;
  final bool again;
  final Capsule? capsule;
  const MovieRow({
    required this.id,
    this.tmdbId,
    required this.title,
    this.originalTitle,
    this.year,
    this.poster,
    this.backdrop,
    required this.genres,
    this.runtime,
    required this.directors,
    this.imdbId,
    required this.status,
    this.rating,
    this.review,
    required this.viewings,
    required this.addedAt,
    required this.updatedAt,
    required this.isSeries,
    this.seasons,
    this.episodes,
    required this.episodesSeen,
    this.episodesAt,
    required this.viewingNotes,
    required this.again,
    this.capsule,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || tmdbId != null) {
      map['tmdb_id'] = Variable<int>(tmdbId);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || originalTitle != null) {
      map['original_title'] = Variable<String>(originalTitle);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || poster != null) {
      map['poster'] = Variable<String>(poster);
    }
    if (!nullToAbsent || backdrop != null) {
      map['backdrop'] = Variable<String>(backdrop);
    }
    {
      map['genres'] = Variable<String>(
        $MoviesTable.$convertergenres.toSql(genres),
      );
    }
    if (!nullToAbsent || runtime != null) {
      map['runtime'] = Variable<int>(runtime);
    }
    {
      map['directors'] = Variable<String>(
        $MoviesTable.$converterdirectors.toSql(directors),
      );
    }
    if (!nullToAbsent || imdbId != null) {
      map['imdb_id'] = Variable<String>(imdbId);
    }
    {
      map['status'] = Variable<int>(
        $MoviesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    if (!nullToAbsent || review != null) {
      map['review'] = Variable<String>(review);
    }
    {
      map['viewings'] = Variable<String>(
        $MoviesTable.$converterviewings.toSql(viewings),
      );
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_series'] = Variable<bool>(isSeries);
    if (!nullToAbsent || seasons != null) {
      map['seasons'] = Variable<int>(seasons);
    }
    if (!nullToAbsent || episodes != null) {
      map['episodes'] = Variable<int>(episodes);
    }
    map['episodes_seen'] = Variable<int>(episodesSeen);
    if (!nullToAbsent || episodesAt != null) {
      map['episodes_at'] = Variable<DateTime>(episodesAt);
    }
    {
      map['viewing_notes'] = Variable<String>(
        $MoviesTable.$converterviewingNotes.toSql(viewingNotes),
      );
    }
    map['again'] = Variable<bool>(again);
    if (!nullToAbsent || capsule != null) {
      map['capsule'] = Variable<String>(
        $MoviesTable.$convertercapsule.toSql(capsule),
      );
    }
    return map;
  }

  MoviesCompanion toCompanion(bool nullToAbsent) {
    return MoviesCompanion(
      id: Value(id),
      tmdbId: tmdbId == null && nullToAbsent
          ? const Value.absent()
          : Value(tmdbId),
      title: Value(title),
      originalTitle: originalTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(originalTitle),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      poster: poster == null && nullToAbsent
          ? const Value.absent()
          : Value(poster),
      backdrop: backdrop == null && nullToAbsent
          ? const Value.absent()
          : Value(backdrop),
      genres: Value(genres),
      runtime: runtime == null && nullToAbsent
          ? const Value.absent()
          : Value(runtime),
      directors: Value(directors),
      imdbId: imdbId == null && nullToAbsent
          ? const Value.absent()
          : Value(imdbId),
      status: Value(status),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      review: review == null && nullToAbsent
          ? const Value.absent()
          : Value(review),
      viewings: Value(viewings),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
      isSeries: Value(isSeries),
      seasons: seasons == null && nullToAbsent
          ? const Value.absent()
          : Value(seasons),
      episodes: episodes == null && nullToAbsent
          ? const Value.absent()
          : Value(episodes),
      episodesSeen: Value(episodesSeen),
      episodesAt: episodesAt == null && nullToAbsent
          ? const Value.absent()
          : Value(episodesAt),
      viewingNotes: Value(viewingNotes),
      again: Value(again),
      capsule: capsule == null && nullToAbsent
          ? const Value.absent()
          : Value(capsule),
    );
  }

  factory MovieRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MovieRow(
      id: serializer.fromJson<String>(json['id']),
      tmdbId: serializer.fromJson<int?>(json['tmdbId']),
      title: serializer.fromJson<String>(json['title']),
      originalTitle: serializer.fromJson<String?>(json['originalTitle']),
      year: serializer.fromJson<int?>(json['year']),
      poster: serializer.fromJson<String?>(json['poster']),
      backdrop: serializer.fromJson<String?>(json['backdrop']),
      genres: serializer.fromJson<List<String>>(json['genres']),
      runtime: serializer.fromJson<int?>(json['runtime']),
      directors: serializer.fromJson<List<String>>(json['directors']),
      imdbId: serializer.fromJson<String?>(json['imdbId']),
      status: $MoviesTable.$converterstatus.fromJson(
        serializer.fromJson<int>(json['status']),
      ),
      rating: serializer.fromJson<double?>(json['rating']),
      review: serializer.fromJson<String?>(json['review']),
      viewings: serializer.fromJson<List<DateTime>>(json['viewings']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isSeries: serializer.fromJson<bool>(json['isSeries']),
      seasons: serializer.fromJson<int?>(json['seasons']),
      episodes: serializer.fromJson<int?>(json['episodes']),
      episodesSeen: serializer.fromJson<int>(json['episodesSeen']),
      episodesAt: serializer.fromJson<DateTime?>(json['episodesAt']),
      viewingNotes: serializer.fromJson<Map<int, String>>(json['viewingNotes']),
      again: serializer.fromJson<bool>(json['again']),
      capsule: serializer.fromJson<Capsule?>(json['capsule']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tmdbId': serializer.toJson<int?>(tmdbId),
      'title': serializer.toJson<String>(title),
      'originalTitle': serializer.toJson<String?>(originalTitle),
      'year': serializer.toJson<int?>(year),
      'poster': serializer.toJson<String?>(poster),
      'backdrop': serializer.toJson<String?>(backdrop),
      'genres': serializer.toJson<List<String>>(genres),
      'runtime': serializer.toJson<int?>(runtime),
      'directors': serializer.toJson<List<String>>(directors),
      'imdbId': serializer.toJson<String?>(imdbId),
      'status': serializer.toJson<int>(
        $MoviesTable.$converterstatus.toJson(status),
      ),
      'rating': serializer.toJson<double?>(rating),
      'review': serializer.toJson<String?>(review),
      'viewings': serializer.toJson<List<DateTime>>(viewings),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isSeries': serializer.toJson<bool>(isSeries),
      'seasons': serializer.toJson<int?>(seasons),
      'episodes': serializer.toJson<int?>(episodes),
      'episodesSeen': serializer.toJson<int>(episodesSeen),
      'episodesAt': serializer.toJson<DateTime?>(episodesAt),
      'viewingNotes': serializer.toJson<Map<int, String>>(viewingNotes),
      'again': serializer.toJson<bool>(again),
      'capsule': serializer.toJson<Capsule?>(capsule),
    };
  }

  MovieRow copyWith({
    String? id,
    Value<int?> tmdbId = const Value.absent(),
    String? title,
    Value<String?> originalTitle = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<String?> poster = const Value.absent(),
    Value<String?> backdrop = const Value.absent(),
    List<String>? genres,
    Value<int?> runtime = const Value.absent(),
    List<String>? directors,
    Value<String?> imdbId = const Value.absent(),
    MovieStatus? status,
    Value<double?> rating = const Value.absent(),
    Value<String?> review = const Value.absent(),
    List<DateTime>? viewings,
    DateTime? addedAt,
    DateTime? updatedAt,
    bool? isSeries,
    Value<int?> seasons = const Value.absent(),
    Value<int?> episodes = const Value.absent(),
    int? episodesSeen,
    Value<DateTime?> episodesAt = const Value.absent(),
    Map<int, String>? viewingNotes,
    bool? again,
    Value<Capsule?> capsule = const Value.absent(),
  }) => MovieRow(
    id: id ?? this.id,
    tmdbId: tmdbId.present ? tmdbId.value : this.tmdbId,
    title: title ?? this.title,
    originalTitle: originalTitle.present
        ? originalTitle.value
        : this.originalTitle,
    year: year.present ? year.value : this.year,
    poster: poster.present ? poster.value : this.poster,
    backdrop: backdrop.present ? backdrop.value : this.backdrop,
    genres: genres ?? this.genres,
    runtime: runtime.present ? runtime.value : this.runtime,
    directors: directors ?? this.directors,
    imdbId: imdbId.present ? imdbId.value : this.imdbId,
    status: status ?? this.status,
    rating: rating.present ? rating.value : this.rating,
    review: review.present ? review.value : this.review,
    viewings: viewings ?? this.viewings,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isSeries: isSeries ?? this.isSeries,
    seasons: seasons.present ? seasons.value : this.seasons,
    episodes: episodes.present ? episodes.value : this.episodes,
    episodesSeen: episodesSeen ?? this.episodesSeen,
    episodesAt: episodesAt.present ? episodesAt.value : this.episodesAt,
    viewingNotes: viewingNotes ?? this.viewingNotes,
    again: again ?? this.again,
    capsule: capsule.present ? capsule.value : this.capsule,
  );
  MovieRow copyWithCompanion(MoviesCompanion data) {
    return MovieRow(
      id: data.id.present ? data.id.value : this.id,
      tmdbId: data.tmdbId.present ? data.tmdbId.value : this.tmdbId,
      title: data.title.present ? data.title.value : this.title,
      originalTitle: data.originalTitle.present
          ? data.originalTitle.value
          : this.originalTitle,
      year: data.year.present ? data.year.value : this.year,
      poster: data.poster.present ? data.poster.value : this.poster,
      backdrop: data.backdrop.present ? data.backdrop.value : this.backdrop,
      genres: data.genres.present ? data.genres.value : this.genres,
      runtime: data.runtime.present ? data.runtime.value : this.runtime,
      directors: data.directors.present ? data.directors.value : this.directors,
      imdbId: data.imdbId.present ? data.imdbId.value : this.imdbId,
      status: data.status.present ? data.status.value : this.status,
      rating: data.rating.present ? data.rating.value : this.rating,
      review: data.review.present ? data.review.value : this.review,
      viewings: data.viewings.present ? data.viewings.value : this.viewings,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isSeries: data.isSeries.present ? data.isSeries.value : this.isSeries,
      seasons: data.seasons.present ? data.seasons.value : this.seasons,
      episodes: data.episodes.present ? data.episodes.value : this.episodes,
      episodesSeen: data.episodesSeen.present
          ? data.episodesSeen.value
          : this.episodesSeen,
      episodesAt: data.episodesAt.present
          ? data.episodesAt.value
          : this.episodesAt,
      viewingNotes: data.viewingNotes.present
          ? data.viewingNotes.value
          : this.viewingNotes,
      again: data.again.present ? data.again.value : this.again,
      capsule: data.capsule.present ? data.capsule.value : this.capsule,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MovieRow(')
          ..write('id: $id, ')
          ..write('tmdbId: $tmdbId, ')
          ..write('title: $title, ')
          ..write('originalTitle: $originalTitle, ')
          ..write('year: $year, ')
          ..write('poster: $poster, ')
          ..write('backdrop: $backdrop, ')
          ..write('genres: $genres, ')
          ..write('runtime: $runtime, ')
          ..write('directors: $directors, ')
          ..write('imdbId: $imdbId, ')
          ..write('status: $status, ')
          ..write('rating: $rating, ')
          ..write('review: $review, ')
          ..write('viewings: $viewings, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isSeries: $isSeries, ')
          ..write('seasons: $seasons, ')
          ..write('episodes: $episodes, ')
          ..write('episodesSeen: $episodesSeen, ')
          ..write('episodesAt: $episodesAt, ')
          ..write('viewingNotes: $viewingNotes, ')
          ..write('again: $again, ')
          ..write('capsule: $capsule')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    tmdbId,
    title,
    originalTitle,
    year,
    poster,
    backdrop,
    genres,
    runtime,
    directors,
    imdbId,
    status,
    rating,
    review,
    viewings,
    addedAt,
    updatedAt,
    isSeries,
    seasons,
    episodes,
    episodesSeen,
    episodesAt,
    viewingNotes,
    again,
    capsule,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MovieRow &&
          other.id == this.id &&
          other.tmdbId == this.tmdbId &&
          other.title == this.title &&
          other.originalTitle == this.originalTitle &&
          other.year == this.year &&
          other.poster == this.poster &&
          other.backdrop == this.backdrop &&
          other.genres == this.genres &&
          other.runtime == this.runtime &&
          other.directors == this.directors &&
          other.imdbId == this.imdbId &&
          other.status == this.status &&
          other.rating == this.rating &&
          other.review == this.review &&
          other.viewings == this.viewings &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt &&
          other.isSeries == this.isSeries &&
          other.seasons == this.seasons &&
          other.episodes == this.episodes &&
          other.episodesSeen == this.episodesSeen &&
          other.episodesAt == this.episodesAt &&
          other.viewingNotes == this.viewingNotes &&
          other.again == this.again &&
          other.capsule == this.capsule);
}

class MoviesCompanion extends UpdateCompanion<MovieRow> {
  final Value<String> id;
  final Value<int?> tmdbId;
  final Value<String> title;
  final Value<String?> originalTitle;
  final Value<int?> year;
  final Value<String?> poster;
  final Value<String?> backdrop;
  final Value<List<String>> genres;
  final Value<int?> runtime;
  final Value<List<String>> directors;
  final Value<String?> imdbId;
  final Value<MovieStatus> status;
  final Value<double?> rating;
  final Value<String?> review;
  final Value<List<DateTime>> viewings;
  final Value<DateTime> addedAt;
  final Value<DateTime> updatedAt;
  final Value<bool> isSeries;
  final Value<int?> seasons;
  final Value<int?> episodes;
  final Value<int> episodesSeen;
  final Value<DateTime?> episodesAt;
  final Value<Map<int, String>> viewingNotes;
  final Value<bool> again;
  final Value<Capsule?> capsule;
  final Value<int> rowid;
  const MoviesCompanion({
    this.id = const Value.absent(),
    this.tmdbId = const Value.absent(),
    this.title = const Value.absent(),
    this.originalTitle = const Value.absent(),
    this.year = const Value.absent(),
    this.poster = const Value.absent(),
    this.backdrop = const Value.absent(),
    this.genres = const Value.absent(),
    this.runtime = const Value.absent(),
    this.directors = const Value.absent(),
    this.imdbId = const Value.absent(),
    this.status = const Value.absent(),
    this.rating = const Value.absent(),
    this.review = const Value.absent(),
    this.viewings = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isSeries = const Value.absent(),
    this.seasons = const Value.absent(),
    this.episodes = const Value.absent(),
    this.episodesSeen = const Value.absent(),
    this.episodesAt = const Value.absent(),
    this.viewingNotes = const Value.absent(),
    this.again = const Value.absent(),
    this.capsule = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MoviesCompanion.insert({
    required String id,
    this.tmdbId = const Value.absent(),
    required String title,
    this.originalTitle = const Value.absent(),
    this.year = const Value.absent(),
    this.poster = const Value.absent(),
    this.backdrop = const Value.absent(),
    this.genres = const Value.absent(),
    this.runtime = const Value.absent(),
    this.directors = const Value.absent(),
    this.imdbId = const Value.absent(),
    required MovieStatus status,
    this.rating = const Value.absent(),
    this.review = const Value.absent(),
    this.viewings = const Value.absent(),
    required DateTime addedAt,
    required DateTime updatedAt,
    this.isSeries = const Value.absent(),
    this.seasons = const Value.absent(),
    this.episodes = const Value.absent(),
    this.episodesSeen = const Value.absent(),
    this.episodesAt = const Value.absent(),
    this.viewingNotes = const Value.absent(),
    this.again = const Value.absent(),
    this.capsule = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       status = Value(status),
       addedAt = Value(addedAt),
       updatedAt = Value(updatedAt);
  static Insertable<MovieRow> custom({
    Expression<String>? id,
    Expression<int>? tmdbId,
    Expression<String>? title,
    Expression<String>? originalTitle,
    Expression<int>? year,
    Expression<String>? poster,
    Expression<String>? backdrop,
    Expression<String>? genres,
    Expression<int>? runtime,
    Expression<String>? directors,
    Expression<String>? imdbId,
    Expression<int>? status,
    Expression<double>? rating,
    Expression<String>? review,
    Expression<String>? viewings,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isSeries,
    Expression<int>? seasons,
    Expression<int>? episodes,
    Expression<int>? episodesSeen,
    Expression<DateTime>? episodesAt,
    Expression<String>? viewingNotes,
    Expression<bool>? again,
    Expression<String>? capsule,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tmdbId != null) 'tmdb_id': tmdbId,
      if (title != null) 'title': title,
      if (originalTitle != null) 'original_title': originalTitle,
      if (year != null) 'year': year,
      if (poster != null) 'poster': poster,
      if (backdrop != null) 'backdrop': backdrop,
      if (genres != null) 'genres': genres,
      if (runtime != null) 'runtime': runtime,
      if (directors != null) 'directors': directors,
      if (imdbId != null) 'imdb_id': imdbId,
      if (status != null) 'status': status,
      if (rating != null) 'rating': rating,
      if (review != null) 'review': review,
      if (viewings != null) 'viewings': viewings,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isSeries != null) 'is_series': isSeries,
      if (seasons != null) 'seasons': seasons,
      if (episodes != null) 'episodes': episodes,
      if (episodesSeen != null) 'episodes_seen': episodesSeen,
      if (episodesAt != null) 'episodes_at': episodesAt,
      if (viewingNotes != null) 'viewing_notes': viewingNotes,
      if (again != null) 'again': again,
      if (capsule != null) 'capsule': capsule,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MoviesCompanion copyWith({
    Value<String>? id,
    Value<int?>? tmdbId,
    Value<String>? title,
    Value<String?>? originalTitle,
    Value<int?>? year,
    Value<String?>? poster,
    Value<String?>? backdrop,
    Value<List<String>>? genres,
    Value<int?>? runtime,
    Value<List<String>>? directors,
    Value<String?>? imdbId,
    Value<MovieStatus>? status,
    Value<double?>? rating,
    Value<String?>? review,
    Value<List<DateTime>>? viewings,
    Value<DateTime>? addedAt,
    Value<DateTime>? updatedAt,
    Value<bool>? isSeries,
    Value<int?>? seasons,
    Value<int?>? episodes,
    Value<int>? episodesSeen,
    Value<DateTime?>? episodesAt,
    Value<Map<int, String>>? viewingNotes,
    Value<bool>? again,
    Value<Capsule?>? capsule,
    Value<int>? rowid,
  }) {
    return MoviesCompanion(
      id: id ?? this.id,
      tmdbId: tmdbId ?? this.tmdbId,
      title: title ?? this.title,
      originalTitle: originalTitle ?? this.originalTitle,
      year: year ?? this.year,
      poster: poster ?? this.poster,
      backdrop: backdrop ?? this.backdrop,
      genres: genres ?? this.genres,
      runtime: runtime ?? this.runtime,
      directors: directors ?? this.directors,
      imdbId: imdbId ?? this.imdbId,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      viewings: viewings ?? this.viewings,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSeries: isSeries ?? this.isSeries,
      seasons: seasons ?? this.seasons,
      episodes: episodes ?? this.episodes,
      episodesSeen: episodesSeen ?? this.episodesSeen,
      episodesAt: episodesAt ?? this.episodesAt,
      viewingNotes: viewingNotes ?? this.viewingNotes,
      again: again ?? this.again,
      capsule: capsule ?? this.capsule,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tmdbId.present) {
      map['tmdb_id'] = Variable<int>(tmdbId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (originalTitle.present) {
      map['original_title'] = Variable<String>(originalTitle.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (poster.present) {
      map['poster'] = Variable<String>(poster.value);
    }
    if (backdrop.present) {
      map['backdrop'] = Variable<String>(backdrop.value);
    }
    if (genres.present) {
      map['genres'] = Variable<String>(
        $MoviesTable.$convertergenres.toSql(genres.value),
      );
    }
    if (runtime.present) {
      map['runtime'] = Variable<int>(runtime.value);
    }
    if (directors.present) {
      map['directors'] = Variable<String>(
        $MoviesTable.$converterdirectors.toSql(directors.value),
      );
    }
    if (imdbId.present) {
      map['imdb_id'] = Variable<String>(imdbId.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(
        $MoviesTable.$converterstatus.toSql(status.value),
      );
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (review.present) {
      map['review'] = Variable<String>(review.value);
    }
    if (viewings.present) {
      map['viewings'] = Variable<String>(
        $MoviesTable.$converterviewings.toSql(viewings.value),
      );
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isSeries.present) {
      map['is_series'] = Variable<bool>(isSeries.value);
    }
    if (seasons.present) {
      map['seasons'] = Variable<int>(seasons.value);
    }
    if (episodes.present) {
      map['episodes'] = Variable<int>(episodes.value);
    }
    if (episodesSeen.present) {
      map['episodes_seen'] = Variable<int>(episodesSeen.value);
    }
    if (episodesAt.present) {
      map['episodes_at'] = Variable<DateTime>(episodesAt.value);
    }
    if (viewingNotes.present) {
      map['viewing_notes'] = Variable<String>(
        $MoviesTable.$converterviewingNotes.toSql(viewingNotes.value),
      );
    }
    if (again.present) {
      map['again'] = Variable<bool>(again.value);
    }
    if (capsule.present) {
      map['capsule'] = Variable<String>(
        $MoviesTable.$convertercapsule.toSql(capsule.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MoviesCompanion(')
          ..write('id: $id, ')
          ..write('tmdbId: $tmdbId, ')
          ..write('title: $title, ')
          ..write('originalTitle: $originalTitle, ')
          ..write('year: $year, ')
          ..write('poster: $poster, ')
          ..write('backdrop: $backdrop, ')
          ..write('genres: $genres, ')
          ..write('runtime: $runtime, ')
          ..write('directors: $directors, ')
          ..write('imdbId: $imdbId, ')
          ..write('status: $status, ')
          ..write('rating: $rating, ')
          ..write('review: $review, ')
          ..write('viewings: $viewings, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isSeries: $isSeries, ')
          ..write('seasons: $seasons, ')
          ..write('episodes: $episodes, ')
          ..write('episodesSeen: $episodesSeen, ')
          ..write('episodesAt: $episodesAt, ')
          ..write('viewingNotes: $viewingNotes, ')
          ..write('again: $again, ')
          ..write('capsule: $capsule, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CloudDocsTable extends CloudDocs
    with TableInfo<$CloudDocsTable, CloudDocRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CloudDocsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [collection, id, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cloud_docs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CloudDocRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collection, id};
  @override
  CloudDocRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CloudDocRow(
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
    );
  }

  @override
  $CloudDocsTable createAlias(String alias) {
    return $CloudDocsTable(attachedDatabase, alias);
  }
}

class CloudDocRow extends DataClass implements Insertable<CloudDocRow> {
  final String collection;
  final String id;
  final String body;
  const CloudDocRow({
    required this.collection,
    required this.id,
    required this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection'] = Variable<String>(collection);
    map['id'] = Variable<String>(id);
    map['body'] = Variable<String>(body);
    return map;
  }

  CloudDocsCompanion toCompanion(bool nullToAbsent) {
    return CloudDocsCompanion(
      collection: Value(collection),
      id: Value(id),
      body: Value(body),
    );
  }

  factory CloudDocRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CloudDocRow(
      collection: serializer.fromJson<String>(json['collection']),
      id: serializer.fromJson<String>(json['id']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collection': serializer.toJson<String>(collection),
      'id': serializer.toJson<String>(id),
      'body': serializer.toJson<String>(body),
    };
  }

  CloudDocRow copyWith({String? collection, String? id, String? body}) =>
      CloudDocRow(
        collection: collection ?? this.collection,
        id: id ?? this.id,
        body: body ?? this.body,
      );
  CloudDocRow copyWithCompanion(CloudDocsCompanion data) {
    return CloudDocRow(
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      id: data.id.present ? data.id.value : this.id,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CloudDocRow(')
          ..write('collection: $collection, ')
          ..write('id: $id, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(collection, id, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CloudDocRow &&
          other.collection == this.collection &&
          other.id == this.id &&
          other.body == this.body);
}

class CloudDocsCompanion extends UpdateCompanion<CloudDocRow> {
  final Value<String> collection;
  final Value<String> id;
  final Value<String> body;
  final Value<int> rowid;
  const CloudDocsCompanion({
    this.collection = const Value.absent(),
    this.id = const Value.absent(),
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CloudDocsCompanion.insert({
    required String collection,
    required String id,
    required String body,
    this.rowid = const Value.absent(),
  }) : collection = Value(collection),
       id = Value(id),
       body = Value(body);
  static Insertable<CloudDocRow> custom({
    Expression<String>? collection,
    Expression<String>? id,
    Expression<String>? body,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collection != null) 'collection': collection,
      if (id != null) 'id': id,
      if (body != null) 'body': body,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CloudDocsCompanion copyWith({
    Value<String>? collection,
    Value<String>? id,
    Value<String>? body,
    Value<int>? rowid,
  }) {
    return CloudDocsCompanion(
      collection: collection ?? this.collection,
      id: id ?? this.id,
      body: body ?? this.body,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CloudDocsCompanion(')
          ..write('collection: $collection, ')
          ..write('id: $id, ')
          ..write('body: $body, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GamesTable games = $GamesTable(this);
  late final $SeronEntriesTable seronEntries = $SeronEntriesTable(this);
  late final $TrophiesTable trophies = $TrophiesTable(this);
  late final $PrefsTable prefs = $PrefsTable(this);
  late final $TravesiasTable travesias = $TravesiasTable(this);
  late final $GameEventsTable gameEvents = $GameEventsTable(this);
  late final $BovedasTable bovedas = $BovedasTable(this);
  late final $MoviesTable movies = $MoviesTable(this);
  late final $CloudDocsTable cloudDocs = $CloudDocsTable(this);
  late final Index seronEntriesKey = Index(
    'seron_entries_key',
    'CREATE INDEX seron_entries_key ON seron_entries ("key")',
  );
  late final Index gameEventsGame = Index(
    'game_events_game',
    'CREATE INDEX game_events_game ON game_events (game_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    games,
    seronEntries,
    trophies,
    prefs,
    travesias,
    gameEvents,
    bovedas,
    movies,
    cloudDocs,
    seronEntriesKey,
    gameEventsGame,
  ];
}

typedef $$GamesTableCreateCompanionBuilder = GamesCompanion Function({
  required String id,
  required String title,
  required GameStatus status,
  Value<List<String>> genres,
  Value<String?> platform,
  Value<double> hours,
  Value<int> progress,
  Value<double?> rating,
  Value<String?> notes,
  Value<String?> coverUrl,
  Value<int?> igdbId,
  required DateTime addedAt,
  required DateTime updatedAt,
  Value<DateTime?> finishedAt,
  Value<bool> owned,
  Value<Camino?> camino,
  Value<Map<String, DateTime>?> logros,
  Value<Map<String, int>?> hallados,
  Value<Rango?> rango,
  Value<Capsule?> capsule,
  Value<int> rowid,
});
typedef $$GamesTableUpdateCompanionBuilder = GamesCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<GameStatus> status,
  Value<List<String>> genres,
  Value<String?> platform,
  Value<double> hours,
  Value<int> progress,
  Value<double?> rating,
  Value<String?> notes,
  Value<String?> coverUrl,
  Value<int?> igdbId,
  Value<DateTime> addedAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> finishedAt,
  Value<bool> owned,
  Value<Camino?> camino,
  Value<Map<String, DateTime>?> logros,
  Value<Map<String, int>?> hallados,
  Value<Rango?> rango,
  Value<Capsule?> capsule,
  Value<int> rowid,
});

class $$GamesTableFilterComposer extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<GameStatus, GameStatus, int> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get hours => $composableBuilder(
    column: $table.hours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverUrl => $composableBuilder(
    column: $table.coverUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get igdbId => $composableBuilder(
    column: $table.igdbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get owned => $composableBuilder(
    column: $table.owned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Camino?, Camino, String> get camino =>
      $composableBuilder(
        column: $table.camino,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<
    Map<String, DateTime>?,
    Map<String, DateTime>,
    String
  >
  get logros => $composableBuilder(
    column: $table.logros,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Map<String, int>?, Map<String, int>, String>
  get hallados => $composableBuilder(
    column: $table.hallados,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Rango?, Rango, String> get rango =>
      $composableBuilder(
        column: $table.rango,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Capsule?, Capsule, String> get capsule =>
      $composableBuilder(
        column: $table.capsule,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$GamesTableOrderingComposer
    extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableOrderingComposer({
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

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get hours => $composableBuilder(
    column: $table.hours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverUrl => $composableBuilder(
    column: $table.coverUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get igdbId => $composableBuilder(
    column: $table.igdbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get owned => $composableBuilder(
    column: $table.owned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get camino => $composableBuilder(
    column: $table.camino,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get logros => $composableBuilder(
    column: $table.logros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hallados => $composableBuilder(
    column: $table.hallados,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rango => $composableBuilder(
    column: $table.rango,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capsule => $composableBuilder(
    column: $table.capsule,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<GameStatus, int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get genres =>
      $composableBuilder(column: $table.genres, builder: (column) => column);

  GeneratedColumn<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<double> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => column);

  GeneratedColumn<int> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  GeneratedColumn<int> get igdbId =>
      $composableBuilder(column: $table.igdbId, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get owned =>
      $composableBuilder(column: $table.owned, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Camino?, String> get camino =>
      $composableBuilder(column: $table.camino, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, DateTime>?, String> get logros =>
      $composableBuilder(column: $table.logros, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, int>?, String> get hallados =>
      $composableBuilder(column: $table.hallados, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rango?, String> get rango =>
      $composableBuilder(column: $table.rango, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Capsule?, String> get capsule =>
      $composableBuilder(column: $table.capsule, builder: (column) => column);
}

class $$GamesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GamesTable,
          GameRow,
          $$GamesTableFilterComposer,
          $$GamesTableOrderingComposer,
          $$GamesTableAnnotationComposer,
          $$GamesTableCreateCompanionBuilder,
          $$GamesTableUpdateCompanionBuilder,
          (GameRow, BaseReferences<_$AppDatabase, $GamesTable, GameRow>),
          GameRow,
          PrefetchHooks Function()
        > {
  $$GamesTableTableManager(_$AppDatabase db, $GamesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<GameStatus> status = const Value.absent(),
                Value<List<String>> genres = const Value.absent(),
                Value<String?> platform = const Value.absent(),
                Value<double> hours = const Value.absent(),
                Value<int> progress = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<int?> igdbId = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<bool> owned = const Value.absent(),
                Value<Camino?> camino = const Value.absent(),
                Value<Map<String, DateTime>?> logros = const Value.absent(),
                Value<Map<String, int>?> hallados = const Value.absent(),
                Value<Rango?> rango = const Value.absent(),
                Value<Capsule?> capsule = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GamesCompanion(
                id: id,
                title: title,
                status: status,
                genres: genres,
                platform: platform,
                hours: hours,
                progress: progress,
                rating: rating,
                notes: notes,
                coverUrl: coverUrl,
                igdbId: igdbId,
                addedAt: addedAt,
                updatedAt: updatedAt,
                finishedAt: finishedAt,
                owned: owned,
                camino: camino,
                logros: logros,
                hallados: hallados,
                rango: rango,
                capsule: capsule,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required GameStatus status,
                Value<List<String>> genres = const Value.absent(),
                Value<String?> platform = const Value.absent(),
                Value<double> hours = const Value.absent(),
                Value<int> progress = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<int?> igdbId = const Value.absent(),
                required DateTime addedAt,
                required DateTime updatedAt,
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<bool> owned = const Value.absent(),
                Value<Camino?> camino = const Value.absent(),
                Value<Map<String, DateTime>?> logros = const Value.absent(),
                Value<Map<String, int>?> hallados = const Value.absent(),
                Value<Rango?> rango = const Value.absent(),
                Value<Capsule?> capsule = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GamesCompanion.insert(
                id: id,
                title: title,
                status: status,
                genres: genres,
                platform: platform,
                hours: hours,
                progress: progress,
                rating: rating,
                notes: notes,
                coverUrl: coverUrl,
                igdbId: igdbId,
                addedAt: addedAt,
                updatedAt: updatedAt,
                finishedAt: finishedAt,
                owned: owned,
                camino: camino,
                logros: logros,
                hallados: hallados,
                rango: rango,
                capsule: capsule,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GamesTable, GameRow>(table),
                  BaseReferences<_$AppDatabase, $GamesTable, GameRow>(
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

typedef $$GamesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GamesTable,
      GameRow,
      $$GamesTableFilterComposer,
      $$GamesTableOrderingComposer,
      $$GamesTableAnnotationComposer,
      $$GamesTableCreateCompanionBuilder,
      $$GamesTableUpdateCompanionBuilder,
      (GameRow, BaseReferences<_$AppDatabase, $GamesTable, GameRow>),
      GameRow,
      PrefetchHooks Function()
    >;
typedef $$SeronEntriesTableCreateCompanionBuilder =
    SeronEntriesCompanion Function({
      Value<int> id,
      required String key,
      required SeronSource source,
      required int amount,
      required String title,
      required DateTime at,
    });
typedef $$SeronEntriesTableUpdateCompanionBuilder =
    SeronEntriesCompanion Function({
      Value<int> id,
      Value<String> key,
      Value<SeronSource> source,
      Value<int> amount,
      Value<String> title,
      Value<DateTime> at,
    });

class $$SeronEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SeronEntriesTable> {
  $$SeronEntriesTableFilterComposer({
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

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SeronSource, SeronSource, int> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SeronEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SeronEntriesTable> {
  $$SeronEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SeronEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SeronEntriesTable> {
  $$SeronEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SeronSource, int> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$SeronEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SeronEntriesTable,
          SeronRow,
          $$SeronEntriesTableFilterComposer,
          $$SeronEntriesTableOrderingComposer,
          $$SeronEntriesTableAnnotationComposer,
          $$SeronEntriesTableCreateCompanionBuilder,
          $$SeronEntriesTableUpdateCompanionBuilder,
          (
            SeronRow,
            BaseReferences<_$AppDatabase, $SeronEntriesTable, SeronRow>,
          ),
          SeronRow,
          PrefetchHooks Function()
        > {
  $$SeronEntriesTableTableManager(_$AppDatabase db, $SeronEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SeronEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SeronEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SeronEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<SeronSource> source = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => SeronEntriesCompanion(
                id: id,
                key: key,
                source: source,
                amount: amount,
                title: title,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String key,
                required SeronSource source,
                required int amount,
                required String title,
                required DateTime at,
              }) => SeronEntriesCompanion.insert(
                id: id,
                key: key,
                source: source,
                amount: amount,
                title: title,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SeronEntriesTable, SeronRow>(table),
                  BaseReferences<_$AppDatabase, $SeronEntriesTable, SeronRow>(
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

typedef $$SeronEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SeronEntriesTable,
      SeronRow,
      $$SeronEntriesTableFilterComposer,
      $$SeronEntriesTableOrderingComposer,
      $$SeronEntriesTableAnnotationComposer,
      $$SeronEntriesTableCreateCompanionBuilder,
      $$SeronEntriesTableUpdateCompanionBuilder,
      (SeronRow, BaseReferences<_$AppDatabase, $SeronEntriesTable, SeronRow>),
      SeronRow,
      PrefetchHooks Function()
    >;
typedef $$TrophiesTableCreateCompanionBuilder = TrophiesCompanion Function({
  required String id,
  required DateTime earnedAt,
  Value<DateTime?> seenAt,
  Value<int> rowid,
});
typedef $$TrophiesTableUpdateCompanionBuilder = TrophiesCompanion Function({
  Value<String> id,
  Value<DateTime> earnedAt,
  Value<DateTime?> seenAt,
  Value<int> rowid,
});

class $$TrophiesTableFilterComposer
    extends Composer<_$AppDatabase, $TrophiesTable> {
  $$TrophiesTableFilterComposer({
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

  ColumnFilters<DateTime> get earnedAt => $composableBuilder(
    column: $table.earnedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrophiesTableOrderingComposer
    extends Composer<_$AppDatabase, $TrophiesTable> {
  $$TrophiesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get earnedAt => $composableBuilder(
    column: $table.earnedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrophiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrophiesTable> {
  $$TrophiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get earnedAt =>
      $composableBuilder(column: $table.earnedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => column);
}

class $$TrophiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrophiesTable,
          TrophyRow,
          $$TrophiesTableFilterComposer,
          $$TrophiesTableOrderingComposer,
          $$TrophiesTableAnnotationComposer,
          $$TrophiesTableCreateCompanionBuilder,
          $$TrophiesTableUpdateCompanionBuilder,
          (TrophyRow, BaseReferences<_$AppDatabase, $TrophiesTable, TrophyRow>),
          TrophyRow,
          PrefetchHooks Function()
        > {
  $$TrophiesTableTableManager(_$AppDatabase db, $TrophiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrophiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrophiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrophiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> earnedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrophiesCompanion(
                id: id,
                earnedAt: earnedAt,
                seenAt: seenAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime earnedAt,
                Value<DateTime?> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrophiesCompanion.insert(
                id: id,
                earnedAt: earnedAt,
                seenAt: seenAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrophiesTable, TrophyRow>(table),
                  BaseReferences<_$AppDatabase, $TrophiesTable, TrophyRow>(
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

typedef $$TrophiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrophiesTable,
      TrophyRow,
      $$TrophiesTableFilterComposer,
      $$TrophiesTableOrderingComposer,
      $$TrophiesTableAnnotationComposer,
      $$TrophiesTableCreateCompanionBuilder,
      $$TrophiesTableUpdateCompanionBuilder,
      (TrophyRow, BaseReferences<_$AppDatabase, $TrophiesTable, TrophyRow>),
      TrophyRow,
      PrefetchHooks Function()
    >;
typedef $$PrefsTableCreateCompanionBuilder = PrefsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$PrefsTableUpdateCompanionBuilder = PrefsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$PrefsTableFilterComposer extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableFilterComposer({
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

class $$PrefsTableOrderingComposer
    extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableOrderingComposer({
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

class $$PrefsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableAnnotationComposer({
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

class $$PrefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PrefsTable,
          PrefRow,
          $$PrefsTableFilterComposer,
          $$PrefsTableOrderingComposer,
          $$PrefsTableAnnotationComposer,
          $$PrefsTableCreateCompanionBuilder,
          $$PrefsTableUpdateCompanionBuilder,
          (PrefRow, BaseReferences<_$AppDatabase, $PrefsTable, PrefRow>),
          PrefRow,
          PrefetchHooks Function()
        > {
  $$PrefsTableTableManager(_$AppDatabase db, $PrefsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => PrefsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => PrefsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrefsTable, PrefRow>(table),
                  BaseReferences<_$AppDatabase, $PrefsTable, PrefRow>(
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

typedef $$PrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PrefsTable,
      PrefRow,
      $$PrefsTableFilterComposer,
      $$PrefsTableOrderingComposer,
      $$PrefsTableAnnotationComposer,
      $$PrefsTableCreateCompanionBuilder,
      $$PrefsTableUpdateCompanionBuilder,
      (PrefRow, BaseReferences<_$AppDatabase, $PrefsTable, PrefRow>),
      PrefRow,
      PrefetchHooks Function()
    >;
typedef $$TravesiasTableCreateCompanionBuilder = TravesiasCompanion Function({
  required String id,
  required TravesiaSpan span,
  required TravesiaKind kind,
  required int target,
  required int reward,
  Value<String?> genre,
  required DateTime startsAt,
  required DateTime endsAt,
  Value<DateTime?> completedAt,
  Value<DateTime?> seenAt,
  Value<int> rowid,
});
typedef $$TravesiasTableUpdateCompanionBuilder = TravesiasCompanion Function({
  Value<String> id,
  Value<TravesiaSpan> span,
  Value<TravesiaKind> kind,
  Value<int> target,
  Value<int> reward,
  Value<String?> genre,
  Value<DateTime> startsAt,
  Value<DateTime> endsAt,
  Value<DateTime?> completedAt,
  Value<DateTime?> seenAt,
  Value<int> rowid,
});

class $$TravesiasTableFilterComposer
    extends Composer<_$AppDatabase, $TravesiasTable> {
  $$TravesiasTableFilterComposer({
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

  ColumnWithTypeConverterFilters<TravesiaSpan, TravesiaSpan, int> get span =>
      $composableBuilder(
        column: $table.span,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TravesiaKind, TravesiaKind, int> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reward => $composableBuilder(
    column: $table.reward,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TravesiasTableOrderingComposer
    extends Composer<_$AppDatabase, $TravesiasTable> {
  $$TravesiasTableOrderingComposer({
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

  ColumnOrderings<int> get span => $composableBuilder(
    column: $table.span,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reward => $composableBuilder(
    column: $table.reward,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TravesiasTableAnnotationComposer
    extends Composer<_$AppDatabase, $TravesiasTable> {
  $$TravesiasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TravesiaSpan, int> get span =>
      $composableBuilder(column: $table.span, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TravesiaKind, int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<int> get reward =>
      $composableBuilder(column: $table.reward, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<DateTime> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => column);
}

class $$TravesiasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TravesiasTable,
          TravesiaRow,
          $$TravesiasTableFilterComposer,
          $$TravesiasTableOrderingComposer,
          $$TravesiasTableAnnotationComposer,
          $$TravesiasTableCreateCompanionBuilder,
          $$TravesiasTableUpdateCompanionBuilder,
          (
            TravesiaRow,
            BaseReferences<_$AppDatabase, $TravesiasTable, TravesiaRow>,
          ),
          TravesiaRow,
          PrefetchHooks Function()
        > {
  $$TravesiasTableTableManager(_$AppDatabase db, $TravesiasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TravesiasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TravesiasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TravesiasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<TravesiaSpan> span = const Value.absent(),
                Value<TravesiaKind> kind = const Value.absent(),
                Value<int> target = const Value.absent(),
                Value<int> reward = const Value.absent(),
                Value<String?> genre = const Value.absent(),
                Value<DateTime> startsAt = const Value.absent(),
                Value<DateTime> endsAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravesiasCompanion(
                id: id,
                span: span,
                kind: kind,
                target: target,
                reward: reward,
                genre: genre,
                startsAt: startsAt,
                endsAt: endsAt,
                completedAt: completedAt,
                seenAt: seenAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required TravesiaSpan span,
                required TravesiaKind kind,
                required int target,
                required int reward,
                Value<String?> genre = const Value.absent(),
                required DateTime startsAt,
                required DateTime endsAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TravesiasCompanion.insert(
                id: id,
                span: span,
                kind: kind,
                target: target,
                reward: reward,
                genre: genre,
                startsAt: startsAt,
                endsAt: endsAt,
                completedAt: completedAt,
                seenAt: seenAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TravesiasTable, TravesiaRow>(table),
                  BaseReferences<_$AppDatabase, $TravesiasTable, TravesiaRow>(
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

typedef $$TravesiasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TravesiasTable,
      TravesiaRow,
      $$TravesiasTableFilterComposer,
      $$TravesiasTableOrderingComposer,
      $$TravesiasTableAnnotationComposer,
      $$TravesiasTableCreateCompanionBuilder,
      $$TravesiasTableUpdateCompanionBuilder,
      (
        TravesiaRow,
        BaseReferences<_$AppDatabase, $TravesiasTable, TravesiaRow>,
      ),
      TravesiaRow,
      PrefetchHooks Function()
    >;
typedef $$GameEventsTableCreateCompanionBuilder = GameEventsCompanion Function({
  Value<int> id,
  required String gameId,
  required GameEventKind kind,
  Value<GameStatus?> status,
  Value<double?> rating,
  Value<String?> body,
  required DateTime at,
  Value<DateTime?> editedAt,
});
typedef $$GameEventsTableUpdateCompanionBuilder = GameEventsCompanion Function({
  Value<int> id,
  Value<String> gameId,
  Value<GameEventKind> kind,
  Value<GameStatus?> status,
  Value<double?> rating,
  Value<String?> body,
  Value<DateTime> at,
  Value<DateTime?> editedAt,
});

class $$GameEventsTableFilterComposer
    extends Composer<_$AppDatabase, $GameEventsTable> {
  $$GameEventsTableFilterComposer({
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

  ColumnFilters<String> get gameId => $composableBuilder(
    column: $table.gameId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GameEventKind, GameEventKind, int> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<GameStatus?, GameStatus, int> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get editedAt => $composableBuilder(
    column: $table.editedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GameEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $GameEventsTable> {
  $$GameEventsTableOrderingComposer({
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

  ColumnOrderings<String> get gameId => $composableBuilder(
    column: $table.gameId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get editedAt => $composableBuilder(
    column: $table.editedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GameEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GameEventsTable> {
  $$GameEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gameId =>
      $composableBuilder(column: $table.gameId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GameEventKind, int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GameStatus?, int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<DateTime> get editedAt =>
      $composableBuilder(column: $table.editedAt, builder: (column) => column);
}

class $$GameEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GameEventsTable,
          GameEventRow,
          $$GameEventsTableFilterComposer,
          $$GameEventsTableOrderingComposer,
          $$GameEventsTableAnnotationComposer,
          $$GameEventsTableCreateCompanionBuilder,
          $$GameEventsTableUpdateCompanionBuilder,
          (
            GameEventRow,
            BaseReferences<_$AppDatabase, $GameEventsTable, GameEventRow>,
          ),
          GameEventRow,
          PrefetchHooks Function()
        > {
  $$GameEventsTableTableManager(_$AppDatabase db, $GameEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GameEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GameEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GameEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> gameId = const Value.absent(),
                Value<GameEventKind> kind = const Value.absent(),
                Value<GameStatus?> status = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<DateTime?> editedAt = const Value.absent(),
              }) => GameEventsCompanion(
                id: id,
                gameId: gameId,
                kind: kind,
                status: status,
                rating: rating,
                body: body,
                at: at,
                editedAt: editedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String gameId,
                required GameEventKind kind,
                Value<GameStatus?> status = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> body = const Value.absent(),
                required DateTime at,
                Value<DateTime?> editedAt = const Value.absent(),
              }) => GameEventsCompanion.insert(
                id: id,
                gameId: gameId,
                kind: kind,
                status: status,
                rating: rating,
                body: body,
                at: at,
                editedAt: editedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GameEventsTable, GameEventRow>(table),
                  BaseReferences<_$AppDatabase, $GameEventsTable, GameEventRow>(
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

typedef $$GameEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GameEventsTable,
      GameEventRow,
      $$GameEventsTableFilterComposer,
      $$GameEventsTableOrderingComposer,
      $$GameEventsTableAnnotationComposer,
      $$GameEventsTableCreateCompanionBuilder,
      $$GameEventsTableUpdateCompanionBuilder,
      (
        GameEventRow,
        BaseReferences<_$AppDatabase, $GameEventsTable, GameEventRow>,
      ),
      GameEventRow,
      PrefetchHooks Function()
    >;
typedef $$BovedasTableCreateCompanionBuilder = BovedasCompanion Function({
  required String id,
  required String name,
  Value<List<String>> gameIds,
  Value<bool> isPublic,
  Value<String?> note,
  Value<String?> coverId,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$BovedasTableUpdateCompanionBuilder = BovedasCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<List<String>> gameIds,
  Value<bool> isPublic,
  Value<String?> note,
  Value<String?> coverId,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$BovedasTableFilterComposer
    extends Composer<_$AppDatabase, $BovedasTable> {
  $$BovedasTableFilterComposer({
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

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get gameIds => $composableBuilder(
    column: $table.gameIds,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get isPublic => $composableBuilder(
    column: $table.isPublic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverId => $composableBuilder(
    column: $table.coverId,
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
}

class $$BovedasTableOrderingComposer
    extends Composer<_$AppDatabase, $BovedasTable> {
  $$BovedasTableOrderingComposer({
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

  ColumnOrderings<String> get gameIds => $composableBuilder(
    column: $table.gameIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPublic => $composableBuilder(
    column: $table.isPublic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverId => $composableBuilder(
    column: $table.coverId,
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

class $$BovedasTableAnnotationComposer
    extends Composer<_$AppDatabase, $BovedasTable> {
  $$BovedasTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<List<String>, String> get gameIds =>
      $composableBuilder(column: $table.gameIds, builder: (column) => column);

  GeneratedColumn<bool> get isPublic =>
      $composableBuilder(column: $table.isPublic, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get coverId =>
      $composableBuilder(column: $table.coverId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BovedasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BovedasTable,
          BovedaRow,
          $$BovedasTableFilterComposer,
          $$BovedasTableOrderingComposer,
          $$BovedasTableAnnotationComposer,
          $$BovedasTableCreateCompanionBuilder,
          $$BovedasTableUpdateCompanionBuilder,
          (BovedaRow, BaseReferences<_$AppDatabase, $BovedasTable, BovedaRow>),
          BovedaRow,
          PrefetchHooks Function()
        > {
  $$BovedasTableTableManager(_$AppDatabase db, $BovedasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BovedasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BovedasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BovedasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<List<String>> gameIds = const Value.absent(),
                Value<bool> isPublic = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> coverId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BovedasCompanion(
                id: id,
                name: name,
                gameIds: gameIds,
                isPublic: isPublic,
                note: note,
                coverId: coverId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<List<String>> gameIds = const Value.absent(),
                Value<bool> isPublic = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> coverId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BovedasCompanion.insert(
                id: id,
                name: name,
                gameIds: gameIds,
                isPublic: isPublic,
                note: note,
                coverId: coverId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BovedasTable, BovedaRow>(table),
                  BaseReferences<_$AppDatabase, $BovedasTable, BovedaRow>(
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

typedef $$BovedasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BovedasTable,
      BovedaRow,
      $$BovedasTableFilterComposer,
      $$BovedasTableOrderingComposer,
      $$BovedasTableAnnotationComposer,
      $$BovedasTableCreateCompanionBuilder,
      $$BovedasTableUpdateCompanionBuilder,
      (BovedaRow, BaseReferences<_$AppDatabase, $BovedasTable, BovedaRow>),
      BovedaRow,
      PrefetchHooks Function()
    >;
typedef $$MoviesTableCreateCompanionBuilder = MoviesCompanion Function({
  required String id,
  Value<int?> tmdbId,
  required String title,
  Value<String?> originalTitle,
  Value<int?> year,
  Value<String?> poster,
  Value<String?> backdrop,
  Value<List<String>> genres,
  Value<int?> runtime,
  Value<List<String>> directors,
  Value<String?> imdbId,
  required MovieStatus status,
  Value<double?> rating,
  Value<String?> review,
  Value<List<DateTime>> viewings,
  required DateTime addedAt,
  required DateTime updatedAt,
  Value<bool> isSeries,
  Value<int?> seasons,
  Value<int?> episodes,
  Value<int> episodesSeen,
  Value<DateTime?> episodesAt,
  Value<Map<int, String>> viewingNotes,
  Value<bool> again,
  Value<Capsule?> capsule,
  Value<int> rowid,
});
typedef $$MoviesTableUpdateCompanionBuilder = MoviesCompanion Function({
  Value<String> id,
  Value<int?> tmdbId,
  Value<String> title,
  Value<String?> originalTitle,
  Value<int?> year,
  Value<String?> poster,
  Value<String?> backdrop,
  Value<List<String>> genres,
  Value<int?> runtime,
  Value<List<String>> directors,
  Value<String?> imdbId,
  Value<MovieStatus> status,
  Value<double?> rating,
  Value<String?> review,
  Value<List<DateTime>> viewings,
  Value<DateTime> addedAt,
  Value<DateTime> updatedAt,
  Value<bool> isSeries,
  Value<int?> seasons,
  Value<int?> episodes,
  Value<int> episodesSeen,
  Value<DateTime?> episodesAt,
  Value<Map<int, String>> viewingNotes,
  Value<bool> again,
  Value<Capsule?> capsule,
  Value<int> rowid,
});

class $$MoviesTableFilterComposer
    extends Composer<_$AppDatabase, $MoviesTable> {
  $$MoviesTableFilterComposer({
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

  ColumnFilters<int> get tmdbId => $composableBuilder(
    column: $table.tmdbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalTitle => $composableBuilder(
    column: $table.originalTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get poster => $composableBuilder(
    column: $table.poster,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backdrop => $composableBuilder(
    column: $table.backdrop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get runtime => $composableBuilder(
    column: $table.runtime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get directors => $composableBuilder(
    column: $table.directors,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get imdbId => $composableBuilder(
    column: $table.imdbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MovieStatus, MovieStatus, int> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get review => $composableBuilder(
    column: $table.review,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<DateTime>, List<DateTime>, String>
  get viewings => $composableBuilder(
    column: $table.viewings,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSeries => $composableBuilder(
    column: $table.isSeries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seasons => $composableBuilder(
    column: $table.seasons,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get episodes => $composableBuilder(
    column: $table.episodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get episodesSeen => $composableBuilder(
    column: $table.episodesSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get episodesAt => $composableBuilder(
    column: $table.episodesAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Map<int, String>, Map<int, String>, String>
  get viewingNotes => $composableBuilder(
    column: $table.viewingNotes,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get again => $composableBuilder(
    column: $table.again,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Capsule?, Capsule, String> get capsule =>
      $composableBuilder(
        column: $table.capsule,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$MoviesTableOrderingComposer
    extends Composer<_$AppDatabase, $MoviesTable> {
  $$MoviesTableOrderingComposer({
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

  ColumnOrderings<int> get tmdbId => $composableBuilder(
    column: $table.tmdbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalTitle => $composableBuilder(
    column: $table.originalTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get poster => $composableBuilder(
    column: $table.poster,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backdrop => $composableBuilder(
    column: $table.backdrop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get runtime => $composableBuilder(
    column: $table.runtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directors => $composableBuilder(
    column: $table.directors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imdbId => $composableBuilder(
    column: $table.imdbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get review => $composableBuilder(
    column: $table.review,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get viewings => $composableBuilder(
    column: $table.viewings,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSeries => $composableBuilder(
    column: $table.isSeries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seasons => $composableBuilder(
    column: $table.seasons,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get episodes => $composableBuilder(
    column: $table.episodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get episodesSeen => $composableBuilder(
    column: $table.episodesSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get episodesAt => $composableBuilder(
    column: $table.episodesAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get viewingNotes => $composableBuilder(
    column: $table.viewingNotes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get again => $composableBuilder(
    column: $table.again,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capsule => $composableBuilder(
    column: $table.capsule,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MoviesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MoviesTable> {
  $$MoviesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get tmdbId =>
      $composableBuilder(column: $table.tmdbId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get originalTitle => $composableBuilder(
    column: $table.originalTitle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get poster =>
      $composableBuilder(column: $table.poster, builder: (column) => column);

  GeneratedColumn<String> get backdrop =>
      $composableBuilder(column: $table.backdrop, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get genres =>
      $composableBuilder(column: $table.genres, builder: (column) => column);

  GeneratedColumn<int> get runtime =>
      $composableBuilder(column: $table.runtime, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get directors =>
      $composableBuilder(column: $table.directors, builder: (column) => column);

  GeneratedColumn<String> get imdbId =>
      $composableBuilder(column: $table.imdbId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MovieStatus, int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get review =>
      $composableBuilder(column: $table.review, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<DateTime>, String> get viewings =>
      $composableBuilder(column: $table.viewings, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isSeries =>
      $composableBuilder(column: $table.isSeries, builder: (column) => column);

  GeneratedColumn<int> get seasons =>
      $composableBuilder(column: $table.seasons, builder: (column) => column);

  GeneratedColumn<int> get episodes =>
      $composableBuilder(column: $table.episodes, builder: (column) => column);

  GeneratedColumn<int> get episodesSeen => $composableBuilder(
    column: $table.episodesSeen,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get episodesAt => $composableBuilder(
    column: $table.episodesAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<Map<int, String>, String> get viewingNotes =>
      $composableBuilder(
        column: $table.viewingNotes,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get again =>
      $composableBuilder(column: $table.again, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Capsule?, String> get capsule =>
      $composableBuilder(column: $table.capsule, builder: (column) => column);
}

class $$MoviesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MoviesTable,
          MovieRow,
          $$MoviesTableFilterComposer,
          $$MoviesTableOrderingComposer,
          $$MoviesTableAnnotationComposer,
          $$MoviesTableCreateCompanionBuilder,
          $$MoviesTableUpdateCompanionBuilder,
          (MovieRow, BaseReferences<_$AppDatabase, $MoviesTable, MovieRow>),
          MovieRow,
          PrefetchHooks Function()
        > {
  $$MoviesTableTableManager(_$AppDatabase db, $MoviesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MoviesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MoviesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MoviesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> tmdbId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> originalTitle = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> poster = const Value.absent(),
                Value<String?> backdrop = const Value.absent(),
                Value<List<String>> genres = const Value.absent(),
                Value<int?> runtime = const Value.absent(),
                Value<List<String>> directors = const Value.absent(),
                Value<String?> imdbId = const Value.absent(),
                Value<MovieStatus> status = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> review = const Value.absent(),
                Value<List<DateTime>> viewings = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isSeries = const Value.absent(),
                Value<int?> seasons = const Value.absent(),
                Value<int?> episodes = const Value.absent(),
                Value<int> episodesSeen = const Value.absent(),
                Value<DateTime?> episodesAt = const Value.absent(),
                Value<Map<int, String>> viewingNotes = const Value.absent(),
                Value<bool> again = const Value.absent(),
                Value<Capsule?> capsule = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MoviesCompanion(
                id: id,
                tmdbId: tmdbId,
                title: title,
                originalTitle: originalTitle,
                year: year,
                poster: poster,
                backdrop: backdrop,
                genres: genres,
                runtime: runtime,
                directors: directors,
                imdbId: imdbId,
                status: status,
                rating: rating,
                review: review,
                viewings: viewings,
                addedAt: addedAt,
                updatedAt: updatedAt,
                isSeries: isSeries,
                seasons: seasons,
                episodes: episodes,
                episodesSeen: episodesSeen,
                episodesAt: episodesAt,
                viewingNotes: viewingNotes,
                again: again,
                capsule: capsule,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<int?> tmdbId = const Value.absent(),
                required String title,
                Value<String?> originalTitle = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> poster = const Value.absent(),
                Value<String?> backdrop = const Value.absent(),
                Value<List<String>> genres = const Value.absent(),
                Value<int?> runtime = const Value.absent(),
                Value<List<String>> directors = const Value.absent(),
                Value<String?> imdbId = const Value.absent(),
                required MovieStatus status,
                Value<double?> rating = const Value.absent(),
                Value<String?> review = const Value.absent(),
                Value<List<DateTime>> viewings = const Value.absent(),
                required DateTime addedAt,
                required DateTime updatedAt,
                Value<bool> isSeries = const Value.absent(),
                Value<int?> seasons = const Value.absent(),
                Value<int?> episodes = const Value.absent(),
                Value<int> episodesSeen = const Value.absent(),
                Value<DateTime?> episodesAt = const Value.absent(),
                Value<Map<int, String>> viewingNotes = const Value.absent(),
                Value<bool> again = const Value.absent(),
                Value<Capsule?> capsule = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MoviesCompanion.insert(
                id: id,
                tmdbId: tmdbId,
                title: title,
                originalTitle: originalTitle,
                year: year,
                poster: poster,
                backdrop: backdrop,
                genres: genres,
                runtime: runtime,
                directors: directors,
                imdbId: imdbId,
                status: status,
                rating: rating,
                review: review,
                viewings: viewings,
                addedAt: addedAt,
                updatedAt: updatedAt,
                isSeries: isSeries,
                seasons: seasons,
                episodes: episodes,
                episodesSeen: episodesSeen,
                episodesAt: episodesAt,
                viewingNotes: viewingNotes,
                again: again,
                capsule: capsule,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MoviesTable, MovieRow>(table),
                  BaseReferences<_$AppDatabase, $MoviesTable, MovieRow>(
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

typedef $$MoviesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MoviesTable,
      MovieRow,
      $$MoviesTableFilterComposer,
      $$MoviesTableOrderingComposer,
      $$MoviesTableAnnotationComposer,
      $$MoviesTableCreateCompanionBuilder,
      $$MoviesTableUpdateCompanionBuilder,
      (MovieRow, BaseReferences<_$AppDatabase, $MoviesTable, MovieRow>),
      MovieRow,
      PrefetchHooks Function()
    >;
typedef $$CloudDocsTableCreateCompanionBuilder = CloudDocsCompanion Function({
  required String collection,
  required String id,
  required String body,
  Value<int> rowid,
});
typedef $$CloudDocsTableUpdateCompanionBuilder = CloudDocsCompanion Function({
  Value<String> collection,
  Value<String> id,
  Value<String> body,
  Value<int> rowid,
});

class $$CloudDocsTableFilterComposer
    extends Composer<_$AppDatabase, $CloudDocsTable> {
  $$CloudDocsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CloudDocsTableOrderingComposer
    extends Composer<_$AppDatabase, $CloudDocsTable> {
  $$CloudDocsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CloudDocsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CloudDocsTable> {
  $$CloudDocsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $$CloudDocsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CloudDocsTable,
          CloudDocRow,
          $$CloudDocsTableFilterComposer,
          $$CloudDocsTableOrderingComposer,
          $$CloudDocsTableAnnotationComposer,
          $$CloudDocsTableCreateCompanionBuilder,
          $$CloudDocsTableUpdateCompanionBuilder,
          (
            CloudDocRow,
            BaseReferences<_$AppDatabase, $CloudDocsTable, CloudDocRow>,
          ),
          CloudDocRow,
          PrefetchHooks Function()
        > {
  $$CloudDocsTableTableManager(_$AppDatabase db, $CloudDocsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CloudDocsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CloudDocsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CloudDocsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> collection = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CloudDocsCompanion(
                collection: collection,
                id: id,
                body: body,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collection,
                required String id,
                required String body,
                Value<int> rowid = const Value.absent(),
              }) => CloudDocsCompanion.insert(
                collection: collection,
                id: id,
                body: body,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CloudDocsTable, CloudDocRow>(table),
                  BaseReferences<_$AppDatabase, $CloudDocsTable, CloudDocRow>(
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

typedef $$CloudDocsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CloudDocsTable,
      CloudDocRow,
      $$CloudDocsTableFilterComposer,
      $$CloudDocsTableOrderingComposer,
      $$CloudDocsTableAnnotationComposer,
      $$CloudDocsTableCreateCompanionBuilder,
      $$CloudDocsTableUpdateCompanionBuilder,
      (
        CloudDocRow,
        BaseReferences<_$AppDatabase, $CloudDocsTable, CloudDocRow>,
      ),
      CloudDocRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GamesTableTableManager get games =>
      $$GamesTableTableManager(_db, _db.games);
  $$SeronEntriesTableTableManager get seronEntries =>
      $$SeronEntriesTableTableManager(_db, _db.seronEntries);
  $$TrophiesTableTableManager get trophies =>
      $$TrophiesTableTableManager(_db, _db.trophies);
  $$PrefsTableTableManager get prefs =>
      $$PrefsTableTableManager(_db, _db.prefs);
  $$TravesiasTableTableManager get travesias =>
      $$TravesiasTableTableManager(_db, _db.travesias);
  $$GameEventsTableTableManager get gameEvents =>
      $$GameEventsTableTableManager(_db, _db.gameEvents);
  $$BovedasTableTableManager get bovedas =>
      $$BovedasTableTableManager(_db, _db.bovedas);
  $$MoviesTableTableManager get movies =>
      $$MoviesTableTableManager(_db, _db.movies);
  $$CloudDocsTableTableManager get cloudDocs =>
      $$CloudDocsTableTableManager(_db, _db.cloudDocs);
}
