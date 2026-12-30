import 'dart:async';

import 'keep_a_while.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../navigation/hands_off.dart' show BigMoves;
import '../../data/remote/movie_search_service.dart';
import '../../data/repositories/movie_repositories.dart';
import '../../domain/entities/capsule.dart';
import '../../domain/logic/library_query.dart' show normalize;
import '../../domain/logic/search_intent.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/logic/priority.dart';
import '../../domain/sunny/movie_query.dart';
import '../../domain/sunny/people_search.dart';
import '../../domain/sunny/sun_map.dart';
import '../../domain/sunny/movie_result.dart';
import 'language_providers.dart';
import 'page_store_provider.dart';
import 'library_providers.dart'
    show clockProvider, databaseProvider, searchPause, todayProvider;
import 'search_providers.dart'
    show AsTypedNotifier, functionsClientProvider, noRetry;
import 'library_view_providers.dart' show FoldedNotifier, OrderNotifier;
import 'sky_providers.dart' show prefsRepositoryProvider;

/// Set at build time: --dart-define=TMDB_PROXY_URL=https://.../tmdb
const tmdbProxyUrl = String.fromEnvironment('TMDB_PROXY_URL');

final movieSearchServiceProvider = Provider<MovieSearchService>((ref) {
  if (tmdbProxyUrl.isNotEmpty) {
    // Titles and summaries in the language the app speaks.
    final lang =
        ref.watch(appLanguageProvider).code ??
        PlatformDispatcher.instance.locale.languageCode;
    final region = PlatformDispatcher.instance.locale.countryCode;
    return HttpMovieSearch(
      tmdbProxyUrl,
      lang: lang,
      region: region == null || region.length != 2 ? 'CL' : region,
      store: ref.watch(pageStoreProvider),
      client: ref.watch(functionsClientProvider),
    );
  }
  if (kDebugMode || kIsWeb) return const DemoMovieSearch();
  return const UnconfiguredMovieSearch();
});

/// SQLite on the phone; in memory on the web preview.
final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryMovieRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftMovieRepository(ref.watch(databaseProvider));
});

final moviesProvider = StreamProvider<List<Movie>>(
  (ref) => ref.watch(movieRepositoryProvider).watchAll(),
);

final movieProvider = StreamProvider.family<Movie?, String>(
  (ref, id) => ref.watch(movieRepositoryProvider).watch(id),
);

/// What the Controller has seen, round Sunny's sun.
final sunMapProvider = Provider<SunMap>(
  (ref) => SunMap.of(ref.watch(moviesProvider).value ?? const []),
);

final movieStatsProvider = Provider<MovieStats>(
  (ref) => MovieStats.of(ref.watch(moviesProvider).value ?? const []),
);

class MovieQueryNotifier extends Notifier<MovieQuery> {
  Timer? _typing;

  @override
  MovieQuery build() {
    ref.onDispose(() => _typing?.cancel());
    return const MovieQuery();
  }

  void setStatus(MovieStatus? status) => state = state.copyWith(status: status);

  /// Ticks [genre] on, or off if it was.
  void toggleGenre(String genre) => state = state.copyWith(
    genres: state.genres.contains(genre)
        ? ({...state.genres}..remove(genre))
        : {...state.genres, genre},
  );

  /// All of [genre] and nothing else in the way: from its orbit in the sky.
  void showGenre(String genre) {
    _typing?.cancel();
    state = MovieQuery(genres: {genre}, sort: state.sort);
  }

  /// Every filter off: the words in the field and the order stay.
  void clearFilters() =>
      state = MovieQuery(search: state.search, sort: state.sort);

  void setSeries(bool? series) => state = state.copyWith(series: series);

  /// The words in the library's field, once typing pauses
  /// ([searchPause]): not the whole library searched again on each letter
  /// of a word on its way. Cleared at once.
  void setSearch(String search) {
    _typing?.cancel();
    if (search.trim().isEmpty) {
      state = state.copyWith(search: search);
      return;
    }
    _typing = Timer(searchPause, () => state = state.copyWith(search: search));
  }

  void setAgain(bool again) => state = state.copyWith(again: again);
  void setSort(MovieSort sort) => state = state.copyWith(sort: sort);

  /// The sheet's "Limpiar": the filters and the order, not the status.
  void clearNarrowing() => state = state.cleared;

