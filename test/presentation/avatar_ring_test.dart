import 'package:constelar/domain/progress/avatar_frame.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/widgets/usurpador/framed_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _avatar(int level, double progress, {bool onScreen = true}) =>
    ProviderScope(
      overrides: [
        avatarUsurpadorProvider.overrideWithValue(null),
        avatarFrameProvider.overrideWithValue(AvatarFrame.luz),
      ],
      child: MaterialApp(
        home: TickerMode(
          enabled: onScreen,
          child: Center(
            child: FramedAvatar(
              size: FramedAvatar.header,
              level: (level: level, progress: progress),
            ),
          ),
        ),
      ),
    );

LevelRingPainter _ring(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<LevelRingPainter>()
    .single;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('opened, the ring simply is where the level stands', (
    tester,
  ) async {
    await tester.pumpWidget(_avatar(3, 0.4));
    expect(_ring(tester).progress, 0.4);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a new level fills the ring, flashes, and starts it again', (
    tester,
  ) async {
    await tester.pumpWidget(_avatar(3, 0.9));
    await tester.pumpWidget(_avatar(4, 0.2));
    var full = false, flashed = false;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      final r = _ring(tester);
      if (r.progress == 1) full = true;
      if (r.flash > 0.5) flashed = true;
    }
    expect(full, isTrue);
    expect(flashed, isTrue);
    expect(_ring(tester).progress, closeTo(0.2, 1e-9));
    expect(_ring(tester).flash, 0);
  });

  testWidgets('a level reached off screen plays once the avatar is seen', (
    tester,
  ) async {
    await tester.pumpWidget(_avatar(3, 0.9, onScreen: false));
    await tester.pumpWidget(_avatar(4, 0.2, onScreen: false));
    await tester.pump(const Duration(seconds: 2));
    // Unseen: still the old level's ring.
    expect(_ring(tester).progress, 0.9);
    await tester.pumpWidget(_avatar(4, 0.2));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(_ring(tester).progress, closeTo(0.2, 1e-9));
  });
}
