import 'dart:math' as math;
import 'dart:ui';

/// The turning of the night: as the Earth spins, the whole sky goes round
/// its pole once a day, a quarter of a degree a minute, too slowly to see
/// it move and never where it was an hour ago.
///
/// On the screen the pole stands behind the moon on Inicio, so the stars go
/// round her. Stars are kept on a disc of radius 1 around it, wide enough
/// for the farthest corner at any turn.
class SkyWheel {
  SkyWheel(Size size)
    : hub = Offset(size.width * 0.5, size.height * _hubY),
      reach = _reachOf(size),
      share = _shareOf(size);

  static const _hubY = 0.39;

  /// The pole, on the screen.
  final Offset hub;

  /// From it to the farthest corner.
  final double reach;

  /// How many times the screen's area the disc is: that many times the stars
  /// it holds are needed for the screen to show as many at any turn.
  final double share;

  static double _reachOf(Size s) {
    final far = math.max(_hubY, 1 - _hubY) * s.height;
    return math.sqrt(s.width * s.width / 4 + far * far);
  }

  static double _shareOf(Size s) {
    final r = _reachOf(s);
    return s.isEmpty ? 0 : math.pi * r * r / (s.width * s.height);
  }

  /// A star day is about four minutes short of a day: at the same hour the
  /// sky is a degree further each night, and another one each season.
  static const _turnsADay = 1.0027379;

  static final _start = DateTime.utc(2000);

  /// How far round the sky is at [now] (the wall clock's), in radians. As
  /// seen: clockwise round the [south]'s pole, the other way round the
  /// north's.
  static double at(DateTime now, {bool south = false}) {
    // The hours as the clock shows them, whatever the zone.
    final wall = DateTime.utc(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      now.second,
      now.millisecond,
    );
    final days = wall.difference(_start).inMilliseconds / 86400000;
    final turn = (days * _turnsADay) % 1 * 2 * math.pi;
    return south ? turn : -turn;
  }

  /// [now]'s quarter hour: what's painted once turns in these steps.
  static DateTime quarter(DateTime now) =>
      DateTime(now.year, now.month, now.day, now.hour, now.minute ~/ 15 * 15);
}
