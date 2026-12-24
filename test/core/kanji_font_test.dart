import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// The characters a TrueType font has glyphs for, from its `cmap` table
/// (formats 4 and 12, the ones fonts carry for Unicode).
Set<int> _covered(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  final tables = d.getUint16(4);
  var cmap = -1;
  for (var i = 0; i < tables; i++) {
    final rec = 12 + i * 16;
    if (String.fromCharCodes(bytes.sublist(rec, rec + 4)) == 'cmap') {
      cmap = d.getUint32(rec + 8);
    }
  }
  expect(cmap, isNot(-1));
  final out = <int>{};
  final subtables = d.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final at = cmap + d.getUint32(cmap + 4 + i * 8 + 4);
    switch (d.getUint16(at)) {
      case 4:
        final segs = d.getUint16(at + 6) ~/ 2;
        final ends = at + 14, starts = ends + segs * 2 + 2;
        for (var s = 0; s < segs; s++) {
          final end = d.getUint16(ends + s * 2);
          final start = d.getUint16(starts + s * 2);
          if (start == 0xFFFF) continue;
          for (var c = start; c <= end; c++) {
            out.add(c);
          }
        }
      case 12:
        final groups = d.getUint32(at + 12);
        for (var g = 0; g < groups; g++) {
          final start = d.getUint32(at + 16 + g * 12);
          final end = d.getUint32(at + 20 + g * 12);
          for (var c = start; c <= end; c++) {
            out.add(c);
          }
        }
    }
  }
  return out;
}

bool _cjk(int c) =>
    (c >= 0x3000 && c <= 0x9FFF) ||
    (c >= 0xF900 && c <= 0xFAFF) ||
    (c >= 0xFF00 && c <= 0xFFEF);

void main() {
  test('the bundled Shippori Mincho has every kanji the app draws', () {
    final font = _covered(
      File('assets/google_fonts/ShipporiMincho-Regular.ttf').readAsBytesSync(),
    );
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.contains('${Platform.pathSeparator}l10n')) continue;
      // The words Buscar understands when typed: read, never drawn.
      if (f.path.endsWith('search_intent.dart')) continue;
      for (final c in f.readAsStringSync().runes) {
        if (_cjk(c) && !font.contains(c)) {
          missing.add('${String.fromCharCode(c)} (${f.path})');
        }
      }
    }
    // Cut the font again with these: see pubspec.yaml.
    expect(missing, isEmpty);
    // And the check itself reads the font: the avatar's own is there.
    expect(font.contains('面'.runes.single), isTrue);
  });
}
