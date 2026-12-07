import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import 'sky/baked_paint.dart';

/// A picture behind a page's top: dimmed, fading out downward, and blurred
/// if asked. All of that is worked out once into a single image; after
/// that each frame only copies it. Drawn live it would cost two offscreen
/// layers (and a large blur) on every frame of the sky behind.
class BakedBackdrop extends StatefulWidget {
  BakedBackdrop({
    super.key,
    required String url,
    this.opacity = 0.6,
    this.blur = 0,
    this.fadeFrom = 0,
    int decodeWidth = 780,
  }) : image = ResizeImage(
         CachedNetworkImageProvider(url),
         width: decodeWidth,
         policy: ResizeImagePolicy.fit,
       );

  /// Any picture (a test's, a bundled one).
  const BakedBackdrop.image({
    super.key,
    required this.image,
    this.opacity = 0.6,
    this.blur = 0,
    this.fadeFrom = 0,
  });

  final ImageProvider image;

  /// How much of the picture shows (0..1).
  final double opacity;

  /// A blur's sigma, in logical pixels (0: sharp).
  final double blur;

  /// Where, from the top (0..1), it starts fading out.
  final double fadeFrom;

  @override
  State<BakedBackdrop> createState() => _BakedBackdropState();
}

class _BakedBackdropState extends State<BakedBackdrop> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(BakedBackdrop old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) _resolve();
  }

  void _resolve() {
    final stream = widget.image.resolve(
      createLocalImageConfiguration(context),
    );
    if (stream.key == _stream?.key) return;
    _stop();
    _listener = ImageStreamListener((info, _) {
      if (!mounted) {
        info.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = info.image.clone();
      });
      info.dispose();
    }, onError: (_, _) {});
    _stream = stream..addListener(_listener!);
  }

  void _stop() {
    if (_listener != null) _stream?.removeListener(_listener!);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _stop();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return AnimatedOpacity(
      opacity: image == null ? 0 : 1,
      duration: AppMotion.normal,
      child: image == null
          ? const SizedBox.expand()
          : BakedPaint(
              painter: _BackdropPainter(
                image,
                opacity: widget.opacity,
                blur: widget.blur,
                fadeFrom: widget.fadeFrom,
              ),
              // A blurred picture needs few pixels; a sharp one, the screen's.
              maxScale: widget.blur > 0 ? 0.35 : 2,
            ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(
    this.image, {
    required this.opacity,
    required this.blur,
    required this.fadeFrom,
  });

  final ui.Image image;
  final double opacity;
  final double blur;
  final double fadeFrom;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final src = Size(image.width.toDouble(), image.height.toDouble());
    final fit = applyBoxFit(BoxFit.cover, src, size);
    final from = Alignment.center.inscribe(fit.source, Offset.zero & src);
    final to = Alignment.center.inscribe(fit.destination, box);
    canvas.saveLayer(box, Paint());
    canvas.drawImageRect(
      image,
      from,
      to,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, opacity)
        ..imageFilter = blur > 0
            ? ui.ImageFilter.blur(
                sigmaX: blur,
                sigmaY: blur,
                tileMode: TileMode.decal,
              )
            : null,
    );
    canvas.drawRect(
      box,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.transparent],
          stops: [fadeFrom, 1],
        ).createShader(box),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.image != image ||
      old.opacity != opacity ||
      old.blur != blur ||
      old.fadeFrom != fadeFrom;
}
