import 'package:constelar/domain/logic/month_sky.dart';
import 'package:constelar/domain/progress/avatar_frame.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/widgets/sky/baked_paint.dart';
import 'package:constelar/presentation/widgets/usurpador/framed_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const stars = [
    MonthStar(angle: -1.57, reach: 0.2, linked: false),
    MonthStar(angle: -1.2, reach: 0.8, linked: true),
  ];

  Future<void> pump(
    WidgetTester tester, {
    required AvatarMood mood,
    bool live = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          avatarUsurpadorProvider.overrideWithValue(null),
          avatarFrameProvider.overrideWithValue(AvatarFrame.luz),
          monthSkyProvider.overrideWithValue((tsuki: stars, sunny: const [])),
          avatarMoodProvider.overrideWithValue(mood),
        ],
        child: MaterialApp(
          home: Center(child: FramedAvatar(size: 56, live: live)),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  bool paints<T>(WidgetTester tester) => tester
      .widgetList<BakedPaint>(find.byType(BakedPaint))
      .any((b) => b.painter is T);

  double frameLight(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find.descendant(
          of: find.byType(FramedAvatar),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity;

  // The sparks: their picture, turning on the sky's beat.
  Finder sparks() => find.descendant(
    of: find.byType(FramedAvatar),
    matching: find.byWidgetPredicate(
      (w) =>
          w is BakedPaint &&
          switch (w.cacheKey) {
            ('avatarSparks', _, _, _) => true,
            _ => false,
          },
    ),
  );

  testWidgets('the month around the avatar; sparks once today counts', (
    tester,
  ) async {
    await pump(tester, mood: AvatarMood.lit);
    expect(paints<MonthSkyPainter>(tester), isTrue);
    expect(sparks(), findsOneWidget);
    // They fill the avatar's box (not a point lost in the switcher).
    expect(tester.getSize(sparks()), tester.getSize(find.byType(FramedAvatar)));
    expect(frameLight(tester), 1);
  });

  testWidgets('a dark night lowers the frame, not the face', (tester) async {
    await pump(tester, mood: AvatarMood.fading);
    expect(sparks(), findsNothing);
    expect(frameLight(tester), lessThan(0.5));
  });

  testWidgets('a preview (a frame to choose) is only the frame', (
    tester,
  ) async {
    await pump(tester, mood: AvatarMood.lit, live: false);
    expect(paints<MonthSkyPainter>(tester), isFalse);
    expect(sparks(), findsNothing);
    expect(frameLight(tester), 1);
  });
}
