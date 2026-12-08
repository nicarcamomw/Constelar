import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/remote/cover_cache.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/cover_glow.dart';
import '../../../widgets/game/game_visuals.dart' show CoverImage;
import '../../../widgets/glass/glass_controls.dart' show showGlassSnack;

/// How each status looks and is called in Sunny.
extension MovieStatusLook on MovieStatus {
  /// A series' "seen" is "finished".
  String label(AppLocalizations l, {bool series = false}) => switch (this) {
    MovieStatus.porVer => l.movieStatusPorVer,
    MovieStatus.vista => series ? l.movieStatusTerminada : l.movieStatusVista,
    MovieStatus.abandonada => l.movieStatusAbandonada,
    MovieStatus.viendo => l.movieStatusViendo,
  };

  IconData get icon => switch (this) {
    MovieStatus.porVer => Icons.bookmark_rounded,
    MovieStatus.vista => Icons.wb_sunny_rounded,
    MovieStatus.abandonada => Icons.nights_stay_rounded,
    MovieStatus.viendo => Icons.play_circle_rounded,
  };

  Color get color => switch (this) {
    MovieStatus.porVer => SunnyColors.alba,
    MovieStatus.vista => SunnyColors.sol,
    MovieStatus.abandonada => const Color(0xFF9C8A86),
    MovieStatus.viendo => SunnyColors.solDeep,
  };
}

/// "SERIE", on a series' poster.
class SeriesBadge extends StatelessWidget {
  const SeriesBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SunnyColors.ocaso.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SunnyColors.alba.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: Text(
          context.l.movieSeriesBadge.toUpperCase(),
          style: AppFonts.label(color: SunnyColors.alba).copyWith(fontSize: 9),
        ),
      ),
    );
  }
}

/// A text with an icon after it: "Ver en IMDb" and its arrow.
class IconLabel extends StatelessWidget {
  const IconLabel(
    this.text, {
    super.key,
    required this.icon,
    required this.color,
    this.size = AppFontSize.body,
  });

  final String text;
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(
          text,
          style: AppFonts.ui(size: size, weight: FontWeight.w600, color: color),
        ),
      ),
      const SizedBox(width: 4),
      Icon(icon, size: size + 2, color: color),
    ],
  );
}

/// A rating as suns: [rating] lit, out of five when [outOf] is set.
class SunRow extends StatelessWidget {
  const SunRow({super.key, required this.rating, this.size = 14, this.outOf});

  final int rating;
  final double size;
  final int? outOf;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating/5',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < (outOf ?? rating); i++)
          Icon(
            Icons.wb_sunny_rounded,
            size: size,
            color: i < rating
                ? SunnyColors.sol
                : SunnyColors.sol.withValues(alpha: 0.2),
          ),
      ],
    ),
  );
}

/// A genre key's name in the app's language.
String movieGenreName(AppLocalizations l, String key) => switch (key) {
  'accion' => l.movieGenreAccion,
  'aventura' => l.movieGenreAventura,
  'animacion' => l.movieGenreAnimacion,
  'comedia' => l.movieGenreComedia,
  'crimen' => l.movieGenreCrimen,
  'documental' => l.movieGenreDocumental,
  'drama' => l.movieGenreDrama,
  'familia' => l.movieGenreFamilia,
  'fantasia' => l.movieGenreFantasia,
  'historia' => l.movieGenreHistoria,
  'terror' => l.movieGenreTerror,
  'musica' => l.movieGenreMusica,
  'misterio' => l.movieGenreMisterio,
  'romance' => l.movieGenreRomance,
  'cienciaFiccion' => l.movieGenreCienciaFiccion,
  'suspenso' => l.movieGenreSuspenso,
  'belica' => l.movieGenreBelica,
  'western' => l.movieGenreWestern,
  'telefilme' => l.movieGenreTelefilme,
  _ => key,
};

/// "2 h 35 min", or "45 min" under an hour.
String formatRuntime(AppLocalizations l, int minutes) => minutes < 60
    ? l.movieMinutes(minutes)
    : l.movieHoursMinutes(minutes ~/ 60, minutes % 60);

/// "912 mil" / "1,2 M" style, short.
String formatVotes(int votes) {
  if (votes >= 1000000) {
    final m = (votes / 1000000).toStringAsFixed(1).replaceAll('.0', '');
    return '$m M';
  }
  if (votes >= 1000) return '${(votes / 1000).round()} k';
  return '$votes';
}

/// Two letters for a poster stand-in: "La La Land" → "LL".
String movieInitials(String title) {
  final words = title
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .toList();
  if (words.isEmpty) return '?';
  return words.map((w) => w.characters.first).join().toUpperCase();
}

/// A poster with Sunny's frame and a warm glow. 2:3, like a one-sheet.
class MoviePoster extends StatelessWidget {
  const MoviePoster({
    super.key,
    required this.url,
    required this.title,
    required this.width,
    this.glow = 0,
    this.opacity = 1,
  });

  final String? url;
  final String title;
  final double width;

  /// Faded (an abandoned one), in the picture's own paint: no layer.
  final double opacity;

