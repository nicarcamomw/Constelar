import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/usurpadores/casa.dart';
import 'package:constelar/domain/usurpadores/requirement.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:constelar/l10n/l10n.dart';

final t0 = DateTime(2026, 11, 1);

Game world(
  String title,
  GameStatus status, {
  double hours = 0,
  List<String> genres = const [],
}) => Game(
  id: title,
  title: title,
  status: status,
  hours: hours,
  genres: genres,
  addedAt: t0,
  updatedAt: t0,
);

void main() {
  final p = ControllerProgress(
    seron: 2500,
    games: [
      world(
        'Hollow Knight',
        GameStatus.completo,
        hours: 60.7,
        genres: ['Metroidvania', 'Indie'],
      ),
      world(
        'Celeste',
        GameStatus.terminado,
        hours: 12,
        genres: ['Plataformas', 'Indie'],
      ),
      world('Hades', GameStatus.jugando, hours: 30, genres: ['Roguelike']),
      world('Death Stranding', GameStatus.abandonado, hours: 9),
    ],
  );

  test('each kind measures its own thing', () {
    expect(const Requirement.seron(3000).current(p), 2500);
    expect(const Requirement.estrellas(3).current(p), 2);
    expect(const Requirement.completos(1).current(p), 1);
    expect(
      const Requirement.genero('indie', 2).current(p),
      2,
      reason: 'genres match without case',
    );
    expect(
      const Requirement.genero('Roguelike', 1).current(p),
      0,
      reason: 'only stars count',
    );
    expect(const Requirement.horas(100).current(p), 111);
    expect(const Requirement.horasEnUno(50).current(p), 60);
  });

  test('met, progress and labels', () {
    expect(const Requirement.completos(1).isMet(p), isTrue);
    expect(const Requirement.seron(3000).isMet(p), isFalse);
    expect(const Requirement.seron(5000).progress(p), 0.5);
    expect(const Requirement.horas(10).progress(p), 1, reason: 'never above 1');
    final es = lookupAppLocalizations(const Locale('es'));
    expect(
      es.requirement(const Requirement.completos(1)),
      'Saca el 100\u00a0% de un mundo',
    );
    expect(
      es.requirement(const Requirement.genero('Terror', 3)),
      'Termina 3 mundos de Terror',
    );
    expect(
      lookupAppLocalizations(const Locale('en'))
          .requirement(const Requirement.genero('Terror', 3)),
      'Finish 3 Horror worlds',
    );
  });

  test('a Usurpador asks for all of its requirements at once', () {
    const celes = UsurpadorCatalog.celes;
    expect(celes.isEarnable(p), isFalse, reason: '2500 of 8000 Seron');
    expect(celes.progress(p), closeTo((2500 / 8000 + 1) / 2, 1e-9));
    final enough = ControllerProgress(seron: 8000, games: p.games);
    expect(celes.isEarnable(enough), isTrue);
    final noFull = ControllerProgress(
      seron: 9000,
      games: [world('Celeste', GameStatus.terminado)],
    );
    expect(celes.isEarnable(noFull), isFalse, reason: 'needs a world at 100 %');
  });

  test('every Usurpador asks for something', () {
    for (final u in UsurpadorCatalog.all) {
      expect(u.requirements, isNotEmpty, reason: u.id);
      expect(u.requirements.every((r) => r.target > 0), isTrue, reason: u.id);
    }
  });

  test('those of Sunny ask only for Solen and what is watched; those of Tsuki, only for games', () {
    for (final u in UsurpadorCatalog.all) {
      for (final r in u.requirements) {
        expect(r.kind.isSunny, u.casa == Casa.sunny, reason: u.id);
      }
      expect(
        u.requirements.where((r) => r.kind.isEnergy),
        hasLength(1),
        reason: u.id,
      );
    }
  });

  test('what is watched counts once seen to the end; hours, as they go', () {
    Movie work(
      String title,
      MovieStatus status, {
      bool series = false,
      int seen = 0,
      List<String> genres = const [],
    }) => Movie(
      id: title,
      title: title,
      status: status,
      isSeries: series,
      episodesSeen: seen,
      runtime: 60,
      genres: genres,
      viewings: [if (status.isSeen) t0],
      addedAt: t0,
      updatedAt: t0,
    );
    final p = ControllerProgress(
      seron: 0,
      games: const [],
      solen: 900,
      movies: [
        work('Alien', MovieStatus.vista, genres: ['terror', 'cienciaFiccion']),
        work('It', MovieStatus.porVer, genres: ['terror']),
        work('Dark', MovieStatus.vista, series: true, seen: 26),
        work('Lost', MovieStatus.viendo, series: true, seen: 10),
      ],
    );
    expect(const Requirement.solen(500).current(p), 900);
    expect(const Requirement.vistas(5).current(p), 2);
    expect(const Requirement.series(5).current(p), 1);
    expect(const Requirement.generoVisto('terror', 4).current(p), 1);
    expect(const Requirement.horasVistas(40).current(p), 37);
    expect(UsurpadorCatalog.akane.isEarnable(p), isTrue);
    expect(UsurpadorCatalog.aresX.isEarnable(p), isTrue);
    expect(UsurpadorCatalog.ragnar.isEarnable(p), isFalse);
    final es = lookupAppLocalizations(const Locale('es'));
    expect(
      es.requirement(const Requirement.generoVisto('terror', 4)),
      'Mira 4 películas o series de Terror',
    );
  });
}
