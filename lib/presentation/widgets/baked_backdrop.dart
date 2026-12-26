import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';

import 'arrive.dart';

import '../../data/remote/cover_cache.dart';
import '../../core/theme/tokens.dart';

/// A picture behind a page's top: dimmed, fading out downward, and blurred
/// if asked. All of that is worked out once into a single image (see
/// [bakeBackdrop]); after that each frame only copies it. Drawn live it
/// would cost two offscreen layers (and a large blur) on every frame of
/// the sky behind.
class BakedBackdrop extends StatefulWidget {
  BakedBackdrop({
    super.key,
    required String url,
    this.opacity = 0.6,
    this.dim = 1,
    this.brightest = 1,
    this.blur = 0,
    this.fadeFrom = 0,
    this.fadeTop = 0,
    int decodeWidth = 780,
    String? previewUrl,
    bool large = false,
  }) : image = ResizeImage(
         CachedNetworkImageProvider(
           url,
           cacheManager: large ? backdropCache : coverCache,
         ),
         width: decodeWidth,
         policy: ResizeImagePolicy.fit,
       ),
       preview = previewUrl == null
           ? null
           : CachedNetworkImageProvider(previewUrl, cacheManager: coverCache);

  /// Any picture (a test's, a bundled one).
  const BakedBackdrop.image({
    super.key,
    required this.image,
    this.preview,
    this.opacity = 0.6,
    this.dim = 1,
    this.brightest = 1,
    this.blur = 0,
    this.fadeFrom = 0,
    this.fadeTop = 0,
  });

  final ImageProvider image;

  /// A small version of [image], quick to arrive: shown while the large one
  /// is still on its way, which then comes in over it.
  final ImageProvider? preview;

  /// How much of the picture shows (0..1): below 1, what's behind shows
  /// through it (and tints it).
  final double opacity;

  /// How bright the picture is kept (0..1): darkened toward black, its own
  /// colors, without letting what's behind through.
  final double dim;

  /// How bright its light parts may come out (0..1), for a page whose words
  /// pass over it: a picture lighter than that is darkened to it, any other
  /// is left alone. [forWords] where there are words.
  final double brightest;

  /// Light enough to be seen, dark enough for the page's text to read.
  static const forWords = 0.34;

  /// The same for one laid thin over a sky, which adds its own light.
  static const forWordsOverSky = 0.26;

  /// A blur's sigma, in logical pixels (0: sharp).
  final double blur;

  /// Where, from the top (0..1), it starts fading out.
  final double fadeFrom;

  /// How far down (0..1) it fades in from nothing at its top edge.
  final double fadeTop;

  @override
  State<BakedBackdrop> createState() => _BakedBackdropState();
}

/// The same picture baked the same way twice at once (a ficha's backdrop
/// and its copy under the bar, laid over the same spot): made once, each
/// given its own handle to it.
abstract final class _SharedBake {
  static final _making = <Object, Future<ui.Image>>{};

  static Future<ui.Image> bake(Object key, Future<ui.Image> Function() make) {
    if (_making[key] case final making?) return making.then((i) => i.clone());
    final made = make();
    _making[key] = made;
    // Heard first: done, it's let go of here, after every one waiting on
    // it has taken its own handle (in this same turn).
    made.then(
      (image) {
        _making.remove(key);
        scheduleMicrotask(image.dispose);
      },
      onError: (Object _) {
        _making.remove(key);
      },
    );
    return made.then((i) => i.clone());
  }
}

class _BakedBackdropState extends State<BakedBackdrop> {
  final _sharp = _Source();
  final _small = _Source();

  /// The finished picture, and what it was made for (its size, and whether
  /// from the large picture); the one before it, while the new one fades
  /// in over it.
  ui.Image? _baked;
  ui.Image? _under;
  (Size, bool)? _bakedFor;
  (Size, bool)? _bakingFor;
  int _run = 0;
  int _shown = 0;

