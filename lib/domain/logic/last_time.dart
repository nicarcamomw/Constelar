import '../entities/game.dart';
import '../entities/game_event.dart';

/// The last time a Controller was in a world, as its journal, its way and
/// its achievements tell it.
class LastTime {
  const LastTime({
    required this.at,
    required this.days,
    this.hours = 0,
    this.logros = 0,
    this.note,
  });

  /// From this many days on it's told: before, it's still fresh.
  static const away = 3;

  final DateTime at;

  /// How many days ago, by the calendar.
  final int days;

  /// What was lived that day, and the achievements got.
  final double hours;
  final int logros;

  /// What was written then, if it was.
  final String? note;

  /// Null if nothing tells when, or it was less than [away] days ago.
  static LastTime? of(
    Game game,
    List<GameEvent> events, {
    required DateTime now,
  }) {
    final sessions = [
      for (final e in events)
        if (e.hours != null) e,
    ]..sort((a, b) => a.at.compareTo(b.at));
    DateTime? at;
    for (final day in [
      game.camino?.here.at,
      game.rango?.here.at,
      ...game.logros.values,
      if (sessions.isNotEmpty) sessions.last.at,
    ]) {
      if (day != null && (at == null || day.isAfter(at))) at = day;
    }
    if (at == null) return null;
    final that = _day(at);
    final days = _day(now).difference(that).inDays;
    if (days < away) return null;
    final then = sessions.where((e) => _day(e.at) == that);
    return LastTime(
      at: at,
      days: days,
      hours: then.fold(0, (sum, e) => sum + e.hours!),
      logros: game.logros.values.where((d) => _day(d) == that).length,
      note: then.map((e) => e.note).nonNulls.lastOrNull,
    );
  }

  // In UTC: a day is always 24 hours there.
  static DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
}
