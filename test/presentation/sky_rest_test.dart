import 'package:constelar/presentation/widgets/sky/sky_clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A bit of sky: its clock, attached where it's drawn.
class _Sky extends StatefulWidget {
  const _Sky({required this.onClock});
  final void Function(SkyClock) onClock;

  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> with SingleTickerProviderStateMixin {
  late final SkyClock clock = SkyClock(this);

  @override
  void initState() {
    super.initState();
    widget.onClock(clock);
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    clock.attach(context);
    return const SizedBox.expand();
  }
}

void main() {
  Future<void> run(WidgetTester tester, Duration d) async {
    for (var i = 0; i < d.inMilliseconds ~/ 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
    'a sky inside a tab rests under a sheet; the sheet\'s own sky goes on',
    (tester) async {
      late SkyClock page, inSheet;
      final tabKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [SkyRouteObserver()],
          // A tab: a navigator of its own inside the main one.
          home: Navigator(
            key: tabKey,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => _Sky(onClock: (c) => page = c),
            ),
          ),
        ),
      );
      await run(tester, const Duration(milliseconds: 500));
      final before = page.t;
      expect(before, greaterThan(0.2), reason: 'the sky moves');

      showModalBottomSheet<void>(
        context: tabKey.currentContext!,
        useRootNavigator: true,
        builder: (_) =>
            SizedBox(height: 200, child: _Sky(onClock: (c) => inSheet = c)),
      );
      await tester.pumpAndSettle();
      final covered = page.t;
      final sheetStart = inSheet.t;
      await run(tester, const Duration(seconds: 1));
      expect(page.t, covered, reason: 'under the sheet it holds still');
      expect(inSheet.t, greaterThan(sheetStart + 0.5));

      Navigator.of(tabKey.currentContext!, rootNavigator: true).pop();
      await tester.pumpAndSettle();
      final back = page.t;
      await run(tester, const Duration(milliseconds: 500));
      expect(page.t, greaterThan(back + 0.2), reason: 'and wakes after');
    },
  );
}
