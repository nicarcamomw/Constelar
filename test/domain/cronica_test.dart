import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final forbidden = RegExp(
    r'\b(jug\w*|juegos?|partidas?)\b',
    caseSensitive: false,
  );

  test('five tomes, thirty chapters, one lit per level', () {
    expect(Cronica.tomos, hasLength(5));
    expect(Cronica.chapters, hasLength(30));
    expect(
      [for (final c in Cronica.chapters) c.level],
      [for (var i = 1; i <= 30; i++) i],
    );
    expect(Cronica.openAt(1), 1);
    expect(Cronica.openAt(12), 12);
    expect(Cronica.openAt(99), 30);
    expect(Cronica.chapters[4].openAt(4), isFalse);
    expect(Cronica.chapters[4].openAt(5), isTrue);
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
