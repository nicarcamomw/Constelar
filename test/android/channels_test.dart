import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const kotlin = 'android/app/src/main/kotlin/com/metaworks/constelar';

  test('Android answers every channel the app talks to it by', () {
    final activity = File('$kotlin/MainActivity.kt').readAsStringSync();
    final channel = RegExp(r"MethodChannel\('(constelar/[^']+)'\)");
    final asked = {
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          for (final m in channel.allMatches(f.readAsStringSync())) m[1]!,
    };
    expect(asked, containsAll(['constelar/share', 'constelar/widget']));
    for (final name in asked) {
      expect(activity, contains('"$name"'), reason: name);
    }
  });

  test('the home-screen widget is fed, and its +1s and taps come back', () {
    final activity = File('$kotlin/MainActivity.kt').readAsStringSync();
    for (final part in [
      '"update" ->',
      '"steps" ->',
      '"route" ->',
      'WidgetStore.save(',
      'WidgetStore.takeSteps(',
      'ConstelarWidget.onStep =',
      'invokeMethod("open"',
      'invokeMethod("steps"',
    ]) {
      expect(activity, contains(part));
    }
    // "route" is Flutter's own extra: it would open the app on that page
    // alone, with no Inicio under it.
    final widget = File('$kotlin/widget/ConstelarWidget.kt').readAsStringSync();
    expect(widget, isNot(contains('putExtra("route"')));
  });

  test('the shortcuts on the icon come in by the widget\'s own way', () {
    final shortcuts = File('$kotlin/AppShortcuts.kt').readAsStringSync();
    expect(shortcuts, contains('putExtra(ConstelarWidget.ROUTE'));
    for (final icon in RegExp(r'R\.drawable\.(\w+)').allMatches(shortcuts)) {
      final file = 'android/app/src/main/res/drawable/${icon[1]}.xml';
      expect(File(file).existsSync(), isTrue, reason: file);
    }
  });
}
