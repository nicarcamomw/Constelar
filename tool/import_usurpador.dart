// Turns a Usurpador illustration on a white background into a transparent
// asset for the app:
//
//   dart run tool/import_usurpador.dart "<image.jpg>" <id>          full body
//   dart run tool/import_usurpador.dart "<image.jpg>" <id> rostro   portrait
//
// Full body: assets/usurpadores/<id>.webp (750x1000). Portrait (the face):
// tool/usurpador_rostros/<id>_rostro.webp (510x637), outside the app; the
// avatar is cut from it by tool/usurpador_avatars.py. Lossless
// WebP: the same pixels as a PNG, about a third lighter. Needs `cwebp`
// (libwebp) on the PATH. Originals live in Usurpadores/<rareza>/; one from
// anywhere else is kept in tool/usurpador_sources/ to redo it later.
//
// The white is removed only where it touches the edge of the picture (a
// flood fill), so the highlights inside the figure stay; around the art,
// white turns into transparency smoothly ("color to alpha"), keeping the
// dust and sparkles soft.
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Pixels lighter than this (on every channel) count as background.
const _light = 200;

/// Canvas and the box the art is fitted into, centered.
typedef _Frame = ({int w, int h, int fitW, int fitH});
const _full = (w: 750, h: 1000, fitW: 720, fitH: 980);
const _rostro = (w: 510, h: 637, fitW: 440, fitH: 560);

void main(List<String> args) {
  if (args.length < 2 || args.length > 3 || (args.length == 3 && args[2] != 'rostro')) {
    stderr.writeln('usage: dart run tool/import_usurpador.dart <image> <id> [rostro]');
    exit(64);
  }
  final src = img.decodeImage(File(args[0]).readAsBytesSync());
  if (src == null) {
    stderr.writeln('could not read ${args[0]}');
    exit(65);
  }
  final _Frame f = args.length == 3 ? _rostro : _full;
  final name = args.length == 3 ? '${args[1]}_rostro' : args[1];
  final out = _cutOut(src.convert(numChannels: 4));
  final cropped = _cropToContent(out, pad: 12);
  final scale = math.min(f.fitW / cropped.width, f.fitH / cropped.height);
  final art = img.copyResize(
    cropped,
    width: (cropped.width * scale).round(),
    height: (cropped.height * scale).round(),
    interpolation: img.Interpolation.cubic,
  );
  final resized = img.Image(width: f.w, height: f.h, numChannels: 4);
  img.compositeImage(resized, art, dstX: (f.w - art.width) ~/ 2, dstY: (f.h - art.height) ~/ 2);
  // Originals in Usurpadores/ are already in the repo; keep a copy only of
  // ones that come from elsewhere.
  final fromFolder = File(args[0]).absolute.path.replaceAll('\\', '/').contains('/Usurpadores/');
  if (!fromFolder) {
    Directory('tool/usurpador_sources').createSync(recursive: true);
    File(args[0]).copySync('tool/usurpador_sources/$name${args[0].substring(args[0].lastIndexOf('.'))}');
  }
  final dir = args.length == 3 ? 'tool/usurpador_rostros' : 'assets/usurpadores';
  final path = '$dir/$name.webp';
  Directory(dir).createSync(recursive: true);
  final png = File('${Directory.systemTemp.path}/$name.png')..writeAsBytesSync(img.encodePng(resized, level: 6));
  try {
    final r = Process.runSync('cwebp', ['-quiet', '-lossless', '-z', '9', '-exact', png.path, '-o', path]);
    if (r.exitCode != 0) {
      stderr.writeln('cwebp failed: ${r.stderr}');
      exit(70);
    }
  } on ProcessException {
    stderr.writeln('cwebp not found: install libwebp (https://developers.google.com/speed/webp/download) and put it on the PATH');
    exit(69);
  } finally {
    png.deleteSync();
  }
  stdout.writeln('$path  ${resized.width}x${resized.height}  ${(File(path).lengthSync() / 1024).round()} KB');
}