  /// Up to [minutes] long; the one that's on, tapped, is taken off.
  void toggleMaxMinutes(int minutes) => state = state.copyWith(
    maxMinutes: state.maxMinutes == minutes ? null : minutes,
  );

  /// From [era]; the one that's on, tapped, is taken off.
  void toggleEra(GameEra era) =>
      state = state.copyWith(era: state.era == era ? null : era);
}

final movieQueryProvider = NotifierProvider<MovieQueryNotifier, MovieQuery>(
  MovieQueryNotifier.new,
);

/// The genres in the cinema, and how many of its titles are series or
/// marked to be seen again: what the filters offer. Worked out when the
/// cinema changes, not again each time a filter or a letter does.
final movieKindsProvider =
    Provider<({Set<String> genres, Set<GameEra> eras, int series, int again})>((
      ref,
    ) {
      final all = ref.watch(moviesProvider).value ?? const <Movie>[];
      final genres = <String>{};
      final eras = <GameEra>{};
      var series = 0, again = 0;
      for (final m in all) {
        if (m.again) again++;
        genres.addAll(m.genres);
        for (final e in MovieQuery.eras) {
          if (e.holds(m.year, 9999)) eras.add(e);
        }
        if (m.isSeries) series++;
      }
      return (genres: genres, eras: eras, series: series, again: again);
    });

/// What Buscar lists: movies and series together, one kind, or people.
enum SearchKind {
  all,
  movies,
  series,
  people;

  /// For TMDB: null for both kinds.
  bool? get onlySeries => switch (this) {
    SearchKind.movies => false,
    SearchKind.series => true,
    _ => null,
  };
}

class MovieSearchKindNotifier extends Notifier<SearchKind> {
  @override
  SearchKind build() => SearchKind.all;
  void set(SearchKind kind) => state = kind;
}

final movieSearchKindProvider =
    NotifierProvider<MovieSearchKindNotifier, SearchKind>(
      MovieSearchKindNotifier.new,
    );

/// The words in the field, as typed (the screen's own).
class MovieSearchTextNotifier extends Notifier<String> {
  Timer? _pause;

  @override
  String build() {
    ref.onDispose(() => _pause?.cancel());
    return '';
  }

  /// Typed: searched once the fingers pause.
  void set(String value) {
    state = value;
    _pause?.cancel();
    final q = value.trim();
    final query = ref.read(movieSearchQueryProvider.notifier);
    // Too short to search: the screen goes back to browsing at once.
    if (q.length < 2) return query.set('');
    _pause = Timer(const Duration(milliseconds: 280), () => query.set(q));
  }

  /// Picked (a recent search): searched now.
  void setNow(String value) {
    _pause?.cancel();
    state = value;
    final q = value.trim();
    ref.read(movieSearchQueryProvider.notifier).set(q.length < 2 ? '' : q);
  }

  /// Words brought from elsewhere (another app, Biblioteca, the other
  /// ambiente): looked for among everything, with none of the filters left
  /// on here, which would hide what they name.
  void lookFor(String value) {
    ref.read(movieSearchKindProvider.notifier).set(SearchKind.all);
    ref.read(movieExploreGenreProvider.notifier).set(null);
    ref.read(movieFiltersProvider.notifier).clear();
    setNow(value);
  }
}

final movieSearchTextProvider =
    NotifierProvider<MovieSearchTextNotifier, String>(
      MovieSearchTextNotifier.new,
    );

/// What's searched: the text once typing pauses ('' while browsing).
class MovieSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String q) => state = q;
}

final movieSearchQueryProvider =
    NotifierProvider<MovieSearchQueryNotifier, String>(
      MovieSearchQueryNotifier.new,
    );

/// A genre picked in Explorar (with nothing typed).
class MovieExploreGenreNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? genre) => state = genre;
}

final movieExploreGenreProvider =
    NotifierProvider<MovieExploreGenreNotifier, String?>(
      MovieExploreGenreNotifier.new,
    );

/// Buscar's filters (era, order, rating, streaming service): they stay on
/// while the app is open.
class MovieFiltersNotifier extends Notifier<MovieFilters> {
  @override
  MovieFilters build() => const MovieFilters();
  void set(MovieFilters f) => state = f;
  void clear() => state = const MovieFilters();
}

final movieFiltersProvider =
    NotifierProvider<MovieFiltersNotifier, MovieFilters>(
      MovieFiltersNotifier.new,
    );

