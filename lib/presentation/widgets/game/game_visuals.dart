import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../data/remote/cover_cache.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../l10n/l10n.dart';
import '../glide_rating.dart';
import '../loading_block.dart';
import '../arrive.dart';
import '../cover_glow.dart';
import '../hero_flight.dart';
import '../net_image.dart';
import '../rating_icons.dart';

/// The statuses as they're offered everywhere: from waiting to done, and
/// dropped last.
const kStatusOrder = [
  GameStatus.pendiente,
  GameStatus.jugando,
  GameStatus.terminado,
  GameStatus.completo,
  GameStatus.abandonado,
];

extension GameStatusColor on GameStatus {
  Color get color => switch (this) {
    GameStatus.jugando => AppColors.jugando,
    GameStatus.terminado => AppColors.terminado,
    GameStatus.completo => AppColors.completo,
    GameStatus.pendiente => AppColors.pendiente,
    GameStatus.abandonado => AppColors.abandonado,
  };

  IconData get icon => switch (this) {
    GameStatus.jugando => Icons.sports_esports_rounded,
    GameStatus.terminado => Icons.star_rounded,
    GameStatus.completo => Icons.done_all_rounded,
    GameStatus.pendiente => Icons.bedtime_rounded,
    // Left mid-way: paused, not a moon like the one waiting.
    GameStatus.abandonado => Icons.pause_circle_rounded,
  };
}

/// The light a game's cover stand-in glows with: its first genre's (all
/// the RPGs share one), or stable per title when it has none.
Color gameHue(Game game) {
  const hues = [
    AppColors.seron,
    AppColors.astral,
    AppColors.terminado,
    AppColors.seronDeep,
    Color(0xFFB57CFF),
    Color(0xFF4FD1E8),
  ];
  var h = 0;
  final key = game.genres.isNotEmpty ? game.genres.first : game.title;
  for (final c in key.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return hues[h % hues.length];
}

/// A game's cover: the IGDB art when there is one, otherwise a little
/// nebula in its genre's color. Abandoned worlds are dimmed.
/// A game cover's shape, width over height: IGDB's own (264 × 374). Art of
/// another shape fills it and loses a sliver of its edges, as a poster
/// does, rather than shrinking inside it over blurred bands.
const kCoverAspect = 264 / 374;

class GameCover extends StatelessWidget {
  const GameCover({
    super.key,
    required this.game,
    this.width = 56,
    this.heroTag,
    this.dimAbandoned = true,
    this.glow = false,
  });

  final Game game;
  final double width;
  final Object? heroTag;

  /// A soft light of its own color around it: for a cover that stands
  /// alone (what's being played on Inicio, a ficha without its picture),
  /// never in a row, where the lights of three covers ran together into a
  /// band over the shelf that blinked as the tab came back.
  final bool glow;

  /// An abandoned world faded and drained. The library shows every cover
  /// alike: there its shelf says it.
  final bool dimAbandoned;

  @override
  Widget build(BuildContext context) {
    final height = width / kCoverAspect;
    final color = gameHue(game);
    final radius = BorderRadius.circular(width * 0.1);
    // As a movie's poster: the picture fills the frame and is clipped
    // round, with nothing painted under its edge or over it (a rim of the
    // nebula and a white line showed at the corners). Only a game without
    // a picture gets the nebula behind its icon.
    final noPicture = game.coverUrl == null;
    Widget cover = ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: noPicture
            ? BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.4, -0.6),
                  radius: 1.25,
                  colors: [
                    color.withValues(alpha: 0.9),
                    AppColors.nebulosa,
                    AppColors.vacio,
                  ],
                  stops: const [0, 0.55, 1],
                ),
              )
            : const BoxDecoration(),
        // Its shape held here: without a picture there's only an icon
        // inside, and the frame shrank to it.
        child: SizedBox(
          width: width,
          height: height,
          child: CoverImage(
            url: sizedCoverUrl(game.coverUrl, width),
            width: width,
            height: height,
            radius: width * 0.1,
          ),
        ),
      ),
    );
    if (glow) {
      cover = CoverGlow(
        color: color.withValues(alpha: 0.35),
        radius: width * 0.1,
        blur: width * 0.3,
        spread: -width * 0.06,
        child: cover,
      );
    }
    if (dimAbandoned && game.status == GameStatus.abandonado) {
      // Faded and drained in one layer: the 0.55 lives in the matrix's
      // alpha row, not in an Opacity of its own around it.
      cover = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.4, 0.4, 0.2, 0, 0, //
          0.3, 0.4, 0.3, 0, 0,
          0.3, 0.4, 0.5, 0, 0,
          0, 0, 0, 0.55, 0,
        ]),
        child: cover,
      );
    }
    return heroTag == null
        ? cover
        : LandingGlow(
            tag: heroTag!,
            color: color,
            round: 0.1,
            child: Hero(
              tag: heroTag!,
              flightShuttleBuilder: flyFromBelow,
              child: cover,
            ),
          );
  }
}

