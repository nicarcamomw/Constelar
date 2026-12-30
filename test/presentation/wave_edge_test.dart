import 'package:constelar/presentation/widgets/ambiente/ambient_tide.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the wave is whole across the screen and gone only as it leaves', () {
    expect(AmbientTide.held(0.1), closeTo(1, 0.001));
    // Over the nav bar it's still lit: no bare cut between the two worlds.
    expect(AmbientTide.held(0.9), greaterThan(0.6));
    expect(AmbientTide.held(1), 0);
  });
}
