import 'dart:math' as math;

import '../usurpadores/usurpador.dart';

/// La Mancha (黒点): Sunny's dead zone, the dark spot on its face where the
/// light went out, and the home of a Usurpador of Sunny.
///
/// It is a place on Sunny itself, so it turns with the Sun: round the axis
/// with the Sun made of light (it goes behind and comes back), in the plane
/// with SDO's photo. [at] says where it shows once Sunny has turned;
/// `shaders/sunny.frag` draws it there, and a tap on it opens its dweller.
///
/// A proposal for the canon (docs/DOS_AMBIENTES.md, "Lore de Sunny"): the
/// dweller's name is provisional, and their art, story and requirements come
/// with Sunny's own energy (phase S9).
abstract final class LaMancha {
  static const name = 'La Mancha';
  static const kanji = '黒点';

  /// Where it sits on Sunny's face before it turns, in solar radii from its
  /// center (x to the right, y down).
  static const x = 0.2, y = -0.36;

  /// How wide it is, in solar radii, before the sphere foreshortens it.
  static const radius = 0.11;

  /// Where it shows once Sunny has turned [angle] radians: x and y in solar
  /// radii from the center, and how far it faces us (1 straight at us, 0 at
  /// the edge, below 0 behind). A [globe] turns round its axis, the way
  /// `toSun` in the shader turns it (every look does now, the photos too);
  /// otherwise it turns in its plane.
  static (double, double, double) at(double angle, {required bool globe}) {
    final c = math.cos(angle), s = math.sin(angle);
    if (!globe) return (c * x + s * y, -s * x + c * y, 1.0);
    final z = math.sqrt(1 - x * x - y * y);
    return (c * x - s * z, y, s * x + c * z);
  }

  /// Whether a point at ([qx], [qy]) solar radii from the center touches it,
  /// with some room for a finger, once Sunny has turned [angle].
  static bool contains(
    double qx,
    double qy, {
    double angle = 0,
    bool globe = false,
  }) {
    final (cx, cy, facing) = at(angle, globe: globe);
    if (facing < 0.15) return false;
    final dx = qx - cx, dy = qy - cy;
    const reach = radius * 2.2;
    return dx * dx + dy * dy <= reach * reach;
  }

  static const lore = [
    'En la cara de Sunny hay un lugar donde la luz no vuelve: la Mancha. Todo '
        'lo que arde en Sunny pasa cerca tarde o temprano, y lo que cae ahí se '
        'apaga. Pero nada desaparece: se transforma. La luz que muere en la '
        'Mancha baja hasta su fondo y se vuelve brasa.',
    'Ahí vive Afelio. Nadie lo ha visto entero, solo su respiración: una brasa '
        'roja que se enciende y se apaga en lo más hondo. Celes es 月蝕, el '
        'eclipse de la luna; Afelio es 日蝕, el del sol. Dicen que el día en que '
        'Tsuki tape a Sunny, los dos van a abrir los ojos a la vez.',
  ];

  static const dweller = SunnyDweller(
    id: 'afelio',
    kanji: '日蝕',
    name: 'Afelio',
    epithet: 'el Eclipse que no termina',
    rarity: Rarity.ul,
    hint: 'Vive dentro del sol, lo más lejos de su luz que se puede estar.',
  );
}

/// A Usurpador who lives in Sunny, still sealed: no art, story or
/// requirements yet, so it stays out of `UsurpadorCatalog` (Tsuki's trophies).
class SunnyDweller {
  const SunnyDweller({
    required this.id,
    required this.kanji,
    required this.name,
    required this.epithet,
    required this.rarity,
    required this.hint,
  });

  final String id;
  final String kanji;
  final String name;
  final String epithet;
  final Rarity rarity;
  final String hint;
}
