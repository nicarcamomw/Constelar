import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/domain/lore/lazos.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final forbidden = RegExp(
    r'\b(jug\w*|juegos?|partidas?)\b',
    caseSensitive: false,
  );

  test(
    'ten tomes up to Nv. 100: one chapter per level to 30, then spread out',
    () {
      expect(Cronica.tomos, hasLength(10));
      expect(Cronica.chapters, hasLength(60));
      final levels = [for (final c in Cronica.chapters) c.level];
      expect(levels.take(30), [for (var i = 1; i <= 30; i++) i]);
      expect(levels.last, Cronica.finalLevel);
      for (var i = 1; i < levels.length; i++) {
        expect(
          levels[i],
          greaterThan(levels[i - 1]),
          reason: 'chapter ${i + 1}',
        );
      }
      expect(Cronica.openAt(1), 1);
      expect(Cronica.openAt(12), 12);
      expect(Cronica.openAt(30), 30);
      expect(Cronica.openAt(31), 30, reason: 'chapter 31 lights at Nv. 32');
      expect(Cronica.openAt(32), 31);
      expect(Cronica.openAt(99), 59);
      expect(Cronica.openAt(100), 60);
      expect(Cronica.chapters[4].openAt(4), isFalse);
      expect(Cronica.chapters[4].openAt(5), isTrue);
      expect(Cronica.litAt(32)?.index, 30);
      expect(Cronica.litAt(31), isNull);
      expect(Cronica.litAt(100)?.chapter.title, 'Trascender');
    },
  );

  test('Lazos tie two different Usurpadores, open with both, and never talk about playing', () {
    final ids = {for (final u in UsurpadorCatalog.all) u.id};
    expect(Lazos.all, isNotEmpty);
    expect({for (final z in Lazos.all) z.id}, hasLength(Lazos.all.length));
    for (final z in Lazos.all) {
      expect(ids, containsAll([z.a, z.b]), reason: z.id);
      expect(z.a, isNot(z.b));
      expect(z.openWith([z.a]), isFalse);
      expect(z.openWith([z.a, z.b, 'akane']), isTrue);
      expect(Lazos.byId(z.id), same(z));
      for (final t in [z.chapter.title, ...z.chapter.paragraphs]) {
        expect(forbidden.hasMatch(t), isFalse, reason: z.id);
      }
    }
    expect(Lazos.of('kaelen').map((z) => z.id), contains('el-tejado'));
  });

  test(
    'every chapter has a title and paragraphs, and never talks about playing',
    () {
      for (final c in Cronica.chapters) {
        expect(c.chapter.title, isNotEmpty);
        expect(c.chapter.paragraphs, isNotEmpty);
        for (final t in [c.chapter.title, ...c.chapter.paragraphs]) {
          expect(
            forbidden.hasMatch(t),
            isFalse,
            reason: '"${forbidden.firstMatch(t)?[0]}" in chapter ${c.level}',
          );
        }
      }
    },
  );

  test('every Usurpador has a story of their own, and it never talks about playing either', () {
    for (final u in UsurpadorCatalog.all) {
      expect(u.story.length, greaterThanOrEqualTo(3), reason: u.id);
      for (final ch in u.story) {
        for (final t in [ch.title, ...ch.paragraphs]) {
          expect(
            forbidden.hasMatch(t),
            isFalse,
            reason: '${u.id}: "${forbidden.firstMatch(t)?[0]}"',
          );
        }
      }
    }
  });

  test('the stories are woven: every Usurpador is named in the Crónica or in another Usurpador\'s story', () {
    String all(Iterable<String> xs) => xs.join(' ');
    final cronica = all([
      for (final c in Cronica.chapters) ...c.chapter.paragraphs,
    ]);
    for (final u in UsurpadorCatalog.all) {
      final others = all([
        for (final o in UsurpadorCatalog.all)
          if (o.id != u.id)
            for (final ch in o.story) ...ch.paragraphs,
      ]);
      // "Ignis & Umbra" reads "Ignis y Umbra" in prose.
      final names = {u.name, u.name.replaceAll(' & ', ' y ')};
      expect(
        names.any((n) => cronica.contains(n) || others.contains(n)),
        isTrue,
        reason: u.name,
      );
    }
  });
}
