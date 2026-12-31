import 'usurpador.dart';

/// Where a Usurpador belongs. They cross and visit both sides, but each has
/// one home (docs/CANON.md): Tsuki, on the moon, fighting for its Seron and
/// the Trono; or Sunny, on the tumultos, for the closest orbit.
enum Casa { tsuki, sunny }

/// Those of Sunny; everyone else is of Tsuki.
const _sunny = {
  'valthor', 'thanatos', 'afelio', //
  'aurelia', 'caelum', 'kargoth', 'ignis_vrak',
  'kitsune', 'midas', 'pyros', 'gorgoroth', 'ragnar', 'anselmo',
  'akane', 'ares_x', 'jadkar', 'kaida', 'khora', 'tatsu',
};

extension UsurpadorCasa on Usurpador {
  Casa get casa => _sunny.contains(id) ? Casa.sunny : Casa.tsuki;
}
