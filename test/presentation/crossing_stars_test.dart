import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambient_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The stars crossing from one sky to the other are painted only while
  // the new sky opens, from wherever the switch was touched, either way.
  for (final origin in [const Offset(200, 420), const Offset(200, 2), null]) {
    testWidgets('stars cross both ways, touched at $origin', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var amb = Ambiente.tsuki;
      late StateSetter set;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: StatefulBuilder(
              builder: (c, s) {
                set = s;
                return AmbientScope(
                  ambiente: amb,
                  child: const AmbientBackdrop(),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      for (final to in [Ambiente.sunny, Ambiente.tsuki]) {
        ambienteRevealOrigin.value = origin;
        set(() => amb = to);
        for (var i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(tester.takeException(), isNull);
      }
      ambienteRevealOrigin.value = null;
    });
  }
}
