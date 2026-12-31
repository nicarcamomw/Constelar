import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';

/// An animated vector of Android's (`res/drawable*/…xml`), drawn as the phone
/// draws it at any moment: enough of it for the launch screen's eclipse, to
/// compare it with what the app draws next.
class AndroidVector {
  AndroidVector.read(String res, String file)
    : _res = res,
      _root = _Node.parse(File('$res/$file').readAsStringSync()) {
    for (final target in _root.all('target')) {
      _moves[target['name']!] = [
        for (final a in target.all('objectAnimator')) _Move(a, _curve),
      ];
    }
  }

  final String _res;
  final _Node _root;
  final _moves = <String, List<_Move>>{};

  _Node get _vector => _root.all('vector').first;

  /// How long it lives, in milliseconds.
  double get lasts =>
      _moves.values.expand((m) => m).map((m) => m.end).reduce(math.max);

  Curve _curve(String name) {
    if (name.endsWith('linear')) return Curves.linear;
    if (name.endsWith('accelerate_decelerate')) return const _Default();
    final path = _Node.parse(
      File('$_res/${name.substring(1)}.xml').readAsStringSync(),
    );
    double at(String key) => double.parse(path[key]!);
    return Cubic(
      at('controlX1'),
      at('controlY1'),
      at('controlX2'),
      at('controlY2'),
    );
  }

  double _now(_Node node, String key, double ms, [double otherwise = 0]) {
    var value = double.parse(node[key] ?? '$otherwise');
    final moves = _moves[node['name']];
    if (moves == null) return value;
    for (final m in moves) {
      if (m.property == key && ms >= m.start) value = m.at(ms);
    }
    return value;
  }

  /// At [ms], round the middle of its box.
  void draw(ui.Canvas canvas, double ms) {
    canvas
      ..save()
      ..translate(
        -double.parse(_vector['viewportWidth']!) / 2,
        -double.parse(_vector['viewportHeight']!) / 2,
      );
    _inside(canvas, _vector, ms);
    canvas.restore();
  }

  void _inside(ui.Canvas canvas, _Node node, double ms) {
    for (final n in node.children) {
      switch (n.tag) {
        case 'group':
          final x = _now(n, 'pivotX', ms), y = _now(n, 'pivotY', ms);
          canvas
            ..save()
            ..translate(
              _now(n, 'translateX', ms) + x,
              _now(n, 'translateY', ms) + y,
            )
            ..rotate(_now(n, 'rotation', ms) * math.pi / 180)
            ..scale(_now(n, 'scaleX', ms, 1), _now(n, 'scaleY', ms, 1))
            ..translate(-x, -y);
          _inside(canvas, n, ms);
          canvas.restore();
        case 'clip-path':
          canvas.clipPath(_path(n['pathData']!));
        case 'path':
          final alpha = _now(n, 'fillAlpha', ms, 1).clamp(0.0, 1.0);
          final paint = ui.Paint();
          final gradient = n.all('gradient').firstOrNull;
          if (gradient == null) {
            final c = _color(n['fillColor']!);
            paint.color = c.withValues(alpha: c.a * alpha);
          } else {
            paint
              ..color = ui.Color.fromRGBO(0, 0, 0, alpha)
              ..shader = _gradient(gradient);
          }
          canvas.drawPath(_path(n['pathData']!), paint);
      }
    }
  }

  static ui.Gradient _gradient(_Node g) {
    double at(String key) => double.parse(g[key]!);
    final items = g.all('item').toList();
    final colors = [for (final i in items) _color(i['color']!)];
    final stops = [for (final i in items) double.parse(i['offset']!)];
    return g['type'] == 'radial'
        ? ui.Gradient.radial(
            ui.Offset(at('centerX'), at('centerY')),
            at('gradientRadius'),
            colors,
            stops,
          )
        : ui.Gradient.linear(
            ui.Offset(at('startX'), at('startY')),
            ui.Offset(at('endX'), at('endY')),
            colors,
            stops,
          );
  }

  static ui.Color _color(String hex) => ui.Color(
    int.parse(hex.substring(1), radix: 16) | (hex.length == 7 ? 0xFF000000 : 0),
  );

  static final _token = RegExp(r'[MLAaz]|-?[\d.]+');

  static ui.Path _path(String data) {
    final path = ui.Path();
    final t = [for (final m in _token.allMatches(data)) m[0]!];
    var i = 0, command = '';
    double next() => double.parse(t[i++]);
    while (i < t.length) {
      if (RegExp('[a-zA-Z]').hasMatch(t[i])) command = t[i++];
      switch (command) {
        case 'M':
          path.moveTo(next(), next());
        case 'L':
          path.lineTo(next(), next());
        case 'A' || 'a':
          final radius = ui.Radius.elliptical(next(), next());
          next();
          final large = next() == 1, clockwise = next() == 1;
          final to = ui.Offset(next(), next());
          (command == 'A' ? path.arcToPoint : path.relativeArcToPoint)(
            to,
            radius: radius,
            largeArc: large,
            clockwise: clockwise,
          );
        case 'z':
          path.close();
      }
    }
    return path;
  }
}

/// Android's own curve for what doesn't say another.
class _Default extends Curve {
  const _Default();

  @override
  double transformInternal(double t) => (1 - math.cos(math.pi * t)) / 2;
}

class _Move {
  _Move(_Node a, Curve Function(String) curve)
    : property = a['propertyName']!,
      from = double.parse(a['valueFrom']!),
      to = double.parse(a['valueTo']!),
      start = double.parse(a['startOffset']!),
      length = double.parse(a['duration']!),
      again = int.parse(a['repeatCount'] ?? '0'),
      back = a['repeatMode'] == 'reverse',
      curve = curve(a['interpolator']!);

  final String property;
  final double from, to, start, length;
  final int again;
  final bool back;
  final Curve curve;

  double get end => start + length * (again + 1);

  double at(double ms) {
    final t = (ms - start) / length;
    final turn = math.min(t.floor(), again);
    final way = (t - turn).clamp(0.0, 1.0);
    final v = curve.transform(back && turn.isOdd ? 1 - way : way);
    return from + (to - from) * v;
  }
}

/// A piece of an Android resource file.
class _Node {
  _Node(this.tag, this._said);

  factory _Node.parse(String xml) {
    final root = _Node('', const {});
    final open = [root];
    final clean = xml.replaceAll(RegExp(r'<!--[\s\S]*?-->|<\?[\s\S]*?\?>'), '');
    for (final m in RegExp(r'<(/?)([\w:-]+)([^>]*?)(/?)>').allMatches(clean)) {
      if (m[1]!.isNotEmpty) {
        open.removeLast();
        continue;
      }
      final node = _Node(m[2]!, {
        for (final a in RegExp(r'(?:\w+:)?(\w+)="([^"]*)"').allMatches(m[3]!))
          a[1]!: a[2]!,
      });
      open.last.children.add(node);
      if (m[4]!.isEmpty) open.add(node);
    }
    return root.children.single;
  }

  final String tag;
  final Map<String, String> _said;
  final children = <_Node>[];

  String? operator [](String key) => _said[key];

  Iterable<_Node> all(String tag) sync* {
    for (final c in children) {
      if (c.tag == tag) yield c;
      yield* c.all(tag);
    }
  }
}
