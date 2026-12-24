import 'package:constelar/presentation/widgets/glass/glide_light.dart';
import 'package:constelar/presentation/widgets/glass/status_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _toSee = (
  icon: Icons.bookmark_rounded,
  label: 'Por ver',
  color: Colors.blue,
);
const _seen = (icon: Icons.check_rounded, label: 'Vista', color: Colors.amber);
const _dropped = (
  icon: Icons.close_rounded,
  label: 'Abandonada',
  color: Colors.red,
);

/// A title not kept yet: two places and none chosen; kept once one is
/// touched, a moment later (as the phone stores it), with a third place.
class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int? kept;

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          child: StatusBar(
            options: kept == null ? [_toSee, _seen] : [_toSee, _seen, _dropped],
            selected: kept,
            onPick: (i) => Future<void>.delayed(
              const Duration(milliseconds: 200),
              () => setState(() => kept = i),
            ),
          ),
        ),
      ),
    ),
  );
}

// Inside the 300 wide bar: less its border (1 each side) and inset (4).
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('the first touch lights at once, and the new place opens', (
    tester,
  ) async {
    await tester.pumpWidget(const _Host());
    expect(find.byType(GlideLight), findsNothing);

    await tester.tap(find.text('Vista'));
    await tester.pump();
    // Lit before the title is even kept, where it was touched.
    final light = tester.widget<GlideLight>(find.byType(GlideLight));
    expect(light.index, 1);
    expect(find.text('Abandonada'), findsNothing);

    // Kept: the third place opens little by little, not all at once.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 150));
    final opening = tester.getSize(
      find
          .ancestor(
            of: find.text('Abandonada'),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(opening.width, greaterThan(0));
    expect(opening.width, lessThan(290 / 3 - 1));
    expect(tester.widget<GlideLight>(find.byType(GlideLight)).count, isNot(3));

    await tester.pumpAndSettle();
    expect(tester.widget<GlideLight>(find.byType(GlideLight)).count, 3);
    expect(tester.widget<GlideLight>(find.byType(GlideLight)).index, 1);
    final third = tester.getSize(
      find
          .ancestor(
            of: find.text('Abandonada'),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(third.width, closeTo(290 / 3, 0.5));
  });

  testWidgets('a status that is none of its places lights none', (
    tester,
  ) async {
    int? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatusBar(
            options: const [_toSee, _seen, _dropped],
            selected: -1,
            onPick: (i) => picked = i,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(GlideLight), findsNothing);
    // And it can still be put right.
    await tester.tap(find.text('Vista'));
    await tester.pump(const Duration(seconds: 4));
    expect(picked, 1);
  });
}
