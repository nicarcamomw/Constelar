import 'dart:convert';

import 'package:constelar/data/notifications/notification_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/logic/llegadas.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/state/avisos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/llegadas_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

class _Phone implements NotificationService {
  final shown = <PhoneNotice>[];
  @override
  Future<bool> permitted({bool ask = false}) async => true;
  @override
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    Set<int> withdraw = const {},
  }) async {}
  @override
  Future<void> cancelAll({Set<int> except = const {}}) async {}
  @override
  Future<void> showNow(PhoneNotice notice) async => shown.add(notice);

  @override
  Future<void> showOngoing(
    PhoneNotice notice, {
    required DateTime since,
  }) async {}

  @override
  Future<void> cancel(int id) async {}
}

/// Where each title streams, changed by the test between looks.
class _Where extends DemoMovieSearch {
  _Where();
  final on = <int, List<String>>{};

  /// Titles whose answer doesn't come.
  final failing = <int>{};

  @override
  Future<List<WatchProvider>> streaming(TitleRef title) async {
    if (failing.contains(title.id)) throw const SearchFailed('no answer');
    return [
      for (final n in on[title.id] ?? const <String>[]) WatchProvider(name: n),
    ];
  }
}

Movie _kept(int tmdb, String title, {MovieStatus status = MovieStatus.porVer}) {
  final at = DateTime(2026, 11, tmdb % 28 + 1);
  return Movie(
    id: 'tmdb:$tmdb',
    title: title,
    status: status,
    addedAt: at,
    updatedAt: at,
    tmdbId: tmdb,
  );
}

void main() {
  test('compareLlegadas: only services new to a title already seen', () {
    expect(
      compareLlegadas(
        before: null,
        now: {
          'a': ['Netflix'],
        },
      ).arrived,
      isEmpty,
      reason: 'the first look only writes down',
    );
    final r = compareLlegadas(
      before: {
        'a': ['Netflix'],
        'b': [],
      },
      now: {
        'a': ['Netflix', 'Max'],
        'b': ['Netflix'],
        'c': ['Max'],
      },
    );
    expect(r.arrived, [
      (id: 'a', service: 'Max'),
      (id: 'b', service: 'Netflix'),
    ]);
  });

  test('a title kept to see that comes to one of the services is told once; '
      'not more than twice a day', () async {
    var now = DateTime(2026, 12, 17, 10);
    final store = MemoryStore();
    final where = _Where();
    final phone = _Phone();
    await store.prefs.set('language', 'es');
    await store.prefs.set(
      'my_streamers',
      jsonEncode([
        {'id': 8, 'name': 'Netflix'},
      ]),
    );
    await store.movies.save(_kept(1, 'Duna'));
    await store.movies.save(_kept(2, 'Vista ya', status: MovieStatus.vista));
    final c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
        notificationServiceProvider.overrideWithValue(phone),
        movieSearchServiceProvider.overrideWithValue(where),
      ],
    );
    addTearDown(c.dispose);
    final watcher = c.listen(llegadasWatcherProvider, (_, _) {}).read();
    // As in the app, it looks a while after starting: what it listens to
    // has come by then.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await watcher.check();
    expect(phone.shown, isEmpty, reason: 'first look: written down only');

    where.on[1] = ['Netflix Standard with Ads'];
    where.on[2] = ['Netflix'];
    now = now.add(const Duration(hours: 2));
    await watcher.check();
    expect(phone.shown, isEmpty, reason: 'looked at less than 12h ago');

    now = now.add(const Duration(hours: 12));
    await watcher.check();
    final n = phone.shown.single;
    expect(n.title, 'Llegó a Netflix');
    expect(n.body, contains('Duna'));
    expect(n.route, '/pelicula/tmdb%3A1');
    expect(n.channel.id, 'llegadas');
    expect(n.mark, NoticeMark.sunny);

    now = now.add(const Duration(hours: 13));
    await watcher.check();
    expect(phone.shown, hasLength(1), reason: 'told once');

    // Another title there since before, and one whose answer didn't come:
    // the ones known already are not told as arrivals afterwards.
    where.failing.add(1);
    await store.movies.save(_kept(3, 'Tenet'));
    where.on[3] = ['Max'];
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    where.failing.clear();
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    expect(phone.shown, hasLength(1), reason: 'a failed look is no departure');

    // Nothing answers: looked at again as soon as it can.
    where.failing.addAll([1, 3]);
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    where.failing.clear();
    where.on[3] = ['Max', 'Netflix'];
    now = now.add(const Duration(minutes: 5));
    await watcher.check();
    expect(phone.shown, hasLength(2));
    expect(phone.shown.last.body, contains('Tenet'));

    // A service chosen now: what was on it already didn't arrive.
    await store.prefs.set(
      'my_streamers',
      jsonEncode([
        {'id': 8, 'name': 'Netflix'},
        {'id': 1899, 'name': 'Max'},
      ]),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    expect(phone.shown, hasLength(2), reason: 'it was on Max all along');
    where.on[1] = ['Netflix', 'Max'];
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    expect(phone.shown.last.title, 'Llegó a Max');

    // Looked at with the phone's clock ahead, then put right: it goes on.
    final right = now.add(const Duration(hours: 13));
    now = right.add(const Duration(days: 400));
    await watcher.check();
    now = right;
    where.on[2] = ['Max'];
    where.on[3] = ['Netflix'];
    await watcher.check();
    where.on[3] = ['Max', 'Netflix'];
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    expect(phone.shown, hasLength(4));

    // A service chosen now, and a title that doesn't answer in that look:
    // what was on it already isn't told the next time either.
    where.on[1] = ['Netflix', 'Max', 'Disney+'];
    await store.prefs.set(
      'my_streamers',
      jsonEncode([
        {'id': 8, 'name': 'Netflix'},
        {'id': 1899, 'name': 'Max'},
        {'id': 337, 'name': 'Disney+'},
      ]),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    where.failing.add(1);
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    where.failing.clear();
    now = now.add(const Duration(hours: 13));
    await watcher.check();
    expect(phone.shown, hasLength(4), reason: 'it was on Disney+ all along');
  });
}
