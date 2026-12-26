import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/ambiente/ambiente.dart';
import 'ambient_palette.dart';
import 'tokens.dart';

/// Constelar's typefaces: Inter for everything you read, bundled in
/// assets/google_fonts so it works offline; Shippori Mincho for the kanji.
abstract final class AppFonts {
  static TextStyle ui({
    double size = AppFontSize.body,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.luna,
    double? letterSpacing,
    double? height,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: size < AppFontSize.titleLg ? inkOf(color) : color,
    letterSpacing: letterSpacing,
    height: height,
  );

  /// [color] as small type is written in it: a light too deep to be read
  /// at that size (the astral violet above all) comes up toward white, its
  /// hue kept. What's dark already, for a filled button, stays as it is.
  static Color inkOf(Color color) {
    final known = _inks[color];
    if (known != null) return known;
    // One easing into another passes through hundreds: they aren't kept.
    if (_inks.length >= 256) _inks.clear();
    final from = color.withValues(alpha: 1);
    var ink = from;
    if (from.computeLuminance() >= 0.12) {
      for (
        var t = 0.04;
        ink.computeLuminance() < _readable && t < 1;
        t += 0.04
      ) {
        ink = Color.lerp(from, const Color(0xFFFFFFFF), t)!;
      }
    }
    return _inks[color] = ink == from ? color : ink.withValues(alpha: color.a);
  }

  static final _inks = <Color, Color>{};
  static const _readable = 0.44;

  /// Titles: Inter bold, a little tighter the bigger it gets. [foreground]
  /// (a gradient's paint) colors it instead of [color].
  static TextStyle display({
    double size = AppFontSize.display,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.luna,
    double? letterSpacing,
    Paint? foreground,
    List<Shadow>? shadows,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: foreground == null ? color : null,
    foreground: foreground,
    shadows: shadows,
    letterSpacing: letterSpacing ?? -0.02 * size,
    height: 1.15,
  );

  /// Kanji in Shippori Mincho, bundled with only the characters the app
  /// draws in it (assets/google_fonts): a new one needs the font cut again,
  /// or it shows in the phone's own.
  static TextStyle kanji({
    double size = AppFontSize.title,
    Color color = AppColors.lunaDim,
  }) => GoogleFonts.shipporiMincho(fontSize: size, color: color, height: 1);

  /// Small caps-like label: uppercase, wide tracking.
  static TextStyle label({Color color = AppColors.lunaFaint}) => ui(
    size: AppFontSize.micro,
    weight: FontWeight.w600,
    color: color,
    letterSpacing: 1.4,
  );
}

/// Each ambiente's theme, made once: the app and every piece pinned to an
/// ambiente share the very same one, so a change between them compares
/// nothing field by field and builds no theme again.
final _themes = <Ambiente, ThemeData>{};

/// The theme of ambiente [a], the same object every time.
ThemeData appThemeFor(Ambiente a) =>
    _themes[a] ??= buildAppTheme(AmbientPalette.forAmbiente(a));

/// The Material theme of an ambiente (Tsuki by default): the same shapes and
/// type, its own accent and surfaces.
ThemeData buildAppTheme([AmbientPalette palette = AmbientPalette.tsuki]) {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: GoogleFonts.inter().fontFamily,
    colorScheme: ColorScheme.dark(
      primary: palette.accent,
      onPrimary: palette.background,
      secondary: palette.secondary,
      onSecondary: palette.background,
      surface: palette.deep,
      onSurface: AppColors.luna,
    ),
    scaffoldBackgroundColor: palette.background,
    splashFactory: InkSparkle.splashFactory,
    // Off, a switch is a quiet one: Material's own came with a white rim and
    // a white thumb, louder than the ones that are on.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? null : AppColors.lunaFaint,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? null
            : AppColors.luna.withValues(alpha: 0.06),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? null
            : AppColors.lunaFaint.withValues(alpha: 0.6),
      ),
    ),
    // Coming and going as before (a fade forward); held by Android's back
    // gesture, the page shows what's under it.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );
}
