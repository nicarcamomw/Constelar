import 'package:constelar/domain/logic/rating.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a note is kept in halves, 0.5..5', () {
    expect(Rating.of(3.5), 3.5);
    expect(Rating.of(3.74), 3.5);
    expect(Rating.of(3.76), 4);
    expect(Rating.of(4), 4);
    expect(Rating.of(0.2), 0.5);
    expect(Rating.of(9), 5);
    expect(Rating.of(0), isNull);
    expect(Rating.of(null), isNull);
  });

  test('written as the language writes it', () {
    expect(Rating.format(4), '4');
    expect(Rating.format(3.5), '3.5');
    expect(Rating.format(3.5, decimal: ','), '3,5');
  });
}
