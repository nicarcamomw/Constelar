import '../sky/meteor_showers.dart';
import 'eclipses.dart';
import 'festivity.dart';

/// What Inicio's greeting says: the hour's, most days, and now and then
/// something only that day or that night has.
enum GreetingKind {
  /// 5 to 12.
  morning,

  /// 12 to 20.
  afternoon,

  /// 20 to midnight.
  night,

  /// Midnight to 5: still up.
  lateNight,

  /// The day of an eclipse of the Sun, while it's day (5 to 20).
  eclipseDay,

  /// The night of an eclipse of the Moon, from 20 to 5.
  eclipseNight,

  /// A night when a meteor shower is strong, from the phone's half of the
  /// world.
  meteors,

  /// The day the Controller came to Constelar, one or more years on.
  anniversary,

  /// Christmas, New Year's Day, Valentine's, Halloween: wished all day.
  festivity,
}

/// The greeting at one moment: its kind, for an anniversary how many years
/// it marks, and for a festivity which.
class GreetingMoment {
  const GreetingMoment(this.kind, {this.years = 0, this.festivity});

  final GreetingKind kind;

  /// Whole years since the first day (an [GreetingKind.anniversary]).
  final int years;

  /// Which one is wished (a [GreetingKind.festivity]).
  final Festivity? festivity;

  /// Night or not, as the hour's light goes (the Moon from 20 to 5).
  static bool isNight(DateTime now) => now.hour >= 20 || now.hour < 5;

  /// How strong a shower must be in the middle of the night to be greeted:
  /// the few nights around the great ones' peaks (Gemínidas, Perseidas,
  /// Cuadrántidas in the north; Gemínidas and Eta Acuáridas in the south),
  /// under ten a year.
  static const meteorsFrom = 0.4;

  /// The greeting at [now], seen from the [south] or the north, for a
  /// Controller who came on [firstDay] (null: not known).
  ///
  /// Only one at a time, the rarest first: the anniversary, a festivity
  /// (left out without [festive]), an eclipse, a meteor shower, the small hours, the hour. Each changes only where
  /// the hour already turns (5, 12, 20, midnight), so the greeting never
  /// changes but there.
  static GreetingMoment at(
    DateTime now, {
    bool south = false,
    DateTime? firstDay,
    bool festive = true,
  }) {
    final years = anniversaryYears(now, firstDay);
    if (years > 0) {
      return GreetingMoment(GreetingKind.anniversary, years: years);
    }
    if (festive ? Festivity.wishedOn(now) : null case final f?) {
      return GreetingMoment(GreetingKind.festivity, festivity: f);
    }
    final night = isNight(now);
    // An eclipse of the Sun is greeted by day, one of the Moon by night:
    // each in its own sky, the Sun's on the phone's day, the Moon's all of
    // its night.
    if (night) {
      if (lunarEclipseTonight(now) != null) {
        return const GreetingMoment(GreetingKind.eclipseNight);
      }
    } else if (eclipseOn(now)?.kind.solar ?? false) {
      return const GreetingMoment(GreetingKind.eclipseDay);
    }
    if (night && meteorsTonight(now, south: south)) {
      return const GreetingMoment(GreetingKind.meteors);
    }
    return GreetingMoment(switch (now.hour) {
      < 5 => GreetingKind.lateNight,
      < 12 => GreetingKind.morning,
      < 20 => GreetingKind.afternoon,
      _ => GreetingKind.night,
    });
  }

  /// Whether a shower is strong tonight: measured at 1:30, the middle of
  /// the night [now] is in (or the coming one, by day), so the whole night
  /// from 20 to 5 says the same.
  static bool meteorsTonight(DateTime now, {bool south = false}) {
    final middle = now.hour >= 12
        ? DateTime(now.year, now.month, now.day + 1, 1, 30)
        : DateTime(now.year, now.month, now.day, 1, 30);
    return MeteorShower.all.any(
      (s) => s.strengthAt(middle, south: south) >= meteorsFrom,
    );
  }

  /// The years since [firstDay] if [now] is its day of the year (a first
  /// day on 29 February comes back on the 28th when there's none), or 0.
  static int anniversaryYears(DateTime now, DateTime? firstDay) {
    if (firstDay == null) return 0;
    final first = firstDay.toLocal();
    final years = now.year - first.year;
    if (years < 1) return 0;
    final leap = DateTime(now.year, 2, 29).month == 2;
    final day = first.month == 2 && first.day == 29 && !leap ? 28 : first.day;
    return now.month == first.month && now.day == day ? years : 0;
  }
}
