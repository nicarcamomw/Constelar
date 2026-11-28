import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Constelar's typefaces: Outfit for the interface, Unbounded for the big
/// names (the wordmark, hero figures), Shippori Mincho for the kanji.
abstract final class AppFonts {
  static TextStyle ui({
    double size = AppFontSize.body,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.luna,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.outfit(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle display({
    double size = AppFontSize.display,
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.luna,
    double? letterSpacing,
  }) =>
      GoogleFonts.unbounded(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: 1.1,
      );

  static TextStyle kanji({
    double size = AppFontSize.title,
    Color color = AppColors.lunaDim,
  }) =>
      GoogleFonts.shipporiMincho(fontSize: size, color: color, height: 1);

  /// Small caps-like label: uppercase, wide tracking.
  static TextStyle label({Color color = AppColors.lunaFaint}) => ui(
        size: AppFontSize.micro,
        weight: FontWeight.w600,
        color: color,
        letterSpacing: 2.2,
      );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: GoogleFonts.outfit().fontFamily,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.seron,
      onPrimary: AppColors.vacio,
      secondary: AppColors.astral,
      onSecondary: AppColors.vacio,
      surface: AppColors.abismo,
      onSurface: AppColors.luna,
    ),
    scaffoldBackgroundColor: AppColors.vacio,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}
