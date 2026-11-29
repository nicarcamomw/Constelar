import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/progress/avatar_frame.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every rank opens exactly one frame, and keeps the ones below', () {
    expect(AvatarFrame.values.map((f) => f.rank).toSet(), Rank.values.toSet());
    expect(AvatarFrame.of(Rank.astronomo), AvatarFrame.constelacion);
    expect(AvatarFrame.orbita.unlockedBy(Rank.controlador), isFalse);
    expect(AvatarFrame.orbita.unlockedBy(Rank.cartografo), isTrue);
    expect(AvatarFrame.luz.unlockedBy(Rank.controlador), isTrue);
  });

  test('stored by name, the plain one when unknown', () {
    expect(AvatarFrame.byName('brasa'), AvatarFrame.brasa);
    expect(AvatarFrame.byName(null), AvatarFrame.luz);
    expect(AvatarFrame.byName('nada'), AvatarFrame.luz);
  });
}
