import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/widgets/ficha_header.dart';
import 'package:constelar/presentation/widgets/peek_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

var _made = 0;

class _Art extends StatefulWidget {
  const _Art();

  @override
  State<_Art> createState() => _ArtState();
}

class _ArtState extends State<_Art> {
  @override
  void initState() {
    super.initState();
    _made++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 200);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Widget app(Widget home) => MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  );

  for (final scoped in [true, false]) {
    testWidgets('a ficha keeps the picture it opened with as its still comes '
        'and as it scrolls (in a scope: $scoped)', (tester) async {
      _made = 0;
      Widget page(String Function(int)? still) {
        final list = FichaScroll(
          reach: 200,
          child: ListView(
            children: [
              ShrinkAway(
                child: PeekArt(
                  still: still,
                  glow: Colors.white,
                  child: const _Art(),
                ),
              ),
              const SizedBox(height: 3000),
            ],
          ),
        );
        return app(scoped ? PeekScope(child: list) : list);
      }

      await tester.pumpWidget(page(null));
      await tester.pumpWidget(page((px) => 'https://example.com/$px.jpg'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.drag(find.byType(ListView), const Offset(0, -60));
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, 90));
      await tester.pump();
      expect(_made, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
