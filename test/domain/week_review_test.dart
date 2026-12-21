import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/stats/week_review.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/presentation/state/avisos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/week_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Game _g(
  String title, {
  GameStatus status = GameStatus.jugando,
  DateTime? finished,
  double? rating,
}) => Game(
  id: title,
  title: title,
  status: status,
  finishedAt: finished,
  rating: rating,
  addedAt: DateTime(2025, 6, 1),
  updatedAt: DateTime(2026, 6, 1),
);

Movie _m(String title, List<DateTime> viewings, {double? rating}) => Movie(
  id: title,
  title: title,
  status: MovieStatus.vista,
  runtime: 120,
  viewings: viewings,
  rating: rating,
  addedAt: DateTime(2025, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

SeronEntry _e(String key, SeronSource source, int amount, DateTime at) =>
    SeronEntry(key: key, source: source, amount: amount, title: key, at: at);

void main() {
  // Monday, December 14th 2026, to Sunday the 20th.
  final monday = DateTime(2026, 12, 14);

  test('the week starts on Monday and shows on Sunday afternoon', () {
    expect(WeekReview.weekOf(DateTime(2026, 12, 20, 22)), monday);
    expect(WeekReview.weekOf(DateTime(2026, 12, 14, 0, 5)), monday);
    expect(
      WeekReview.weekOf(DateTime(2026, 12, 21, 9)),
      DateTime(2026, 12, 21),
    );
    expect(WeekReview.shownAt(DateTime(2026, 12, 20, 14, 59)), isFalse);
    expect(WeekReview.shownAt(DateTime(2026, 12, 20, 15)), isTrue);
    expect(WeekReview.shownAt(DateTime(2026, 12, 21, 10)), isFalse);
  });

  test('Tsuki: hours by world, stars, Seron and its days, only this week', () {
    final hades = _g('Hades');
    final celeste = _g(
      'Celeste',
      status: GameStatus.terminado,
      finished: DateTime(2026, 12, 19, 21),
      rating: 5,
    );
    final ledger = [
      _e(
        'horas:titulo:hades',
        SeronSource.horas,
        60,
        DateTime(2026, 12, 14, 20),
      ),
      _e(
        'horas:titulo:hades',
        SeronSource.horas,
        30,
        DateTime(2026, 12, 16, 20),
      ),
      _e(
        'horas:titulo:celeste',
        SeronSource.horas,
        20,
        DateTime(2026, 12, 19, 20),
      ),
      _e(
        'estrella:titulo:celeste',
        SeronSource.estrella,
        50,
        DateTime(2026, 12, 19, 21),
      ),
      // The Sunday before: last week's.
      _e(
        'horas:titulo:hades',
        SeronSource.horas,
        40,
        DateTime(2026, 12, 13, 23),
      ),
    ];
    final w = WeekReview.of(
      start: monday,
      games: [hades, celeste],
      movies: const [],
      ledger: ledger,
    );
    expect(w.tsuki.days, {0, 2, 5});
    expect(w.tsuki.hours, closeTo(11, 0.01));
    expect(w.tsuki.energy, 160);
    expect(w.tsuki.done, 1);
    expect(
      [for (final x in w.tsuki.worlds) x.game.title],
      ['Hades', 'Celeste'],
    );
    expect(weekHighlightWorld(w.tsuki), celeste);
    expect(w.sunny.isEmpty, isTrue);
  });

  test('Sunny: what was seen this week, its hours and Solen', () {
    final dune = _m('Dune', [DateTime(2026, 12, 15, 22)], rating: 4.5);
    final heat = _m('Heat', [DateTime(2026, 12, 20, 16)]);
    final old = _m('Alien', [DateTime(2026, 12, 1)]);
    final ledger = [
      _e('vista:dune', SeronSource.solenVista, 30, DateTime(2026, 12, 15, 22)),
      _e('vista:heat', SeronSource.solenVista, 30, DateTime(2026, 12, 20, 16)),
      _e('ep:x', SeronSource.solenEpisodios, 45, DateTime(2026, 12, 17, 21)),
    ];
    final w = WeekReview.of(
      start: monday,
      games: const [],
      movies: [dune, heat, old],
      ledger: ledger,
    );
    expect(w.sunny.days, {1, 3, 6});
    expect(w.sunny.done, 2);
    expect(w.sunny.hours, closeTo(4.75, 0.01));
    expect(w.sunny.energy, 105);
    expect(weekHighlightWork(w.sunny), dune);
    expect(w.tsuki.isEmpty, isTrue);
  });

  group('the Sunday notice', () {
    final lit = WeekReview(
      start: monday,
      tsuki: const WeekSide(
        days: {0},
        hours: 2,
        energy: 20,
        done: 0,
        worlds: [],
        seen: [],
      ),
      sunny: WeekSide.empty,
    );
    final dark = WeekReview(
      start: monday,
      tsuki: WeekSide.empty,
      sunny: WeekSide.empty,
    );
    DateTime? at({
      required bool on,
      required WeekReview week,
      required DateTime now,
    }) {
      final c = ProviderContainer(
        overrides: [
          weekNoticeProvider.overrideWithValue(on),
          weekReviewProvider.overrideWithValue((now: week, before: dark)),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(c.dispose);
      return c.read(weekNoticeAtProvider);
    }

    test('comes on Sunday at 18:00 when on and the week lit something', () {
      expect(
        at(on: true, week: lit, now: DateTime(2026, 12, 16)),
        DateTime(2026, 12, 20, 18),
      );
    });
    test('not when off, when the week was dark, or once the hour is past', () {
      expect(at(on: false, week: lit, now: DateTime(2026, 12, 16)), isNull);
      expect(at(on: true, week: dark, now: DateTime(2026, 12, 16)), isNull);
      expect(
        at(on: true, week: lit, now: DateTime(2026, 12, 20, 18, 1)),
        isNull,
      );
    });
  });
}