/// How wide a picture shown [width] logical pixels wide is decoded, in
/// steps of 128 px: the same poster in a grid and on its ficha (120 and
/// 118 wide) then shares one decode, and the one flying between them as
/// a page opens is already there instead of loading mid-flight.
int decodeWidth(double width, double dpr) =>
    ((width * dpr / 128).ceil() * 128).clamp(128, 4096);

/// Covers of any real size ask IGDB for the double-size art (cover_big is
/// 264 px wide: soft on a phone at 3× from 90 points up). One size for all
/// of them, so the cover a row or a grid showed is the very file the ficha
/// stands in with as it opens.
String? sizedCoverUrl(String? url, double width) => url != null && width > 60
    ? url.replaceFirst('/t_cover_big/', '/t_cover_big_2x/')
    : url;

/// A cover from the network, cached on disk, fading in over a loading
/// shimmer. Without a picture (or if it fails), the frame's own color shows
/// with a faint [icon], and the world's [label] under it when the frame is
/// big enough to read it: an empty cover alone says nothing of which it is.
class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.url,
    this.icon = Icons.sports_esports_rounded,
    required this.width,
    required this.height,
    this.backdrop = false,
    this.opacity = 1,
    this.label,
    this.radius = 0,
  });

  final String? url;
  final IconData icon;

  /// The name shown without a picture.
  final String? label;

  /// How round whoever clips it is: the waiting glass has that very edge.
  final double radius;
  final double width;

  /// Drawn this faint, in the picture's own paint: no layer around it.
  final double opacity;

  /// Shown whole inside the frame, over a blurred copy filling the space it
  /// leaves, instead of filling the frame (a cover or a poster fills it:
  /// whole, it looked shrunk, with smeared bands at its edges).
  final bool backdrop;
  final double height;

  @override
  Widget build(BuildContext context) {
    final named = label != null && label!.trim().isNotEmpty && width >= 64;
    final fallback = named
        ? Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.09),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: width * 0.22, color: const Color(0x59FFFFFF)),
                SizedBox(height: width * 0.06),
                // Read once, with the rest of its tile.
                ExcludeSemantics(
                  // A span, not a string: the tile is what's named, not this.
                  child: Text.rich(
                    TextSpan(text: label),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(
                      size: (width * 0.1).clamp(10.0, 15.0),
                      weight: FontWeight.w600,
                      color: AppColors.lunaDim,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          )
        : Center(
            child: Icon(
              icon,
              size: width * 0.34,
              color: const Color(0x59FFFFFF),
            ),
          );
    if (url == null) return fallback;
    return WholeImage(
      url: url!,
      width: width,
      height: height,
      placeholder: LoadingBlock(radius: radius),
      error: fallback,
      backdrop: backdrop,
      opacity: opacity,
    );
  }
}

/// A picture shown whole, never cut: it fits inside its frame, and the
/// space it leaves (a cover a little wider or narrower than the frame) is
/// filled with the same picture, softly blurred. The blur is a tiny decode
/// stretched out, so it costs no extra layer.
class WholeImage extends StatelessWidget {
  const WholeImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.placeholder,
    this.error,
    this.backdrop = true,
    this.opacity = 1,
  });

  final String url;
  final double width;
  final double height;
  final Widget? placeholder;
  final Widget? error;

  /// The blurred copy behind: off when the picture always fills its frame,
  /// which saves a second decode of every picture.
  final bool backdrop;

  /// Only without the [backdrop]: drawn this faint, by the image itself.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    if (!backdrop) {
      return SizedBox(
        width: width,
        height: height,
        child: NetImage(
          url: url,
          width: width,
          height: height,
          decodeWidth: decodeWidth(width, dpr),
          opacity: opacity,
          placeholder: placeholder,
          error: error,
        ),
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(
            url: url,
            decodeWidth: 12,
            filterQuality: FilterQuality.medium,
            placeholder: placeholder,
            error: error,
          ),
          const ColoredBox(color: Color(0x47000000)),
          NetImage(
            url: url,
            fit: BoxFit.contain,
            decodeWidth: decodeWidth(width, dpr),
          ),
        ],
      ),
    );
  }
}

