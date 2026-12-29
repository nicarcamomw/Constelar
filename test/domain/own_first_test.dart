import 'package:constelar/domain/logic/own_first.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const all = [
    ('Duna: Parte dos', 'Denis Villeneuve'),
    ('Las crónicas de Duna', 'Otro'),
    ('Hollow Knight', 'Team Cherry'),
    ('Duna', 'David Lynch'),
    ('La llegada', 'Denis Villeneuve'),
  ];
  List<String> of(String typed) => [
    for (final t in namedBy<(String, String)>(
      typed,
      all,
      names: (t) => [t.$1],
      makers: (t) => [t.$2],
    ))
      t.$1,
  ];

  test('the title itself, the ones that start so, the ones that say it', () {
    expect(of('duna'), ['Duna', 'Duna: Parte dos', 'Las crónicas de Duna']);
    expect(of('du'), ['Duna: Parte dos', 'Duna', 'Las crónicas de Duna']);
  });

  test('a typo finds it; a letter or nothing finds none', () {
    expect(of('holow nite'), ['Hollow Knight']);
    expect(of('d'), isEmpty);
    expect(of('  '), isEmpty);
    expect(of('zelda'), isEmpty);
  });

  test('who made it, from four letters', () {
    expect(of('villeneuve'), ['Duna: Parte dos', 'La llegada']);
    expect(of('vil'), isEmpty);
  });

  test('answers: its name or nearly, not whatever came along', () {
    expect(answers('duna', ['Dune', 'Duna']), isTrue);
    expect(answers('holow nite', ['Hollow Knight']), isTrue);
    expect(answers('nolan', ['Oppenheimer']), isFalse);
  });
}
