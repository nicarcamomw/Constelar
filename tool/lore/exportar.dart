// Writes the lore in Spanish, one text file per piece, in the same shape the
// translations have (tool/lore/en, tool/lore/ja): what a translator reads.
//
//   dart run tool/lore/exportar.dart <folder>
import 'dart:io';

import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/domain/lore/cronica_sunny.dart';
import 'package:constelar/domain/lore/duelos.dart';
import 'package:constelar/domain/lore/hermandades.dart';
import 'package:constelar/domain/lore/lazos.dart';
import 'package:constelar/domain/usurpadores/usurpador.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';

void main(List<String> args) {
  final folder = Directory(args.single)..createSync(recursive: true);
  void write(String name, Iterable<String> lines) =>
      File('${folder.path}/$name.txt')
          .writeAsStringSync('${lines.join('\n')}\n');
  Iterable<String> chapter(StoryChapter c) => ['# ${c.title}', ...c.paragraphs];
  Iterable<String> tomo(Tomo t) => [
    '= ${t.title}',
    '= ${t.subtitle}',
    for (final c in t.chapters) ...chapter(c),
  ];

  for (final (i, t) in Cronica.tomos.indexed) {
    write('tomo${'${i + 1}'.padLeft(2, '0')}', tomo(t));
  }
  for (final (i, t) in CronicaSunny.tomos.indexed) {
    write('sunny${i + 1}', tomo(t));
  }
  for (final u in UsurpadorCatalog.all) {
    write('us_${u.id}', [
      '= ${u.name}',
      '= ${u.epithet}',
      '= ${u.hint}',
      for (final c in u.story) ...chapter(c),
    ]);
  }
  write('lazos', [
    for (final z in Lazos.all) ...['@ ${z.id}', ...chapter(z.chapter)],
  ]);
  write('duelos', [
    for (final d in Duelos.all) ...[
      '@ ${d.id}',
      '= ${d.why}',
      ...chapter(d.chapter),
    ],
  ]);
  write('hermandades', [
    for (final h in Hermandades.all) ...[
      '@ ${h.id}',
      '= ${h.line}',
      ...chapter(h.chapter),
    ],
  ]);
}
