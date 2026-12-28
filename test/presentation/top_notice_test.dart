import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/widgets/glass/top_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late BuildContext here;

  Future<void> pumpApp(WidgetTester tester, {bool still = false}) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: still,
            padding: const EdgeInsets.only(top: 24),
          ),
          child: TopNoticeLayer(child: child!),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              here = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
  }

  Future<void> wait(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
    'drops in from the top, under the status bar, and goes on its own',
    (tester) async {
      await pumpApp(tester);
      showGlassSnack(here, 'Guardado en tu cielo');
      await wait(tester, 400);
      final box = tester.getRect(find.text('Guardado en tu cielo'));
      expect(box.top, greaterThan(24));
      expect(box.bottom, lessThan(140));
      await wait(tester, 3000);
      expect(find.text('Guardado en tu cielo'), findsNothing);
    },
  );

  testWidgets('two told on the same frame never sit one on the other', (
    tester,
  ) async {
    await pumpApp(tester);
    showGlassSnack(here, 'Meta cumplida', news: true);
    showGlassSnack(here, 'Guardado');
    await wait(tester, 400);
    expect(find.text('Guardado'), findsOneWidget);
    expect(find.text('Meta cumplida'), findsNothing);
    // News isn't lost: it's told after.
    await wait(tester, 3600);
    expect(find.text('Guardado'), findsNothing);
    expect(find.text('Meta cumplida'), findsOneWidget);
    await wait(tester, 6000);
  });

  testWidgets('flicked up, it goes at once', (tester) async {
    await pumpApp(tester);
    showGlassSnack(here, 'Hola');
    await wait(tester, 400);
    await tester.fling(find.text('Hola'), const Offset(0, -80), 800);
    await wait(tester, 300);
    expect(find.text('Hola'), findsNothing);
  });

  testWidgets('flicked, it keeps going up from where it was let go', (
    tester,
  ) async {
    await pumpApp(tester);
    showGlassSnack(here, 'Hola');
    await wait(tester, 400);
    final g = await tester.startGesture(tester.getCenter(find.text('Hola')));
    for (var i = 0; i < 4; i++) {
      await g.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final let = tester.getRect(find.text('Hola')).top;
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    // Already well on its way, not easing off from a standstill.
    expect(tester.getRect(find.text('Hola')).top, lessThan(let - 20));
    await wait(tester, 300);
    expect(find.text('Hola'), findsNothing);
  });

  testWidgets('its button acts and takes it away', (tester) async {
    await pumpApp(tester);
    var undone = 0;
    showGlassSnack(
      here,
      'Borrada',
      action: 'Deshacer',
      onAction: () => undone++,
    );
    await wait(tester, 400);
    await tester.tap(find.text('Deshacer'));
    await wait(tester, 300);
    expect(undone, 1);
    expect(find.text('Borrada'), findsNothing);
  });

  testWidgets('a new one takes the place of the last; or waits its turn', (
    tester,
  ) async {
    await pumpApp(tester);
    showGlassSnack(here, 'Uno');
    await wait(tester, 400);
    showGlassSnack(here, 'Dos');
    await wait(tester, 400);
    expect(find.text('Uno'), findsNothing);
    expect(find.text('Dos'), findsOneWidget);

    showGlassSnack(here, 'Tres', replace: false);
    await wait(tester, 400);
    expect(find.text('Tres'), findsNothing);
    await wait(tester, 3000);
    expect(find.text('Dos'), findsNothing);
    expect(find.text('Tres'), findsOneWidget);
    hideTopNotice();
    await wait(tester, 300);
    expect(find.text('Tres'), findsNothing);
  });

  testWidgets('of those waiting about the same, only the last is told, in the '
      'place of the first', (tester) async {
    await pumpApp(tester);
    showGlassSnack(here, 'Uno');
    await wait(tester, 100);
    expect(topNoticeWaiting('nivel'), isFalse);
    showGlassSnack(here, 'Nv. 3', replace: false, about: 'nivel');
    showGlassSnack(here, 'Otra cosa', replace: false);
    expect(topNoticeWaiting('nivel'), isTrue);
    showGlassSnack(here, 'Nv. 4', replace: false, about: 'nivel');
    final told = <String>[];
    for (var t = 0; t < 12000; t += 100) {
      await tester.pump(const Duration(milliseconds: 100));
      for (final said in ['Uno', 'Nv. 3', 'Nv. 4', 'Otra cosa']) {
        if (find.text(said).evaluate().isNotEmpty && !told.contains(said)) {
          told.add(said);
        }
      }
    }
    expect(told, ['Uno', 'Nv. 4', 'Otra cosa']);
    expect(topNoticeWaiting('nivel'), isFalse);
  });

  testWidgets('with animations off it just appears and goes', (tester) async {
    await pumpApp(tester, still: true);
    showGlassSnack(here, 'Quieto');
    await tester.pump();
    expect(find.text('Quieto'), findsOneWidget);
    await wait(tester, 3100);
    expect(find.text('Quieto'), findsNothing);
  });

  testWidgets('a screen reader gets it whole, still, and can send it away', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    showGlassSnack(here, 'Guardado en tu cielo');
    await wait(tester, 100);
    final arriving = tester.getSemantics(find.text('Guardado en tu cielo'));
    expect(
      arriving,
      isSemantics(
        label: 'Guardado en tu cielo',
        isLiveRegion: true,
        hasDismissAction: true,
      ),
    );
    final (id, rect) = (arriving.id, arriving.rect);
    await wait(tester, 500);
    final there = tester.getSemantics(find.text('Guardado en tu cielo'));
    expect((there.id, there.rect), (id, rect));

    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.dismiss,
        viewId: tester.view.viewId,
        nodeId: id,
      ),
    );
    await wait(tester, 400);
    expect(find.text('Guardado en tu cielo'), findsNothing);
    semantics.dispose();
  });
}
