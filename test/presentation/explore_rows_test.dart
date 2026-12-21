import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '"Porque te gustó" starts from the best rated, the latest among equals',
    () {
      final items = [
        (name: 'a', rating: 4.0, at: DateTime(2026, 1, 1)),
        (name: 'b', rating: 5.0, at: DateTime(2026, 1, 2)),
        (name: 'c', rating: 5.0, at: DateTime(2026, 3, 1)),
        (name: 'd', rating: null, at: DateTime(2026, 6, 1)),
      ];
      expect(bestLiked(items, (x) => x.rating, (x) => x.at)?.name, 'c');
    },
  );

  test('nothing under four stars starts one', () {
    final items = [(rating: 3.5, at: DateTime(2026))];
    expect(bestLiked(items, (x) => x.rating, (x) => x.at), isNull);
  });

  test('the genre most share, if at least three do', () {
    expect(
      topGenre([
        ['rpg', 'accion'],
        ['rpg'],
        ['accion'],
        ['rpg'],
      ], (g) => g),
      'rpg',
    );
    expect(
      topGenre([
        ['rpg'],
        ['rpg'],
      ], (g) => g),
      isNull,
    );
  });
}
