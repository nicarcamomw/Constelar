import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/adaptation_service.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie_result.dart';
import 'language_providers.dart';
import 'movie_providers.dart';
import 'page_store_provider.dart';
import 'search_providers.dart';

final adaptationServiceProvider = Provider<AdaptationService>((ref) {
  if (tmdbProxyUrl.isNotEmpty || igdbProxyUrl.isNotEmpty) {
    final lang =
        ref.watch(appLanguageProvider).code ??
        PlatformDispatcher.instance.locale.languageCode;
    return HttpAdaptations(
      tmdbUrl: tmdbProxyUrl,
      igdbUrl: igdbProxyUrl,
      lang: lang,
      store: ref.watch(pageStoreProvider),
      client: ref.watch(functionsClientProvider),
    );
  }
  if (kDebugMode || kIsWeb) return const DemoAdaptations();
  return const NoAdaptations();
});

/// The movies and series made from a game (by its IGDB id): asked with its
/// name and franchises once its details are in. Empty when there are none,
/// or when they can't be asked: it's an extra, never an error. Let go with its
/// ficha, so one that couldn't be asked is asked again the next time (what did
/// come, the service remembers).
final gameAdaptationsProvider = FutureProvider.autoDispose
    .family<List<MovieResult>, int>((ref, igdbId) async {
      final game = await ref.watch(gameDetailsProvider(igdbId).future);
      if (game == null) return const [];
      try {
        return await ref.watch(adaptationServiceProvider).adaptationsOf([
          game.name,
          ...game.franchises,
        ]);
      } on Object {
        return const [];
      }
    }, retry: noRetry);

/// The games a movie or series comes from: only asked when TMDB says it's
/// made from one. Let go with its ficha, as [gameAdaptationsProvider].
final movieOriginalsProvider = FutureProvider.autoDispose
    .family<List<GameResult>, TitleRef>((ref, t) async {
      final movie = await ref.watch(movieDetailsProvider(t).future);
      if (movie == null || !movie.basedOnGame) return const [];
      try {
        return await ref.watch(adaptationServiceProvider).originalsOf([
          movie.title,
          ?movie.originalTitle,
        ], year: movie.year);
      } on Object {
        return const [];
      }
    }, retry: noRetry);
