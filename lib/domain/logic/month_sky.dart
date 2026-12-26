import 'dart:math' as math;

import '../entities/game.dart';
import 'avisos.dart' show rachaNoticeFrom;
import 'racha.dart';
import 'seron.dart';

/// One star of the month around the avatar: a world finished (Tsuki) or a
/// movie or series seen (Sunny), at the angle of its day.
class MonthStar {
  const MonthStar({
    required this.angle,
    required this.reach,
    required this.linked,
  });

  /// Where on the ring, in radians: the month runs clockwise from the top
  /// (day 1) back to it.
  final double angle;

  /// How far out from the frame, 0..1: a little each, so the stars aren't
  /// strung on a wire.
  final double reach;

  /// Whether a line joins it to the star before it: finished within
  /// [MonthSky.linkDays] of each other, they make a figure.
  final bool linked;

  @override
  bool operator ==(Object other) =>
      other is MonthStar &&
      other.angle == angle &&
      other.reach == reach &&
      other.linked == linked;

  @override
  int get hashCode => Object.hash(angle, reach, linked);
}

/// The month as a constellation around the avatar: each world finished in
/// it is a star at its day, and those close in time are joined.
abstract final class MonthSky {
  /// Stars this close (in days) are joined by a line.
  static const linkDays = 3;

  /// At most this many: one a day, about. The latest stay.
  static const most = 31;

  /// This month's stars in Tsuki ([sunny] false: worlds become stars) or
  /// Sunny (movies seen, series finished), up to [now]. A world that came
  /// already finished brings no star: it shines, but not from this month.
  static List<MonthStar> of(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games,
    DateTime now, {
    required bool sunny,
    ArrivalFilter? arrivals,
  }) {
    final source = sunny ? SeronSource.solenVista : SeronSource.estrella;
    final filter = sunny ? null : arrivals ?? ArrivalFilter.of(games, ledger);
    final seen = <String>{};
    final at = <DateTime>[];
    final keys = <String>[];
    for (final e in ledger) {
      if (e.source != source) continue;
      if (e.at.year != now.year || e.at.month != now.month) continue;
      if (e.at.isAfter(now)) continue;
      if (filter != null && filter.brought(e)) continue;
      if (!seen.add(e.key)) continue;
      at.add(e.at);
      keys.add(e.key);
    }
    final order = List.generate(at.length, (i) => i)
      ..sort((a, b) => at[a].compareTo(at[b]));
    final kept = order.length > most
        ? order.sublist(order.length - most)
        : order;
    final days = DateTime(now.year, now.month + 1, 0).day;
    final stars = <MonthStar>[];
    DateTime? last;
    for (final i in kept) {
      final t = at[i];
      final part = (t.day - 1 + (t.hour + t.minute / 60) / 24) / days;
      stars.add(
        MonthStar(
          angle: -math.pi / 2 + part * 2 * math.pi,
          reach: (_hash(keys[i]) % 1000) / 999,
          linked:
              last != null &&
              t.difference(last).inMinutes <= linkDays * 24 * 60,
        ),
      );
      last = t;
    }
    return stars;
  }

  /// A small, steady hash (String.hashCode may change between runs).
  static int _hash(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h;
  }
}

/// How the avatar's light follows the streak.
enum AvatarMood {
  /// Nothing to say: the frame as it is.
  calm,

  /// Today already counts: soft sparks turn around the frame.
  lit,

  /// Night, and today still doesn't count: the frame's light lowers.
  fading,
}

/// The night starts here (as the greeting's): a streak still dark by then
/// is going out.
const avatarNightHour = 20;

/// The avatar's mood for [racha] at [now]. A streak too short to be warned
/// about ([rachaNoticeFrom], as the notice) doesn't dim it either.
AvatarMood avatarMood(Racha racha, DateTime now) {
  if (racha.today) return AvatarMood.lit;
  if (racha.length >= rachaNoticeFrom && now.hour >= avatarNightHour) {
    return AvatarMood.fading;
  }
  return AvatarMood.calm;
}
