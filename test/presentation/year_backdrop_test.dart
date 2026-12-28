import 'dart:ui' as ui;

import 'package:constelar/presentation/screens/year/year_paint.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many bright points (stars) there are in each quarter of the width.
Future<List<int>> _stars(WidgetTester tester, PageController pages) async {
  const size = Size(400, 800);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // The same tint on every page and no glow: only the stars differ.
  const night = YearTint(
    Color(0xFF000000),
    Color(0xFF000000),
    Color(0xFF000000),
    Color(0xFF000000),
  );
  YearBackdrop(pages, const [night, night, night, night]).paint(canvas, size);
  final bytes = await tester.runAsync(() async {
    final image = await recorder.endRecording().toImage(400, 800);
    final data = await image.toByteData();
    image.dispose();
    return data!;
  });
  final out = [0, 0, 0, 0];
  for (var y = 0; y < 800; y++) {
    for (var x = 0; x < 400; x++) {
      if (bytes!.getUint8((y * 400 + x) * 4) > 60) out[x ~/ 100]++;
    }
  }
  return out;
}

void main() {
  testWidgets('the year\'s stars fill the sky on every page', (tester) async {
    final pages = PageController();
    addTearDown(pages.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PageView(
          controller: pages,
          children: const [SizedBox(), SizedBox(), SizedBox(), SizedBox()],
        ),
      ),
    );
    final first = await _stars(tester, pages);
    expect(first.every((n) => n > 0), isTrue, reason: '$first');
    for (final page in [1, 2, 3]) {
      pages.jumpToPage(page);
      await tester.pump();
      final at = await _stars(tester, pages);
      expect(at.every((n) => n > 0), isTrue, reason: 'page $page: $at');
    }
  });
}