  /// A warm light around it, for a poster that stands alone (a ficha's
  /// own). Left off in rows and grids: a scrolling list clips it into a
  /// hard-edged band behind the posters.
  final double glow;

  static const _noPicture = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(-0.4, -0.6),
      radius: 1.3,
      colors: [SunnyColors.arrebol, SunnyColors.penumbra, SunnyColors.ocaso],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final height = width * 3 / 2;
    final radius = BorderRadius.circular(width * 0.08);
    // The picture itself is clipped round, with nothing painted under its
    // edge: no rim of another color shows at the corners.
    Widget poster = ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        // Only a poster without a picture gets the dusk behind its initials.
        decoration: url == null ? _noPicture : const BoxDecoration(),
        child: SizedBox(
          width: width,
          height: height,
          child: CoverImage(
            url: url,
            initials: movieInitials(title),
            width: width,
            height: height,
            // TMDB posters are all 2:3, the frame's own shape.
            backdrop: false,
            opacity: opacity,
          ),
        ),
      ),
    );
    if (glow > 0) {
      poster = CoverGlow(
        color: SunnyColors.sol.withValues(alpha: glow * opacity),
        radius: width * 0.08,
        blur: 20,
        child: poster,
      );
    }
    return poster;
  }
}

/// Sunny's main button: a pill of sunlight.
class SunButton extends StatelessWidget {
  const SunButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = SunnyColors.sol,
    this.filled = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1A0D05);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onPressed,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md - 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: filled
                ? LinearGradient(
                    colors: [
                      color,
                      Color.lerp(color, SunnyColors.solDeep, 0.6)!,
                    ],
                  )
                : null,
            color: filled ? null : color.withValues(alpha: 0.08),
            border: Border.all(
              color: filled
                  ? const Color(0x66FFFFFF)
                  : color.withValues(alpha: 0.55),
            ),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 22,
                      spreadRadius: -6,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: filled ? ink : color),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w700,
                    color: filled ? ink : color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// IMDb's yellow badge with the rating: "IMDb 8.6".
class ImdbBadge extends StatelessWidget {
  const ImdbBadge({super.key, required this.rating});
  final double rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFFF5C518),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            'IMDb',
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          rating.toStringAsFixed(1),
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            weight: FontWeight.w700,
            color: AppColors.luna,
          ),
        ),
      ],
    );
  }
}

/// A status mark for a poster's corner: what the movie is in your cinema.
class MovieStatusDot extends StatelessWidget {
  const MovieStatusDot({super.key, required this.status});
  final MovieStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: SunnyColors.ocaso.withValues(alpha: 0.75),
      border: Border.all(color: status.color),
    ),
    child: Icon(status.icon, size: 12, color: status.color),
  );
}

/// A snackbar in Sunny's light.
void showSunnySnack(
  BuildContext context,
  String message, {
  String? detail,
  String? action,
  IconData? actionIcon,
  VoidCallback? onAction,
}) => showGlassSnack(
  context,
  message,
  detail: detail,
  action: action,
  actionIcon: actionIcon,
  onAction: onAction,
  accent: SunnyColors.sol,
  background: SunnyColors.penumbra,
);

/// Where to watch a movie in the phone's country: each kind of offer, its
/// services' logos, and TMDB's page that links on to them.
class WatchSection extends StatelessWidget {
  const WatchSection({super.key, required this.watch, this.compact = false});

  final WatchOptions watch;

  /// In the movie sheet: one row, subscription and free first.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final groups = [
      (l.movieWatchStream, watch.stream),
      (l.movieWatchFree, watch.free),
      if (!compact || (watch.stream.isEmpty && watch.free.isEmpty)) ...[
        (l.movieWatchRent, watch.rent),
        (l.movieWatchBuy, watch.buy),
      ],
    ].where((g) => g.$2.isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, list) in groups) ...[
          Text(label.toUpperCase(), style: AppFonts.label()),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [for (final p in list) _ProviderChip(provider: p)],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                '${l.movieWatchCredit} · ${watch.region}',
                style: AppFonts.ui(
                  size: AppFontSize.micro,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
            if (watch.link != null)
              Pressable(
                radius: 8,
                onTap: () => launchUrl(
                  Uri.parse(watch.link!),
                  mode: LaunchMode.externalApplication,
                ),
                child: IconLabel(
                  l.movieWatchOpen,
                  icon: Icons.north_east_rounded,
                  color: SunnyColors.sol,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ProviderChip extends StatelessWidget {
  const _ProviderChip({required this.provider});
  final WatchProvider provider;

  @override
  Widget build(BuildContext context) {
    final logo = MovieResult.image(provider.logo, 'w92');
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, AppSpacing.md, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: const Color(0x14FFD9B0),
        border: Border.all(color: const Color(0x26FFD9B0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox.square(
              dimension: 26,
              child: logo == null
                  ? ColoredBox(
                      color: SunnyColors.arrebol,
                      child: Center(
                        child: Text(
                          provider.name.characters.first,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  : CachedNetworkImage(
                      cacheManager: coverCache,
                      imageUrl: logo,
                      memCacheWidth: 78,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            provider.name,
            style: AppFonts.ui(size: AppFontSize.body, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
