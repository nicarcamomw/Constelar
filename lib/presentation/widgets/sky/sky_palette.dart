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
  const SkyPalette({
    required this.gradient,
    required this.nebulae,
    required this.accent,
    this.aurora = false,
  });

  /// Top, middle and bottom of the sky.
  final List<Color> gradient;
  final List<Nebula> nebulae;
  final Color accent;

  /// Curtains of light across the top.
  final bool aurora;

  /// Deep Seron: what burns in Tsuki's heart, and in the eclipse.
  static const ember = Color(0xFFFF9A4D);

  /// A little darker than the app's own background: the stars stand out
  /// the way they do on a real night.
  static SkyPalette of(SkyTheme theme) => switch (theme) {
    SkyTheme.vacio => const SkyPalette(
      gradient: [Color(0xFF03040A), Color(0xFF040814), Color(0xFF070D1C)],
      nebulae: [
        Nebula(0.85, 0.12, 0.9, Color(0x6915244A)),
        Nebula(0.05, 0.55, 0.8, Color(0x138C7CFF)),
        Nebula(0.7, 0.95, 0.9, Color(0x132A7BFF)),
      ],
      accent: AppColors.seron,
    ),
    SkyTheme.nebulosa => const SkyPalette(
      gradient: [Color(0xFF05030B), Color(0xFF0E071D), Color(0xFF140B27)],
      nebulae: [
        Nebula(0.8, 0.18, 1.0, Color(0x4C7A3CFF)),
        Nebula(0.1, 0.5, 0.9, Color(0x30C04DFF)),
        Nebula(0.6, 0.9, 0.9, Color(0x262A7BFF)),
      ],
      accent: Color(0xFFC9A8FF),
    ),
    SkyTheme.aurora => const SkyPalette(
      gradient: [Color(0xFF01070A), Color(0xFF030F13), Color(0xFF070D1C)],
      nebulae: [
        Nebula(0.3, 0.05, 0.9, Color(0x2624E0A8)),
        Nebula(0.9, 0.2, 0.7, Color(0x223AA8FF)),
        Nebula(0.2, 0.9, 0.9, Color(0x1315244A)),
      ],
      accent: Color(0xFF7FF5D0),
      aurora: true,
    ),
    SkyTheme.eclipse => const SkyPalette(
      gradient: [Color(0xFF010102), Color(0xFF050307), Color(0xFF0A0604)],
      nebulae: [
        Nebula(0.5, 0.0, 0.8, Color(0x1CFF9A4D)),
        Nebula(0.0, 0.7, 0.7, Color(0x0FFF5A3D)),
        Nebula(1.0, 1.0, 0.8, Color(0x1315244A)),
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
      context.dependOnInheritedWidgetOfExactType<SkyThemeScope>()?.theme ??
      SkyTheme.vacio;

  @override
  bool updateShouldNotify(SkyThemeScope old) => old.theme != theme;
}
