import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/sky/sky_theme.dart';

/// A soft cloud of color, placed as fractions of the sky.
class Nebula {
  const Nebula(this.x, this.y, this.radius, this.color);
  final double x, y;

  /// Fraction of the sky's width.
  final double radius;
  final Color color;
}

/// How a [SkyTheme] paints: its gradient, its clouds and the light its
/// brightest stars take.
class SkyPalette {
  const SkyPalette({required this.gradient, required this.nebulae, required this.accent, this.aurora = false});

  /// Top, middle and bottom of the sky.
  final List<Color> gradient;
  final List<Nebula> nebulae;
  final Color accent;

  /// Curtains of light across the top.
  final bool aurora;

  /// Deep Seron: what burns in Tsuki's heart, and in the eclipse.
  static const ember = Color(0xFFFF9A4D);

  static SkyPalette of(SkyTheme theme) => switch (theme) {
        SkyTheme.vacio => const SkyPalette(
            gradient: [AppColors.vacio, Color(0xFF060B1A), AppColors.abismo],
            nebulae: [
              Nebula(0.85, 0.12, 0.9, Color(0x8C15244A)),
              Nebula(0.05, 0.55, 0.8, Color(0x1A8C7CFF)),
              Nebula(0.7, 0.95, 0.9, Color(0x1A2A7BFF)),
            ],
            accent: AppColors.seron,
          ),
        SkyTheme.nebulosa => const SkyPalette(
            gradient: [Color(0xFF07040F), Color(0xFF120A26), Color(0xFF1A0F33)],
            nebulae: [
              Nebula(0.8, 0.18, 1.0, Color(0x667A3CFF)),
              Nebula(0.1, 0.5, 0.9, Color(0x40C04DFF)),
              Nebula(0.6, 0.9, 0.9, Color(0x332A7BFF)),
            ],
            accent: Color(0xFFC9A8FF),
          ),
        SkyTheme.aurora => const SkyPalette(
            gradient: [Color(0xFF020A0E), Color(0xFF041419), AppColors.abismo],
            nebulae: [
              Nebula(0.3, 0.05, 0.9, Color(0x3324E0A8)),
              Nebula(0.9, 0.2, 0.7, Color(0x2E3AA8FF)),
              Nebula(0.2, 0.9, 0.9, Color(0x1A15244A)),
            ],
            accent: Color(0xFF7FF5D0),
            aurora: true,
          ),
        SkyTheme.eclipse => const SkyPalette(
            gradient: [Color(0xFF020203), Color(0xFF07050A), Color(0xFF0D0806)],
            nebulae: [
              Nebula(0.5, 0.0, 0.8, Color(0x26FF9A4D)),
              Nebula(0.0, 0.7, 0.7, Color(0x14FF5A3D)),
              Nebula(1.0, 1.0, 0.8, Color(0x1A15244A)),
            ],
            accent: ember,
          ),
      };
}

/// The sky the Controller wears, for every [Starfield] below it.
class SkyThemeScope extends InheritedWidget {
  const SkyThemeScope({super.key, required this.theme, required super.child});

  final SkyTheme theme;

  static SkyTheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SkyThemeScope>()?.theme ?? SkyTheme.vacio;

  @override
  bool updateShouldNotify(SkyThemeScope old) => old.theme != theme;
}
