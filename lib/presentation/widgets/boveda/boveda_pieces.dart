import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_visuals.dart';
import '../../state/boveda_providers.dart';
import '../arrive.dart';
import '../baked_backdrop.dart';
import '../game/game_visuals.dart';
import '../glass/glass.dart';
import '../hero_flight.dart';
import '../pressable.dart';
import '../sliver_by_width.dart';

/// The shape of what a Bóveda of [ambiente] keeps: a game's cover or a
/// movie's poster (always 2:3).
double bovedaAspect(Ambiente ambiente) => switch (ambiente) {
  Ambiente.tsuki => kCoverAspect,
  Ambiente.sunny => 2 / 3,
};

/// "3 mundos" in Tsuki; in Sunny, "3 títulos".
String bovedaCount(AppLocalizations l, Ambiente ambiente, int count) =>
    switch (ambiente) {
      Ambiente.tsuki => l.bovedaWorlds(count),
      Ambiente.sunny => l.bovedaTitles(count),
    };

/// A cover of what a Bóveda keeps.
class BovedaCover extends StatelessWidget {
  const BovedaCover({
    super.key,
    required this.item,
    required this.width,
    this.named = true,
    this.heroTag,
  });
  final BovedaItem item;
  final double width;

  /// Where it opens its ficha: what it flies there by.
  final String? heroTag;

  /// Without a picture, a poster has its name written in it. Off where it's
  /// already right under.
  final bool named;

  @override
  Widget build(BuildContext context) {
    if (item.game case final game?) {
      return GameCover(game: game, width: width, heroTag: heroTag);
    }
    final poster = MoviePoster(
      url: item.poster,
      title: item.title,
      width: width,
      named: named,
    );
    return switch (heroTag) {
      final tag? => LandingGlow(
        tag: tag,
        color: SunnyColors.sol,
        round: 0.08,
        child: Hero(
          tag: tag,
          flightShuttleBuilder: flyFromBelow,
          child: poster,
        ),
      ),
      null => poster,
    };
  }
}

/// The picture behind a Bóveda's name, from its face: a movie's own scene,
/// or the cover's colors, blurred. Null if it has none.
({String url, bool scene})? bovedaScene(BovedaItem? face) {
  if (face?.movie?.backdropUrl case final url?) return (url: url, scene: true);
  final cover = face?.game?.coverUrl ?? face?.poster;
  return cover == null ? null : (url: cover, scene: false);
}

/// A Bóveda's top: over the light of its face, what it is, its name, what
/// it's about, and [below].
class BovedaHeader extends StatelessWidget {
  const BovedaHeader({
    super.key,
    required this.face,
    required this.label,
    required this.name,
    required this.accent,
    required this.below,
    this.note,
  });
  final BovedaItem? face;
  final String label, name;
  final Color accent;
  final String? note;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    final behind = bovedaScene(face);
    return Stack(
      children: [
        if (behind case final b?)
          Positioned.fill(
            child: ExcludeSemantics(
              child: BakedBackdrop(
                key: ValueKey(b.url),
                url: b.url,
                opacity: b.scene ? 0.9 : 0.5,
                dim: b.scene ? 0.42 : 1,
                blur: b.scene ? 0 : 34,
                fadeFrom: 0.3,
                decodeWidth: b.scene ? 780 : 200,
                large: b.scene,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            MediaQuery.paddingOf(context).top + (behind == null ? 76 : 116),
            AppSpacing.page,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label.toUpperCase(), style: AppFonts.label(color: accent)),
              const SizedBox(height: AppSpacing.xs),
              Text(name, style: AppFonts.display(size: AppFontSize.display)),
              if (note case final note?) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  note,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    color: AppColors.lunaDim,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              ...below,
            ],
          ),
        ),
      ],
    );
  }
}

/// The page of a Bóveda, scrolling: its covers fly to their fichas and back
/// (never as the page itself comes or goes), and the ones below are made
/// ahead, on the quiet frames after it's in.
class BovedaScroll extends StatelessWidget {
  const BovedaScroll({super.key, required this.slivers});
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => SettledFlights(
    child: AheadOfScroll(
      reach: 1400,
      step: 280,
      builder: (context, ahead) =>
          CustomScrollView(scrollCacheExtent: ahead, slivers: slivers),
    ),
  );
}

