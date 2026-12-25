import '../sunny/movie.dart';

/// What one feels like watching: narrows "¿Qué veo hoy?" by what's known of
/// each title, its genres and its length. A guess from those, not a promise.
enum Mood {
  /// Over soon: a film of an hour and a half, an episode of half an hour.
  short,

  /// Nothing heavy in it.
  light,

  /// A drama, with nothing to laugh or run from.
  tears,

  /// On the edge of the seat.
  tense,

  /// A film for a room full of people.
  friends,

  /// Far from here.
  elsewhere;

  static const maxFilm = 95;
  static const maxEpisode = 30;

  bool suits(Movie m) {
    bool any(Set<String> genres) => m.genres.any(genres.contains);
    return switch (this) {
      short =>
        m.runtime != null &&
            m.runtime! > 0 &&
            m.runtime! <= (m.isSeries ? maxEpisode : maxFilm),
      light =>
        any(const {'comedia', 'animacion', 'familia', 'musica'}) &&
            !any(const {
              'drama',
              'terror',
              'suspenso',
              'crimen',
              'belica',
              'historia',
            }),
      tears =>
        any(const {'drama'}) &&
            !any(const {
              'comedia',
              'accion',
              'terror',
              'suspenso',
              'crimen',
              'misterio',
            }),
      tense =>
        any(const {'terror', 'suspenso', 'misterio', 'crimen'}) &&
            !any(const {'comedia', 'familia'}),
      friends =>
        !m.isSeries &&
            any(const {'comedia', 'accion', 'aventura', 'terror'}) &&
            !any(const {'drama', 'documental'}),
      elsewhere => any(const {'fantasia', 'cienciaFiccion', 'aventura'}),
    };
  }

  /// The ones with something to offer among [movies].
  static List<Mood> among(Iterable<Movie> movies) => [
    for (final mood in values)
      if (movies.any(mood.suits)) mood,
  ];
}