  /// The page's own route: nothing is baked while it's still coming in.
  ModalRoute<Object?>? _route;
  VoidCallback? _afterArrival;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _resolve();
  }

  /// Whether the page is still sliding in; if so, [then] runs once it has.
  bool _stillArriving(VoidCallback then) {
    if (_afterArrival != null) return true;
    _afterArrival = waitForArrival(_route, () {
      _afterArrival = null;
      if (mounted) then();
    });
    return _afterArrival != null;
  }

  @override
  void didUpdateWidget(BakedBackdrop old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image || old.preview != widget.preview) {
      _resolve();
    } else if (old.opacity != widget.opacity ||
        old.dim != widget.dim ||
        old.brightest != widget.brightest ||
        old.blur != widget.blur ||
        old.fadeFrom != widget.fadeFrom ||
        old.fadeTop != widget.fadeTop) {
      _again();
    }
  }

  /// What's made, or being made, no longer serves: made anew. One on its
  /// way (from the picture before) is dropped as it comes, never kept.
  void _again() {
    _run++;
    _bakedFor = _bakingFor = null;
  }

  /// Stops waiting to fetch the large picture.
  VoidCallback? _sharpWait;

  void _resolve() {
    final config = createLocalImageConfiguration(context);
    void arrived() {
      if (mounted) setState(_again);
    }

    _sharpWait?.call();
    _sharpWait = null;
    void sharp() => _sharp.resolve(widget.image, config, arrived);
    // With a small one to stand in, the large picture is read and decoded
    // once the page is in: its decoding and upload stay out of the frames
    // of the opening (the poster's flight).
    if (widget.preview != null) {
      _sharpWait = waitForArrival(_route, () {
        _sharpWait = null;
        if (mounted) sharp();
      });
    }
    if (_sharpWait == null) sharp();
    if (widget.preview case final preview?) {
      _small.resolve(preview, config, arrived);
    } else {
      _small.stop();
    }
  }

  /// Makes the picture for [size] (once per size), off the frame.
  void _bakeFor(Size size, double dpr) {
    final sharp = _sharp.image != null;
    final source = _sharp.image ?? _small.image;
    if (source == null || size.isEmpty) return;
    final made = (size, sharp);
    // The small one never over the large one already made.
    if (made == _bakedFor || made == _bakingFor) return;
    if (!sharp && _bakedFor?.$2 == true) return;
    // Reading the picture back and handing it to another thread costs the
    // GPU and the frame a moment: not while the page opening is moving.
    if (_stillArriving(() => _bakeFor(size, dpr))) return;
    _bakingFor = made;
    final run = ++_run;
    // Sharp as the screen (a blurred one needs far fewer pixels, and so
    // does the small one standing in).
    final scale = widget.blur > 0
        ? 0.35
        : sharp
        ? math.min(dpr, 3.0)
        : 1.0;
    final width = math.max(1, (size.width * scale).round());
    final height = math.max(1, (size.height * scale).round());
    _SharedBake.bake(
      (
        sharp ? widget.image : widget.preview,
        width,
        height,
        widget.opacity,
        widget.blur * scale,
        widget.fadeFrom,
        widget.fadeTop,
        widget.dim,
        widget.brightest,
      ),
      () => bakeBackdrop(
        source,
        width: width,
        height: height,
        opacity: widget.opacity,
        blur: widget.blur * scale,
        fadeFrom: widget.fadeFrom,
        fadeTop: widget.fadeTop,
        dim: widget.dim,
        brightest: widget.brightest,
      ),
    ).then(
      (image) {
        if (!mounted || run != _run) {
          image.dispose();
          return;
        }
        setState(() {
          // The one shown stays under the new one while it fades in.
          _under?.dispose();
          _under = _baked;
          _baked = image;
          _bakedFor = made;
          _bakingFor = null;
          _shown++;
        });
      },
      onError: (Object _) {
        if (run == _run) _bakingFor = null;
      },
    );
  }

  @override
  void dispose() {
    _afterArrival?.call();
    _sharpWait?.call();
    _run++;
    _sharp.dispose();
    _small.dispose();
    _baked?.dispose();
    _under?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        if (size.isFinite) {
          // After this frame: a picture never bakes in the middle of layout.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _bakeFor(size, dpr);
          });
        }
        final image = _baked;
        final under = _under;
        Widget picture(ui.Image image) => RawImage(
          image: image,
          width: size.width,
          height: size.height,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
        );
        if (image == null) return const SizedBox.expand();
        return Stack(
          fit: StackFit.expand,
          // Fills it: no reading direction needed.
          alignment: Alignment.topLeft,
          children: [
            if (under != null) picture(under),
            TweenAnimationBuilder<double>(
              key: ValueKey(_shown),
              tween: Tween(begin: 0, end: 1),
              // The first one comes up slowly out of the dark, as light
              // would, not lit at once; a sharper one over it, quicker.
              duration: under == null ? AppMotion.slow : AppMotion.normal,
              curve: under == null ? Curves.easeInOut : AppMotion.enter,
              onEnd: () {
                if (!mounted || _under == null) return;
                setState(() {
                  _under?.dispose();
                  _under = null;
                });
              },
              builder: (context, t, child) => Opacity(opacity: t, child: child),
              child: picture(image),
            ),
          ],
        );
      },
    );
  }
}

/// One picture being fetched, and what of it has arrived.
class _Source {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? image;

  void resolve(
    ImageProvider provider,
    ImageConfiguration config,
    VoidCallback arrived,
  ) {
    final stream = provider.resolve(config);
    if (stream.key == _stream?.key) return;
    stop();
    // The one before is no longer this one's: nothing is made from it.
    image?.dispose();
    image = null;
    _listener = ImageStreamListener((info, _) {
      image?.dispose();
      image = info.image.clone();
      info.dispose();
      arrived();
    }, onError: (_, _) {});
    _stream = stream..addListener(_listener!);
  }

  void stop() {
    if (_listener != null) _stream?.removeListener(_listener!);
    _stream = null;
    _listener = null;
  }

  void dispose() {
    stop();
    image?.dispose();
    image = null;
  }
}

