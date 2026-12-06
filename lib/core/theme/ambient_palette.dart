import 'package:flutter/widgets.dart';

import '../../domain/ambiente/ambiente.dart';
import 'tokens.dart';

/// The colors that change with the [Ambiente]: backgrounds, the accent that
/// shouts, the secondary accent and the glass. Text (Luna) and the type,
/// radii, spacing and motion stay the same in both.
///
/// Screens that live in both ambientes (the shell, Inicio, Perfil, the glass)
/// read it with [AmbientPalette.of]; Tsuki-only screens keep [AppColors].
@immutable
class AmbientPalette {
  const AmbientPalette._({
    required this.ambiente,
    required this.background,
    required this.deep,
    required this.raised,
    required this.accent,
    required this.accentDeep,
    required this.secondary,
    required this.glassFillTop,
    required this.glassFillBottom,
    required this.rimBright,
    required this.rimFaint,
    required this.glint,
  });

  final Ambiente ambiente;
  final Color background;
  final Color deep;
  final Color raised;

  /// Seron in Tsuki, Sol in Sunny.
  final Color accent;
  final Color accentDeep;

  /// Astral in Tsuki, Alba in Sunny.
  final Color secondary;

  final Color glassFillTop;
  final Color glassFillBottom;
  final Color rimBright;
  final Color rimFaint;
  final Color glint;

  static const tsuki = AmbientPalette._(
    ambiente: Ambiente.tsuki,
    background: AppColors.vacio,
    deep: AppColors.abismo,
    raised: AppColors.nebulosa,
    accent: AppColors.seron,
    accentDeep: AppColors.seronDeep,
    secondary: AppColors.astral,
    glassFillTop: AppGlass.fillTop,
    glassFillBottom: AppGlass.fillBottom,
    rimBright: AppGlass.rimBright,
    rimFaint: AppGlass.rimFaint,
    glint: AppGlass.glint,
  );

  static const sunny = AmbientPalette._(
    ambiente: Ambiente.sunny,
    background: SunnyColors.ocaso,
    deep: SunnyColors.penumbra,
    raised: SunnyColors.arrebol,
    accent: SunnyColors.sol,
    accentDeep: SunnyColors.solDeep,
    secondary: SunnyColors.alba,
    glassFillTop: SunnyGlass.fillTop,
    glassFillBottom: SunnyGlass.fillBottom,
    rimBright: SunnyGlass.rimBright,
    rimFaint: SunnyGlass.rimFaint,
    glint: SunnyGlass.glint,
  );

  static AmbientPalette forAmbiente(Ambiente a) => switch (a) {
    Ambiente.tsuki => tsuki,
    Ambiente.sunny => sunny,
  };

  /// The palette of the ambiente around [context]; Tsuki if there's none
  /// (widget tests that build a piece alone).
  static AmbientPalette of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmbientScope>()?.palette ??
      tsuki;
}

/// The ambiente the app is in, for everything below it.
class AmbientScope extends InheritedWidget {
  const AmbientScope({super.key, required this.ambiente, required super.child});

  final Ambiente ambiente;

  AmbientPalette get palette => AmbientPalette.forAmbiente(ambiente);

  static Ambiente of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmbientScope>()?.ambiente ??
      Ambiente.tsuki;

  @override
  bool updateShouldNotify(AmbientScope old) => old.ambiente != ambiente;
}
