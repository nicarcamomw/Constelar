import 'package:constelar/domain/logic/library_query.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_query.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalize: lowercase, trimmed, without accents', () {
    expect(normalize('  Pokémon  '), 'pokemon');
    expect(normalize('ÁRBOL Niño Ça'), 'arbol nino ca');
    expect(normalize('Interstellar'), 'interstellar');
    expect(normalize(''), '');
    // Asked again, the same answer.
    expect(normalize('Pokémon'), normalize('Pokémon'));
    // Other letters stay as they are.
    expect(normalize('千と千尋の神隠し'), '千と千尋の神隠し');
  });

  test('a big library sorts by title right, accents and all', () {
    final now = DateTime(2026);
    final titles = ['Él', 'abc', 'Amélie', 'zeta', 'Ánima', 'beta'];
    final movies = [
      for (var i = 0; i < 1500; i++)
        Movie(
          id: 'm$i',
          title: '${titles[i % titles.length]} $i',
          status: MovieStatus.vista,
          addedAt: now,
          updatedAt: now,
        ),
    ];
    final sorted = const MovieQuery(sort: MovieSort.titulo).apply(movies);
    for (var i = 1; i < sorted.length; i++) {
      expect(
        normalize(sorted[i - 1].title).compareTo(normalize(sorted[i].title)),
        lessThanOrEqualTo(0),
      );
    }
    expect(sorted.first.title, startsWith('abc'));
  });
}
