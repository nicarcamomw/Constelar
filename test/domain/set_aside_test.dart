import 'package:constelar/domain/logic/set_aside.dart';
import 'package:flutter_test/flutter_test.dart';

AsideTitle _t(int id, {bool series = false}) =>
    AsideTitle(id: id, title: 'T$id', series: series);

void main() {
  test('kept and read back; what can\'t be read is nothing', () {
    final all = SetAside([_t(1), _t(2, series: true)]);
    final back = SetAside.parse(all.encode());
    expect(back.titles, all.titles);
    // TMDB counts films and series apart.
    expect(back.has(2, series: true), isTrue);
    expect(back.has(2), isFalse);
    for (final bad in [null, '', 'x', '{}', '[1, {"id": "a"}, {"id": 3}]']) {
      expect(SetAside.parse(bad).titles, isEmpty, reason: '$bad');
    }
  });

  test('the last one first, each once, and no more than fit', () {
    var all = SetAside();
    for (var i = 0; i < SetAside.most + 5; i++) {
      all = all.plus(_t(i));
    }
    expect(all.titles, hasLength(SetAside.most));
    expect(all.has(0), isFalse);
    expect(all.plus(_t(9)).titles.first.id, 9);
    expect(all.plus(_t(9)).titles, hasLength(SetAside.most));
    expect(all.minus(_t(9)).has(9), isFalse);
  });

  test('two phones: what either put aside, less what either brought back', () {
    final was = SetAside([_t(1), _t(2), _t(3)]);
    final mine = SetAside([_t(4), _t(2), _t(3)]);
    final theirs = SetAside([_t(5), _t(1), _t(2)]);
    expect({for (final t in mine.join(was, theirs).titles) t.id}, {2, 4, 5});
    // Never in the cloud yet: all of both.
    expect(mine.join(SetAside(), theirs).titles, hasLength(5));
  });
}
