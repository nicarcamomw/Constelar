import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:constelar/l10n/l10n.dart';

void main() {
  testWidgets('GlassCard paints its child and answers taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: GlassCard(onTap: () => taps++, child: const Text('Seron')),
        ),
      ),
    );
    expect(find.text('Seron'), findsOneWidget);
    await tester.tap(find.text('Seron'));
    expect(taps, 1);
  });
}
