import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../../data/remote/cover_cache.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/entities/media.dart';
import '../../l10n/l10n.dart';
import 'hero_flight.dart';
import 'pressable.dart';
import 'trailer_player.dart';
import 'game/game_visuals.dart' show WholeImage;
import '../../core/theme/ambient_palette.dart';
import 'net_image.dart';
import 'loading_block.dart';
import 'bleed.dart';
import 'spoiler_veil.dart';
import 'settled_fade.dart';

/// A still in the carousel: a small version for the card, a big one for
/// the full-screen gallery.
typedef MediaImage = ({String thumb, String full});

/// Trailers, then pictures, in a row that slides sideways. A trailer opens
/// on YouTube; a picture opens full screen, where they all can be swiped
/// and pinched. Nothing at all when there's nothing to show.
class MediaCarousel extends StatelessWidget {
  const MediaCarousel({
    super.key,
    this.videos = const [],
    this.images = const [],
    this.accent,
  });

  final List<MediaVideo> videos;
  final List<MediaImage> images;

  /// The world's color: Seron in Tsuki, Sol in Sunny.
  final Color? accent;

  static const _height = 150.0;
  static const _width = _height * 16 / 9;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent ?? AmbientPalette.of(context).accent;
    if (videos.isEmpty && images.isEmpty) return const SizedBox.shrink();
    final count = videos.length + images.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l.mediaTitle.toUpperCase(), style: AppFonts.label()),
        const SizedBox(height: AppSpacing.sm),
        Bleed(
          height: _height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            // The next screenful built ahead: its covers are on their way before
            // the row is swiped to them, sharp as they come into sight.
            scrollCacheExtent: const ScrollCacheExtent.viewport(1),
            padding: Bleed.padding,
            itemCount: count,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, i) => i < videos.length
                ? _VideoCard(video: videos[i], accent: accent)
                : _ImageCard(
                    image: images[i - videos.length],
                    onTap: () =>
                        openGallery(context, images, i - videos.length),
                    label: context.l.mediaImage(
                      i - videos.length + 1,
                      images.length,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.url,
    required this.child,
    this.whole = false,
    this.flight,
  });
  final String url;
  final Widget child;

  /// Its picture's flight to the gallery and back.
  final Object? flight;

  /// Pictures are shown whole; a video's thumbnail fills the frame (its
  /// black bands cut off).
  final bool whole;

  Widget _flies(Widget picture) => switch (flight) {
    final tag? => Hero(
      tag: tag,
      flightShuttleBuilder: flyFromBelow,
      child: picture,
    ),
    null => picture,
  };

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: SizedBox(
        width: MediaCarousel._width,
        height: MediaCarousel._height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.abismo),
            if (whole)
              _flies(
                WholeImage(
                  url: url,
                  width: MediaCarousel._width,
                  height: MediaCarousel._height,
                  placeholder: const LoadingBlock(radius: AppRadius.chip),
                  error: const Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ),
              )
            else
              NetImage(
                url: url,
                decodeWidth: (MediaCarousel._width * dpr).round(),
                placeholder: const LoadingBlock(radius: AppRadius.chip),
                error: const Center(
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: const Color(0x26FFFFFF)),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, required this.accent});
  final MediaVideo video;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Semantics(
      button: true,
      label: video.name == null
          ? l.mediaTrailer
          : '${l.mediaTrailer}: ${video.name}',
      child: Pressable(
        radius: AppRadius.chip,
        haptic: false,
        onTap: () => showTrailer(context, video),
        child: ExcludeSemantics(
          child: _Frame(
            url: video.thumbnailUrl,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3000000)],
                      stops: [0.45, 1],
                    ),
                  ),
                ),
                Center(
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.9),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.5),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 32,
                      color: AppColors.vacio,
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.sm,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.smart_display_rounded,
                        size: 15,
                        color: AppColors.luna,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          video.name ?? l.mediaTrailer,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({
    required this.image,
    required this.onTap,
    required this.label,
  });
  final MediaImage image;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      image: true,
      label: label,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: ExcludeSemantics(
          child: _Frame(
            url: image.thumb,
            whole: true,
            flight: _flight(image),
            child: const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// The pictures full screen, from [initial]: each grows out of its card,
/// swipe between them, pinch or tap twice to look closer, and pull one
/// down (or up) to let it go back.
Future<void> openGallery(
  BuildContext context,
  List<MediaImage> images,
  int initial,
) {
  HapticFeedback.selectionClick();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: AppMotion.normal,
      reverseTransitionDuration: AppMotion.fast,
      pageBuilder: (_, _, _) => _Gallery(images: images, initial: initial),
      transitionsBuilder: (_, a, _, child) =>
          SettledFade(opacity: a, child: child),
    ),
  );
}

