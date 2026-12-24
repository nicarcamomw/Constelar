import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/festivity.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/domain/catalog/catalog.dart';
import 'package:constelar/domain/travesias/season_travesias.dart';
import 'package:constelar/domain/travesias/sunny_travesias.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final eve = DateTime(2026, 12, 24, 20);
  final before = DateTime(2026, 10);

  Travesia one(
    DateTime now, {
    required bool sunny,
    List<Game> games = const [],
  }) => SeasonPlanner.plan(
    TravesiaPeriod.season(now)!,
    games,
    sunny: sunny,
  ).single;

  test('every day of the year: in a festivity, and within its span', () {
    for (
      var d = DateTime(2026);
      d.year < 2029;
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final late = DateTime(d.year, d.month, d.day, 23, 59);
      final f = Festivity.at(d), span = Festivity.spanAt(late);
      expect(span == null, f == null, reason: '$d');
      final p = TravesiaPeriod.season(late);
      expect(p?.festivity, f);
      if (span == null) continue;
      expect(p!.contains(late), isTrue, reason: '$d');
      // Its first and last days are the festivity's, and not one more.
      DateTime off(DateTime t, int n) => DateTime(t.year, t.month, t.day + n);
      expect(Festivity.at(span.start), f);
      expect(Festivity.at(off(span.end, -1)), f);
      expect(Festivity.at(off(span.start, -1)), isNot(f));
      expect(Festivity.at(span.end), isNot(f));
    }
  });

  test('New Year is one, from one year into the next', () {
    final a = TravesiaPeriod.season(DateTime(2026, 12, 31))!;
    final b = TravesiaPeriod.season(DateTime(2027, 1, 2))!;
    expect(a.key, 'F2026-newyear');
    expect(b.key, a.key);
    expect(b.end, DateTime(2027, 1, 3));
  });

  test('its id says which it is, in both worlds; the others say none', () {
    for (final (day, f) in [
      (eve, Festivity.christmas),
      (DateTime(2027, 1), Festivity.newYear),
      (DateTime(2027, 2, 14), Festivity.valentine),
      (DateTime(2027, 10, 31), Festivity.halloween),
    ]) {
      for (final sunny in [true, false]) {
        final t = one(day, sunny: sunny);
        expect(t.festivity, f);
        expect(t.isSunny, sunny);
        expect(t.isLive(day), isTrue);
        final g = t.genre;
        if (g != null) {
          expect(sunny ? MovieGenres.all : Catalog.genres, contains(g));
        }
        for (final lang in ['es', 'en', 'ja']) {
          final l = lookupAppLocalizations(Locale(lang));
          expect(l.travesiaTitle(t), isNotEmpty);
          expect(l.travesiaDescription(t), isNot(contains('{')));
        }
      }
    }
    final week = TravesiaPlanner.plan(
      TravesiaPeriod.week(eve),
      const [],
      const [],
    );
    expect(week.every((t) => t.festivity == null), isTrue);
  });

  test('Halloween asks for a horror game only from who has one waiting', () {
    final night = DateTime(2026, 10, 20);
    expect(one(night, sunny: false).kind, TravesiaKind.horas);
    final horror = Game(
      id: 'g',
      title: 'Alien',
      genres: const ['Terror'],
      status: GameStatus.pendiente,
      addedAt: before,
      updatedAt: before,
    );
    final t = one(night, sunny: false, games: [horror]);
    expect((t.kind, t.genre), (TravesiaKind.genero, 'Terror'));
  });

  test('Christmas in Sunny counts the family movies seen since it began', () {
    final t = one(eve, sunny: true);
    Movie film(String id, DateTime at, List<String> genres) => Movie(
      id: id,
      title: id,
      status: MovieStatus.vista,
      viewings: [at],
      genres: genres,
      addedAt: before,
      updatedAt: before,
    );
    final movies = [
      film('Mi pobre angelito', DateTime(2026, 12, 2), ['comedia', 'familia']),
      film('Elf', DateTime(2026, 12, 26, 23), ['familia']),
      film('Paddington', DateTime(2026, 11, 30), ['familia']),
      film('Duro de matar', DateTime(2026, 12, 24), ['accion']),
    ];
    expect(SunnyProgress.of(t, const [], movies), 2);
    expect(t.target, 2);
    expect(t.credit(eve).source, SeronSource.solenTravesia);
    expect(t.credit(eve).key, 'travesia:sunny:F2026-christmas:0');
    final es = lookupAppLocalizations(const Locale('es'));
    expect(es.travesiaTitle(t), 'Cine en familia');
    expect(
      es.travesiaDescription(t),
      'Familia: ve 2 películas (o series completas) por Navidad',
    );
  });
}
