import 'dart:io';

import 'package:constelar/data/notifications/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const res = 'android/app/src/main/res';

  test('every notice icon is in the app, at each density, and kept there', () {
    // Named only from Dart: one missing, and Android shows no notice at all.
    final keep = File('$res/raw/keep.xml').readAsStringSync();
    for (final mark in NoticeMark.values) {
      for (final d in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        expect(
          File('$res/drawable-$d/${mark.icon}.png').existsSync(),
          isTrue,
          reason: '${mark.icon} $d',
        );
      }
      expect(keep, matches('@drawable/${mark.icon}[",]'));
      if (mark.picture case final name?) {
        expect(File('$res/drawable-nodpi/$name.png').existsSync(), isTrue);
        expect(keep, matches('@drawable/$name[",]'));
      }
    }
    // Told apart without color, as the status bar shows them.
    expect({for (final m in NoticeMark.values) m.icon}, hasLength(3));
  });
}
