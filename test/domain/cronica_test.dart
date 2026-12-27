import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/domain/lore/cronica_sunny.dart';
import 'package:constelar/domain/lore/lazos.dart';
import 'package:constelar/domain/lore/lore_texts.dart';
import 'package:constelar/domain/usurpadores/naturaleza.dart';
import 'package:constelar/domain/usurpadores/usurpador.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/l10n/l10n.dart';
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
      expect(Cronica.openAt(Cronica.finalLevel - 1), 59);
      expect(Cronica.openAt(Cronica.finalLevel), 60);
      expect(Cronica.chapters.last.chapter.title, 'Trascender');
    },
  );

  test("Sunny's half: five tomes on Sunny's own level, up to the top", () {
    expect(CronicaSunny.tomos, hasLength(5));
    expect(CronicaSunny.chapters, hasLength(30));
    final levels = [for (final c in CronicaSunny.chapters) c.level];
    expect(levels.first, 1);
    expect(levels.last, Cronica.finalLevel);
    for (var i = 1; i < levels.length; i++) {
      expect(levels[i], greaterThan(levels[i - 1]), reason: '${i + 1}');
    }
    // The first tome before Nv. 50: a few movies, not a year.
    expect(CronicaSunny.openAt(50), greaterThanOrEqualTo(6));
    expect(
      CronicaSunny.chapters[CronicaSunny.blackWall].chapter.title,
      'La pared negra',
    );
    for (final c in CronicaSunny.chapters) {
      for (final t in [c.chapter.title, ...c.chapter.paragraphs]) {
        expect(forbidden.hasMatch(t), isFalse, reason: 'chapter ${c.index}');
      }
    }
  });

  test('a translation without a half of the lore leaves it in Spanish', () {
    const lore = LoreTexts.translated({
      'sunny': [
        {
          'title': 'The light that is watched',
          'chapters': [
            ['The white wall', 'One.'],
          ],
        },
      ],
    });
    expect(lore.tomoTitle(CronicaSunny.tomos[0]), 'The light that is watched');
    expect(lore.chapter(CronicaSunny.chapters[0]).title, 'The white wall');
    expect(
      lore.chapter(CronicaSunny.chapters[1]).title,
      CronicaSunny.chapters[1].chapter.title,
    );
    expect(lore.tomoTitle(Cronica.tomos[0]), Cronica.tomos[0].title);
  });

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

  test('each of the 18 of Sunny has a chapter about their house there, '
      'before the closing one, opened by the white wall', () {
    final home = {
      for (final u in UsurpadorCatalog.all)
        if (u.story.any((ch) => ch.afterSunny != null)) u.id: u,
    };
    expect(home, hasLength(18));
    for (final u in home.values) {
      final at = u.story.indexWhere((ch) => ch.afterSunny != null);
      expect(at, u.story.length - 2, reason: u.id);
      expect(u.story[at].afterSunny, inInclusiveRange(1, 30));
      for (final t in [u.story[at].title, ...u.story[at].paragraphs]) {
        expect(forbidden.hasMatch(t), isFalse, reason: '${u.id}: $t');
      }
    }
  });

  test(
    'every Usurpador has a class, a power and a lineage, in each language',
    () {
      expect(Naturaleza.of.keys, {for (final u in UsurpadorCatalog.all) u.id});
      for (final lang in AppLocalizations.supportedLocales) {
        final l = lookupAppLocalizations(lang);
        for (final MapEntry(key: id, value: what) in Naturaleza.of.entries) {
          expect(l.claseOf(id), isNotEmpty, reason: '$lang $id');
          expect(l.linajeName(what.linaje.name), isNotEmpty, reason: id);
          expect(what.poderes, isNotEmpty);
          for (final p in what.poderes) {
            expect(l.poderName(p.name), isNotEmpty, reason: '$lang $p');
          }
        }
      }
    },
  );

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
