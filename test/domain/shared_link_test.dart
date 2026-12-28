import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/share/shared_link.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/presentation/navigation/share_inbox.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  (Ambiente?, String, String?) read(String text, {String? subject}) {
    final l = SharedLink.parse(text, subject: subject)!;
    return (l.ambiente, l.query, l.title);
  }

  test('a TMDB link opens its title', () {
    expect(
      read('https://www.themoviedb.org/movie/693134-dune-part-two?lang=es'),
      (Ambiente.sunny, '', 'tmdb:693134'),
    );
    expect(read('Mira esto https://www.themoviedb.org/tv/1399'), (
      Ambiente.sunny,
      '',
      'tv:1399',
    ));
  });

  test('a title with a % in its link', () {
    expect(read('https://www.igdb.com/games/100%25-orange-juice'), (
      Ambiente.tsuki,
      '100% orange juice',
      null,
    ));
    // Badly written, it's read all the same.
    expect(read('https://www.igdb.com/games/pok%E9mon-red').$1, Ambiente.tsuki);
  });

  test('streaming shares: the quoted title', () {
    expect(
      read(
        'Mira «Dune: Parte dos» en Netflix https://www.netflix.com/title/81',
      ),
      (Ambiente.sunny, 'Dune: Parte dos', null),
    );
    expect(
      read('Check out "The Boys" on Prime Video https://www.primevideo.com/x'),
      (Ambiente.sunny, 'The Boys', null),
    );
    expect(
      read("Watching 'Shōgun' on Disney+ https://www.disneyplus.com/series/a"),
      (Ambiente.sunny, 'Shōgun', null),
    );
  });

  test('the site and the year come off the title', () {
    expect(read('Dune (2021) - IMDb https://www.imdb.com/title/tt1160419/'), (
      Ambiente.sunny,
      'Dune',
      null,
    ));
    expect(
      read(
        'Mission: Impossible - Dead Reckoning – Letterboxd https://boxd.it/x',
      ),
      (Ambiente.sunny, 'Mission: Impossible - Dead Reckoning', null),
    );
    expect(
      read(
        'Save 40% on Hades on Steam https://store.steampowered.com/app/1145360/Hades/',
      ),
      (Ambiente.tsuki, 'Hades', null),
    );
    expect(
      read(
        "Baldur's Gate 3 | Download and Buy Today - Epic Games Store "
        'https://store.epicgames.com/es-ES/p/baldurs-gate-3',
      ),
      (Ambiente.tsuki, "Baldur's Gate 3", null),
    );
  });

  test('a game is not watched: "Watch Dogs" is its name', () {
    expect(
      read(
        'Save 80% on Watch Dogs: Legion on Steam '
        'https://store.steampowered.com/app/2239550/Watch_Dogs_Legion/',
      ),
      (Ambiente.tsuki, 'Watch Dogs: Legion', null),
    );
    expect(read('Check out Watch Dogs 2 on Steam'), (
      Ambiente.tsuki,
      'Watch Dogs 2',
      null,
    ));
    expect(read('Watch Dune on Netflix'), (Ambiente.sunny, 'Dune', null));
  });

  test('only a link: the title from its slug', () {
    expect(read('https://store.steampowered.com/app/1086940/Baldurs_Gate_3/'), (
      Ambiente.tsuki,
      'Baldurs Gate 3',
      null,
    ));
    expect(read('https://letterboxd.com/film/past-lives-2023/'), (
      Ambiente.sunny,
      'past lives',
      null,
    ));
    expect(read('https://www.gog.com/en/game/the_witcher_3_wild_hunt'), (
      Ambiente.tsuki,
      'the witcher 3 wild hunt',
      null,
    ));
    expect(
      read('https://www.nintendo.com/us/store/products/hollow-knight-switch/'),
      (Ambiente.tsuki, 'hollow knight', null),
    );
    expect(read('https://www.backloggd.com/games/outer-wilds/'), (
      Ambiente.tsuki,
      'outer wilds',
      null,
    ));
  });

  test('a link with only an id: the share subject, or nothing', () {
    expect(
      read(
        'https://www.imdb.com/title/tt0111161/',
        subject: 'The Shawshank Redemption (1994) - IMDb',
      ),
      (Ambiente.sunny, 'The Shawshank Redemption', null),
    );
    expect(SharedLink.parse('https://www.netflix.com/title/81234567'), isNull);
    expect(SharedLink.parse('   '), isNull);
  });

  test('a trailer: the title, wherever the app is', () {
    expect(
      read('Dune: Part Two | Official Trailer 3 https://youtu.be/U2Qp5pL3ovA'),
      (null, 'Dune: Part Two', null),
    );
    expect(
      read('Elden Ring Nightreign - Official Trailer https://youtu.be/x'),
      (null, 'Elden Ring Nightreign', null),
    );
    expect(read('Interstellar'), (null, 'Interstellar', null));
  });

  test(
    'the share moves to its ambiente and leaves the words searched',
    () async {
      final c = ProviderContainer(
        overrides: [
          prefsRepositoryProvider.overrideWithValue(MemoryPrefsRepository()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(ambienteProvider, (_, _) {});
      await c.read(storedAmbienteProvider.future);

      var route = await ShareInbox.prepare(
        c,
        SharedLink.parse('https://letterboxd.com/film/past-lives-2023/')!,
      );
      await pumpEventQueue();
      expect(route, '/buscar');
      expect(c.read(ambienteProvider), Ambiente.sunny);
      expect(c.read(movieSearchQueryProvider), 'past lives');

      route = await ShareInbox.prepare(c, SharedLink.parse('Hades on Steam')!);
      await pumpEventQueue();
      expect(c.read(ambienteProvider), Ambiente.tsuki);
      expect(c.read(searchTextProvider), 'Hades');

      route = await ShareInbox.prepare(
        c,
        SharedLink.parse('https://www.themoviedb.org/tv/1399')!,
      );
      expect(route, '/pelicula/tv:1399');
    },
  );

  test('what is shared is looked for without the filters left on', () async {
    final c = ProviderContainer(
      overrides: [
        prefsRepositoryProvider.overrideWithValue(MemoryPrefsRepository()),
      ],
    );
    addTearDown(c.dispose);
    c.listen(ambienteProvider, (_, _) {});
    await c.read(storedAmbienteProvider.future);
    // Left by Explorar's "Ver todo", or by hand.
    c.read(movieSearchKindProvider.notifier).set(SearchKind.people);
    c.read(movieExploreGenreProvider.notifier).set('terror');
    c
        .read(movieFiltersProvider.notifier)
        .set(const MovieFilters(era: GameEra.y1990s));
    c
        .read(gameFiltersProvider.notifier)
        .set(const GameFilters(era: GameEra.y1990s));

    await ShareInbox.prepare(
      c,
      SharedLink.parse('https://letterboxd.com/film/past-lives-2023/')!,
    );
    expect(c.read(movieSearchTextProvider), 'past lives');
    expect(c.read(movieSearchKindProvider), SearchKind.all);
    expect(c.read(movieExploreGenreProvider), isNull);
    expect(c.read(movieFiltersProvider).isEmpty, isTrue);

    await ShareInbox.prepare(c, SharedLink.parse('Hades on Steam')!);
    expect(c.read(searchTextProvider), 'Hades');
    expect(c.read(gameFiltersProvider).isEmpty, isTrue);
  });
}
