import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../data/remote/cover_cache.dart';
import '../../core/theme/ambient_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/entities/media.dart';
import '../../l10n/l10n.dart';
import 'glass/glass_controls.dart';
import 'pressable.dart';
import 'settled_fade.dart';

/// Plays a trailer right here, over a dimmed screen, instead of leaving for
/// the YouTube app: YouTube's own player, embedded, in the app's language.
/// Its full-screen button fills the screen; closing it (the X, a
/// tap outside or back) stops it. The sky behind holds still meanwhile.
Future<void> showTrailer(BuildContext context, MediaVideo video) {
  HapticFeedback.selectionClick();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierLabel: context.l.close,
      barrierColor: const Color(0xE6040611),
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => _TrailerPage(video: video),
      transitionsBuilder: (context, a, _, child) {
        final curved = CurvedAnimation(
          parent: a,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SettledFade(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class _TrailerPage extends StatefulWidget {
  const _TrailerPage({required this.video});
  final MediaVideo video;

  @override
  State<_TrailerPage> createState() => _TrailerPageState();
}

class _TrailerPageState extends State<_TrailerPage> {
  YoutubePlayerController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final lang = Localizations.localeOf(context).languageCode;
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.video.youtubeId,
      autoPlay: true,
      params: YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
        interfaceLanguage: lang,
        captionLanguage: lang,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    final controller = _controller!;
    final player = YoutubePlayer(controller: controller);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: GlassIconButton(
                      icon: Icons.close_rounded,
                      tooltip: l.close,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.25),
                          blurRadius: 40,
                          spreadRadius: -8,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const ColoredBox(color: Color(0xFF000000)),
                            player,
                            _Cover(
                              controller: controller,
                              video: widget.video,
                              accent: accent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Icon(
                        Icons.smart_display_rounded,
                        size: 18,
                        color: accent,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          widget.video.name ?? l.mediaTrailer,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.bodyLg,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Pressable(
                        radius: AppRadius.pill,
                        onTap: () {
                          controller.pauseVideo();
                          launchUrl(
                            widget.video.watchUrl,
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        child: Semantics(
                          button: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 16,
                                  color: AppColors.lunaDim,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l.trailerOpenYoutube,
                                  style: AppFonts.ui(
                                    size: AppFontSize.caption,
                                    color: AppColors.lunaDim,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The trailer's picture over the player while it gets ready, so the box
/// is never a black hole; it fades away once the video starts.
class _Cover extends StatelessWidget {
  const _Cover({
    required this.controller,
    required this.video,
    required this.accent,
  });

  final YoutubePlayerController controller;
  final MediaVideo video;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<YoutubePlayerValue>(
      stream: controller.stream,
      builder: (context, snap) {
        final state = snap.data?.playerState;
        final ready =
            state != null &&
            state != PlayerState.unknown &&
            state != PlayerState.unStarted;
        return IgnorePointer(
          ignoring: ready,
          child: AnimatedOpacity(
            opacity: ready ? 0 : 1,
            duration: AppMotion.normal,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  cacheManager: coverCache,
                  imageUrl: video.thumbnailUrl,
                  fit: BoxFit.cover,
                  memCacheWidth:
                      (MediaQuery.sizeOf(context).width *
                              MediaQuery.devicePixelRatioOf(context))
                          .round()
                          .clamp(1, 1280),
                  errorWidget: (_, _, _) =>
                      const ColoredBox(color: Color(0xFF000000)),
                ),
                const ColoredBox(color: Color(0x66000000)),
                Center(
                  child: Semantics(
                    label: context.l.trailerLoading,
                    child: SizedBox.square(
                      dimension: 34,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