/// The streaming services in the app's country, for the Plataforma filter.
final movieStreamersProvider = FutureProvider<List<Streamer>>(
  (ref) => ref.watch(movieSearchServiceProvider).streamers(),
  retry: noRetry,
);

/// Which titles the grid lists: a search, a genre, this week's, or any of
/// those with filters.
typedef MovieFeed = ({
  String query,
  String? genre,
  bool? series,
  MovieFilters filters,
});

/// The genre picked, as it applies: a series genre TMDB lacks is left out.
final moviePickedGenreProvider = Provider<String?>((ref) {
  final kind = ref.watch(movieSearchKindProvider);
  final genre = ref.watch(movieExploreGenreProvider);
  return kind != SearchKind.series || MovieGenres.series.contains(genre)
      ? genre
      : null;
});

/// What the words searched describe ("series de comedia en Netflix"), if
/// they describe something instead of naming it. Not a genre TMDB lacks in
/// series: there'd be nothing to show, so the words are searched.
final movieIntentProvider = Provider<SearchIntent?>((ref) {
  final i = SearchIntent.forMovies(ref.watch(movieSearchQueryProvider));
  if (i == null) return null;
  final series = i.series ?? ref.watch(movieSearchKindProvider).onlySeries;
  final genre = i.genre;
  final lacks =
      series == true && genre != null && !MovieGenres.series.contains(genre);
  return lacks ? null : i;
});

/// Words that make no sense among films but do among games ("juegos de
/// navidad"): what they ask of Tsuki.
final movieIntentElsewhereProvider = Provider<SearchIntent?>((ref) {
  if (ref.watch(movieIntentProvider) != null) return null;
  final i = SearchIntent.forGames(ref.watch(movieSearchQueryProvider));
  return i != null && i.named ? i : null;
});

/// As Tsuki's `gameAsTypedProvider`.
final movieAsTypedProvider = NotifierProvider<AsTypedNotifier, String?>(
  AsTypedNotifier.new,
);

/// The services people name in a search, by TMDB's ids, for when the
/// country's own list hasn't come (or doesn't have it).
const _namedStreamers = [
  Streamer(id: 8, name: 'Netflix'),
  Streamer(id: 337, name: 'Disney Plus'),
  Streamer(id: 119, name: 'Prime Video'),
  Streamer(id: 1899, name: 'Max'),
  Streamer(id: 350, name: 'Apple TV'),
  Streamer(id: 283, name: 'Crunchyroll'),
  Streamer(id: 531, name: 'Paramount Plus'),
];

/// The service a search names, as it's known in the app's country.
final movieIntentStreamerProvider = Provider<Streamer?>((ref) {
  final name = ref.watch(movieIntentProvider)?.service;
  if (name == null) return null;
  final known = _namedStreamers.where((s) => s.name == name).firstOrNull;
  final here = ref.watch(movieStreamersProvider).value ?? const <Streamer>[];
  return here.where((s) => s.id == known?.id).firstOrNull ??
      // Another id in some countries (Prime Video).
      here.where((s) => _bareName(s.name) == _bareName(name)).firstOrNull ??
      known;
});

/// A service's name without its owner's: "Amazon Prime Video" is Prime
/// Video, "HBO Max" is Max.
String _bareName(String s) => s
    .toLowerCase()
    .replaceAll('+', ' plus')
    .replaceFirst(RegExp('^(amazon|hbo) '), '');

/// The filters on, with what [i] (and the [streamer] it names) adds.
MovieFilters movieFiltersOf(
  SearchIntent i,
  Streamer? streamer,
  MovieFilters on,
) => on.copyWith(
  era: i.era,
  festivity: i.festivity,
  sort: i.sort,
  streamers: streamer == null ? null : {streamer},
);

/// Words that describe become filters themselves ([movieIntentProvider]).
final movieFeedProvider = Provider<MovieFeed>((ref) {
  final q = ref.watch(movieSearchQueryProvider);
  final kind = ref.watch(movieSearchKindProvider);
  final genre = ref.watch(moviePickedGenreProvider);
  final filters = ref.watch(movieFiltersProvider);
  final intent = ref.watch(movieIntentProvider);
  if (intent != null &&
      intent.explores &&
      ref.watch(movieAsTypedProvider) != q) {
    final series = intent.series ?? kind.onlySeries;
    final picked = intent.genre ?? genre;
    return (
      query: '',
      genre: series != true || MovieGenres.series.contains(picked)
          ? picked
          : null,
      series: series,
      filters: movieFiltersOf(
        intent,
        ref.watch(movieIntentStreamerProvider),
        filters,
      ),
    );
  }
  return (query: q, genre: genre, series: kind.onlySeries, filters: filters);
});

