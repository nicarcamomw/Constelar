// Turns a mask illustration on a white background into a transparent
// asset for the app:
//
//   dart run tool/import_mask.dart "<image.jpg>" <id>
//
// writes assets/masks/<id>.png (510x637, like the masks from Tsuki) and
// keeps the original in tool/mask_sources/ to redo it at another size.
// The white is removed only where it touches the edge of the picture (a
// flood fill), so the highlights inside the face stay; around the art, white turns into transparency smoothly
// ("color to alpha"), keeping the dust and sparkles soft.
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Pixels lighter than this (on every channel) count as background.
const _light = 200;

/// The canvas every mask shares (the same as Tsuki's), and the box the
/// art is fitted into, centered.
const _w = 510, _h = 637, _fitW = 440, _fitH = 560;

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tool/import_mask.dart <image> <id>');
    exit(64);
  }
  final src = img.decodeImage(File(args[0]).readAsBytesSync());
  if (src == null) {
    stderr.writeln('could not read ${args[0]}');
    exit(65);
  }
  final out = _cutOut(src.convert(numChannels: 4));
  final cropped = _cropToContent(out, pad: 12);
  final scale = math.min(_fitW / cropped.width, _fitH / cropped.height);
  final art = img.copyResize(
    cropped,
    width: (cropped.width * scale).round(),
    height: (cropped.height * scale).round(),
    interpolation: img.Interpolation.cubic,
  );
  final resized = img.Image(width: _w, height: _h, numChannels: 4);
  img.compositeImage(resized, art, dstX: (_w - art.width) ~/ 2, dstY: (_h - art.height) ~/ 2);
  Directory('tool/mask_sources').createSync(recursive: true);
  File(args[0]).copySync('tool/mask_sources/${args[1]}${args[0].substring(args[0].lastIndexOf('.'))}');
  final path = 'assets/masks/${args[1]}.png';
  Directory('assets/masks').createSync(recursive: true);
  File(path).writeAsBytesSync(img.encodePng(resized, level: 9));
  stdout.writeln('$path  ${resized.width}x${resized.height}');
}

img.Image _cutOut(img.Image im) {
  final w = im.width, h = im.height;
  final seen = List<bool>.filled(w * h, false);
  final stack = <int>[];
  bool isLight(int x, int y) {
    final p = im.getPixel(x, y);
    return p.r >= _light && p.g >= _light && p.b >= _light;
  }

  for (var x = 0; x < w; x++) {
    stack..add(x)..add((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    stack..add(y * w)..add(y * w + w - 1);
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    if (seen[i]) continue;
    final x = i % w, y = i ~/ w;
    if (!isLight(x, y)) continue;
    seen[i] = true;
    final p = im.getPixel(x, y);
    // Color to alpha against white: how far from white is how opaque.
    final minC = math.min(p.r, math.min(p.g, p.b)).toDouble();
    final a = ((255 - minC) / (255 - _light)).clamp(0.0, 1.0);
    if (a <= 0.02) {
      p
        ..a = 0
        ..r = 0
        ..g = 0
        ..b = 0;
    } else {
      double un(num c) => ((c - 255 * (1 - a)) / a).clamp(0, 255);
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
