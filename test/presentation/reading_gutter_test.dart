import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/presentation/widgets/lore/reading_gutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a phone keeps its usual margins; a wide screen, a column that '
      'reads well', (tester) async {
    Future<double> at(double width) async {
      late double got;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 900)),
          child: Builder(
            builder: (context) {
              got = readingGutter(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return got;
    }

    expect(await at(320), AppSpacing.page);
    expect(await at(720), AppSpacing.page);
    expect(await at(1080), 200);
  });
}