extension MovieFeedRoute on MovieFeed {
  /// Words alone: a plain search; a genre alone: its most popular; neither:
  /// this week's. Anything else goes through the filters.
  bool get filtered => !filters.isEmpty || (query.isNotEmpty && genre != null);
}

/// A list that goes on, as far as it has been loaded.
class Paged<T> {
  const Paged({
    this.items = const [],
    this.page = 0,
    this.totalPages = 1,
    this.total,
    this.loading = false,
    this.error,
    this.corrected,
    this.people = const [],
  });

  final List<T> items;

  /// The words were mistyped: what was searched instead ("Hollow Knight"
  /// for "holow nite"), said over the results.
  final String? corrected;

  /// Who else goes by the words ([ResultPage.people]).
  final List<PersonResult> people;

  /// The last page that came (0: none yet).
  final int page;
  final int totalPages;

  /// How many there are in all, when it's known ([ResultPage.total]).
  final int? total;

  /// A page is on its way.
  final bool loading;

  /// The last page asked for failed.
  final Object? error;

  bool get started => page > 0;
  bool get hasMore => page < totalPages;

  /// Everything there is has come.
  bool get done => started && !hasMore;
}

/// Loads a list page by page: the first at once, the next on [more]. Rows
/// that show up again on a later page (popularity shifts) are left out.
abstract class PagedNotifier<T> extends Notifier<Paged<T>> {
  Future<ResultPage<T>> fetch(int page);
  Object keyOf(T item);

  /// Bumped on every (re)build: a page asked for before it is dropped.
  int _round = 0;

  @override
  Paged<T> build() {
    final round = ++_round;
    Future.microtask(() => _load(1, round));
    return const Paged(loading: true);
  }

  /// The next page, unless one is on its way or there are no more.
  void more() {
    final s = state;
    if (s.loading || !s.hasMore || !s.started) return;
    _load(s.page + 1, _round);
  }

  /// The first page asked again, with the list as it is until it comes (and
  /// as it is if it doesn't). Not for one already gone further down: it
  /// would move under the finger.
  Future<void> renew() async {
    if (state.page != 1 || state.loading) return;
    final round = _round, was = state;
    try {
      final p = await fetch(1);
      // Gone on meanwhile, or asked for anew.
      if (!ref.mounted || round != _round || !identical(state, was)) return;
      if (p.items.isEmpty) return;
      final seen = <Object>{};
      state = Paged(
        items: [
          for (final i in p.items)
            if (seen.add(keyOf(i))) i,
        ],
        page: 1,
        totalPages: p.totalPages,
        total: p.total,
        corrected: p.corrected,
        people: p.people,
      );
    } on Object {
      // Offline: what's shown stays.
    }
  }

  /// The failed page, again.
  void retry() {
    if (state.loading || state.error == null) return;
    _load(state.page + 1, _round);
  }

  Future<void> _load(int page, int round) async {
    bool gone() => !ref.mounted || round != _round;
    if (gone()) return;
    if (page > 1) {
      state = Paged(
        items: state.items,
        page: state.page,
        totalPages: state.totalPages,
        total: state.total,
        loading: true,
        corrected: state.corrected,
        people: state.people,
      );
    }
    try {
      final p = await fetch(page);
      // Its titles are built once the tab is in place, not on the way.
      if (BigMoves.on) await BigMoves.over();
      if (gone()) return;
      final seen = {for (final i in state.items) keyOf(i)};
      state = Paged(
        items: [
          ...state.items,
          for (final i in p.items)
            if (seen.add(keyOf(i))) i,
        ],
        page: page,
        // A page that brings nothing ends the list.
        totalPages: p.items.isEmpty ? page : p.totalPages,
        total: page == 1 ? p.total : state.total,
        corrected: page == 1 ? p.corrected : state.corrected,
        people: page == 1 ? p.people : state.people,
      );
    } on Object catch (e) {
      if (gone()) return;
      state = Paged(
        items: state.items,
        page: state.page,
        totalPages: state.totalPages,
        total: state.total,
        error: e,
        corrected: state.corrected,
        people: state.people,
      );
    }
  }
}

