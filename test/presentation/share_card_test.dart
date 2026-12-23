import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/rating_icons.dart';
import 'package:constelar/presentation/widgets/share_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

ShareCardData _data({
  Ambiente ambiente = Ambiente.tsuki,
  String title = 'Hollow Knight: Silksong',
  double? rating = 4.5,
  String? review = 'Una maravilla.',
}) => ShareCardData(
  id: 'g1',
  ambiente: ambiente,
  title: title,
  line: 'Metroidvania · 40 h',
  status: 'Terminado',
  statusIcon: Icons.star_rounded,
  statusColor: AppColors.terminado,
  rating: rating,
  review: review,
);

Future<void> _open(WidgetTester tester, ShareCardData data, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showShareCard(context, data),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('the card says the note in its sky\'s own, and the review can '
      'stay out of it', (tester) async {
    await _open(tester, _data(), const Size(412, 900));
    expect(find.text('Hollow Knight: Silksong'), findsOneWidget);
    expect(find.text('4,5'), findsOneWidget);
    expect(
      tester.widgetList<PartIcon>(find.byType(PartIcon)).map((i) => i.icon),
      everyElement(Icons.bedtime_rounded),
    );
    // A story's shape, and all of it in sight.
    final card = tester.getSize(find.byType(ShareCard));
    expect(card.height / card.width, closeTo(16 / 9, 0.01));
    expect(find.text('Compartir').hitTestable(), findsOneWidget);

    expect(find.text('“Una maravilla.”'), findsOneWidget);
    await tester.tap(find.text('Con mi reseña'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('“Una maravilla.”'), findsNothing);
  });

  testWidgets('a film\'s, unrated and with nothing written', (tester) async {
    await _open(
      tester,
      _data(ambiente: Ambiente.sunny, rating: null, review: ' '),
      const Size(412, 900),
    );
    expect(find.byType(PartIcon), findsNothing);
    expect(find.text('Con mi reseña'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long words and a small phone: nothing runs over', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      tester,
      _data(
        title: 'The Legend of Zelda: Breath of the Wild, Edición Expansión',
        review: 'Una de esas aventuras que no se terminan nunca. ' * 20,
      ),
      const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
  });
}
