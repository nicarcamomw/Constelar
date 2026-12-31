import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/lore/chapter_steps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // The narrowest phones, and big letters: both ways whole and in reach.
  for (final language in AppLocalizations.supportedLocales) {
    for (final letters in [1.0, 1.3]) {
      testWidgets('both ways fit: $language, letters at $letters', (
        tester,
      ) async {
        var back = 0, on = 0;
        await tester.pumpWidget(
          MaterialApp(
            locale: language,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(letters)),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 320,
                    child: Builder(
                      builder: (context) => ChapterSteps(
                        onBack: () => back++,
                        next: SeronButton(
                          label: context.l.nextChapter,
                          icon: Icons.chevron_right_rounded,
                          onPressed: () => on++,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final l = tester.element(find.byType(ChapterSteps)).l;
        await tester.tap(find.text(l.previousChapter));
        await tester.tap(find.text(l.nextChapter));
        expect((back, on), (1, 1));
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