/// A picture's flight between its card and the gallery.
Object _flight(MediaImage image) => 'media:${image.full}';

class _Gallery extends StatefulWidget {
  const _Gallery({required this.images, required this.initial});
  final List<MediaImage> images;
  final int initial;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery>
    with SingleTickerProviderStateMixin {
  late final _pages = PageController(initialPage: widget.initial);
  late int _at = widget.initial;

  /// How far the picture has been pulled, up or down; heard by what moves
  /// with it, so the pages aren't rebuilt as the finger goes.
  final _pull = ValueNotifier<double>(0);
  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
  )..addListener(() => _pull.value = _from * (1 - _back.value));
  var _from = 0.0;

  /// Looking closer: the finger moves the picture, not to the next one or
  /// away.
  var _zoomed = false;

  static const _away = 120.0;

  void _onZoom(bool zoomed) {
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  void _pullBy(DragUpdateDetails d) {
    _back.stop();
    _pull.value += d.delta.dy;
  }

  void _letGo(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dy;
    if (_pull.value.abs() > _away || v.abs() > 900) {
      Navigator.pop(context);
      return;
    }
    _from = _pull.value;
    _back.forward(from: 0);
  }

  @override
  void dispose() {
    _pages.dispose();
    _pull.dispose();
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    final count = widget.images.length;
    final pages = PageView.builder(
      controller: _pages,
      physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
      itemCount: count,
      onPageChanged: (i) => setState(() {
        _at = i;
        _zoomed = false;
      }),
      itemBuilder: (context, i) => Semantics(
        image: true,
        label: l.mediaImage(i + 1, count),
        child: _ZoomPage(
          image: widget.images[i],
          current: i == _at,
          onZoom: _onZoom,
        ),
      ),
    );
    final bar = Row(
      children: [
        if (count > 1)
          Text(
            '${_at + 1} / $count',
            style: AppFonts.ui(
              weight: FontWeight.w600,
              color: AppColors.lunaDim,
            ),
          ),
        const Spacer(),
        IconButton(
          tooltip: l.close,
          onPressed: () => Navigator.pop(context),
          style: IconButton.styleFrom(backgroundColor: const Color(0x33FFFFFF)),
          icon: const Icon(Icons.close_rounded, color: AppColors.luna),
        ),
      ],
    );
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        // Pulled up or down, it goes; not while looking closer.
        onVerticalDragUpdate: _zoomed ? null : _pullBy,
        onVerticalDragEnd: _zoomed ? null : _letGo,
        child: ValueListenableBuilder<double>(
          valueListenable: _pull,
          builder: (context, pull, pages) {
            final t = (pull.abs() / 400).clamp(0.0, 1.0);
            return Stack(
              children: [
                // The dark behind thins as it's pulled: the page beneath
                // shows through, where it's going back to.
                Positioned.fill(
                  child: ColoredBox(
                    color: Color.fromRGBO(0, 0, 0, 0.95 * (1 - t * 0.75)),
                  ),
                ),
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(0, pull),
                    child: Transform.scale(scale: 1 - t * 0.2, child: pages),
                  ),
                ),
                Positioned(
                  top: top + AppSpacing.sm,
                  left: AppSpacing.page,
                  right: AppSpacing.page,
                  child: Opacity(opacity: 1 - t, child: bar),
                ),
              ],
            );
          },
          child: pages,
        ),
      ),
    );
  }
}

