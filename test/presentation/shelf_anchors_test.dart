import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/presentation/widgets/library/shelves.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a cover moved to a shelf flies to its place in that shelf\'s '
      'order, and the row slides to show a place past its edge', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final anchors = ShelfAnchors();
    addTearDown(anchors.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              LibraryShelf(
                title: 'Vistas',
                accent: Colors.orange,
                seeAll: 'Ver todo',
                onSeeAll: () {},
                itemCount: 9,
                itemBuilder: (_, i, w) => const ColoredBox(color: Colors.red),
                tileHeight: (_, w) => w * 1.5 + 20,
                posterHeight: (w) => w * 1.5,
                anchors: anchors,
                anchor: 'vistas',
                // Each test item says where it goes; past 30, nowhere.
                placeOf: (item) => (item as int) > 30 ? null : item,
              ),
            ],
          ),
        ),
      ),
    );
    final tile = LibraryShelf.tileWidth(390);
    final row = tester.getTopLeft(find.byKey(anchors.keyFor('vistas')));

    final second = anchors.slotFor('vistas', 1)!;
    expect(second.left, closeTo(AppSpacing.page + tile + AppSpacing.md, 0.01));
    expect(second.top, row.dy);
    expect(second.width, closeTo(tile, 0.01));
    expect(anchors.slotFor('vistas', 31), isNull);
    expect(anchors.slotFor('otra', 1), isNull);

    // The seventh is past the right edge: the row slides, and the place is
    // where it will be once it has.
    final seventh = anchors.slotFor('vistas', 6)!;
    expect(seventh.left, greaterThanOrEqualTo(0));
    expect(seventh.right, lessThanOrEqualTo(390));
    await tester.pumpAndSettle();
    final offset = anchors.rowOf('vistas').offset;
    expect(offset, greaterThan(0));
    expect(
      AppSpacing.page + 6 * (tile + AppSpacing.md) - offset,
      closeTo(seventh.left, 0.5),
    );
  });
}
