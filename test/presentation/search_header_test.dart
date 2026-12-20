import 'package:constelar/presentation/widgets/search/search_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final look in [SearchHeaderLook.tsuki, SearchHeaderLook.sunny]) {
    testWidgets('the keyboard put away lets go of the field '
        '(${look.icon.codePoint})', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SearchHeader(title: 'Buscar', focus: focus, look: look),
                TextField(focusNode: focus),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focus.hasFocus, isTrue);

      // The keyboard comes up, then goes: the field lets go with it.
      tester.view.viewInsets = const FakeViewPadding(bottom: 800);
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      expect(focus.hasFocus, isFalse);
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
