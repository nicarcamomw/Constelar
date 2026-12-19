import 'package:constelar/domain/logic/priority.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> run(List<String> items, List<String> order) => prioritized(
    items,
    order,
    inScope: (s) => s.startsWith('j'),
    idOf: (s) => s,
  );

  test('the ones in scope follow the order, in the places they held', () {
    expect(run(['j1', 'p1', 'j2', 'j3', 'p2'], ['j3', 'j1', 'j2']), [
      'j3',
      'p1',
      'j1',
      'j2',
      'p2',
    ]);
  });

  test('a new one goes first; one gone from scope is ignored', () {
    expect(run(['j1', 'j9', 'j2'], ['j2', 'j1', 'gone']), ['j9', 'j2', 'j1']);
  });

  test('no order, nothing moves', () {
    expect(run(['j2', 'j1'], []), ['j2', 'j1']);
  });
}
