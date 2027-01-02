import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/entities/camino.dart';
import '../../domain/entities/capsule.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/entities/game_guide.dart' show Hallados, LogrosGot;
import '../../domain/entities/rango.dart';
import '../../domain/logic/seron.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/travesias/travesia.dart';

part 'database.g.dart';

/// A list of strings (genres, a Bóveda's worlds) as JSON in one column.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) => [
    for (final x in jsonDecode(fromDb) as List) x as String,
  ];

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// A list of dates (a movie's viewings) as JSON in one column.
class DateListConverter extends TypeConverter<List<DateTime>, String> {
  const DateListConverter();

  @override
  List<DateTime> fromSql(String fromDb) => [
    for (final x in jsonDecode(fromDb) as List) DateTime.parse(x as String),
  ];

  @override
  String toSql(List<DateTime> value) =>
      jsonEncode([for (final d in value) d.toIso8601String()]);
}

/// What was said of each viewing, by its moment, as JSON in one column.
class NotesConverter extends TypeConverter<Map<int, String>, String> {
  const NotesConverter();

  @override
  Map<int, String> fromSql(String fromDb) => {
    for (final e in (jsonDecode(fromDb) as Map<String, dynamic>).entries)
      int.parse(e.key): e.value as String,
  };

  @override
  String toSql(Map<int, String> value) =>
      jsonEncode({for (final e in value.entries) '${e.key}': e.value});
}

/// A sealed capsule, as JSON in one column.
class CapsuleConverter extends TypeConverter<Capsule?, String?> {
  const CapsuleConverter();

  @override
  Capsule? fromSql(String? fromDb) =>
      fromDb == null ? null : Capsule.of(jsonDecode(fromDb));

  @override
  String? toSql(Capsule? value) =>
      value == null ? null : jsonEncode(value.toMap());
}

/// The way through a world, as JSON in one column.
class CaminoConverter extends TypeConverter<Camino?, String?> {
  const CaminoConverter();

  @override
  Camino? fromSql(String? fromDb) =>
      fromDb == null ? null : Camino.of(jsonDecode(fromDb));

  @override
  String? toSql(Camino? value) =>
      value == null ? null : jsonEncode(value.toMap());
}

/// How it's been going in a world, as JSON in one column.
class RangoConverter extends TypeConverter<Rango?, String?> {
  const RangoConverter();

  @override
  Rango? fromSql(String? fromDb) =>
      fromDb == null ? null : Rango.of(jsonDecode(fromDb));

  @override
  String? toSql(Rango? value) =>
      value == null ? null : jsonEncode(value.toMap());
}

/// The achievements got in a world, as JSON in one column.
class LogrosConverter extends TypeConverter<Map<String, DateTime>?, String?> {
  const LogrosConverter();

  @override
  Map<String, DateTime>? fromSql(String? fromDb) =>
      fromDb == null ? null : LogrosGot.of(jsonDecode(fromDb));

  @override
  String? toSql(Map<String, DateTime>? value) =>
      value == null ? null : jsonEncode(LogrosGot.toMap(value));
}

/// How many of each thing to find are theirs, as text in the database (JSON).
class HalladosConverter extends TypeConverter<Map<String, int>?, String?> {
  const HalladosConverter();

  @override
  Map<String, int>? fromSql(String? fromDb) =>
      fromDb == null ? null : Hallados.of(jsonDecode(fromDb));

  @override
  String? toSql(Map<String, int>? value) =>
      value == null ? null : jsonEncode(value);
}

