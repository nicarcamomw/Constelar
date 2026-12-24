import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_visuals.dart';
import '../../state/boveda_providers.dart';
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
  final VoidCallback onPressed;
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