class MovieFeedNotifier extends PagedNotifier<MovieResult> {
  MovieFeedNotifier(this.feed);
  final MovieFeed feed;
  late MovieSearchService _service;

  @override
  Paged<MovieResult> build() {
    _service = ref.watch(movieSearchServiceProvider);
    // What Buscar shows before typing lives as long as the app: Android may
    // keep it for days.
    if (feed.query.isEmpty) {
      ref.listen(todayProvider, (_, _) => renew());
    }
    return super.build();
  }

  @override
  Future<ResultPage<MovieResult>> fetch(int page) {
    if (feed.filtered) {
      return _service.browse(
        feed.query,
        genre: feed.genre,
        series: feed.series,
        filters: feed.filters,
        page: page,
      );
    }
    if (feed.query.isNotEmpty) {
      return _service.search(feed.query, series: feed.series, page: page);
    }
    if (feed.genre case final g?) {
      return _service.discover(g, series: feed.series, page: page);
    }
    return _service.trending(series: feed.series, page: page);
  }

  @override
  Object keyOf(MovieResult r) => (r.id, r.isSeries);
}

final movieFeedPagesProvider = NotifierProvider.autoDispose
    .family<MovieFeedNotifier, Paged<MovieResult>, MovieFeed>(
      MovieFeedNotifier.new,
    );

class PeopleFeedNotifier extends PagedNotifier<PersonResult> {
  PeopleFeedNotifier(this.query);
  final String query;
  late MovieSearchService _service;

  @override
  Paged<PersonResult> build() {
    _service = ref.watch(movieSearchServiceProvider);
    return super.build();
  }

  @override
  Future<ResultPage<PersonResult>> fetch(int page) async {
    final first = await _service.people(query, page: page);
    final words = peopleRetryWords(query);
    if (page != 1 || words.isEmpty || peopleFound(query, first.items)) {
      return first;
    }
    // A name mistyped ("morgan freman"): each word alone, and whoever's
    // name is nearest what was typed first.
    final more = await Future.wait([
      for (final w in words)
        _service
            .people(w)
            .then((p) => p.items, onError: (Object _) => <PersonResult>[]),
    ]);
    return ResultPage(rankPeople(query, [first.items, ...more]));
  }

  @override
  Object keyOf(PersonResult p) => p.id;
}

/// The titles in Sunny's library, as [normalize] has them (and their
/// original titles), to tell which of someone's known titles are yours.
final libraryTitleKeysProvider = Provider<Set<String>>((ref) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  return {
    for (final m in movies) ...[
      normalize(m.title),
      if (m.originalTitle != null) normalize(m.originalTitle!),
    ],
  };
});

/// People by name ('' for the popular ones), page by page.
final peopleFeedProvider = NotifierProvider.autoDispose
    .family<PeopleFeedNotifier, Paged<PersonResult>, String>(
      PeopleFeedNotifier.new,
    );

/// Someone and their titles.
final personWorksProvider = FutureProvider.autoDispose
    .family<PersonWorks?, int>(
      (ref, id) => ref.watch(movieSearchServiceProvider).person(id),
      retry: noRetry,
    );

/// Where a title streams, for its poster's logos.
final movieStreamingProvider = FutureProvider.autoDispose
    .family<List<WatchProvider>, TitleRef>((ref, t) async {
      try {
        return await ref.watch(movieSearchServiceProvider).streaming(t);
      } on Object {
        // Not known now: no logos on its poster, asked again next time.
        return const [];
      }
    }, retry: noRetry);

/// A movie's length or a series' episodes, for the line under its poster
/// in Buscar.
final movieFactsProvider = FutureProvider.autoDispose
    .family<TitleFacts, TitleRef>(
      (ref, t) => ref.watch(movieSearchServiceProvider).facts(t),
      retry: noRetry,
    );

const _libraryViewKey = 'sunny_library_view';

final _libraryViewRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_libraryViewKey),
);

/// Sunny's library by shelves (each status its row of covers), or as one
/// grid of everything with the statuses as pills. Shelves unless changed.
final libraryShelvesProvider = Provider<bool>(
  (ref) => ref.watch(_libraryViewRawProvider).value != 'grid',
);

Future<void> setLibraryShelves(WidgetRef ref, bool on) => ref
    .read(prefsRepositoryProvider)
    .set(_libraryViewKey, on ? 'shelves' : 'grid');

