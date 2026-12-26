/// Constelar's design tokens: the only colors, sizes and timings the
/// interface uses. A value that isn't here gets added here first.
library;

import 'package:flutter/animation.dart';

/// The palette: from the void between stars to the light of Tsuki.
abstract final class AppColors {
  /// The background. Almost black, with a breath of blue.
  static const vacio = Color(0xFF04060D);

  /// Deep surfaces, the lower sky.
  static const abismo = Color(0xFF0A1124);

  /// Raised surfaces, the nebula's body.
  static const nebulosa = Color(0xFF15244A);

  /// Seron: the one color that shouts. Energy, primary actions, what matters.
  static const seron = Color(0xFF5BC2FF);

  /// A deeper Seron, for gradients that end in it.
  static const seronDeep = Color(0xFF2A7BFF);

  /// Astral violet: constellations, lore, secondary accents.
  static const astral = Color(0xFF8C7CFF);

  /// Luna: main text and Tsuki's own light.
  static const luna = Color(0xFFE4ECFF);

  /// Secondary text.
  static const lunaDim = Color(0xC2E4ECFF); // 76 %

  /// Tertiary text, hints, disabled. No fainter: small type in it still has
  /// to read (4.5:1 over every surface of both ambientes, and over Sunny's
  /// glass where the light hits it).
  static const lunaFaint = Color(0xA3E4ECFF); // 64 %

  // Game states, kept inside the cold palette so nothing screams but Seron.
  static const jugando = seron;
  static const terminado = Color(0xFF7FE3C4);
  static const completo = Color(0xFFFFD98A); // 100 %: the only warm light
  static const pendiente = astral;
  static const abandonado = Color(0xFF8C98B8);

  /// An abandoned world up in the sky: a star gone out, darker than its
  /// name is written.
  static const estrellaApagada = Color(0xFF5A6788);

  /// A world the Controller has (bought): beside the status, not one.
  static const comprado = Color(0xFFB8E986);

  /// Brasa: Seron so deep in Tsuki it burns orange. Streaks wear it.
  static const brasa = Color(0xFFFF9A5C);
}

/// What a sheet of glass is made of.
abstract final class AppGlass {
  /// Blur behind real glass (nav bar, sheets, dialogs).
  static const double blur = 24;

  /// Fill: a translucent blue, lighter at the top-left where Tsuki hits it.
  static const fillTop = Color(0x2E5B7BD6); // ~18 %
  static const fillBottom = Color(0x140A1124); // ~8 %

  /// The rim of light.
  static const rimBright = Color(0x80BFD6FF); // 50 %
  static const rimFaint = Color(0x0FBFD6FF); // 6 %

  /// The specular glint in the corner.
  static const glint = Color(0x335BC2FF);
}

/// Sunny's palette: from the dusk before the sun to its gold. Still a dark
/// sky (the text stays Luna, the glass keeps working and OLED screens spend
/// almost nothing on black), but every light in it is warm.
abstract final class SunnyColors {
  /// The background: almost black, with a breath of ember.
  static const ocaso = Color(0xFF0B0609);

  /// Deep surfaces.
  static const penumbra = Color(0xFF1A0D10);

  /// Raised surfaces.
  static const arrebol = Color(0xFF3B1C1A);

  /// Sol: Sunny's light, the one color that shouts there.
  static const sol = Color(0xFFFFB547);

  /// A deeper Sol, for gradients that end in it.
  static const solDeep = Color(0xFFFF7A2F);

  /// Alba: a rose dawn, Sunny's secondary accent (Tsuki's is astral).
  static const alba = Color(0xFFFF7E9D);

  /// Por ver: what waits for its night, the dusk's lavender.
  static const lavanda = Color(0xFFC4A8EC);

  /// The sun's white-hot heart.
  static const corazon = Color(0xFFFFF4DC);
}

/// Sunny's glass: the same sheet, lit by a warm sun.
abstract final class SunnyGlass {
  static const fillTop = Color(0x26E0884A); // ~15 %
  static const fillBottom = Color(0x14200C0A); // ~8 %
  static const rimBright = Color(0x80FFD9B0); // 50 %
  static const rimFaint = Color(0x0FFFD9B0); // 6 %
  static const glint = Color(0x26FFB547);
}

/// Type scale. [micro] is the floor for anything that informs.
abstract final class AppFontSize {
  static const double micro = 10;
  static const double caption = 11;
  static const double body = 13;
  static const double bodyLg = 14;
  static const double title = 15;
  static const double titleLg = 17;
  static const double headline = 22;
  static const double display = 30;
  static const double hero = 44;
}

/// Corner radii, by what the thing is.
abstract final class AppRadius {
  static const double chip = 8;
  static const double card = 20;
  static const double sheet = 28;
  static const double pill = 999;
}

/// Spacing on a 4-point grid.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// The page's side margin, the same on every screen.
  static const double page = 20;
}

/// Motion: how long a change takes and how it moves.
abstract final class AppMotion {
  static const micro = Duration(milliseconds: 120);
  static const fast = Duration(milliseconds: 220);
  static const normal = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 520);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve move = Curves.easeInOutCubic;
}
