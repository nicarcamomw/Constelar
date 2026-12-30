import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// Each genre's mark: a drawn icon that says it at a glance (a dragon for
/// RPG, a bonfire for Soulslike). Unknown names get a plain tag.
IconData genreIcon(String genre) => switch (genre) {
  'Acción' => Icons.bolt_rounded,
  'Aventura' => Icons.explore_rounded,
  'RPG' => FontAwesomeIcons.dragon.data,
  'Metroidvania' => FontAwesomeIcons.dungeon.data,
  'Soulslike' => Icons.local_fire_department_rounded,
  'Plataformas' => Icons.stairs_rounded,
  'Shooter' => FontAwesomeIcons.crosshairs.data,
  'Terror' => FontAwesomeIcons.ghost.data,
  'Roguelike' => Icons.casino_rounded,
  'Estrategia' => FontAwesomeIcons.chessKnight.data,
  'Puzzle' => Icons.extension_rounded,
  'Lucha' => FontAwesomeIcons.handFist.data,
  'Carreras' => FontAwesomeIcons.flagCheckered.data,
  'Deportes' => Icons.sports_soccer_rounded,
  'Simulación' => FontAwesomeIcons.gears.data,
  'Mundo abierto' => Icons.public_rounded,
  'Narrativo' => Icons.auto_stories_rounded,
  'Sandbox' => FontAwesomeIcons.cubes.data,
  'Indie' => FontAwesomeIcons.seedling.data,
  'Multijugador' => Icons.groups_rounded,
  _ => Icons.sell_rounded,
};

/// Font Awesome glyphs sit a little larger than Material's at one size.
bool _isFa(IconData icon) => icon.fontFamily != 'MaterialIcons';

/// A genre as a small pill: its icon and its name.
class GenreChip extends StatelessWidget {
  const GenreChip({
    super.key,
    required this.genre,
    required this.label,
    this.color = AppColors.astral,
    this.icon,
  });

  final String genre;
  final String label;

  /// Its light: the one it has in its world's sky.
  final Color color;

  /// None: the one a game's genre has.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon ?? genreIcon(genre);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: _isFa(icon) ? 12 : 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppFonts.ui(
              size: AppFontSize.caption + 1,
              weight: FontWeight.w500,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
