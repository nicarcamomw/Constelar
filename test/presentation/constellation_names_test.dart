import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/sky/sky_constellations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the constellations are named in the app\'s language', () {
    List<String> names(String code) {
      final l = lookupAppLocalizations(Locale(code));
      return [for (final c in realConstellations) c.name(l)];
    }

    expect(names('es'), contains('Osa Mayor'));
    expect(names('en'), contains('Southern Cross'));
    expect(names('ja'), contains('オリオン座'));
    for (final code in ['es', 'en', 'ja']) {
      expect(names(code).toSet(), hasLength(realConstellations.length));
    }
  });
}
