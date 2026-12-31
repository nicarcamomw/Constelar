// Turns a Usurpador illustration on a white background into a transparent
// asset for the app:
//
//   dart run tool/import_usurpador.dart "<image.jpg>" <id>
//
// Full body: assets/usurpadores/<id>.webp (750x1000). The round avatar is
// cut from the same original by tool/usurpador_avatars.py. Lossless
// WebP: the same pixels as a PNG, about a third lighter. Needs `cwebp`
// (libwebp) on the PATH. Originals live in Usurpadores/<rareza>/; one from
// anywhere else is kept in tool/usurpador_sources/ to redo it later.
//
// The white is removed only where it touches the edge of the picture (a
// flood fill), so the highlights inside the figure stay; around the art,
// white turns into transparency smoothly ("color to alpha"), keeping the
// dust and sparkles soft. Then tool/usurpador_edges.py takes off the pale
// rim this leaves right outside the black outlines.
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Pixels lighter than this (on every channel) count as background.
const _light = 200;

/// Canvas and the box the art is fitted into, centered.
typedef _Frame = ({int w, int h, int fitW, int fitH});
const _full = (w: 750, h: 1000, fitW: 720, fitH: 980);

/// Light painted as white as the paper: where it runs in the original, in its
/// pixels, and how wide, so it isn't taken out with the background.
const _lights = <String, List<({int r, List<(int, int)> path})>>{
  'afelio': [
    // The sun in his chest.
    (r: 70, path: [(850, 785), (850, 786)]),
    // The left palm and what rises from it.
    (r: 10, path: [(374, 862), (324, 884), (280, 906), (258, 931), (261, 969), (292, 1000), (321, 1038), (335, 1081), (335, 1119), (333, 1150)]),
    (r: 18, path: [(333, 1144), (342, 1156)]),
    (r: 7, path: [(355, 1150), (386, 1166), (408, 1200), (422, 1238), (418, 1275), (392, 1300)]),
    (r: 5, path: [(239, 931), (244, 956), (268, 984)]),
    (r: 5, path: [(205, 1016), (200, 1050), (205, 1084), (224, 1119)]),
    // The right palm.
    (r: 22, path: [(1339, 1241), (1349, 1250)]),
    (r: 11, path: [(1339, 1238), (1322, 1197), (1333, 1150), (1361, 1119), (1405, 1102), (1455, 1082), (1486, 1068), (1512, 1044), (1508, 1009), (1533, 978), (1542, 950)]),
    (r: 6, path: [(1361, 1250), (1411, 1225), (1468, 1211), (1498, 1181), (1502, 1138), (1492, 1091)]),
    (r: 5, path: [(1311, 1153), (1255, 1182), (1214, 1216), (1204, 1256), (1208, 1300)]),
    (r: 4, path: [(1299, 1397), (1368, 1420), (1430, 1401), (1480, 1375), (1512, 1325)]),
  ],
};

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tool/import_usurpador.dart <image> <id>');
    exit(64);
  }
  final src = img.decodeImage(File(args[0]).readAsBytesSync());
  if (src == null) {
    stderr.writeln('could not read ${args[0]}');
    exit(65);
  }
  const _Frame f = _full;
  final name = args[1];
  final out = _cutOut(src.convert(numChannels: 4));
  for (final l in _lights[name] ?? const <({int r, List<(int, int)> path})>[]) {
    _keepLight(out, src, l.path, l.r.toDouble());
  }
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
  const dir = 'assets/usurpadores';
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

/// Puts back the light along [path]: whole within [r] of it, fading out to
/// twice as far, so it glows instead of ending in a cut.
void _keepLight(img.Image im, img.Image src, List<(int, int)> path, double r) {
  final xs = path.map((p) => p.$1), ys = path.map((p) => p.$2);
  final reach = (r * 2).ceil();
  for (var y = ys.reduce(math.min) - reach; y <= ys.reduce(math.max) + reach; y++) {
    for (var x = xs.reduce(math.min) - reach; x <= xs.reduce(math.max) + reach; x++) {
      if (x < 0 || y < 0 || x >= im.width || y >= im.height) continue;
      var d = double.infinity;
      for (var i = 1; i < path.length; i++) {
        final (ax, ay) = path[i - 1];
        final dx = path[i].$1 - ax, dy = path[i].$2 - ay, n = dx * dx + dy * dy;
        final t = n == 0 ? 0.0 : (((x - ax) * dx + (y - ay) * dy) / n).clamp(0.0, 1.0);
        d = math.min(d, math.sqrt(math.pow(x - ax - t * dx, 2) + math.pow(y - ay - t * dy, 2)));
      }
      final t = (2 - d / r).clamp(0.0, 1.0), k = t * t * (3 - 2 * t);
      final p = im.getPixel(x, y), o = src.getPixel(x, y);
      if (k * 255 <= p.a) continue;
      p
        ..r = o.r
        ..g = o.g
        ..b = o.b
        ..a = (k * 255).round();
    }
  }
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
