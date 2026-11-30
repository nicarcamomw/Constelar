/// Genres and platforms to choose from while games are added by hand.
/// When IGDB arrives (Fase 2) its genres are mapped onto these names, so a
/// genre is always one of these: each will be a constellation in the sky.
abstract final class Catalog {
  static const genres = [
    'Acción',
    'Aventura',
    'RPG',
    'Metroidvania',
    'Soulslike',
    'Plataformas',
    'Shooter',
    'Terror',
    'Roguelike',
    'Estrategia',
    'Puzzle',
    'Lucha',
    'Carreras',
    'Deportes',
    'Simulación',
    'Mundo abierto',
    'Narrativo',
    'Sandbox',
    'Indie',
    'Multijugador',
  ];

  static const platforms = [
    'PC',
    'PlayStation 5',
    'PlayStation 4',
    'Xbox Series X',
    'Xbox Series S',
    'Xbox One',
    'Switch 2',
    'Switch',
    'Steam Deck',
    'Móvil',
    'Retro',
    'Otra',
  ];
}
