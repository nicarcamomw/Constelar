import 'dart:typed_data';

import 'package:constelar/core/theme/picture_tone.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _of(Map<Color, int> pixels) => Uint8List.fromList([
  for (final MapEntry(key: c, value: n) in pixels.entries)
    for (var i = 0; i < n; i++) ...[
      (c.r * 255).round(),
      (c.g * 255).round(),
      (c.b * 255).round(),
      255,
    ],
]);

double _hue(Color? c) => HSLColor.fromColor(c!).hue;

void main() {
  test('the hue there\'s most of, not the average of all', () {
    // A blue night with an orange lamp: blue, not the gray between them.
    final night = pictureTone(
      _of({const Color(0xFF1A3A8A): 70, const Color(0xFFFF8A20): 12}),
    );
    expect(_hue(night), closeTo(223, 6));
    // A little red on a lot of gray is still red.
    final red = pictureTone(
      _of({const Color(0xFF808080): 90, const Color(0xFFD01818): 10}),
    );
    expect(_hue(red), anyOf(lessThan(6), greaterThan(354)));
    expect(red!.a, lessThan(night!.a));
  });

  test('reds either side of zero are one red', () {
    final tone = pictureTone(
      _of({
        const HSLColor.fromAHSL(1, 356, 0.8, 0.5).toColor(): 30,
        const HSLColor.fromAHSL(1, 4, 0.8, 0.5).toColor(): 30,
        const HSLColor.fromAHSL(1, 120, 0.8, 0.5).toColor(): 40,
      }),
    );
    expect(_hue(tone), anyOf(lessThan(4), greaterThan(356)));
  });

  test('black and white, the dark, and nothing: no color', () {
    expect(pictureTone(_of({const Color(0xFF909090): 40})), isNull);
    expect(pictureTone(_of({const Color(0xFF020206): 40})), isNull);
    expect(pictureTone(Uint8List(0)), isNull);
  });
}
