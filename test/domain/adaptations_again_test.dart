import 'dart:async';

import 'package:constelar/data/remote/adaptation_service.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/state/adaptation_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// No connection the first time it's asked; there is one after.
class _Shaky extends DemoAdaptations {
  var asked = 0;

  Future<List<T>> _second<T>(List<T> list) async {
    if (++asked == 1) throw TimeoutException('no connection');
    return list;
  }

  @override
  Future<List<MovieResult>> adaptationsOf(List<String> names) =>
      _second(DemoAdaptations.movies);

  @override
  Future<List<GameResult>> originalsOf(List<String> names, {int? year}) =>
      _second(DemoAdaptations.games);
}

/// What joins a game and its movies, missed for want of a connection, is
/// there the next time its ficha opens.
void main() {
  /// Opens a ficha that shows [bridge], reads it and leaves.
  Future<int> visit<T>(
    ProviderContainer c,
    FutureProvider<List<T>> bridge,
  ) async {
    final open = c.listen(bridge, (_, _) {});
    final list = await c.read(bridge.future);
    open.close();
    await pumpEventQueue();
    return list.length;
  }

  test('a game\'s movies are asked for again', () async {
    final c = ProviderContainer.test(
      overrides: [
        adaptationServiceProvider.overrideWithValue(_Shaky()),
        gameDetailsProvider(1).overrideWith((_) => DemoAdaptations.games.first),
      ],
    );
    expect(await visit(c, gameAdaptationsProvider(1)), 0);
    expect(await visit(c, gameAdaptationsProvider(1)), 2);
  });

  test('and a movie\'s games', () async {
    const ref = (id: 1576, series: false);
    final c = ProviderContainer.test(
      overrides: [
        adaptationServiceProvider.overrideWithValue(_Shaky()),
        movieDetailsProvider(ref)
            .overrideWith((_) => DemoAdaptations.movies.first),
      ],
    );
    expect(await visit(c, movieOriginalsProvider(ref)), 0);
    expect(await visit(c, movieOriginalsProvider(ref)), 1);
  });
}
