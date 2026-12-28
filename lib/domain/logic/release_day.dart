/// How well a launch is known: the stores write one of which only the year,
/// the quarter or the month is known as the last day of it.
enum DatePrecision {
  day,
  month,
  quarter,
  year;

  /// Only some of it is known: the day written isn't one to announce.
  bool get vague => this != day;

  static DatePrecision? byName(Object? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return null;
  }
}

/// How well a game's launch on [date] is known: as the store [said], or
/// else, on the last day of a year, that year (a game hardly ever comes out
/// on that very day).
DatePrecision gamePrecision(DateTime? date, [DatePrecision? said]) =>
    said ??
    (date != null && date.month == 12 && date.day == 31
        ? DatePrecision.year
        : DatePrecision.day);