/// One picture: pinch it, or tap it twice there to look closer (and twice
/// again to see it whole). Looking closer is let go as it's swiped away.
class _ZoomPage extends StatefulWidget {
  const _ZoomPage({
    required this.image,
    required this.current,
    required this.onZoom,
  });

  final MediaImage image;
  final bool current;
  final ValueChanged<bool> onZoom;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage>
    with SingleTickerProviderStateMixin {
  final _view = TransformationController();
  late final _glide = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
  )..addListener(_step);
  Matrix4Tween? _tween;
  Offset _tapAt = Offset.zero;
  var _zoomed = false;

  @override
  void initState() {
    super.initState();
    _view.addListener(_heard);
  }

  void _heard() {
    final zoomed = _view.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    if (widget.current) widget.onZoom(zoomed);
  }

  void _step() {
    final tween = _tween;
    if (tween != null) {
      _view.value = tween.transform(AppMotion.enter.transform(_glide.value));
    }
  }

  void _twice() {
    const s = 2.5;
    final to = _zoomed
        ? Matrix4.identity()
        : (Matrix4.diagonal3Values(s, s, 1)
            ..setTranslationRaw(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0));
    if (MediaQuery.disableAnimationsOf(context)) {
      _view.value = to;
      return;
    }
    _tween = Matrix4Tween(begin: _view.value, end: to);
    _glide.forward(from: 0);
  }