@DataClassName('GameRow')
class Games extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get status => intEnum<GameStatus>()();
  TextColumn get genres => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get platform => text().nullable()();
  RealColumn get hours => real().withDefault(const Constant(0))();
  IntColumn get progress => integer().withDefault(const Constant(0))();
  RealColumn get rating => real().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get coverUrl => text().nullable()();
  IntColumn get igdbId => integer().nullable()();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  BoolColumn get owned => boolean().withDefault(const Constant(false))();

  // The stops reached on its way (schema 18).
  TextColumn get camino => text().map(const CaminoConverter()).nullable()();

  // The achievements got in it (schema 19).
  TextColumn get logros => text().map(const LogrosConverter()).nullable()();

  // How many of each thing to find in it (schema 20).
  TextColumn get hallados => text().map(const HalladosConverter()).nullable()();

  // How it's been going: its rank, or its seasons (schema 21).
  TextColumn get rango => text().map(const RangoConverter()).nullable()();

  // What was expected of it (schema 17).
  TextColumn get capsule => text().map(const CapsuleConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The Seron ledger: rows are only ever inserted. A key's Seron is the sum
/// of its rows. [SeronSource] is stored by index: only add to its end.
@DataClassName('SeronRow')
@TableIndex(name: 'seron_entries_key', columns: {#key})
class SeronEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get key => text()();
  IntColumn get source => intEnum<SeronSource>()();
  IntColumn get amount => integer()();
  TextColumn get title => text()();
  DateTimeColumn get at => dateTime()();
}

/// The Usurpadores earned.
@DataClassName('TrophyRow')
class Trophies extends Table {
  TextColumn get id => text()();
  DateTimeColumn get earnedAt => dateTime()();
  DateTimeColumn get seenAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Small choices the Controller makes (the sky they wear...), by key.
@DataClassName('PrefRow')
class Prefs extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Each period's Travesías, kept once planned. Kind and span by index.
@DataClassName('TravesiaRow')
class Travesias extends Table {
  TextColumn get id => text()();
  IntColumn get span => intEnum<TravesiaSpan>()();
  IntColumn get kind => intEnum<TravesiaKind>()();
  IntColumn get target => integer()();
  IntColumn get reward => integer()();
  TextColumn get genre => text().nullable()();
  DateTimeColumn get startsAt => dateTime()();
  DateTimeColumn get endsAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get seenAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Each world's journal: status changes and reviews. Kind and status by index.
@DataClassName('GameEventRow')
@TableIndex(name: 'game_events_game', columns: {#gameId})
class GameEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get gameId => text()();
  IntColumn get kind => intEnum<GameEventKind>()();
  IntColumn get status => intEnum<GameStatus>().nullable()();
  RealColumn get rating => real().nullable()();
  TextColumn get body => text().nullable()();
  DateTimeColumn get at => dateTime()();

  // A review rewritten (schema 12).
  DateTimeColumn get editedAt => dateTime().nullable()();
}

/// The Bóvedas: the Controller's collections, each with its worlds' ids.
@DataClassName('BovedaRow')
class Bovedas extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get gameIds => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();
  BoolColumn get isPublic => boolean().withDefault(const Constant(true))();

  // What it's about, and which of its titles is its face (schema 15).
  TextColumn get note => text().nullable()();
  TextColumn get coverId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Sunny's library: the movies. Status by index.
@DataClassName('MovieRow')
class Movies extends Table {
  TextColumn get id => text()();
  IntColumn get tmdbId => integer().nullable()();
  TextColumn get title => text()();
  TextColumn get originalTitle => text().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get poster => text().nullable()();
  TextColumn get backdrop => text().nullable()();
  TextColumn get genres => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();
  IntColumn get runtime => integer().nullable()();
  TextColumn get directors => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get imdbId => text().nullable()();
  IntColumn get status => intEnum<MovieStatus>()();
  RealColumn get rating => real().nullable()();
  TextColumn get review => text().nullable()();
  TextColumn get viewings =>
      text().map(const DateListConverter()).withDefault(const Constant('[]'))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  // Series (schema 10).
  BoolColumn get isSeries => boolean().withDefault(const Constant(false))();
  IntColumn get seasons => integer().nullable()();
  IntColumn get episodes => integer().nullable()();
  IntColumn get episodesSeen => integer().withDefault(const Constant(0))();

  // When the episodes seen last moved (schema 14).
  DateTimeColumn get episodesAt => dateTime().nullable()();

  // What was said of each viewing, and the wish to see it again (schema 16).
  TextColumn get viewingNotes =>
      text().map(const NotesConverter()).withDefault(const Constant('{}'))();
  BoolColumn get again => boolean().withDefault(const Constant(false))();

  // What was expected of it (schema 17).
  TextColumn get capsule => text().map(const CapsuleConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What the cloud had the last time this phone looked (see CloudMirror).
@DataClassName('CloudDocRow')
class CloudDocs extends Table {
  TextColumn get collection => text()();
  TextColumn get id => text()();
  TextColumn get body => text()();

  @override
  Set<Column> get primaryKey => {collection, id};
}

@DriftDatabase(
  tables: [
    Games,
    SeronEntries,
    Trophies,
    Prefs,
    Travesias,
    GameEvents,
    Bovedas,
    Movies,
    CloudDocs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'constelar'));

  /// 1: the library. 2: the Seron ledger and the trophies. 3: prefs.
  /// 4: Travesías. 5: Getsumen became Celes (same art): earned trophies and
  /// the avatar move over. 6: each world's journal (history and reviews).
  /// 7: the Bóvedas. 8: a Bóveda can be private (public by default).
  /// 9: Sunny's movies. 10: series. 11: a world can be marked as owned.
  /// 12: when a review was last rewritten. 13: what the cloud had.
  /// 14: when a series' episodes were seen. 15: a Bóveda's note and cover.
  /// 16: what was said of each viewing, and what's to be seen again.
  /// 17: the time capsules.
  /// 18: the way through a world. 19: the achievements got in it.
  /// 20: what's found in it. 21: how it's been going, its rank or seasons.
  @override
  int get schemaVersion => 21;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => _whole(schemaVersion, m.createAll),
    onUpgrade: (m, from, to) => _whole(to, () async {
      if (from < 2) {
        await m.createTable(seronEntries);
        await m.createIndex(seronEntriesKey);
        await m.createTable(trophies);
      }
      if (from < 3) await m.createTable(prefs);
      if (from < 4) await m.createTable(travesias);
      if (from < 5) {
        await customStatement(
          "UPDATE trophies SET id = 'celes' WHERE id = 'getsumen'",
        );
        await customStatement(
          "UPDATE prefs SET value = 'celes' WHERE key = 'avatar' AND value = 'getsumen'",
        );
      }
      if (from < 6) {
        await m.createTable(gameEvents);
        await m.createIndex(gameEventsGame);
      }
      if (from < 7) await m.createTable(bovedas);
      if (from >= 7 && from < 8) await m.addColumn(bovedas, bovedas.isPublic);
      if (from < 9) await m.createTable(movies);
      if (from == 9) {
        await m.addColumn(movies, movies.isSeries);
        await m.addColumn(movies, movies.seasons);
        await m.addColumn(movies, movies.episodes);
        await m.addColumn(movies, movies.episodesSeen);
      }
      if (from < 11) await m.addColumn(games, games.owned);
      if (from >= 6 && from < 12) {
        await m.addColumn(gameEvents, gameEvents.editedAt);
      }
      if (from < 13) await m.createTable(cloudDocs);
      if (from >= 9 && from < 14) {
        await m.addColumn(movies, movies.episodesAt);
      }
      if (from >= 7 && from < 15) {
        await m.addColumn(bovedas, bovedas.note);
        await m.addColumn(bovedas, bovedas.coverId);
      }
      if (from >= 9 && from < 16) {
        await m.addColumn(movies, movies.viewingNotes);
        await m.addColumn(movies, movies.again);
      }
      if (from < 17) await m.addColumn(games, games.capsule);
      if (from >= 9 && from < 17) {
        await m.addColumn(movies, movies.capsule);
      }
      if (from < 18) await m.addColumn(games, games.camino);
      if (from < 19) await m.addColumn(games, games.logros);
      if (from < 20) await m.addColumn(games, games.hallados);
      if (from < 21) await m.addColumn(games, games.rango);
    }),
  );

  /// All of [change], and the version it leaves, or none of it. Drift does
  /// neither: with the app closed halfway (an update installed, the battery
  /// out), what was already there made every next opening fail, for good.
  Future<void> _whole(int version, Future<void> Function() change) =>
      transaction(() async {
        await change();
        await customStatement('PRAGMA user_version = $version');
      });
}
