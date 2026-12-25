import 'package:constelar/domain/logic/mood.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:flutter_test/flutter_test.dart';

Movie _m(List<String> genres, {int? runtime, bool series = false}) => Movie(
  id: '$genres$runtime',
  title: 't',
  status: MovieStatus.porVer,
  genres: genres,
  runtime: runtime,
  isSeries: series,
  addedAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  Set<Mood> moods(Movie m) => {
    for (final x in Mood.values)
      if (x.suits(m)) x,
  };

  test('each title in the moods it fits', () {
    // Airplane!, Coco, Manchester by the Sea, Se7en, Arrival.
    expect(moods(_m(['comedia'], runtime: 88)), {
      Mood.short,
      Mood.light,
      Mood.friends,
    });
    expect(moods(_m(['animacion', 'familia', 'fantasia'], runtime: 105)), {
      Mood.light,
      Mood.elsewhere,
    });
    expect(moods(_m(['drama'], runtime: 137)), {Mood.tears});
    expect(moods(_m(['crimen', 'misterio', 'suspenso'], runtime: 127)), {
      Mood.tense,
    });
    expect(moods(_m(['drama', 'cienciaFiccion'], runtime: 116)), {
      Mood.tears,
      Mood.elsewhere,
    });
  });

  test('short is by the episode for a series; unknown is never short', () {
    expect(Mood.short.suits(_m([], runtime: 30, series: true)), isTrue);
    expect(Mood.short.suits(_m([], runtime: 50, series: true)), isFalse);
    expect(Mood.short.suits(_m([], runtime: 95)), isTrue);
    expect(Mood.short.suits(_m([], runtime: 96)), isFalse);
    expect(Mood.short.suits(_m([])), isFalse);
    expect(Mood.short.suits(_m([], runtime: 0)), isFalse);
    // A series isn't for one evening with friends.
    expect(Mood.friends.suits(_m(['comedia'], series: true)), isFalse);
  });

  test('only the moods with something to offer', () {
    expect(Mood.among([]), isEmpty);
    expect(Mood.among([_m(const [])]), isEmpty);
    expect(
      Mood.among([
        _m(['drama']),
        _m(['terror']),
      ]),
      [Mood.tears, Mood.tense, Mood.friends],
    );
    // Every one of them can be reached with the genres there are.
    expect(
      Mood.among([
        for (final g in MovieGenres.all) _m([g], runtime: 90),
      ]),
      Mood.values,
    );
  });
}