const _libraryAllKey = 'sunny_library_all';

final _libraryAllRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_libraryAllKey),
);

/// Sunny's library all together as shelves of spines (or a grid of
/// posters). Posters unless changed.
final librarySpinesProvider = Provider<bool>(
  (ref) => ref.watch(_libraryAllRawProvider).value == 'spines',
);

Future<void> setLibrarySpines(WidgetRef ref, bool on) => ref
    .read(prefsRepositoryProvider)
    .set(_libraryAllKey, on ? 'spines' : 'posters');

const _sunnyGroupedKey = 'sunny_library_grouped';
const _sunnyFoldedKey = 'sunny_library_folded';

final _sunnyGroupedRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_sunnyGroupedKey),
);

/// All together, in one part per status (each one folding away). Off
/// unless chosen.
final sunnyGroupedProvider = Provider<bool>(
  (ref) => ref.watch(_sunnyGroupedRawProvider).value == 'on',
);

Future<void> setSunnyGrouped(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_sunnyGroupedKey, on ? 'on' : 'off');

/// The statuses folded away, by name: kept, so they open folded.
final sunnyFoldedProvider = NotifierProvider<FoldedNotifier, Set<String>>(
  () => FoldedNotifier(_sunnyFoldedKey),
);

/// Sunny: what's being watched, in the Controller's order.
final sunnyWatchingOrderProvider =
    NotifierProvider<OrderNotifier, List<String>>(
      () => OrderNotifier('sunny_watching_order'),
    );

/// What Inicio shows under "Viendo ahora": every movie and series being
/// watched, in the Controller's order, else the one touched last first.
final nowWatchingListProvider = Provider<List<Movie>>((ref) {
  final watching = [
    for (final m in ref.watch(moviesProvider).value ?? const <Movie>[])
      if (m.status == MovieStatus.viendo) m,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return prioritized(
    watching,
    ref.watch(sunnyWatchingOrderProvider),
    inScope: (_) => true,
    idOf: (m) => m.id,
  );
});

/// [movies] as the library lays them out under [query]: on its own order
/// (the most recent first), what's being watched goes in the Controller's
/// order, [watching].
List<Movie> movieLibraryOrder(
  MovieQuery query,
  List<Movie> movies,
  List<String> watching,
) {
  final out = query.apply(movies);
  if (query.sort != MovieSort.recientes) return out;
  return prioritized(
    out,
    watching,
    inScope: (m) => m.status == MovieStatus.viendo,
    idOf: (m) => m.id,
  );
}

const _hideOwnedKey = 'search_hide_owned';
const _logosKey = 'search_logos';

final _hideOwnedRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_hideOwnedKey),
);

final _logosRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_logosKey),
);

/// Buscar leaves out what's already in the library (a Perfil setting).
final searchHideOwnedProvider = Provider<bool>(
  (ref) => ref.watch(_hideOwnedRawProvider).value == 'on',
);

/// Posters in Buscar show where they stream (on unless turned off).
final searchLogosProvider = Provider<bool>(
  (ref) => ref.watch(_logosRawProvider).value != 'off',
);

Future<void> setSearchHideOwned(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_hideOwnedKey, on ? 'on' : 'off');

Future<void> setSearchLogos(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_logosKey, on ? 'on' : 'off');

const _recentKey = 'movie_recent';

/// The last searches that led somewhere, newest first (kept on the phone).
final movieRecentSearchesProvider = StreamProvider<List<String>>(
  (ref) => ref
      .watch(prefsRepositoryProvider)
      .watch(_recentKey)
      .map(
        (raw) =>
            raw == null || raw.isEmpty ? const <String>[] : raw.split('\n'),
      ),
);

/// Keeps [query] at the head of the recent searches (at most 8).
Future<void> rememberMovieSearch(WidgetRef ref, String query) async {
  final q = query.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (q.length < 2) return;
  final prefs = ref.read(prefsRepositoryProvider);
  final now = await prefs.watch(_recentKey).first;
  final list = [
    q,
    for (final r
        in (now == null || now.isEmpty ? const <String>[] : now.split('\n')))
      if (r.toLowerCase() != q.toLowerCase()) r,
  ].take(8);
  await prefs.set(_recentKey, list.join('\n'));
}

