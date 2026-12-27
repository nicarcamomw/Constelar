import 'package:constelar/presentation/widgets/sky/sky_clock.dart';
import 'package:constelar/presentation/widgets/sky/sky_mood.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    SkyMoods.saving = false;
    SkyMoods.choose(SkyMood.full);
  });

  test('saving battery calms a full sky, and leaves the others as chosen', () {
    SkyMoods.saving = true;
    expect(SkyMoods.now.value, SkyMood.calm);
    SkyMoods.choose(SkyMood.still);
    expect(SkyMoods.now.value, SkyMood.still);
    SkyMoods.choose(SkyMood.full);
    expect(SkyMoods.now.value, SkyMood.calm);
    SkyMoods.saving = false;
    expect(SkyMoods.now.value, SkyMood.full);
    expect(SkyMood.byName('from another version'), SkyMood.full);
  });

  testWidgets('a calm sky ticks about half as often; a still one, never', (
    tester,
  ) async {
    final clock = SkyClock(const TestVSync());
    var ticks = 0;
    clock.addListener(() => ticks++);
    Future<int> second() async {
      ticks = 0;
      for (var i = 0; i < 125; i++) {
        await tester.pump(const Duration(milliseconds: 8));
      }
      return ticks;
    }

    await second();
    final full = await second();
    SkyMoods.choose(SkyMood.calm);
    await second();
    final calm = await second();
    expect(full, greaterThan(50));
    expect(calm, inInclusiveRange(full * 0.35, full * 0.65));

    SkyMoods.choose(SkyMood.still);
    final at = clock.t;
    expect(await second(), 0);
    expect(clock.t, at);

    // And back, from where it stood.
    SkyMoods.choose(SkyMood.full);
    expect(await second(), greaterThan(50));
    expect(clock.t, lessThan(at + 1.2));
    clock.dispose();
  });
}
