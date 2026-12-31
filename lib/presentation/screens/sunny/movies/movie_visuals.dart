import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_filters.dart' show sameService;
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/my_streamers_providers.dart';
import '../../../widgets/settled_fade.dart';
import '../../../widgets/pressable.dart';
import 'my_streamers.dart' show showMyStreamersSheet;
import '../../../widgets/cover_glow.dart';
import '../../../widgets/glow_decoration.dart';
import '../../../widgets/net_image.dart';
import '../../../widgets/game/game_visuals.dart' show CoverImage;
import '../../../widgets/glass/glass_controls.dart' show showGlassSnack;
import '../../../widgets/rating_icons.dart';
import '../../../widgets/open_link.dart';

export '../../../../l10n/l10n.dart' show movieGenreName;

/// Each genre's mark, as Tsuki's have theirs ([genreIcon]).
IconData movieGenreIcon(String genre) => switch (genre) {
  'accion' => Icons.bolt_rounded,
  'aventura' => Icons.explore_rounded,
  'animacion' => Icons.brush_rounded,
  'comedia' => FontAwesomeIcons.masksTheater.data,
  'crimen' => FontAwesomeIcons.handcuffs.data,
  'documental' => Icons.videocam_rounded,
  'drama' => Icons.water_drop_rounded,
  'familia' => Icons.family_restroom_rounded,
  'fantasia' => FontAwesomeIcons.wandMagicSparkles.data,
  'historia' => Icons.account_balance_rounded,
  'terror' => FontAwesomeIcons.ghost.data,
  'musica' => Icons.music_note_rounded,
  'misterio' => FontAwesomeIcons.magnifyingGlass.data,
  'romance' => Icons.favorite_rounded,
  'cienciaFiccion' => Icons.rocket_launch_rounded,
  'suspenso' => FontAwesomeIcons.eye.data,
  'belica' => Icons.military_tech_rounded,
  'western' => FontAwesomeIcons.hatCowboy.data,
  'telefilme' => Icons.tv_rounded,
  _ => Icons.sell_rounded,
};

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
    MovieStatus.abandonada => Icons.wb_twilight_rounded,
    MovieStatus.viendo => Icons.play_circle_rounded,
  };

  Color get color => switch (this) {
    MovieStatus.porVer => SunnyColors.lavanda,
    MovieStatus.vista => SunnyColors.sol,
    MovieStatus.abandonada => const Color(0xFF9C8A86),
    MovieStatus.viendo => SunnyColors.solDeep,
  };
}

/// Film or series: a clapperboard or a TV, in the line under a poster,
/// never over the poster itself.
class KindMark extends StatelessWidget {
  const KindMark({super.key, required this.series, this.color, this.size = 13});

  final bool series;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    series ? Icons.live_tv_rounded : Icons.movie_rounded,
    size: size,
    color: color ?? SunnyColors.alba.withValues(alpha: 0.85),
    semanticLabel: series
        ? context.l.movieSeriesBadge
        : context.l.movieMovieBadge,
  );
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

/// A rating as suns: [rating] lit (a half as half a sun), out of five
/// when [outOf] is set.
class SunRow extends StatelessWidget {
  const SunRow({super.key, required this.rating, this.size = 14, this.outOf});

  final double rating;
  final double size;
  final int? outOf;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l.sunsA11y(ratingText(context, rating)),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < (outOf ?? rating.ceil()); i++)
          PartIcon(
            part: (rating - i).clamp(0.0, 1.0),
            icon: Icons.wb_sunny_rounded,
            size: size,
            color: SunnyColors.sol,
            offColor: SunnyColors.sol.withValues(alpha: 0.2),
          ),
      ],
    ),
  );
}

/// "2 h 35 min", "2 h" on the hour, or "45 min" under one.
String formatRuntime(AppLocalizations l, int minutes) => minutes < 60
    ? l.movieMinutes(minutes)
    : minutes % 60 == 0
    ? formatHours(minutes / 60)
    : l.movieHoursMinutes(minutes ~/ 60, minutes % 60);

/// "2h 22m", or "45m" under an hour: under a poster, where room is short.
String formatRuntimeShort(AppLocalizations l, int minutes) => minutes < 60
    ? l.movieMinutesShort(minutes)
    : minutes % 60 == 0
    ? l.movieHoursShort(minutes ~/ 60)
    : l.movieRuntimeShort(minutes ~/ 60, minutes % 60);

