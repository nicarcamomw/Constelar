import 'package:constelar/domain/entities/capsule.dart';
import 'package:constelar/presentation/state/capsule_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 12, 26, 18, 30, 5, 123, 456);

  test('sealed trimmed and cut whole letters at a time, or not at all', () {
    expect(Capsule.seal(null, at), isNull);
    expect(Capsule.seal('  \n', at), isNull);
    expect(Capsule.seal(' hola ', at)!.text, 'hola');
    expect(Capsule.seal('🌙' * 900, at)!.text.runes.length, Capsule.maxText);
  });

  test('it reads back the same; anything else is none', () {
    final c = Capsule.seal('Que me haga llorar', at)!;
    expect(Capsule.of(c.toMap()), c);
    for (final raw in [
      null,
      'x',
      3,
      <String, Object?>{},
      {'text': 'x'},
    ]) {
      expect(Capsule.of(raw), isNull);
    }
  });

  test('news only when a closed one opens', () {
    KeptCapsule kept({required bool open}) => (
      title: 'Hades',
      capsule: Capsule.seal('x', at)!,
      open: open,
      sunny: false,
    );
    final closed = {'h': kept(open: false)}, open = {'h': kept(open: true)};
    expect(justOpened(closed, open).single.title, 'Hades');
    expect(justOpened(open, open), isEmpty);
    expect(justOpened(open, closed), isEmpty);
    expect(justOpened(null, open), isEmpty, reason: 'the library landing');
    expect(justOpened(const {}, open), isEmpty, reason: 'put back');
  });
}
