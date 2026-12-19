import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/domain/sunny/people_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const freeman = PersonResult(id: 1, name: 'Morgan Freeman');
  const colin = PersonResult(id: 2, name: 'Colin Morgan');
  const other = PersonResult(id: 3, name: 'Paul Freeman');

  test('a mistyped name is searched word by word', () {
    expect(peopleRetryWords('morgan freman'), ['morgan', 'freman']);
    expect(peopleRetryWords('morgan'), isEmpty);
    expect(peopleFound('morgan freman', const [colin]), isFalse);
    expect(peopleFound('morgan freman', const [freeman]), isTrue);
  });

  test('the nearest name goes first, once', () {
    final ranked = rankPeople('morgan freman', const [
      [colin, freeman],
      [other, freeman],
    ]);
    expect(ranked.first, freeman);
    expect(ranked.where((p) => p.id == 1), hasLength(1));
  });
}
