import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Widget page({required bool onceScrolled}) => MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          ListView(children: const [SizedBox(height: 3000)]),
          const TopScrim(),
          ScreenTopBar(title: 'Bóvedas', onceScrolled: onceScrolled),
        ],
      ),
    ),
  );

  final name = find.text('Bóvedas');

  testWidgets('a screen\'s name stays beside the way back as it scrolls', (
    tester,
  ) async {
    await tester.pumpWidget(page(onceScrolled: false));
    expect(name, findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(name, findsOneWidget);
    expect(find.byTooltip('Volver'), findsOneWidget);
  });

  testWidgets('one written large in the page comes up there once it has gone '
      'by, and leaves again', (tester) async {
    await tester.pumpWidget(page(onceScrolled: true));
    expect(name, findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(name, findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(name, findsNothing);
  });

  testWidgets('a page inside a tab: the sky whole at rest, a shade under its '
      'bar once something is there', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TabTopPage(
            title: 'Perfil',
            child: ListView(children: const [SizedBox(height: 3000)]),
          ),
        ),
      ),
    );
    double shade() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(TopScrim),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;
    expect(shade(), 0);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(shade(), 1);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.byTooltip('Volver').hitTestable(), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(shade(), 0);
  });

  test('numbers read the same all over, each language its own way', () async {
    await initializeDateFormatting();
    final before = Intl.defaultLocale;
    addTearDown(() => Intl.defaultLocale = before);
    Intl.defaultLocale = 'es';
    expect(formatHours(2730), '2.730\u00a0h');
    expect(formatHours(12.5), '12,5\u00a0h');
    expect(formatHours(31), '31\u00a0h');
    expect(formatPercent(35), '35\u00a0%');
    Intl.defaultLocale = 'en';
    expect(formatHours(2730), '2,730\u00a0h');
    expect(formatPercent(35), '35%');
  });
}
