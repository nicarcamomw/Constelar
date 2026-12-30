import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/ambiente/home_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tsuki = Ambiente.tsuki, sunny = Ambiente.sunny;

  test('as it comes, nothing is written; each world has its own pieces', () {
    for (final a in Ambiente.values) {
      final usual = HomeLayout.usual(a);
      expect((usual.encode(), usual.isUsual), ('', true));
      for (final raw in [null, '', 'nada', '-', ',,']) {
        expect(HomeLayout.parse(a, raw).order, HomeCard.of(a));
      }
    }
    expect(HomeCard.of(sunny), isNot(contains(HomeCard.sleeping)));
    expect(HomeCard.of(tsuki), HomeCard.values);
  });

  test('moved and turned off, it reads back the same', () {
    final l = HomeLayout.usual(sunny)
        .moved(5, 0)
        .withCard(HomeCard.year, on: false);
    expect(l.encode(), 'travesias,glance,-year,metas,week,memory');
    final back = HomeLayout.parse(sunny, l.encode());
    expect(back.order, l.order);
    expect(back.off, {HomeCard.year});
    expect(back.shown, isNot(contains(HomeCard.year)));
    expect(back.withCard(HomeCard.year, on: true).moved(0, 5).isUsual, isTrue);
  });

  test('a piece newer than the arrangement goes after its usual neighbour; '
      'unknown and repeated names are skipped', () {
    final l = HomeLayout.parse(
      tsuki,
      'liked,week,siestas,-year,week,glance,travesias,now,sleeping',
    );
    expect(l.order, [
      HomeCard.liked,
      HomeCard.week,
      HomeCard.memory,
      HomeCard.year,
      HomeCard.metas,
      HomeCard.glance,
      HomeCard.travesias,
      HomeCard.sleeping,
    ]);
    expect(l.off, {HomeCard.year});
    // One of the other world's isn't this one's.
    expect(
      HomeLayout.parse(sunny, 'liked,travesias').order.first,
      HomeCard.glance,
    );
  });
}
