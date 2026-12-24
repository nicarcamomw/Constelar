import 'package:constelar/domain/catalog/catalog.dart';
import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("Constelar's and IGDB's names fall in the right family", () {
    final f = PlatformFamily.of;
    expect(f('PlayStation 5'), PlatformFamily.playstation);
    expect(f('PlayStation Vita'), PlatformFamily.playstation);
    expect(f('Xbox Series S'), PlatformFamily.xbox);
    expect(f('Xbox 360'), PlatformFamily.xbox);
    expect(f('Switch 2'), PlatformFamily.nintendo);
    expect(f('Nintendo Switch'), PlatformFamily.nintendo);
    expect(f('PC'), PlatformFamily.pc);
    expect(f('PC (Windows)'), PlatformFamily.pc);
    expect(f('Mac'), PlatformFamily.pc);
    expect(f('Steam Deck'), PlatformFamily.steamDeck);
    expect(f('Móvil'), PlatformFamily.mobile);
    expect(f('iOS'), PlatformFamily.mobile);
    expect(f('Retro'), PlatformFamily.retro);
    // An old handheld isn't drawn as a Switch.
    expect(f('Nintendo 3DS'), isNull);
    expect(f('Otra'), isNull);
  });

  test('every catalog platform but "Otra" has a mark', () {
    for (final p in Catalog.platforms) {
      if (p == 'Otra') continue;
      expect(PlatformFamily.of(p), isNotNull, reason: p);
    }
  });

  test('families come once each, in a fixed order', () {
    expect(
      PlatformFamily.ofAll([
        'PC',
        'Switch',
        'PlayStation 4',
        'PlayStation 5',
        'Xbox Series X',
        'Xbox Series S',
      ]),
      [
        PlatformFamily.playstation,
        PlatformFamily.xbox,
        PlatformFamily.nintendo,
        PlatformFamily.pc,
      ],
    );
  });

  test("IGDB's names for the old consoles are Retro, as the backend has "
      'them', () {
    for (final name in [
      'Nintendo Entertainment System',
      'Super Nintendo Entertainment System',
      'Family Computer',
      'Super Famicom',
      'PlayStation Vita',
      'PlayStation 2',
      'Game Boy Advance',
      'SNES',
    ]) {
      expect(catalogPlatform(name), 'Retro', reason: name);
    }
    expect(catalogPlatform('PlayStation 5'), 'PlayStation 5');
    expect(catalogPlatform('Nintendo Switch'), 'Switch');
    expect(catalogPlatform('PlayStation VR2'), isNull);
  });
}