Future<void> forgetMovieSearches(WidgetRef ref) =>
    ref.read(prefsRepositoryProvider).set(_recentKey, '');

/// One movie's (or series') details from TMDB, and IMDb's rating.
final movieDetailsProvider = FutureProvider.autoDispose
    .family<MovieResult?, TitleRef>((ref, t) {
      keepAWhile(ref);
      return ref
          .watch(movieSearchServiceProvider)
          .movie(t.id, series: t.series);
    }, retry: noRetry);

/// One season of a series: its episodes, with their names.
final movieSeasonProvider = FutureProvider.autoDispose
    .family<List<EpisodeInfo>, ({int id, int season})>((ref, s) {
      keepAWhile(ref);
      return ref.watch(movieSearchServiceProvider).season(s.id, s.season);
    }, retry: noRetry);

final movieSimilarProvider = FutureProvider.autoDispose
    .family<List<MovieResult>, TitleRef>((ref, t) {
      keepAWhile(ref);
      return ref
          .watch(movieSearchServiceProvider)
          .similar(t.id, series: t.series);
    }, retry: noRetry);

/// A saga's movies, as they came out: every one of them shares the answer.
final movieSagaProvider = FutureProvider.autoDispose
    .family<List<MovieResult>, String>((ref, id) {
      keepAWhile(ref);
      return ref.watch(movieSearchServiceProvider).saga(id);
    }, retry: noRetry);

/// The library title a TMDB result is, if any: by TMDB id (a movie and a
/// series never mix), or by title and year for ones added by hand.
final ownedMovieProvider = Provider<Movie? Function(MovieResult)>((ref) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  final byTmdb = {
    for (final m in movies)
      if (m.tmdbId != null) m.id: m,
  };
  final byTitle = {
    for (final m in movies)
      if (m.tmdbId == null) '${m.isSeries}|${normalize(m.title)}|${m.year}': m,
  };
  return (r) =>
      byTmdb[Movie.idFor(r.id, series: r.isSeries)] ??
      byTitle['${r.isSeries}|${normalize(r.title)}|${r.year}'];
});

class MovieActions {
  MovieActions(this._ref);
  final Ref _ref;

  MovieRepository get _repo => _ref.read(movieRepositoryProvider);
  DateTime _now() => _ref.read(clockProvider)();

  /// One change at a time, each on the title as it's saved by then.
  Future<void> _queue = Future.value();

