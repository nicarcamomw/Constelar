import 'package:constelar/domain/logic/spoilers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('episodes after the next to see are veiled', () {
    expect(Spoilers.episodeHidden(at: 1, seen: 0), isFalse);
    expect(Spoilers.episodeHidden(at: 2, seen: 0), isTrue);
    expect(Spoilers.episodeHidden(at: 5, seen: 5), isFalse);
    expect(Spoilers.episodeHidden(at: 6, seen: 5), isFalse);
    expect(Spoilers.episodeHidden(at: 7, seen: 5), isTrue);
    expect(Spoilers.episodeHidden(at: 2, seen: 1), isFalse);
    expect(Spoilers.episodeHidden(at: 3, seen: 1), isTrue);
  });

  test('a summary that tells the ending; a premise that doesn\'t', () {
    expect(
      Spoilers.summaryTells(
        'Al final, Kambei resulta ser el traidor que buscaban.',
      ),
      isTrue,
    );
    expect(
      Spoilers.summaryTells('It turns out the captain was the killer.'),
      isTrue,
    );
    expect(Spoilers.summaryTells('物語の結末で、彼の正体が明かされる。'), isTrue);
    // A death in the premise is what the story starts from.
    expect(
      Spoilers.summaryTells(
        'Tras la muerte de su esposa, un hombre recorre Japón.',
      ),
      isFalse,
    );
    expect(
      Spoilers.summaryTells('After his father dies, Simba flees the kingdom.'),
      isFalse,
    );
    expect(Spoilers.summaryTells(null), isFalse);
  });

  test('an episode title that gives it away', () {
    expect(Spoilers.titleTells('La muerte de Ned'), isTrue);
    expect(Spoilers.titleTells('Adiós a Yabushige'), isTrue);
    expect(Spoilers.titleTells('The Wedding'), isTrue);
    expect(Spoilers.titleTells('Who Killed Laura?'), isTrue);
    expect(Spoilers.titleTells('父の死'), isTrue);
    expect(Spoilers.titleTells('Anjin'), isFalse);
    expect(Spoilers.titleTells('The Kingsroad'), isFalse);
    expect(Spoilers.titleTells('Episodio 3'), isFalse);
  });
}
