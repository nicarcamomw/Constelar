import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/widgets/peek_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a hidden poster stays hidden after scrolling away and back', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('es'),
        home: PeekScope(
          child: ListView(
            controller: controller,
            scrollCacheExtent: const ScrollCacheExtent.pixels(0),
            children: [
              PeekArt(
                still: (_) => 'https://x.test/still.jpg',
                glow: Colors.orange,
                child: const SizedBox(
                  key: Key('poster'),
                  width: 200,
                  height: 300,
                ),
              ),
              const SizedBox(height: 5000),
            ],
          ),
        ),
      ),
    );
    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byKey(const Key('poster')),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    expect(opacity(), 1);
    await tester.tap(find.byKey(const Key('poster')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('poster')));
    await tester.pumpAndSettle();
    expect(opacity(), 0);

    // Scrolled far enough that the list lets it go, then back.
    controller.jumpTo(3000);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('poster')), findsNothing);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    expect(opacity(), 0, reason: 'still hidden: only two taps bring it back');
  });
}
