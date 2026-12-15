import 'package:constelar/domain/progress/level_rewards.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a star every ten levels, nine to a hundred, then the ring deepens', () {
    expect(LevelRewards.stars(1), 0);
    expect(LevelRewards.stars(9), 0);
    expect(LevelRewards.stars(10), 1);
    expect(LevelRewards.stars(99), LevelRewards.maxStars);
    expect(LevelRewards.stars(100), 0);
    expect(LevelRewards.stars(110), 1);
    expect(LevelRewards.ringTier(99), 0);
    expect(LevelRewards.ringTier(100), 1);
    expect(LevelRewards.ringTier(1000), 10);
  });

  test('a rise tells its greatest gift', () {
    expect(LevelRewards.giftBetween(5, 5), isNull);
    expect(LevelRewards.giftBetween(11, 15), isNull);
    expect(LevelRewards.giftBetween(19, 20), LevelGift.star);
    // Nv. 100 is both a ten and a hundred: the deeper ring is told.
    expect(LevelRewards.giftBetween(99, 100), LevelGift.ring);
    // A jump across several tens still tells one star.
    expect(LevelRewards.giftBetween(13, 88), LevelGift.star);
  });
}
