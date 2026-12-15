import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/remote/cover_cache.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/entities/media.dart';
import '../../l10n/l10n.dart';
import 'pressable.dart';
import 'trailer_player.dart';
import 'game/game_visuals.dart' show WholeImage;
import '../../core/theme/ambient_palette.dart';
import 'net_image.dart';
import 'loading_block.dart';
import 'spoiler_veil.dart';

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
        SizedBox(
          height: _height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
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
  const _Frame({required this.url, required this.child, this.whole = false});
  final String url;
  final Widget child;

  /// Pictures are shown whole; a video's thumbnail fills the frame (its
  /// black bands cut off).
  final bool whole;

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
              WholeImage(
                url: url,
                width: MediaCarousel._width,
                height: MediaCarousel._height,
                placeholder: const LoadingBlock(radius: 0),
                error: const Center(
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.lunaFaint,
                  ),
                ),
              )
            else
              NetImage(
                url: url,
                decodeWidth: (MediaCarousel._width * dpr).round(),
                placeholder: const LoadingBlock(radius: 0),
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
            child: const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// The pictures full screen, from [initial]: swipe between them, pinch to
/// look closer.
Future<void> openGallery(
  BuildContext context,
  List<MediaImage> images,
  int initial,
) {
  HapticFeedback.selectionClick();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xF2000000),
      transitionDuration: AppMotion.normal,
      reverseTransitionDuration: AppMotion.fast,
      pageBuilder: (_, _, _) => _Gallery(images: images, initial: initial),
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ),
  );
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.images, required this.initial});
  final List<MediaImage> images;
  final int initial;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _at = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _at = i),
            itemBuilder: (context, i) => Semantics(
              image: true,
              label: l.mediaImage(i + 1, widget.images.length),
              child: InteractiveViewer(
                maxScale: 4,
                child: Center(
                  child: CachedNetworkImage(
                    cacheManager: coverCache,
                    imageUrl: widget.images[i].full,
                    fit: BoxFit.contain,
                    // Sharp enough to zoom into, never the whole 4K picture
                    // decoded for a phone screen.
                    memCacheWidth: math.min(
                      3200,
                      (MediaQuery.sizeOf(context).width *
                              MediaQuery.devicePixelRatioOf(context) *
                              2)
                          .round(),
                    ),
                    fadeOutDuration: Duration.zero,
                    // The card's small version while the big one arrives.
                    placeholder: (_, _) => CachedNetworkImage(
                      cacheManager: coverCache,
                      imageUrl: widget.images[i].thumb,
                      fit: BoxFit.contain,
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
          Positioned(
            top: top + AppSpacing.sm,
            left: AppSpacing.page,
            right: AppSpacing.page,
            child: Row(
              children: [
                if (widget.images.length > 1)
                  Text(
                    '${_at + 1} / ${widget.images.length}',
                    style: AppFonts.ui(
                      weight: FontWeight.w600,
                      color: AppColors.lunaDim,
                    ),
                  ),
                const Spacer(),
                IconButton(
                  tooltip: l.close,
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0x33FFFFFF),
                  ),
                  icon: const Icon(Icons.close_rounded, color: AppColors.luna),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A summary that starts short: [lines] lines, then "Leer más". [note] goes
/// under it, small (that it was translated, or that it's only in English).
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

class _SummaryTextState extends State<SummaryText> {
  var _open = false;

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
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.lines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: c.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        final summary = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: AppMotion.normal,
              curve: AppMotion.enter,
              alignment: Alignment.topCenter,
              child: Text(
                widget.text,
                style: style,
                maxLines: _open ? null : widget.lines,
                overflow: _open ? null : TextOverflow.fade,
              ),
            ),
            if (long)
              TextButton(
                onPressed: () => setState(() => _open = !_open),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 36),
                  foregroundColor: accent,
                ),
                child: Text(
                  _open ? l.readLess : l.readMore,
                  style: AppFonts.ui(weight: FontWeight.w600, color: accent),
                ),
              ),
            if (widget.note != null)
              Padding(
                padding: EdgeInsets.only(top: long ? 0 : AppSpacing.sm),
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