/// The status, as a small glowing tag.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.compact = false});

  final GameStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = status.color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : AppSpacing.sm + 2,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: c.withValues(alpha: 0.14),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: compact ? 11 : 13, color: c),
          const SizedBox(width: 4),
          Text(
            context.l.status(status),
            style: AppFonts.ui(
              size: compact ? AppFontSize.micro : AppFontSize.caption,
              color: c,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 1..5 moons, Tsuki's note (Sunny's is suns); tappable when [onChanged]
/// is given (tapping the current rating clears it). Moons, not stars: a
/// star in Tsuki is a world finished.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 14,
  });

  final double? rating;
  final ValueChanged<double?>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Tappable: hold and slide across them too.
    if (onChanged case final changed?) {
      return GlideRating(
        value: rating,
        onChanged: changed,
        lit: Icons.bedtime_rounded,
        off: Icons.bedtime_outlined,
        color: AppColors.completo,
        label: (r) => context.l.starsA11y(ratingText(context, r)),
        size: size,
        spin: -0.06,
      );
    }
    final r = rating ?? 0;
    return Semantics(
      label: r == 0 ? null : context.l.starsA11y(ratingText(context, r)),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0.5),
              child: PartIcon(
                part: (r - i).clamp(0.0, 1.0),
                icon: Icons.bedtime_rounded,
                offIcon: Icons.bedtime_outlined,
                size: size,
                color: AppColors.completo,
                offColor: AppColors.lunaFaint,
              ),
            ),
        ],
      ),
    );
  }
}

/// A ficha's own picture, whole and large at its own shape: nothing cut to
/// fit a frame, no bands filling a frame that's the wrong shape. The art
/// sets its height. Used by a game's and a movie's page.
class HeroArt extends StatelessWidget {
  const HeroArt({
    super.key,
    required this.url,
    required this.width,
    required this.aspect,
    required this.fallback,
    this.glow,
    this.thumb,
  });

  final String? url;
  final double width;

  /// The same picture smaller, as the list it was opened from showed it
  /// (already on the phone): it stands in while the large one comes, so
  /// the page lands with its picture, not a grey block that blinks.
  final String? thumb;

  /// The shape held while it loads (and if it can't): the usual one.
  final double aspect;

  /// What stands in without a picture: the small framed cover, grown.
  final Widget fallback;

  /// A soft light around it, in the ambiente's or the world's color.
  final Color? glow;

  /// How wide a ficha's picture is: most of the screen, never huge.
  static double widthFor(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * 0.62).clamp(180.0, 340.0);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final height = width / aspect;
    Widget glowing(Widget art) => glow == null
        ? art
        : CoverGlow(color: glow!, radius: 16, blur: 28, spread: -8, child: art);

    final u = url;
    if (u == null) return fallback;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final loading = LoadingBlock(width: width, height: height, radius: 16);
    final t = thumb;
    final px = decodeWidth(width, dpr);
    // Asked for as the page starts to open, not once it has: fetched and
    // decoded during the flight, it's there sharp the moment it may show.
    if (t != null && t != u) NetImage.warm(context, u, px);
    // The large one, filling the same box the stand-in does: its arrival
    // changes the picture's sharpness, never its size or place.
    Widget large() => NetImage(
      url: u,
      width: width,
      height: height,
      decodeWidth: px,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      placeholder: const SizedBox.expand(),
      error: const SizedBox.expand(),
    );
    if (t == null || t == u) {
      return glowing(
        SizedBox(
          width: width,
          height: height,
          child: ClipRRect(
            borderRadius: radius,
            child: CachedNetworkImage(
              imageUrl: u,
              cacheManager: coverCache,
              memCacheWidth: decodeWidth(width, dpr),
              fadeInDuration: AppMotion.normal,
              fadeOutDuration: Duration.zero,
              imageBuilder: (context, image) => Image(
                image: image,
                width: width,
                height: height,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
              placeholder: (_, _) => loading,
              errorWidget: (_, _, _) => fallback,
            ),
          ),
        ),
      );
    }
    // The list's picture, already on the phone, stays underneath the whole
    // time; the large one comes in over it once the page is in (not during
    // the flight). Nothing goes see-through between the two: no blink of
    // what's behind as one hands over to the other.
    return glowing(
      SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              NetImage(
                url: t,
                width: width,
                height: height,
                decodeWidth: decodeWidth(width, dpr),
                placeholder: loading,
              ),
              AfterArrival(
                placeholder: const SizedBox.expand(),
                child: large(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// IGDB's largest cover for a ficha (cover_big is only 264 px wide).
String? heroCoverUrl(String? url) =>
    url?.replaceFirst(RegExp(r'/t_[a-z0-9_]+/'), '/t_1080p/');
