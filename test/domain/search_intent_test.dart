import 'package:constelar/domain/catalog/catalog.dart';
import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/logic/festivity.dart';
import 'package:constelar/domain/logic/search_intent.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final games = SearchIntent.forGames, movies = SearchIntent.forMovies;

  test('phrases that describe are read, in the three languages', () {
    for (final q in [
      'películas de navidad',
      'Pelis navideñas',
      'christmas movies',
      'クリスマスの映画',
    ]) {
      final i = movies(q)!;
      expect(i.festivity, Festivity.christmas, reason: q);
      expect(i.series, isFalse, reason: q);
      expect(i.explores, isTrue, reason: q);
    }
    final i = games('los mejores juegos de terror de los 90 para PC')!;
    expect(i.genre, 'Terror');
    expect(i.era, GameEra.y1990s);
    expect(i.sort, GameSort.rating);
    expect(i.families, {PlatformFamily.pc});
    expect(i.explores, isTrue);
    expect(games('ホラーゲーム')!.genre, 'Terror');
    expect(games('juegos para switch y pc')!.families, {
      PlatformFamily.nintendo,
      PlatformFamily.pc,
    });
    final s = movies('series de comedia en Netflix')!;
    expect((s.series, s.genre, s.service), (true, 'comedia', 'Netflix'));
    expect(movies("90's action movies")!.era, GameEra.y1990s);
    expect(movies('sci-fi series')!.genre, 'cienciaFiccion');
    expect(movies('pelis de Disney+')!.service, 'Disney Plus');
    expect(games('juegos de San Valentín')!.festivity, Festivity.valentine);
    expect(movies('pelis para año nuevo')!.festivity, Festivity.newYear);
  });

  test('a genre is read however it is said', () {
    for (final q in ['películas de historia', 'history movies']) {
      expect(movies(q)?.genre, 'historia', reason: q);
    }
    expect(movies('cine bélico')?.genre, 'belica');
    expect(movies('series policiacas')?.genre, 'crimen');
    expect(movies('serie cómica')?.genre, 'comedia');
  });

  test('mistyped, what says it describes is still read', () {
    expect(movies('peliculas de teror')?.genre, 'terror');
    expect(movies('peliclas de comdia')?.genre, 'comedia');
    expect(movies('series de ciencia ficsion')?.genre, 'cienciaFiccion');
    expect(movies('pelis de animasion en netflix')?.service, 'Netflix');
    expect(movies('pelis navidenias')?.festivity, Festivity.christmas);
    expect(games('juegos de estratejia')?.genre, 'Estrategia');
    expect(games('juegos de carrreras')?.genre, 'Carreras');
    // Anime is animation, by whatever name.
    for (final q in ['series de anime', 'caricaturas de los 90']) {
      expect(movies(q)?.genre, 'animacion', reason: q);
    }
    // Names, a letter or two from one of the words.
    for (final q in ['Juego de tronos', 'Game of Thrones', 'Terra', 'Tenor']) {
      expect(movies(q), isNull, reason: q);
      expect(games(q), isNull, reason: q);
    }
    for (final q in ['Los guardianes de', 'Horrible Bosses', 'Dramma']) {
      expect(movies(q), isNull, reason: q);
    }
    for (final q in ['The Movie Critic', 'Show Dogs', 'Scary Movie 3']) {
      expect(movies(q), isNull, reason: q);
    }
    for (final q in ['War Game', 'Game Dev Tycoon', 'The Quarry']) {
      expect(games(q), isNull, reason: q);
    }
  });

  test('names stay names', () {
    for (final q in [
      '',
      'a',
      'Hollow Knight',
      'Horizon Zero Dawn',
      'Action Man',
      'Last Christmas',
      'Christmas with the Kranks',
      'Halloween Kills',
      'The Nightmare Before Christmas',
      'Nintendo Switch Sports',
      'Indie Game: The Movie',
      'New Super Mario Bros',
    ]) {
      expect(games(q), isNull, reason: q);
      expect(movies(q), isNull, reason: q);
    }
    for (final q in [
      'Scary Movie',
      'American Horror Story',
      'Family Guy',
      'Romancing the Stone',
      'War Horse',
      'Blue Valentine',
      '1917',
      'Mad Max',
    ]) {
      expect(movies(q), isNull, reason: q);
    }
    expect(movies('Una historia de Navidad'), isNull);
    // Nothing in particular.
    expect(games('juegos'), isNull);
    expect(games('los mejores juegos'), isNull);
    // More than one filter can say.
    expect(games('juegos de terror y carreras'), isNull);
  });

  test('a word that may be a title is searched, and only offered', () {
    for (final q in ['Halloween', 'terror', 'drama', 'Netflix', 'the 90s']) {
      final i = movies(q);
      expect(i, isNotNull, reason: q);
      expect(i!.explores, isFalse, reason: q);
    }
    expect(games('mundo abierto')!.explores, isFalse);
    // Nobody calls a title just that.
    expect(movies('navidad')!.explores, isTrue);
    // With what's looked for, it's no longer a doubt.
    expect(movies('películas de halloween')!.explores, isTrue);
  });

  test('every genre it gives is one the filters have', () {
    for (final q in [
      'accion', 'aventura', 'rpg', 'metroidvania', 'soulslike', //
      'plataformas', 'shooter', 'terror', 'roguelike', 'estrategia', 'puzzle',
      'lucha', 'carreras', 'deportes', 'simulacion', 'mundo abierto',
      'narrativa', 'sandbox', 'indie', 'multijugador',
    ]) {
      expect(Catalog.genres, contains(games(q)?.genre), reason: q);
    }
    for (final q in [
      'accion', 'aventura', 'animacion', 'comedia', 'crimen', 'documental', //
      'drama', 'familia', 'fantasia', 'historicas', 'terror', 'musicales',
      'misterio', 'romance', 'ciencia ficcion', 'suspenso', 'guerra', 'western',
    ]) {
      expect(MovieGenres.all, contains(movies(q)?.genre), reason: q);
    }
  });
}
