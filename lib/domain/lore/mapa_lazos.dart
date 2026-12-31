// Where each Usurpador stands on the map of Lazos.
// Written by tool/lore/mapa.py: run it again when one is added.

/// In widths of the map: x from 0 to 1, y from 0 to [height]. Those of
/// Sunny stand above [horizon], those of Tsuki below.
abstract final class MapaLazos {
  static const height = 1.9;
  static const horizon = 0.86;

  static const places = <String, (double, double)>{
    'akane': (0.229, 0.158),
    'ares_x': (0.466, 0.770),
    'amaya': (0.734, 0.962),
    'jadkar': (0.739, 0.469),
    'kael': (0.195, 1.775),
    'kaida': (0.910, 0.430),
    'khora': (0.129, 0.595),
    'nerida': (0.887, 1.566),
    'ren': (0.271, 0.963),
    'tatsu': (0.674, 0.141),
    'sora': (0.710, 1.291),
    'vanguard': (0.090, 1.286),
    'vespera': (0.493, 1.623),
    'vulkan': (0.090, 0.950),
    'vaelor': (0.261, 1.431),
    'ignis_umbra': (0.147, 1.567),
    'kaelen': (0.315, 1.638),
    'kitsune': (0.592, 0.599),
    'vectron': (0.557, 0.950),
    'midas': (0.452, 0.482),
    'kurogane': (0.368, 1.810),
    'pyros': (0.904, 0.613),
    'gorgoroth': (0.090, 0.770),
    'anselmo': (0.090, 0.387),
    'ironclad': (0.521, 1.246),
    'ragnar': (0.768, 0.296),
    'aurelia': (0.391, 0.090),
    'lyra': (0.422, 1.061),
    'caelum': (0.298, 0.717),
    'malakor': (0.635, 1.111),
    'kargoth': (0.641, 0.770),
    'ignis_vrak': (0.373, 0.274),
    'lilith': (0.910, 0.950),
    'valkan': (0.313, 1.209),
    'astraeus': (0.786, 1.712),
    'valthor': (0.550, 0.267),
    'nekros': (0.834, 1.124),
    'thanatos': (0.817, 0.770),
    'afelio': (0.256, 0.452),
    'celes': (0.157, 1.121),
  };
}
