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

  /// Set while the picture is put in at once from inside a build: that same
  /// build already drops the placeholder, and asking for another one there
  /// threw (once per poster, which stalled a list of them in debug).
  var _inBuild = false;

  void _settled(AnimationStatus status) {
    // Faded in: the placeholder under it can go.
    if (status == AnimationStatus.completed && mounted && !_inBuild) {
      setState(() {});
    }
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
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Widget _frame(BuildContext context, Widget child, int? frame, bool sync) {
    final waiting = widget.placeholder ?? const SizedBox.shrink();
    if (frame == null) return waiting;
    if (!_arrived) {
      _arrived = true;
      // Already in memory (back to a list, a poster seen before), or here
      // from the disk before its loading block came up: no fade, nothing
      // to blink. Only a picture that kept us waiting fades in.
      if (sync ||
          _waiting.elapsed < LoadingBlock.wait ||
          MediaQuery.maybeDisableAnimationsOf(context) == true) {
        _inBuild = true;
        _fade.value = 1;
        _inBuild = false;
      } else {
        _fade.forward();
      }
    }
    if (_fade.isCompleted || widget.placeholder == null) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: waiting),
        child,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.opacity;
    return Image(
      image: ResizeImage.resizeIfNeeded(
        widget.decodeWidth,
        null,
        CachedNetworkImageProvider(widget.url, cacheManager: coverCache),
      ),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: widget.filterQuality,
      opacity: _fade,
      color: o < 1 ? Color.fromRGBO(255, 255, 255, o) : null,
      colorBlendMode: o < 1 ? BlendMode.modulate : null,
      excludeFromSemantics: true,
      frameBuilder: _frame,
      errorBuilder: (_, _, _) => widget.error ?? const SizedBox.shrink(),
    );
  }
}