/// [source] covering a [width] × [height] picture, blurred by [blur]
/// pixels, at [opacity], darkened to [dim] of its brightness (and further
/// if its light parts would come out over [brightest]), fading out to
/// nothing from [fadeFrom] (0..1 down the picture) to its bottom edge, and
/// in from nothing at its top over the first [fadeTop] of it.
///
/// The blur and the fade are worked out in the picture's own pixels, not
/// with layers and blend modes: some phones' renderers skip a masked
/// layer's fade and leave a hard edge across the page.
Future<ui.Image> bakeBackdrop(
  ui.Image source, {
  required int width,
  required int height,
  required double opacity,
  required double blur,
  required double fadeFrom,
  double fadeTop = 0,
  double dim = 1,
  double brightest = 1,
}) async {
  final rec = ui.PictureRecorder();
  final box = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  final src = Size(source.width.toDouble(), source.height.toDouble());
  final fit = applyBoxFit(BoxFit.cover, src, box.size);
  Canvas(rec).drawImageRect(
    source,
    Alignment.center.inscribe(fit.source, Offset.zero & src),
    Alignment.center.inscribe(fit.destination, box),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final picture = rec.endRecording();
  final flat = await picture.toImage(width, height);
  picture.dispose();
  final data = await flat.toByteData(format: ui.ImageByteFormat.rawRgba);
  flat.dispose();
  // The pixel work (a few million steps for a full-size backdrop) runs on
  // another thread, so opening a page never stutters for it.
  final px = await compute(_cook, (
    data!.buffer.asUint8List(),
    width,
    height,
    blur > 0 ? math.max(1, (blur * 0.9).round()) : 0,
    opacity,
    fadeFrom,
    fadeTop,
    dim,
    brightest,
  ));
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    px,
    width,
    height,
    ui.PixelFormat.rgba8888,
    done.complete,
  );
  return done.future;
}

/// The blur (radius [r], none for 0) and the fade, in premultiplied RGBA:
/// scaling all four channels keeps it valid.
Uint8List _cook(
  (Uint8List, int, int, int, double, double, double, double, double) job,
) {
  final (px, width, height, r, opacity, fadeFrom, fadeTop, dim, brightest) =
      job;
  if (r > 0) {
    // Three box blurs are close to a gaussian of the same spread.
    final tmp = Uint8List(px.length);
    for (var pass = 0; pass < 3; pass++) {
      _boxBlur(px, tmp, width, height, r, horizontal: true);
      _boxBlur(tmp, px, width, height, r, horizontal: false);
    }
  }
  final shown = opacity * dim;
  final light = brightest < 1 ? _lightOf(px) * shown : 0.0;
  final calm = light > brightest ? dim * brightest / light : dim;
  final fadeRows = math.max(1.0, (1 - fadeFrom) * height);
  final start = height - fadeRows;
  final inRows = fadeTop * height;
  for (var y = 0; y < height; y++) {
    var fade = y < start ? 1.0 : 1 - (y + 0.5 - start) / fadeRows;
    if (y < inRows) fade *= (y + 0.5) / inRows;
    final k = opacity * fade.clamp(0.0, 1.0);
    // The colors darkened too, the alpha not: toward black, not see-through.
    final kc = k * calm;
    final row = y * width * 4;
    for (var i = row; i < row + width * 4; i += 4) {
      px[i] = (px[i] * kc).round();
      px[i + 1] = (px[i + 1] * kc).round();
      px[i + 2] = (px[i + 2] * kc).round();
      px[i + 3] = (px[i + 3] * k).round();
    }
  }
  return px;
}

/// How light the light parts of [px] are (0..1): what a fifth of it goes
/// over. One pixel in four is enough to tell.
double _lightOf(Uint8List px) {
  final count = List.filled(256, 0);
  var all = 0;
  for (var i = 0; i + 3 < px.length; i += 16) {
    count[(px[i] * 54 + px[i + 1] * 183 + px[i + 2] * 19) >> 8]++;
    all++;
  }
  var over = 0;
  for (var v = 255; v > 0; v--) {
    over += count[v];
    if (over * 5 >= all) return v / 255;
  }
  return 0;
}

/// One pass of a box blur of radius [r], edges stretched.
void _boxBlur(
  Uint8List from,
  Uint8List to,
  int w,
  int h,
  int r, {
  required bool horizontal,
}) {
  final lines = horizontal ? h : w;
  final len = horizontal ? w : h;
  final step = horizontal ? 4 : w * 4;
  final span = 2 * r + 1;
  for (var line = 0; line < lines; line++) {
    final base = horizontal ? line * w * 4 : line * 4;
    for (var c = 0; c < 4; c++) {
      var sum = 0;
      for (var i = -r; i <= r; i++) {
        sum += from[base + i.clamp(0, len - 1) * step + c];
      }
      for (var i = 0; i < len; i++) {
        to[base + i * step + c] = sum ~/ span;
        final out = (i - r).clamp(0, len - 1);
        final inn = (i + r + 1).clamp(0, len - 1);
        sum += from[base + inn * step + c] - from[base + out * step + c];
      }
    }
  }
}