  @override
  void didUpdateWidget(_ZoomPage old) {
    super.didUpdateWidget(old);
    if (old.current && !widget.current) {
      _glide.stop();
      _view.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _view.dispose();
    _glide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final image = widget.image;
    return GestureDetector(
      onDoubleTapDown: (d) => _tapAt = d.localPosition,
      onDoubleTap: _twice,
      child: InteractiveViewer(
        transformationController: _view,
        maxScale: 4,
        child: Center(
          // A still's shape, as its card: it grows out of it and back.
          child: Hero(
            tag: _flight(image),
            flightShuttleBuilder: flyFromBelow,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: CachedNetworkImage(
                cacheManager: coverCache,
                imageUrl: image.full,
                fit: BoxFit.contain,
                // Sharp enough to zoom into, never the whole 4K picture
                // decoded for a phone screen.
                memCacheWidth: math.min(
                  3200,
                  (size.width * MediaQuery.devicePixelRatioOf(context) * 2)
                      .round(),
                ),
                fadeOutDuration: Duration.zero,
                // The card's small version while the big one arrives.
                placeholder: (_, _) => CachedNetworkImage(
                  cacheManager: coverCache,
                  imageUrl: image.thumb,
                  fit: BoxFit.contain,
                  // Only a stand-in: decoded at the card's size.
                  memCacheWidth:
                      (MediaCarousel._width *
                              MediaQuery.devicePixelRatioOf(context))
                          .round(),
                ),
                errorWidget: (_, _, _) => const Icon(
                  Icons.image_not_supported_outlined,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A summary that starts short: [lines] lines, fading out at the foot,
/// then "Leer más". It opens and closes as one smooth reveal (the whole
/// text is always there, its box grows or shrinks over it); closed from far
/// down, the page goes back to where it starts instead of leaving the
/// reader below it. [note] goes under it, small (that it was translated, or
/// that it's only in English).
class SummaryText extends StatefulWidget {
  const SummaryText(
    this.text, {
    super.key,
    this.note,
    this.lines = 5,
    this.accent,
    this.veil,
  });

  final String text;

  /// Why it's kept under a [SpoilerVeil] (null: shown as it is).
  final String? veil;
  final String? note;
  final int lines;
  final Color? accent;

  @override
  State<SummaryText> createState() => _SummaryTextState();
}

class _SummaryTextState extends State<SummaryText>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  late final _t = CurvedAnimation(parent: _open, curve: Curves.easeInOutCubic);

  /// The text's heights, closed and whole, for what they were measured at.
  ({double short, double full, bool long})? _measured;
  Object? _measuredFor;

  static final _fade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: const [Colors.white, Colors.white, Colors.transparent],
    stops: const [0, 0.62, 1],
  );

  @override
  void dispose() {
    _t.dispose();
    _open.dispose();
    super.dispose();
  }

  ({double short, double full, bool long}) _measure(
    TextStyle style,
    double width,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final key = (widget.text, widget.lines, width, scaler, dir, style);
    if (key == _measuredFor && _measured != null) return _measured!;
    final span = TextSpan(text: widget.text, style: style);
    final short = TextPainter(
      text: span,
      maxLines: widget.lines,
      textDirection: dir,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final full = TextPainter(text: span, textDirection: dir, textScaler: scaler)
      ..layout(maxWidth: width);
    final m = (
      short: short.height,
      full: full.height,
      long: short.didExceedMaxLines,
    );
    short.dispose();
    full.dispose();
    _measuredFor = key;
    return _measured = m;
  }

  /// Closed with its start gone above the page's bar: the page goes back
  /// up, as it closes, to show it from its first line, under the bar.
  void _backToStart() {
    final box = context.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (box == null || position == null) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final bar = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final to = viewport.getOffsetToReveal(box, 0).offset - bar;
    if (to >= position.pixels) return;
    position.animateTo(
      math.max(to, position.minScrollExtent),
      duration: _open.duration!,
      curve: Curves.easeInOutCubic,
    );
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    if (_open.value > 0.5 || _open.status == AnimationStatus.forward) {
      _open.reverse();
      // Closed from far below its start: back up to it, as it closes.
      _backToStart();
    } else {
      _open.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent ?? AmbientPalette.of(context).accent;
    final l = context.l;
    final style = AppFonts.ui(
      size: AppFontSize.bodyLg,
      color: AppColors.lunaDim,
      height: 1.5,
    );
    return LayoutBuilder(
      builder: (context, c) {
        final m = _measure(style, c.maxWidth);
        final text = Text(widget.text, style: style);
        final summary = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!m.long)
              text
            else
              AnimatedBuilder(
                animation: _t,
                child: text,
                builder: (context, child) {
                  final t = _t.value;
                  final body = ClipRect(
                    child: SizedBox(
                      height: m.short + (m.full - m.short) * t,
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minHeight: 0,
                        maxHeight: double.infinity,
                        child: child,
                      ),
                    ),
                  );
                  // Its foot fades while closed, and less as it opens.
                  if (t >= 1) return body;
                  return ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white,
                        Colors.white,
                        Colors.white.withValues(alpha: t),
                      ],
                      stops: _fade.stops,
                    ).createShader(r),
                    child: body,
                  );
                },
              ),
            if (m.long)
              Pressable(
                radius: AppRadius.chip,
                onTap: _toggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _t,
                        builder: (context, _) => Text(
                          _t.value > 0.5 ? l.readLess : l.readMore,
                          style: AppFonts.ui(
                            weight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      RotationTransition(
                        turns: Tween(begin: 0.0, end: 0.5).animate(_t),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.note != null)
              Padding(
                padding: EdgeInsets.only(top: m.long ? 0 : AppSpacing.sm),
                child: Row(
                  children: [
                    const Icon(
                      Icons.translate_rounded,
                      size: 13,
                      color: AppColors.lunaFaint,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.note!,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
        return SpoilerVeil(
          veiled: widget.veil != null,
          label: widget.veil ?? '',
          accent: accent,
          child: summary,
        );
      },
    );
  }
}

/// The carousel's shape while it waits: its label and two grey cards.
class MediaCarouselSkeleton extends StatelessWidget {
  const MediaCarouselSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.mediaTitle.toUpperCase(), style: AppFonts.label()),
      const SizedBox(height: AppSpacing.sm),
      const SizedBox(
        height: MediaCarousel._height,
        child: Row(
          children: [
            LoadingBlock(
              width: MediaCarousel._width,
              height: MediaCarousel._height,
              radius: AppRadius.chip,
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: LoadingBlock(
                height: MediaCarousel._height,
                radius: AppRadius.chip,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
