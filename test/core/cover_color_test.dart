import 'dart:typed_data';

import 'package:constelar/core/theme/cover_color.dart';
import 'package:constelar/core/theme/tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// A picture of so many pixels of each color.
Uint8List _picture(Map<Color, int> of) => Uint8List.fromList([
  for (final MapEntry(key: c, value: n) in of.entries)
    for (var i = 0; i < n; i++) ...[
      (c.r * 255).round(),
      (c.g * 255).round(),
      (c.b * 255).round(),
      255,
    ],
]);

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

double _hueOf(Color c) => HSLColor.fromColor(c).hue;

void main() {
  test('the color a cover is of, not what there is most of', () {
    // Mostly black and grey, with a red cloak.
    final c = coverColor(
      _picture({
        const Color(0xFF050505): 700,
        const Color(0xFF6E6E70): 200,
        const Color(0xFFC01020): 100,
      }),
      ground: AppColors.vacio,
    )!;
    final hue = _hueOf(c);
    expect(hue > 330 || hue < 20, isTrue, reason: '$hue');
  });

  test('a red between two shades of it stays red, across the wheel', () {
    final c = coverColor(
      _picture({const Color(0xFFD01030): 50, const Color(0xFFD03010): 50}),
      ground: AppColors.vacio,
    )!;
    final hue = _hueOf(c);
    expect(hue > 340 || hue < 20, isTrue, reason: '$hue');
  });

  test('black and white has none, nor nothing at all', () {
    expect(
      coverColor(
        _picture({
          const Color(0xFF101010): 50,
          const Color(0xFFEDEDED): 50,
          const Color(0xFF8A8A8C): 50,
        }),
        ground: AppColors.vacio,
      ),
      isNull,
    );
    expect(coverColor(Uint8List(0), ground: AppColors.vacio), isNull);
  });

  test('whatever the cover, its color can be read', () {
    for (final ground in [AppColors.vacio, SunnyColors.ocaso]) {
      for (var hue = 0; hue < 360; hue += 10) {
        // As dark as covers go.
        final cover = HSLColor.fromAHSL(1, hue * 1.0, 0.9, 0.25).toColor();
        final c = coverColor(_picture({cover: 100}), ground: ground)!;
        expect(_contrast(c, ground), greaterThan(6.5), reason: '$hue');
        // The dark words on a button of it.
        expect(
          _contrast(c, const Color(0xFF1A0D05)),
          greaterThan(5.5),
          reason: '$hue',
        );
      }
    }
  });
}
