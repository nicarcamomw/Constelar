import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/entities/game.dart';
import '../../domain/logic/seron.dart';

part 'database.g.dart';

/// Genres stored as a JSON list in one column.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) => [for (final x in jsonDecode(fromDb) as List) x as String];

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

@DataClassName('GameRow')
class Games extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get status => intEnum<GameStatus>()();
  TextColumn get genres => text().map(const StringListConverter()).withDefault(const Constant('[]'))();
  TextColumn get platform => text().nullable()();
  RealColumn get hours => real().withDefault(const Constant(0))();
  IntColumn get progress => integer().withDefault(const Constant(0))();
  IntColumn get rating => integer().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get coverUrl => text().nullable()();
  IntColumn get igdbId => integer().nullable()();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();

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

@DriftDatabase(tables: [Games, SeronEntries, Trophies, Prefs])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'constelar'));

  /// 1: the library. 2: the Seron ledger and the trophies. 3: prefs.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(seronEntries);
            await m.createIndex(seronEntriesKey);
            await m.createTable(trophies);
          }
          if (from < 3) await m.createTable(prefs);
        },
      );
}