/// What a Bóveda keeps, in a grid of covers, each with its name under it:
/// a tap opens its ficha, the cover flying there and back. Goes in a
/// [BovedaScroll].
class BovedaGrid extends StatelessWidget {
  const BovedaGrid({
    super.key,
    required this.ambiente,
    required this.count,
    required this.cell,
  });

  final Ambiente ambiente;
  final int count;

  /// The [i]th: what it is, where it leads (null: nowhere) and what its
  /// cover flies by.
  final ({BovedaItem item, String? route, String? heroTag}) Function(int i)
  cell;

  /// A cover isn't made wider than this.
  static const _most = 130.0;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
    ),
    sliver: SliverByWidth(
      builder: (context, width) {
        final cols = math.max(
          1,
          ((width + AppSpacing.md) / (_most + AppSpacing.md)).ceil(),
        );
        final tile = (width - (cols - 1) * AppSpacing.md) / cols;
        // Room under it for two lines of its name at any text size.
        final letters = MediaQuery.textScalerOf(context)
            .scale(AppFontSize.caption);
        return SliverGrid.builder(
          itemCount: count,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: AppSpacing.lg,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent:
                tile / bovedaAspect(ambiente) +
                AppSpacing.xs +
                letters * 1.5 * 2,
          ),
          itemBuilder: (context, i) {
            final (:item, :route, :heroTag) = cell(i);
            return Settling(
              index: i,
              child: BovedaCell(
                item: item,
                width: tile,
                heroTag: route == null ? null : heroTag,
                onTap: route == null ? null : () => context.push(route),
              ),
            );
          },
        );
      },
    ),
  );
}

/// One of them: the cover and its name.
class BovedaCell extends StatelessWidget {
  const BovedaCell({
    super.key,
    required this.item,
    required this.width,
    required this.heroTag,
    required this.onTap,
  });
  final BovedaItem item;
  final double width;
  final String? heroTag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: AppRadius.chip,
    onTap: onTap == null
        ? null
        : () {
            LandingGlow.takeOff(context);
            onTap!();
          },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BovedaCover(item: item, width: width, named: false, heroTag: heroTag),
        const SizedBox(height: AppSpacing.xs),
        Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            weight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

/// A title in a list: its cover, its name, a line of what it is, and what
/// goes at its end.
class BovedaRow extends StatelessWidget {
  const BovedaRow({
    super.key,
    required this.item,
    required this.onTap,
    this.trailing,
    this.selected,
  });
  final BovedaItem item;
  final VoidCallback onTap;
  final Widget? trailing;

  /// Said to a screen reader, where rows are picked.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final year = item.movie?.year;
    final detail = switch (item) {
      BovedaItem(:final game?) => l.status(game.status),
      BovedaItem(:final movie?) => [
        if (year != null) '$year',
        movie.status.label(l, series: movie.isSeries),
      ].join(' · '),
      _ => '',
    };
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: Pressable(
          radius: AppRadius.card - 6,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs + 2,
            ),
            child: Row(
              children: [
                BovedaCover(item: item, width: 38, named: false),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kept or not: a small box in the ambiente's light, ticked.
class BovedaTick extends StatelessWidget {
  const BovedaTick({super.key, required this.on, required this.color});
  final bool on;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.fast,
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      color: on ? color : Colors.transparent,
      border: Border.all(color: on ? color : AppColors.lunaFaint),
    ),
    child: on
        ? const Icon(Icons.check_rounded, size: 18, color: AppColors.vacio)
        : null,
  );
}

/// The main button in each ambiente's own light.
class BovedaButton extends StatelessWidget {
  const BovedaButton({
    super.key,
    required this.ambiente,
    required this.label,
    required this.onPressed,
    this.icon,
  });
  final Ambiente ambiente;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => switch (ambiente) {
    Ambiente.tsuki => SeronButton(
      label: label,
      icon: icon,
      onPressed: onPressed,
    ),
    Ambiente.sunny => SunButton(label: label, icon: icon, onPressed: onPressed),
  };
}
