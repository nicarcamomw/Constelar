import 'package:constelar/presentation/widgets/arrive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final still in [false, true]) {
    testWidgets('what waited for the page takes its place'
        '${still ? ', without motion' : ''}', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: child!,
          ),
          home: const SizedBox(),
        ),
      );
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => ListView(
            children: const [
              AfterArrival(
                placeholder: SizedBox(height: 20),
                child: SizedBox(height: 200, child: Placeholder()),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AfterArrival)).height, 200);
    });
  }
}
