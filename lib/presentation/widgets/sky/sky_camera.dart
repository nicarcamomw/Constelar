import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// What a sky's names are drawn for: the zoom, in small even steps, and the
/// stretch of sky around the screen, in whole tiles.
typedef SkySight = ({double scale, Rect area});

/// Where the screen looks at in a sky that's zoomed and dragged, and its
/// flights from one place to another. Shared by Tsuki's and Sunny's skies.
class SkyCamera {
  SkyCamera(TickerProvider vsync)
    : _fly = AnimationController(vsync: vsync, duration: AppMotion.slow) {
    view.addListener(_look);
    _fly.addListener(() {
      if (_flight != null) view.value = _flight!.value;
    });
  }

  final view = TransformationController();
  final AnimationController _fly;
  Animation<Matrix4>? _flight;

  /// Changes only when what's drawn by it would: the zoom by a step, or the
  /// screen reaching into another tile.
  final sight = ValueNotifier<SkySight>((scale: 1, area: Rect.largest));

  /// The screen's size; [place] and [flyTo] count on it.
  Size viewport = Size.zero;

  /// The sky in tiles of this many units: a title is laid out as the screen
  /// comes near it, not all of the library at once.
  static const _tile = 400.0;

  /// From this zoom on titles show, and only then tiles matter: any further
  /// out the whole sky is drawn, once.
  static const titlesFrom = 0.7;

  double get zoom => view.value.getMaxScaleOnAxis();

  /// The part of the sky on screen, in its own units.
  Rect get window {
    if (viewport.isEmpty) return Rect.largest;
    final at = view.value.getTranslation(), k = zoom;
    return Rect.fromLTWH(
      -at.x / k,
      -at.y / k,
      viewport.width / k,
      viewport.height / k,
    );
  }

  void _look() {
    // About 6 % each step, however far out.
    final scale = math
        .pow(2, (math.log(zoom) / math.ln2 * 12).round() / 12)
        .toDouble();
    var area = Rect.largest;
    if (scale >= titlesFrom && !viewport.isEmpty) {
      final w = window.inflate(80);
      double down(double v) => (v / _tile).floorToDouble() * _tile;
      area = Rect.fromLTRB(
        down(w.left),
        down(w.top),
        down(w.right) + _tile,
        down(w.bottom) + _tile,
      );
    }
    sight.value = (scale: scale, area: area);
  }

  /// The transform that shows [bounds] whole and centred in the screen,
  /// clear of [clear] at its edges.
  Matrix4 framing(
    Rect bounds, {
    required EdgeInsets clear,
    required double min,
    required double max,
  }) {
    final room = clear.deflateSize(viewport);
    final k = math
        .min(room.width / bounds.width, room.height / bounds.height)
        .clamp(min, max);
    return Matrix4.identity()
      ..translateByDouble(
        clear.left + room.width / 2 - bounds.center.dx * k,
        clear.top + room.height / 2 - bounds.center.dy * k,
        0,
        1,
      )
      ..scaleByDouble(k, k, k, 1);
  }

  void place(Matrix4 at) {
    _fly.stop();
    view.value = at;
    _look();
  }

  void flyTo(Matrix4 at) {
    _flight = _fly
        .drive(CurveTween(curve: AppMotion.move))
        .drive(Matrix4Tween(begin: view.value, end: at));
    _fly.forward(from: 0);
  }

  /// A finger takes over.
  void stop() => _fly.stop();

  void dispose() {
    _fly.dispose();
    view.dispose();
    sight.dispose();
  }
}

/// The genre a sky is looking at: its lights stay as they are while the
/// rest go dim, easing from one to the next.
class SkyFocus {
  SkyFocus(TickerProvider vsync)
    : _ease = AnimationController(
        vsync: vsync,
        duration: AppMotion.normal,
        value: 1,
      );

  final AnimationController _ease;
  String? _was;

  /// null: all of it.
  String? get genre => _genre;
  String? _genre;

  Listenable get moving => _ease;

  static const _dim = 0.18;

  void look(String? genre) {
    if (genre == _genre) return;
    _was = _genre;
    _genre = genre;
    _ease.forward(from: 0);
  }

  /// How bright [genre]'s lights are now, 0..1.
  double lightOf(String genre) {
    double under(String? f) => f == null || f == genre ? 1 : _dim;
    final from = under(_was), to = under(_genre);
    return from + (to - from) * _ease.value;
  }

  void dispose() => _ease.dispose();
}

/// What stands in the sky at how much of its size it's seen now, in three
/// steps: whole, half or a quarter. Built again only as that step changes,
/// not all along a pinch.
class SkyDetail extends StatefulWidget {
  const SkyDetail({super.key, required this.sight, required this.builder});

  final ValueListenable<SkySight> sight;
  final Widget Function(double detail) builder;

  /// The least detail that still has a pixel for every one shown.
  static double of(double scale) => scale > 0.5
      ? 1
      : scale > 0.25
      ? 0.5
      : 0.25;

  @override
  State<SkyDetail> createState() => _SkyDetailState();
}

class _SkyDetailState extends State<SkyDetail> {
  late var _detail = SkyDetail.of(widget.sight.value.scale);

  void _look() {
    final detail = SkyDetail.of(widget.sight.value.scale);
    if (detail != _detail) setState(() => _detail = detail);
  }

  @override
  void initState() {
    super.initState();
    widget.sight.addListener(_look);
  }

  @override
  void dispose() {
    widget.sight.removeListener(_look);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_detail);
}
