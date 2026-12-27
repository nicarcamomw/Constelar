import 'package:constelar/domain/lore/read_chapters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('read in turn it is a count; out of turn, the skipped ones stay', () {
    var r = const ReadChapters().add(0).add(1);
    expect(r.encode(), '2');
    r = r.add(4);
    expect(r.encode(), '2+4');
    expect(
      [for (var i = 0; i < 6; i++) r.has(i)],
      [
        true, true, false, false, true, false, //
      ],
    );
    // The gap filled, it is one stretch again.
    expect(r.add(3).add(2).encode(), '5');
    expect(r.add(4).encode(), '2+4');
  });

  test('comes back from what was kept, the first way too, and joins', () {
    expect(ReadChapters.parse('3').upTo, 3);
    expect(ReadChapters.parse(null).isEmpty, isTrue);
    expect(ReadChapters.parse('what+x,-1').isEmpty, isTrue);
    expect(ReadChapters.parse('2+7,4').encode(), '2+4,7');
    final both = ReadChapters.parse('2+4').join(ReadChapters.parse('4+9'));
    expect(both.encode(), '5+9');
  });
}
