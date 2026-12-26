// Where each Usurpador stands on the map of Lazos.
// Written by tool/lore/mapa.py: run it again when one is added.

/// In widths of the map: x from 0 to 1, y from 0 to [height]. Those of
/// Sunny stand above [horizon], those of Tsuki below.
abstract final class MapaLazos {
  static const height = 1.9;
  static const horizon = 0.86;

  static const places = <String, (double, double)>{
    'akane': (0.876, 0.132),
    'ares_x': (0.213, 0.770),
    'amaya': (0.648, 0.950),
    'jadkar': (0.608, 0.626),
    'kael': (0.537, 1.514),
    'kaida': (0.461, 0.331),
    'khora': (0.090, 0.642),
    'nerida': (0.910, 1.641),
    'ren': (0.110, 0.950),
    'tatsu': (0.659, 0.454),
    'sora': (0.721, 1.110),
    'vanguard': (0.354, 1.312),
    'vespera': (0.269, 1.699),
    'vulkan': (0.910, 0.950),
    'vaelor': (0.748, 1.549),
    'ignis_umbra': (0.850, 1.404),
    'kaelen': (0.443, 1.663),
    'kitsune': (0.283, 0.417),
    'vectron': (0.171, 1.287),
    'midas': (0.166, 0.277),
    'kurogane': (0.549, 1.810),
    'pyros': (0.452, 0.508),
    'gorgoroth': (0.910, 0.770),
    'anselmo': (0.090, 0.456),
    'ironclad': (0.538, 1.117),
    'ragnar': (0.781, 0.598),
    'aurelia': (0.887, 0.316),
    'lyra': (0.910, 1.131),
    'caelum': (0.728, 0.770),
    'malakor': (0.471, 0.950),
    'kargoth': (0.490, 0.770),
    'ignis_vrak': (0.657, 0.104),
    'lilith': (0.342, 1.117),
    'valkan': (0.090, 1.125),
    'astraeus': (0.834, 1.810),
    'valthor': (0.640, 0.279),
    'nekros': (0.290, 0.950),
    'thanatos': (0.300, 0.595),
    'celes': (0.301, 1.479),
  };
}