/// "912 mil" / "1,2 M" style, short.
String formatVotes(int votes, {String decimal = '.'}) {
  // From where the thousands would round to "1000 k".
  if (votes >= 999500) {
    final m = (votes / 1000000)
        .toStringAsFixed(1)
        .replaceAll('.0', '')
        .replaceAll('.', decimal);
    return '$m M';
  }
  if (votes >= 1000) return '${(votes / 1000).round()} k';
  return '$votes';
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
    this.named = true,
  });

  final String? url;
  final String title;
  final double width;

  /// Without a picture, [title] is written in its place. Off where the name
  /// is already right under it.
  final bool named;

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

  /// TMDB's small sizes (92, 154, 185 px) where the screen needs more:
  /// w342, the one size every row and grid shares, so a poster seen once is
  /// on the phone wherever it shows next (its ficha opening over it too).
  static String? sharp(String? url, double px) {
    if (url == null || px <= 185) return url;
    return url.replaceFirst(RegExp(r'/t/p/w(92|154|185)/'), '/t/p/w342/');
  }

  @override
  Widget build(BuildContext context) {
    final height = width * 3 / 2;
    final radius = BorderRadius.circular(width * 0.08);
    final url = sharp(this.url, width * MediaQuery.devicePixelRatioOf(context));
    // The picture itself is clipped round, with nothing painted under its
    // edge: no rim of another color shows at the corners.
    Widget poster = ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        // Only a poster without a picture gets the dusk behind its icon.
        decoration: url == null ? _noPicture : const BoxDecoration(),
        child: SizedBox(
          width: width,
          height: height,
          child: CoverImage(
            url: url,
            icon: Icons.movie_rounded,
            label: named ? title : null,
            width: width,
            height: height,
            radius: width * 0.08,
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

  /// Null: it can't be pressed yet, and it's dim.
  final VoidCallback? onPressed;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1A0D05);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: AnimatedOpacity(
        duration: AppMotion.fast,
        opacity: onPressed == null ? 0.4 : 1,
        child: Pressable(
          radius: AppRadius.pill,
          onTap: onPressed,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md - 2,
            ),
            decoration: GlowDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              gradient: filled
                  ? LinearGradient(
                      colors: [
                        color,
                        // The sun's deepens into amber; a cover's, into itself.
                        color == SunnyColors.sol
                            ? Color.lerp(color, SunnyColors.solDeep, 0.6)!
                            : Color.lerp(color, Colors.black, 0.14)!,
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
                // A new label ("La vi" to "La vi otra vez"): the button
                // grows to it as one fades into the other.
                Flexible(
                  child: AnimatedSize(
                    duration: AppMotion.normal,
                    curve: AppMotion.move,
                    alignment: AlignmentDirectional.centerStart,
                    child: AnimatedSwitcher(
                      duration: AppMotion.normal,
                      // The old one gone before the new one shows, both from
                      // the start: never the two over each other.
                      transitionBuilder: (child, a) => SettledFade(
                        opacity: a.drive(
                          CurveTween(curve: const Interval(0.5, 1)),
                        ),
                        child: child,
                      ),
                      layoutBuilder: (current, previous) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        label,
                        key: ValueKey(label),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.fade,
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w700,
                          color: filled ? ink : color,
                        ),
                      ),
                    ),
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
              weight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          decimalText(context, rating),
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
  IconData? icon,
  bool trouble = false,
  String? detail,
  String? action,
  IconData? actionIcon,
  VoidCallback? onAction,
}) => showGlassSnack(
  context,
  message,
  icon: icon,
  trouble: trouble,
  detail: detail,
  action: action,
  actionIcon: actionIcon,
  onAction: onAction,
  accent: SunnyColors.sol,
  background: SunnyColors.penumbra,
);

/// Where to watch a movie in the phone's country: each kind of offer, its
/// services' logos, and TMDB's page that links on to them.
class WatchSection extends ConsumerWidget {
  const WatchSection({super.key, required this.watch, this.compact = false});

  final WatchOptions watch;

  /// In the movie sheet: one row, subscription and free first.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final mine = ref.watch(myStreamersProvider);
    // Where it's seen with what the Controller already pays for (or free).
    final yours = {
      for (final p in [...watch.stream, ...watch.free])
        for (final s in mine)
          if (sameService(p.name, s.name)) s.name,
    };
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
        _YoursLine(names: yours.toList(), chosen: mine.isNotEmpty),
        const SizedBox(height: AppSpacing.xs),
        for (final (label, list) in groups) ...[
          Text(label.toUpperCase(), style: AppFonts.label()),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final p in mine.mineFirst(list))
                _ProviderChip(provider: p, yours: mine.has(p)),
            ],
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
                onTap: () => openLink(context, watch.link!),
                child: Padding(
                  // Tall enough for a finger.
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: IconLabel(
                    l.movieWatchOpen,
                    icon: Icons.north_east_rounded,
                    color: SunnyColors.sol,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Above where to watch it: that it's on the Controller's own services
/// (or isn't), or, before they're chosen, a way to choose them.
class _YoursLine extends StatelessWidget {
  const _YoursLine({required this.names, required this.chosen});
  final List<String> names;
  final bool chosen;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (icon, text, color) = !chosen
        ? (Icons.add_circle_outline_rounded, l.myStreamersPick, SunnyColors.sol)
        : names.isNotEmpty
        ? (
            Icons.check_circle_rounded,
            l.watchOnMine(names.join(' · ')),
            SunnyColors.sol,
          )
        : (Icons.do_not_disturb_on_outlined, l.watchNotMine, AppColors.lunaDim);
    final line = Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: AppFonts.ui(weight: FontWeight.w600, color: color),
          ),
        ),
        if (chosen)
          Icon(Icons.tune_rounded, size: 16, color: AppColors.lunaFaint),
      ],
    );
    // A touch chooses them, or changes them.
    return Pressable(
      radius: 10,
      onTap: () => showMyStreamersSheet(context),
      child: Padding(
        // Tall enough for a finger.
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Semantics(button: true, child: line),
      ),
    );
  }
}

class _ProviderChip extends StatelessWidget {
  const _ProviderChip({required this.provider, this.yours = false});
  final WatchProvider provider;

  /// One of the Controller's own: in gold, with a check.
  final bool yours;

  @override
  Widget build(BuildContext context) {
    final logo = MovieResult.image(provider.logo, 'w92');
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, AppSpacing.md, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: yours
            ? SunnyColors.sol.withValues(alpha: 0.16)
            : const Color(0x14FFD9B0),
        border: Border.all(
          color: yours
              ? SunnyColors.sol.withValues(alpha: 0.75)
              : const Color(0x26FFD9B0),
        ),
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
                  : NetImage(url: logo, decodeWidth: 78),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              provider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.body,
                weight: FontWeight.w600,
              ),
            ),
          ),
          if (yours) ...[
            const SizedBox(width: AppSpacing.xs + 2),
            const Icon(Icons.check_rounded, size: 16, color: SunnyColors.sol),
          ],
        ],
      ),
    );
  }
}
