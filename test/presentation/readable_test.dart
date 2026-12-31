import 'dart:math' as math;

import 'package:constelar/core/theme/app_theme.dart';
import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart';
import 'package:constelar/presentation/widgets/glass/glide_light.dart';
import 'package:constelar/presentation/widgets/glass/status_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

double _contrast(Color text, Color under) {
  final a = Color.alphaBlend(text, under).computeLuminance();
  final b = under.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

/// Small type that has to be read: its color, its size, and a name where a
/// picture is missing.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('the faintest text reads over every surface of both ambientes', () {
    for (final under in const [
      AppColors.vacio,
      AppColors.abismo,
      AppColors.nebulosa,
      SunnyColors.ocaso,
      SunnyColors.penumbra,
      SunnyColors.arrebol,
      // The lit corner of a card of Sunny's at midday, as it's drawn.
      Color(0xFF573925),
    ]) {
      expect(
        _contrast(AppColors.lunaFaint, under),
        greaterThanOrEqualTo(4.5),
        reason: '$under',
      );
    }
  });

  test('small type in a deep light comes up to be read, its hue kept', () {
    final ink = AppFonts.label(color: AppColors.astral).color!;
    expect(ink, isNot(AppColors.astral));
    expect(
      HSVColor.fromColor(ink).hue,
      closeTo(HSVColor.fromColor(AppColors.astral).hue, 3),
    );
    for (final under in const [Color(0xFF573925), AppColors.nebulosa]) {
      expect(_contrast(ink, under), greaterThanOrEqualTo(4.5));
    }
    // Large, it's written in the light itself; what reads already, and the
    // dark of a filled button, are left alone.
    expect(
      AppFonts.ui(size: AppFontSize.headline, color: AppColors.astral).color,
      AppColors.astral,
    );
    for (final c in const [
      AppColors.luna,
      AppColors.lunaDim,
      AppColors.vacio,
    ]) {
      expect(AppFonts.ui(color: c).color, c);
    }
    // See-through stays as see-through.
    final faint = AppColors.astral.withValues(alpha: 0.5);
    expect(AppFonts.ui(color: faint).color!.a, closeTo(0.5, 0.01));
  });

  testWidgets('the five states of a world keep their names at 10 or more on a '
      'narrow phone, whole and side by side', (tester) async {
    const names = [
      'Pendiente',
      'En curso',
      'Terminado',
      '100\u00a0%',
      'Abandonado',
    ];
    Widget bar(int on) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360 - AppSpacing.page * 2,
            child: StatusBar(
              options: [
                for (final n in names)
                  (icon: Icons.star_rounded, label: n, color: Colors.amber),
              ],
              selected: on,
              onPick: (_) {},
              onRemove: () {},
              removeLabel: 'Quitar de Pendientes',
            ),
          ),
        ),
      ),
    );
    // Inter's own widths, not the test font's squares.
    await tester.runAsync(() async {
      GoogleFonts.inter(fontWeight: FontWeight.w500);
      GoogleFonts.inter(fontWeight: FontWeight.w600);
      await GoogleFonts.pendingFonts();
    });
    await tester.pumpWidget(bar(4));
    await tester.pumpAndSettle();

    Rect? before;
    for (final n in names) {
      final text = tester.renderObject<RenderBox>(find.text(n));
      final style = DefaultTextStyle.of(tester.element(find.text(n))).style;
      expect(style.fontSize, greaterThanOrEqualTo(AppFontSize.micro));
      expect(
        text.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(text.size.width + 0.5),
        reason: '$n is cut',
      );
      final at = tester.getRect(find.text(n));
      if (before != null) expect(at.left, greaterThan(before.right));
      before = at;
    }
    // The light covers the chosen one's own place, wider than the others.
    final stops = tester.widget<GlideLight>(find.byType(GlideLight)).stops!;
    expect(stops.last, closeTo(1, 1e-6));
    expect(stops[5] - stops[4], greaterThan(stops[4] - stops[3]));
  });

  testWidgets('a movie without a poster says which one it is', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          children: [
            MoviePoster(url: null, title: 'Aftersun', width: 110),
            MoviePoster(url: null, title: 'Paul', width: 110, named: false),
          ],
        ),
      ),
    );
    expect(find.text('Aftersun', findRichText: true), findsOneWidget);
    expect(find.text('Paul', findRichText: true), findsNothing);
  });
}
