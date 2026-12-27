import 'dart:io';

import 'package:constelar/presentation/widgets/settled_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('away and back before the fade is over: one of each', (
    tester,
  ) async {
    Future<void> show(String what) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: SettledFade.switching,
            child: Text(what, key: ValueKey(what)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }

    for (final what in ['En curso', 'Pausado', 'En curso', 'Pausado']) {
      await show(what);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.text('Pausado'), findsOneWidget);
    expect(find.text('En curso'), findsNothing);
  });

  test('no switcher is left with the fade that breaks there', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final code = f.readAsStringSync();
      expect(
        'AnimatedSwitcher('.allMatches(code).length,
        lessThanOrEqualTo('transitionBuilder:'.allMatches(code).length),
        reason: '${f.path}: transitionBuilder: SettledFade.switching',
      );
    }
  });
}
