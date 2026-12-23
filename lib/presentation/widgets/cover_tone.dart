import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/cover_color.dart';
import '../../core/theme/tokens.dart';
import '../../data/remote/cover_cache.dart';
import 'arrive.dart';

/// A ficha in its cover's own color: what's under it asks for it with
/// [CoverTone.of], and wears it from when the cover is known (at once, for
/// one opened before; coming over from the app's color, for a new one).
///
/// Only the buttons and glows take it. What means something by its color
/// (a status, a rating) keeps its own.
class CoverTone extends StatefulWidget {
  CoverTone({
    super.key,
    required String? url,
    required this.ground,
    required this.child,
  }) : image = url == null
           ? null
           // Only its color is wanted: decoded a few dozen pixels across,
           // not the whole cover a second time.
           : ResizeImage(
               CachedNetworkImageProvider(url, cacheManager: coverCache),
               width: 48,
               policy: ResizeImagePolicy.fit,
               height: 96,
             );

  /// Any picture (a test's).
  const CoverTone.image({
    super.key,
    required this.image,
    required this.ground,
    required this.child,
  });

  /// The cover, as the lists show it: already on the phone, most times.
  final ImageProvider? image;

  /// The page's dark, which its color is read on.
  final Color ground;
  final Widget child;

  /// The cover's color, or [own] where there's none (yet).
  static Color of(BuildContext context, Color own) {
    final scope = context.dependOnInheritedWidgetOfExactType<_Tone>();
    final color = scope?.color;
    return color == null ? own : Color.lerp(own, color, scope!.t)!;
  }

  @override
  State<CoverTone> createState() => _CoverToneState();
}

class _CoverToneState extends State<CoverTone> {
  /// Those worked out while the app is open, null for one with no color.
  static final _known = <(Object, Color), Color?>{};

  Color? _color;

  /// Known from the first frame: nothing to come over from.
  var _ready = false;
  ImageStream? _stream;
  ImageStreamListener? _listener;
  VoidCallback? _wait;

  (Object, Color)? get _key =>
      widget.image == null ? null : (widget.image!, widget.ground);

  @override
  void initState() {
    super.initState();
    _ready = _known.containsKey(_key);
    if (_ready) _color = _known[_key];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _look();
  }

  @override
  void didUpdateWidget(CoverTone old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image || old.ground != widget.ground) {
      _stop();
      _look();
    }
  }

  void _look() {
    final image = widget.image;
    if (image == null || _stream != null || _wait != null) return;
    if (_known.containsKey(_key)) {
      _color = _known[_key];
      return;
    }
    // Once the page is in: its opening has enough to do.
    _wait = waitForArrival(ModalRoute.of(context), () {
      _wait = null;
      if (mounted) _resolve(image);
    });
    if (_wait == null) _resolve(image);
  }

  void _resolve(ImageProvider image) {
    final key = _key!;
    _listener = ImageStreamListener((info, _) async {
      final picture = info.image.clone();
      info.dispose();
      final color = await _colorIn(picture);
      _known[key] = color;
      if (mounted && _key == key) setState(() => _color = color);
    }, onError: (_, _) {});
    _stream = image.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener!);
  }

  /// Its color, from a copy a few pixels across.
  Future<Color?> _colorIn(ui.Image picture) async {
    const width = 36.0;
    final height = (width * picture.height / picture.width).clamp(1.0, 120.0);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      Offset.zero & Size(width, height),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final drawn = recorder.endRecording();
    final small = await drawn.toImage(width.round(), height.round());
    drawn.dispose();
    picture.dispose();
    final data = await small.toByteData();
    small.dispose();
    return data == null
        ? null
        : coverColor(data.buffer.asUint8List(), ground: widget.ground);
  }

  void _stop() {
    _wait?.call();
    _wait = null;
    if (_listener case final l?) _stream?.removeListener(l);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: _ready ? 1 : 0, end: _color == null ? 0 : 1),
    duration: AppMotion.slow,
    curve: AppMotion.move,
    builder: (context, t, child) => _Tone(color: _color, t: t, child: child!),
    child: widget.child,
  );
}

/// [builder] with the cover's color (see [CoverTone.of]), for a piece made
/// once and kept: only it is made again as the color comes.
class Toned extends StatelessWidget {
  const Toned(this.own, {super.key, required this.builder});

  final Color own;
  final Widget Function(BuildContext context, Color color) builder;

  @override
  Widget build(BuildContext context) =>
      builder(context, CoverTone.of(context, own));
}

class _Tone extends InheritedWidget {
  const _Tone({required this.color, required this.t, required super.child});

  final Color? color;

  /// How far it has come over the app's own.
  final double t;

  @override
  bool updateShouldNotify(_Tone old) => old.color != color || old.t != t;
}
