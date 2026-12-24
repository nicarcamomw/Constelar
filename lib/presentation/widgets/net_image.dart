import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';
import '../../data/remote/cover_cache.dart';
import 'loading_block.dart';

/// A picture from the network, cached on disk, that fades in over its
/// [placeholder] once it's there, or is simply there if it already was, or
/// came so soon (from the disk) that its placeholder never showed.
///
/// The fade is the picture's own paint growing opaque, not a layer around
/// it: a grid of posters arriving together used to fade each one in a
/// layer of its own while its loading block faded out in another, for a
/// second, which is dozens of offscreen passes on every frame of it.
class NetImage extends StatefulWidget {
  /// What a [NetImage] of [url] decoded [decodeWidth] wide asks for: the
  /// same picture, for [warm] to have it ready before one is built.
  static ImageProvider providerFor(String url, int? decodeWidth) =>
      ResizeImage.resizeIfNeeded(
        decodeWidth,
        null,
        CachedNetworkImageProvider(url, cacheManager: coverCache),
      );

  /// Starts fetching and decoding [url] at [decodeWidth] now, once: a page
  /// opening asks for its large picture as it starts to come in, so by the
  /// time it has landed the picture is in memory, sharp at once.
  static void warm(BuildContext context, String url, int? decodeWidth) {
    if (!_warmed.add('$url@$decodeWidth')) return;
    if (_warmed.length > 64) _warmed.remove(_warmed.first);
    precacheImage(
      providerFor(url, decodeWidth),
      context,
      onError: (_, _) {},
    ).ignore();
  }

  static final _warmed = <String>{};

  const NetImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.decodeWidth,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.opacity = 1,
    this.filterQuality = FilterQuality.low,
    this.placeholder,
    this.error,
  });

  final String url;
  final double? width;
  final double? height;

  /// How wide it's decoded, in pixels (none: as it comes).
  final int? decodeWidth;
  final BoxFit fit;
  final Alignment alignment;

  /// How strong it shows once in (an abandoned title's faded poster).
  final double opacity;
  final FilterQuality filterQuality;

  /// What shows until the picture is in (a loading block).
  final Widget? placeholder;

  /// What shows if it can't come.
  final Widget? error;

  @override
  State<NetImage> createState() => _NetImageState();
}

class _NetImageState extends State<NetImage>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
  )..addStatusListener(_settled);
  var _arrived = false;

  /// Since it started waiting for this picture.
  final _waiting = Stopwatch()..start();

  // The picture itself, heard here rather than through [Image]: an Image
  // depends on its tab being in sight (to pause a moving picture), so
  // every cover on a tab was rebuilt, and looked up again, each time the
  // tab was switched to or away. A cover never moves: heard always.
  ImageStream? _stream;
  ImageInfo? _info;
  var _sync = false;
  var _failed = false;
  late final _listener = ImageStreamListener(_got, onError: _lost);

  /// Set while the picture is put in at once from inside a build: that same
  /// build already drops the placeholder, and asking for another one there
  /// threw (once per poster, which stalled a list of them in debug).
  var _inBuild = false;

  /// Set while asking for the picture: one already in memory comes then.
  var _asking = false;

  ImageProvider get _provider =>
      NetImage.providerFor(widget.url, widget.decodeWidth);

  void _settled(AnimationStatus status) {
    // Faded in: the placeholder under it can go.
    if (status == AnimationStatus.completed && mounted && !_inBuild) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ask();
  }

  @override
  void didUpdateWidget(NetImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || old.decodeWidth != widget.decodeWidth) {
      _arrived = false;
      _fade.value = 0;
      _waiting
        ..reset()
        ..start();
      _ask();
    }
  }

  void _ask() {
    final stream = _provider.resolve(
      createLocalImageConfiguration(
        context,
        size: widget.width != null && widget.height != null
            ? Size(widget.width!, widget.height!)
            : null,
      ),
    );
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    if (_stream != null) {
      _info?.dispose();
      _info = null;
      _failed = false;
    }
    _stream = stream;
    _asking = true;
    stream.addListener(_listener);
    _asking = false;
  }

  void _got(ImageInfo info, bool sync) {
    if (!mounted) return info.dispose();
    void put() {
      _info?.dispose();
      _info = info;
      _failed = false;
      _back?.dispose();
      _back = null;
      _sync = sync || _asking;
    }

    if (_asking) {
      put();
    } else {
      setState(put);
    }
  }

  /// Couldn't come (no internet, most likely): asked for again when the app
  /// is back in front, not left blank until its page is made anew.
  AppLifecycleListener? _back;

  void _retry() {
    if (!mounted || !_failed || _info != null) return;
    // The failed one is out of memory by now: this asks from scratch.
    setState(_ask);
  }

  void _lost(Object error, StackTrace? stack) {
    if (!mounted) return;
    _back ??= AppLifecycleListener(onResume: _retry);
    if (_asking) {
      _failed = true;
    } else {
      setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _back?.dispose();
    _stream?.removeListener(_listener);
    _info?.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed && _info == null) {
      return widget.error ?? const SizedBox.shrink();
    }
    final waiting = widget.placeholder ?? const SizedBox.shrink();
    final info = _info;
    if (info == null) return waiting;
    if (!_arrived) {
      _arrived = true;
      // Already in memory (back to a list, a poster seen before), or here
      // from the disk before its loading block came up: no fade, nothing
      // to blink. Only a picture that kept us waiting fades in.
      if (_sync ||
          _waiting.elapsed < LoadingBlock.wait ||
          MediaQuery.maybeDisableAnimationsOf(context) == true) {
        _inBuild = true;
        _fade.value = 1;
        _inBuild = false;
      } else {
        _fade.forward();
      }
    }
    final o = widget.opacity;
    final child = RawImage(
      image: info.image,
      debugImageLabel: info.debugLabel,
      width: widget.width,
      height: widget.height,
      scale: info.scale,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: widget.filterQuality,
      opacity: _fade,
      color: o < 1 ? Color.fromRGBO(255, 255, 255, o) : null,
      colorBlendMode: o < 1 ? BlendMode.modulate : null,
      invertColors: MediaQuery.maybeInvertColorsOf(context) ?? false,
    );
    if (_fade.isCompleted || widget.placeholder == null) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: waiting),
        child,
      ],
    );
  }
}
