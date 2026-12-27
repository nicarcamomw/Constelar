import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Inter ships in the weights main.dart loads before the first frame: a text
/// in another one would first be drawn in the phone's own letters, and jump
/// (or, with no internet, stay so).
void main() {
  test('every weight the app writes in is one it carries', () {
    final used = {
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          for (final m in RegExp(
            r'FontWeight\.(w\d00|bold|normal)',
          ).allMatches(f.readAsStringSync()))
            m[1],
    };
    expect(used, {'w400', 'w500', 'w600', 'w700'});
    final carried = {
      for (final f in Directory('assets/google_fonts').listSync())
        if (f.path.contains('Inter-')) f.path.split('Inter-').last,
    };
    expect(carried, {'Regular.ttf', 'Medium.ttf', 'SemiBold.ttf', 'Bold.ttf'});
  });
}
