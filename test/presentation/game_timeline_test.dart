import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/status_spans.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final t0 = DateTime(2026, 3, 1);
  DateTime day(int d) => t0.add(Duration(days: d));
  final spans = [
    StatusSpan(status: GameStatus.pendiente, from: t0, to: day(60)),
    StatusSpan(status: GameStatus.jugando, from: day(60), to: day(81)),
    StatusSpan(
      status: GameStatus.terminado,
      from: day(81),
      to: day(84),
      current: true,
    ),
  ];

  testWidgets('the one it is in is told; a touch along the line tells '
      'another', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: StatusTimeline(spans: spans, now: day(84)),
          ),
        ),
      ),
    );
    await tester.pump();
    String told() => tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText())
        .lastWhere((t) => t.contains(' · '));
    expect(told(), 'Terminado · 3 días');
    expect(find.text('Hoy'), findsOneWidget);

    // The first stretch, the longest, at the line's start.
    final line = find.descendant(
      of: find.byType(StatusTimeline),
      matching: find.byType(GestureDetector),
    );
    await tester.tapAt(tester.getTopLeft(line) + const Offset(10, 11));
    await tester.pump(const Duration(milliseconds: 400));
    expect(told(), 'Pendiente · 2 meses');

    // Slid along to the middle one.
    final box = tester.getRect(line);
    final middle = StatusTimeline.layout(spans, box.width)[1];
    await tester.tapAt(
      Offset(box.left + (middle.$1 + middle.$2) / 2, box.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(told(), 'En curso · 3 semanas');
  });

  test('every stretch long enough to touch, the rest as long as it lasted', () {
    final places = StatusTimeline.layout(spans, 300);
    for (final (a, b) in places) {
      expect(b - a, greaterThanOrEqualTo(StatusTimeline.minWidth));
    }
    expect(places.last.$2, closeTo(300, 0.01));
    expect(
      places[0].$2 - places[0].$1,
      greaterThan(places[1].$2 - places[1].$1),
    );
  });
}
