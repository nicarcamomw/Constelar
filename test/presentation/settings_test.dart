import 'package:constelar/domain/stats/insights.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/about_screen.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/screens/profile/settings_screen.dart';
import 'package:constelar/presentation/state/avisos_providers.dart';
import 'package:constelar/presentation/widgets/search/refine.dart';
import 'package:constelar/presentation/widgets/stats/charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

void main() {
  testWidgets('Perfil keeps who you are; its gear opens the settings', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    appRouter.go('/inicio/perfil');
    await wait();
    expect(find.text('Idioma', skipOffstage: false), findsNothing);
    await tester.tap(find.byTooltip('Ajustes'));
    await wait();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Idioma'), findsOneWidget);

    // Privacy, credits and version, at the end of it.
    await tester.scrollUntilVisible(
      find.text('Acerca de Constelar'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await wait();
    await tester.tap(find.text('Acerca de Constelar'));
    await wait();
    expect(find.byType(AboutScreen), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AboutScreen),
        matching: find.byTooltip('Volver'),
      ),
    );
    await wait();
    expect(find.byType(AboutScreen), findsNothing);

    // Back: Perfil, not Inicio.
    await tester.tap(find.byTooltip('Volver').last);
    await wait();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);

    appRouter.go('/inicio');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('in Ajustes, bringing things in and backing up stay folded '
      'until touched', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    appRouter.go('/inicio/perfil/ajustes');
    await wait();
    expect(find.text('Elegir archivo'), findsNothing);
    expect(find.text('Guardar respaldo'), findsNothing);
    await tester.tap(find.text('Desde Letterboxd o IMDb'));
    await wait();
    expect(find.text('Elegir archivo'), findsOneWidget);
    // Its name said once, by the row it opened from.
    expect(find.text('Desde Letterboxd o IMDb'), findsOneWidget);
    expect(find.text('Guardar respaldo'), findsNothing);
    await tester.tap(find.text('Respaldo'));
    await wait();
    expect(find.text('Guardar respaldo'), findsOneWidget);
    await tester.tap(find.text('Desde Letterboxd o IMDb'));
    await wait();
    expect(find.text('Elegir archivo'), findsNothing);

    appRouter.go('/inicio');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  Future<AppLocalizations> pump(WidgetTester tester, Widget child) async {
    late AppLocalizations l;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) {
                l = context.l;
                return child;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return l;
  }

  testWidgets("a streak's two lines say which world each is from", (
    tester,
  ) async {
    final l = await pump(tester, const SizedBox());
    String line(SeronSource s) => l.ledgerLine(
      SeronEntry(
        key: 'k',
        source: s,
        amount: 150,
        title: '7',
        at: DateTime(2026, 12, 20),
      ),
    );
    expect(line(SeronSource.racha), 'Racha de 7 días en Tsuki');
    expect(line(SeronSource.solenRacha), 'Racha de 7 días en Sunny');
  });

  testWidgets('a box of the filters takes the room its words need', (
    tester,
  ) async {
    RefineCheck box(String label) => RefineCheck(
      label: label,
      checked: false,
      onTap: () {},
      accent: Colors.blue,
    );
    const long = 'Una frase que no cabe en la mitad';
    await pump(
      tester,
      SizedBox(
        width: 360,
        child: RefineChecks(children: [box(long), box('Sí'), box('No')]),
      ),
    );
    expect(
      tester.getSize(find.byType(RefineCheck).at(0)).width,
      greaterThan(180),
    );
    // Short ones, still two to a row.
    expect(
      tester.getTopLeft(find.text('Sí')).dy,
      tester.getTopLeft(find.text('No')).dy,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a year with nothing in it says so, with no empty chart', (
    tester,
  ) async {
    await pump(
      tester,
      MonthColumns(
        bars: [for (var m = 1; m <= 12; m++) Bar('2026-$m', 0)],
        count: (n) => '$n',
      ),
    );
    expect(find.text('Ninguna en los últimos 12 meses'), findsOneWidget);
    expect(tester.getSize(find.byType(MonthColumns)).height, lessThan(60));
  });

  for (final on in [false, true]) {
    testWidgets("the week's notice says it when the phone allows none, the "
        "notices' own switch ${on ? 'on' : 'off'}", (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 3200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = MemoryStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...store.overrides,
            avisosEnabledProvider.overrideWithValue(on),
            avisosSchedulerProvider.overrideWith(_Refused.new),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.text('Aviso de Tu semana'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Activa las notificaciones'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}

/// The phone's own settings say no.
class _Refused extends AvisosScheduler {
  _Refused(super.ref);

  @override
  Future<bool> setEnabled(bool on) async => false;
}
