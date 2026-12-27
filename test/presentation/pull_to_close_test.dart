import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a scroll may end while the sheet is being laid out', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: PullToClose(
            child: LayoutBuilder(
              builder: (context, _) {
                // What it holds changed size and its scroll had to stop: the
                // sheet can't be measured yet.
                ScrollEndNotification(
                  metrics: FixedScrollMetrics(
                    minScrollExtent: 0,
                    maxScrollExtent: 100,
                    pixels: 0,
                    viewportDimension: 100,
                    axisDirection: AxisDirection.down,
                    devicePixelRatio: 1,
                  ),
                  context: context,
                ).dispatch(context);
                return const SizedBox(height: 100);
              },
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('one day is one day', () {
    final es = lookupAppLocalizations(const Locale('es'));
    expect(es.rachaAtRisk(1), 'Racha de 1 día: hoy todavía no cuenta');
    expect(es.streakActive(12), 'Racha de 12 días');
  });
}
