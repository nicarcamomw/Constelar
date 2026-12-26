import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/domain/lore/lazos.dart';
import 'package:constelar/domain/usurpadores/usurpador.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final forbidden = RegExp(
    r'\b(jug\w*|juegos?|partidas?)\b',
    caseSensitive: false,
  );

  test(
    'ten tomes up to Nv. 1000: the first close together, the last far apart',
    () {
      expect(Cronica.tomos, hasLength(10));
      expect(Cronica.chapters, hasLength(60));
      final levels = [for (final c in Cronica.chapters) c.level];
      expect(levels.first, 1);
      expect(levels.last, Cronica.finalLevel);
      expect(Cronica.finalLevel, 1000);
      // A Controller learning the sky gets ten chapters before Nv. 50...
      expect(levels[9], lessThan(50));
      // ...and the gaps only widen toward the top.
      expect(levels[59] - levels[58], greaterThan(levels[2] - levels[1]));
      for (var i = 1; i < levels.length; i++) {
        expect(
          levels[i],
          greaterThan(levels[i - 1]),
          reason: 'chapter ${i + 1}',
        );
      }
      expect(Cronica.openAt(1), 1);
      final fifth = levels[4];
      expect(Cronica.openAt(fifth - 1), 4);
      expect(Cronica.openAt(fifth), 5);
      expect(Cronica.chapters[4].openAt(fifth - 1), isFalse);
      expect(Cronica.chapters[4].openAt(fifth), isTrue);
      expect(Cronica.litAt(fifth)?.index, 4);
      expect(Cronica.litAt(Cronica.finalLevel - 1), isNull);
      expect(Cronica.openAt(Cronica.finalLevel - 1), 59);
      expect(Cronica.openAt(Cronica.finalLevel), 60);
      expect(Cronica.litAt(Cronica.finalLevel)?.chapter.title, 'Trascender');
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

  test('nobody is only a trophy: every Usurpador takes part in the Crónica, more than once', () {
    for (final u in UsurpadorCatalog.all) {
      // "Ignis & Umbra" reads "Ignis y Umbra", or either of them.
      final names = [u.name, ...u.name.split(' & ')];
      final chapters = Cronica.chapters
          .where((c) => c.chapter.paragraphs.any((p) => names.any(p.contains)))
          .length;
      expect(chapters, greaterThanOrEqualTo(2), reason: u.name);
    }
  });

  test('each story closes with what the Crónica owes them, after it is told, and longer for the higher rarities', () {
    final words = <Rarity, List<int>>{};
    for (final u in UsurpadorCatalog.all) {
      final last = u.story.last;
      expect(last.after, inInclusiveRange(30, 60), reason: u.id);
      expect(u.story.where((ch) => ch.after != null), [
        last,
      ], reason: '${u.id}: only the last chapter waits');
      words
          .putIfAbsent(u.rarity, () => [])
          .add(last.paragraphs.join(' ').split(' ').length);
      expect(Lazos.of(u.id), isNotEmpty, reason: '${u.id} has no Lazo');
    }
    double mean(Rarity r) =>
        words[r]!.reduce((a, b) => a + b) / words[r]!.length;
    expect(mean(Rarity.ul), greaterThan(mean(Rarity.ssr)));
    expect(mean(Rarity.ssr), greaterThan(mean(Rarity.sr)));
    expect(mean(Rarity.sr), greaterThan(mean(Rarity.r)));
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