img.Image _cutOut(img.Image im) {
  final w = im.width, h = im.height;
  final seen = List<bool>.filled(w * h, false);
  final stack = <int>[];
  bool isLight(int x, int y) {
    final p = im.getPixel(x, y);
    return p.r >= _light && p.g >= _light && p.b >= _light;
  }

  // The paper is rarely pure white (JPEG keeps it near 250): measure it on
  // the border, and treat anything within a few steps of it as fully
  // transparent, or a faint veil covers the whole rectangle.
  final border = <int>[];
  for (var x = 0; x < w; x += 4) {
    for (final y in [0, h - 1]) {
      final p = im.getPixel(x, y);
      border.add(math.min(p.r, math.min(p.g, p.b)).toInt());
    }
  }
  border.sort();
  final paper = border[border.length ~/ 2];
  final clear = (paper - 10).toDouble(); // at or above: transparent
  stdout.writeln('paper: $paper, transparent from $clear');

  for (var x = 0; x < w; x++) {
    stack
      ..add(x)
      ..add((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    stack
      ..add(y * w)
      ..add(y * w + w - 1);
  }
  void flood() {
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      if (seen[i]) continue;
      final x = i % w, y = i ~/ w;
      if (!isLight(x, y)) continue;
      seen[i] = true;
      final p = im.getPixel(x, y);
      // Color to alpha against the paper: how far from it is how opaque.
      final minC = math.min(p.r, math.min(p.g, p.b)).toDouble();
      final a = ((clear - minC) / (clear - _light)).clamp(0.0, 1.0);
      if (a <= 0.03) {
        p
          ..a = 0
          ..r = 0
          ..g = 0
          ..b = 0;
      } else {
        // Halfway between the exact un-mix (right over white) and the original
        // light: on a dark sky the mist reads as glow, not as gray smoke.
        double un(num c) => (((c - paper * (1 - a)) / a).clamp(0, 255) + c) / 2;
        p
          ..r = un(p.r)
          ..g = un(p.g)
          ..b = un(p.b)
          ..a = (a * 255).round();
      }
      if (x > 0) stack.add(i - 1);
      if (x < w - 1) stack.add(i + 1);
      if (y > 0) stack.add(i - w);
      if (y < h - 1) stack.add(i + w);
    }
  }

  flood();

  // Pockets of paper the edge can't reach (between a ribbon and the cape):
  // paper-white, unsaturated blobs bigger than a sparkle are background too.
  bool isPaper(int i) {
    final p = im.getPixel(i % w, i ~/ w);
    final lo = math.min(p.r, math.min(p.g, p.b)), hi = math.max(p.r, math.max(p.g, p.b));
    return p.a == 255 && lo >= clear && hi - lo <= 14;
  }

  final visited = List<bool>.filled(w * h, false);
  final minPocket = (w * h) ~/ 20000; // ~215 px on a 1792x2400 picture
  var pockets = 0;
  for (var start = 0; start < w * h; start++) {
    if (seen[start] || visited[start] || !isPaper(start)) continue;
    final blob = <int>[start];
    visited[start] = true;
    for (var k = 0; k < blob.length; k++) {
      final i = blob[k], x = i % w, y = i ~/ w;
      for (final n in [if (x > 0) i - 1, if (x < w - 1) i + 1, if (y > 0) i - w, if (y < h - 1) i + w]) {
        if (!visited[n] && !seen[n] && isPaper(n)) {
          visited[n] = true;
          blob.add(n);
        }
      }
    }
    if (blob.length >= minPocket) {
      pockets++;
      stack.addAll(blob);
    }
  }
  flood();
  stdout.writeln('enclosed pockets removed: $pockets');
  return im;
}

img.Image _cropToContent(img.Image im, {required int pad}) {
  var minX = im.width, minY = im.height, maxX = 0, maxY = 0;
  for (final p in im) {
    if (p.a > 24) {
      minX = math.min(minX, p.x);
      maxX = math.max(maxX, p.x);
      minY = math.min(minY, p.y);
      maxY = math.max(maxY, p.y);
    }
  }
  final x = math.max(0, minX - pad), y = math.max(0, minY - pad);
  return img.copyCrop(
    im,
    x: x,
    y: y,
    width: math.min(im.width, maxX + pad) - x,
    height: math.min(im.height, maxY + pad) - y,
  );
}
