import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_visuals.dart';
import '../../state/boveda_providers.dart';
import '../baked_backdrop.dart';
import '../game/game_visuals.dart';
import '../glass/glass.dart';
import '../pressable.dart';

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
  });
  final BovedaItem item;
  final double width;

  /// Without a picture, a poster has its name written in it. Off where it's
  /// already right under.
  final bool named;

  @override
  Widget build(BuildContext context) => switch (item.game) {
    final game? => GameCover(game: game, width: width),
    null => MoviePoster(
      url: item.poster,
      title: item.title,
      width: width,
      named: named,
    ),
  };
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

/// One of what a Bóveda keeps, in its grid: the cover and its name.
class BovedaCell extends StatelessWidget {
  const BovedaCell({super.key, required this.item, required this.onTap});
  final BovedaItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: AppRadius.chip,
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, c) =>
              BovedaCover(item: item, width: c.maxWidth, named: false),
        ),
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

/// What a Bóveda keeps in a grid [width] wide: a cover of [aspect] each,
/// and room under it for two lines of its name at any text size.
SliverGridDelegate bovedaGrid(
  BuildContext context,
  double width, {
  required double aspect,
}) {
  const most = 130.0;
  final cols = math.max(
    1,
    ((width + AppSpacing.md) / (most + AppSpacing.md)).ceil(),
  );
  final tile = (width - (cols - 1) * AppSpacing.md) / cols;
  final letters = MediaQuery.textScalerOf(context).scale(AppFontSize.caption);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: cols,
    mainAxisSpacing: AppSpacing.lg,
    crossAxisSpacing: AppSpacing.md,
    mainAxisExtent:
        tile / aspect + AppSpacing.xs + math.max(56, letters * 1.5 * 2),
  );
}

/// [child], the [i]th of a list, fading in on the page's arrival, one after
/// another. Only what the first screen shows: further down each would wait
/// its turn from the top, and scrolling there found seconds of nothing.
Widget bovedaArrival(int i, Widget child) => i >= 12
    ? child
    : child.animate(delay: (30 * i).ms).fadeIn(duration: AppMotion.slow);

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
