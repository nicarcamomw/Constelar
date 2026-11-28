import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/entities/game.dart';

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

@DriftDatabase(tables: [Games])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'constelar'));

  @override
  int get schemaVersion => 1;
}
