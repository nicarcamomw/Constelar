import 'package:constelar/domain/logic/body_tone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DateTime at(int h, [int m = 0]) => DateTime(2026, 12, 14, h, m);

  test('the Moon: cool at night, golden as she rises, washed out by day', () {
    final night = BodyTone.moonAt(at(1));
    final dusk = BodyTone.moonAt(at(19, 30));
    final noon = BodyTone.moonAt(at(13));
    expect(night.b, greaterThan(night.r));
    expect(dusk.r, greaterThan(dusk.b + 0.3));
    expect(noon.wash, greaterThan(0.3));
    expect(night.wash, 0);
  });

  test('the Sun: brightest at noon, reddest at sunset, low at night', () {
    final noon = BodyTone.sunAt(at(13));
    final sunset = BodyTone.sunAt(at(19, 30));
    final night = BodyTone.sunAt(at(2));
    expect(noon.g, greaterThan(sunset.g));
    expect(sunset.r - sunset.b, greaterThan(noon.r - noon.b));
    expect(night.r, lessThan(1));
  });

  test('the Sun never turns green: always more red than green in it', () {
    for (var m = 0; m < 24 * 60; m += 10) {
      final t = BodyTone.sunAt(DateTime(2026, 12, 14, m ~/ 60, m % 60));
      expect(t.g / t.r, lessThan(0.88), reason: 'minute $m');
    }
  });

  test('no seams: minute to minute it barely changes, midnight too', () {
    for (final of in [BodyTone.moonAt, BodyTone.sunAt]) {
      var last = of(DateTime(2026, 12, 14, 0, 0));
      for (var m = 1; m <= 24 * 60; m++) {
        final now = of(DateTime(2026, 12, 14).add(Duration(minutes: m)));
        for (final (a, b) in [
          (last.r, now.r),
          (last.g, now.g),
          (last.b, now.b),
          (last.wash, now.wash),
        ]) {
          expect((a - b).abs(), lessThan(0.01), reason: 'minute $m');
        }
        last = now;
      }
    }
  });
}