  Future<T> _inTurn<T>(Future<T> Function() edit) {
    final next = _queue.then((_) => edit());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// [change] applied to the title as it's saved right now, not as a
  /// screen last saw it: two fast "+1" make two episodes, and a status
  /// picked right after a rating doesn't take the rating back. Nothing if
  /// it's gone, or if nothing changes.
  Future<void> edit(String id, Movie Function(Movie current) change) =>
      _inTurn(() async {
        final current = await _repo.watch(id).first;
        if (current == null) return;
        final next = change(current);
        if (next != current) await _repo.save(next);
      });

  /// Adds [r] to the library as [status] (or moves it, if it's there), then
  /// fills in what TMDB's details know.
  Future<Movie> add(MovieResult r, MovieStatus status) async {
    final movie = await _inTurn(() async {
      final now = _now();
      final known = _ref.read(ownedMovieProvider)(r);
      // Kept a moment ago (a second touch before the library said so):
      // moved, not made anew.
      final owned =
          await _repo
              .watch(known?.id ?? Movie.idFor(r.id, series: r.isSeries))
              .first ??
          known;
      final movie = owned == null
          ? Movie.fromResult(r, status: status, now: now)
          : owned.withStatus(status, now);
      await _repo.save(movie);
      return movie;
    });
    unawaited(_enrich(movie));
    return movie;
  }

  Future<void> _enrich(Movie movie) async {
    final t = movie.ref;
    if (t == null) return;
    try {
      final d = await _ref
          .read(movieSearchServiceProvider)
          .movie(t.id, series: t.series);
      if (d == null) return;
      await edit(movie.id, (m) => m.enrichedWith(d, _now()) ?? m);
    } on Object {
      // Details are a bonus: the movie is already in the library.
    }
  }

  /// Fills in what [d] (TMDB's details) knows and [m] lacks.
  Future<void> fillIn(Movie m, MovieResult d) =>
      edit(m.id, (m) => m.enrichedWith(d, _now()) ?? m);

  /// The same for many titles (by id), kept together: the library says so
  /// once, not once for each, with every screen made again each time.
  Future<void> fillInAll(Map<String, MovieResult> details) => _inTurn(() async {
    final next = <Movie>[];
    for (final MapEntry(:key, value: d) in details.entries) {
      final current = await _repo.watch(key).first;
      final filled = current?.enrichedWith(d, _now());
      if (filled != null && filled != current) next.add(filled);
    }
    if (next.isNotEmpty) await _repo.saveAll(next);
  });

  Future<void> setStatus(Movie m, MovieStatus status) =>
      edit(m.id, (m) => m.withStatus(status, _now()));

  Future<void> rate(Movie m, double? stars) =>
      edit(m.id, (m) => m.copyWith(rating: stars, updatedAt: _now()));

  Future<void> review(Movie m, String? text) {
    final t = text?.trim();
    return edit(
      m.id,
      (m) => m.copyWith(
        review: t == null || t.isEmpty ? null : t,
        updatedAt: _now(),
      ),
    );
  }

  /// A series at [count] episodes seen ([at]: when, if not now).
  Future<void> setEpisodes(Movie m, int count, {DateTime? at}) =>
      edit(m.id, (m) => m.withEpisodesSeen(count, at ?? _now()));

  /// [by] episodes more (or fewer) than the series has seen as it's saved
  /// right now ([at]: when, if not now: a +1 tapped on the home-screen
  /// widget counts the day it was tapped). Says what it changed, for its
  /// undo; null if nothing.
  Future<({Movie before, Movie moved})?> stepEpisodes(
    String id,
    int by, {
    DateTime? at,
  }) async {
    ({Movie before, Movie moved})? step;
    await edit(id, (m) {
      final moved = m.withEpisodesSeen(m.episodesSeen + by, at ?? _now());
      if (moved != m) step = (before: m, moved: moved);
      return moved;
    });
    return step;
  }

  /// A series not in the library yet, started from its episode list: kept
  /// as Viendo, [count] episodes in (or Vista, if that's all of them).
  Future<Movie> startSeries(MovieResult r, int count) async {
    final (movie, isNew) = await _inTurn(() async {
      final now = _now();
      final known = _ref.read(ownedMovieProvider)(r);
      final owned =
          await _repo
              .watch(known?.id ?? Movie.idFor(r.id, series: r.isSeries))
              .first ??
          known;
      final base =
          owned ?? Movie.fromResult(r, status: MovieStatus.porVer, now: now);
      final movie = base.withEpisodesSeen(count, now);
      await _repo.save(movie);
      return (movie, owned == null);
    });
    if (isNew) unawaited(_enrich(movie));
    return movie;
  }

  /// One more viewing, today: what's seen is marked the day it's seen.
  Future<void> seenAgain(Movie m) => edit(m.id, (m) => m.seenAgain(_now()));

  /// Marks it to be seen once more, or takes the mark off.
  Future<void> wantAgain(Movie m, bool wanted) =>
      edit(m.id, (m) => m.wantedAgain(wanted, _now()));

  /// What's expected of it, sealed until it's seen; null lets it go.
  Future<void> keepCapsule(Movie m, Capsule? capsule) => edit(
    m.id,
    (m) => m.capsule == capsule
        ? m
        : m.copyWith(capsule: capsule, updatedAt: _now()),
  );

  /// What's said of the viewing on [at] (blank: nothing).
  Future<void> noteViewing(Movie m, DateTime at, String? text) =>
      edit(m.id, (m) => m.withViewingNote(at, text, _now()));

  Future<void> removeViewing(Movie m, DateTime at) =>
      edit(m.id, (m) => m.withoutViewing(at, _now()));

  /// The undo of [removeViewing].
  Future<void> putViewingBack(Movie m, DateTime at, String? note) =>
      edit(m.id, (m) => m.withViewingBack(at, note, _now()));

  Future<void> delete(Movie m) => _inTurn(() => _repo.delete(m.id));

  /// The undo of a step ([before] to [moved]): see [Movie.takenBack].
  Future<void> takeBack(Movie before, Movie moved) =>
      edit(before.id, (m) => m.takenBack(before, moved, _now()));

  /// Brings back a deleted movie (the undo of [delete]).
  Future<void> restore(Movie m) => _inTurn(() => _repo.save(m));
}

final movieActionsProvider = Provider<MovieActions>(MovieActions.new);
