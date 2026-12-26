import 'dart:math' as math;

import 'package:constelar/domain/lore/duelos.dart';
import 'package:constelar/domain/lore/hermandades.dart';
import 'package:constelar/domain/lore/lazos.dart';
import 'package:constelar/domain/lore/lore_texts.dart';
import 'package:constelar/domain/lore/mapa_lazos.dart';
import 'package:constelar/domain/usurpadores/casa.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each Usurpador has one house: 21 of Tsuki, 18 of Sunny', () {
    final sunny = UsurpadorCatalog.all.where((u) => u.casa == Casa.sunny);
    expect(sunny, hasLength(18));
    expect(UsurpadorCatalog.all, hasLength(39));
  });

  test(
    'the map has everyone, on their own side, and no two on top of each other',
    () {
      const places = MapaLazos.places;
      expect(places.keys.toSet(), {for (final u in UsurpadorCatalog.all) u.id});
      for (final u in UsurpadorCatalog.all) {
        final (x, y) = places[u.id]!;
        expect(x, inInclusiveRange(0.08, 0.92), reason: u.id);
        expect(
          y,
          inInclusiveRange(0.06, MapaLazos.height - 0.06),
          reason: u.id,
        );
        expect(y < MapaLazos.horizon, u.casa == Casa.sunny, reason: u.id);
        for (final v in UsurpadorCatalog.all) {
          if (v.id == u.id) continue;
          final (a, b) = places[v.id]!;
          final d = math.sqrt((x - a) * (x - a) + (y - b) * (y - b));
          expect(d, greaterThan(0.16), reason: '${u.id} and ${v.id}');
        }
      }
    },
  );

  test('no line of the map passes behind a third face', () {
    for (final z in Lazos.all) {
      final (ax, ay) = MapaLazos.places[z.a]!;
      final (bx, by) = MapaLazos.places[z.b]!;
      final dx = bx - ax, dy = by - ay;
      for (final MapEntry(:key, value: (px, py)) in MapaLazos.places.entries) {
        if (z.involves(key)) continue;
        final t = (((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy))
            .clamp(0.0, 1.0);
        final ox = px - ax - t * dx, oy = py - ay - t * dy;
        expect(
          math.sqrt(ox * ox + oy * oy),
          greaterThan(0.06),
          reason: '$key is over ${z.id}: run tool/lore/mapa.py',
        );
      }
    }
  });

  test('duels are between two that exist, won by one of them or by no one', () {
    expect({for (final d in Duelos.all) d.id}, hasLength(Duelos.all.length));
    for (final d in Duelos.all) {
      expect(d.a, isNot(d.b));
      expect(UsurpadorCatalog.byId(d.a), isNotNull, reason: d.id);
      expect(UsurpadorCatalog.byId(d.b), isNotNull, reason: d.id);
      expect([d.a, d.b, null], contains(d.winner), reason: d.id);
      expect(d.why, isNotEmpty);
      expect(d.chapter.paragraphs, isNotEmpty);
      expect(d.chapter.after ?? 1, inInclusiveRange(1, 60));
      expect(d.openWith([d.a]), isFalse);
      expect(d.openWith([d.a, d.b]), isTrue);
    }
    expect(Duelos.all.where((d) => d.winner == null), isNotEmpty);
    expect(Duelos.all.where((d) => d.winner != null), isNotEmpty);
  });

  test('a brotherhood opens only with all of its members', () {
    expect({
      for (final h in Hermandades.all) h.id,
    }, hasLength(Hermandades.all.length));
    for (final h in Hermandades.all) {
      expect(h.members.length, greaterThan(2), reason: h.id);
      expect(h.members.toSet(), hasLength(h.members.length));
      for (final m in h.members) {
        expect(UsurpadorCatalog.byId(m), isNotNull, reason: '${h.id}: $m');
      }
      expect(h.openWith(h.members.skip(1)), isFalse);
      expect(h.openWith(h.members), isTrue);
      expect(h.chapter.after ?? 1, inInclusiveRange(1, 60));
    }
  });

  test('a translation of a duel and a brotherhood is used, the rest stays in Spanish', () {
    final d = Duelos.all.first, h = Hermandades.all.first;
    final lore = LoreTexts.translated({
      'duelos': {
        d.id: {
          'line': 'Why',
          'story': ['Fury', 'One.'],
        },
      },
    });
    expect(lore.duelo(d).title, 'Fury');
    expect(lore.duelo(d).after, d.chapter.after);
    expect(lore.dueloWhy(d), 'Why');
    expect(lore.hermandad(h), same(h.chapter));
    expect(lore.hermandadLine(h), h.line);
  });
}
