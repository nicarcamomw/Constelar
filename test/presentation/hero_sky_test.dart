import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/widgets/explore/hero_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cards that take the sky, and let go of it as they go.
class _Cards extends StatefulWidget {
  const _Cards();
  @override
  State<_Cards> createState() => _CardsState();
}

class _CardsState extends State<_Cards> {
  HeroSkyState? _sky;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sky = HeroSky.maybeOf(context)?..take(this);
  }

  @override
  void dispose() {
    _sky?.leave(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('the page goes with its cards before they gave the sky a color', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    // Left lit by the one before.
    container.read(heroLightProvider(Ambiente.tsuki)).color.value =
        Colors.indigo;
    Widget app(Widget child) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: child),
    );
    await tester.pumpWidget(
      app(const HeroSky(world: Ambiente.tsuki, child: _Cards())),
    );
    await tester.pumpWidget(app(const SizedBox()));
    expect(tester.takeException(), isNull);
  });
}
