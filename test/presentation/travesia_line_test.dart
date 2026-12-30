import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/travesia/travesia_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // On its side, or on a tablet, the card is half the screen or less.
  testWidgets('a Travesía of the card fits in a narrow one on a wide screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(915, 412);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 380,
              child: TravesiaLine(
                travesia: Travesia(
                  id: 'S2026-11-23:0',
                  span: TravesiaSpan.semana,
                  kind: TravesiaKind.horas,
                  target: 10,
                  reward: 50,
                  start: DateTime(2026, 11, 23),
                  end: DateTime(2026, 11, 30),
                ),
                progress: 4,
                left: 'Quedan 5 días para terminarla',
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('4 / 10'), findsOneWidget);
  });
}
