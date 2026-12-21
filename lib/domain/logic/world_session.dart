/// A world lit: which one, and since when. One at a time.
typedef WorldSession = ({String gameId, DateTime since});

/// As it's kept: `game id|UTC instant`. Empty or broken is none.
WorldSession? parseSession(String? raw) {
  if (raw == null) return null;
  final at = raw.lastIndexOf('|');
  if (at <= 0) return null;
  final since = DateTime.tryParse(raw.substring(at + 1));
  if (since == null) return null;
  return (gameId: raw.substring(0, at), since: since);
}

String encodeSession(WorldSession s) =>
    '${s.gameId}|${s.since.toUtc().toIso8601String()}';

/// The hours a session adds: in tenths of an hour (six minutes), nothing
/// for under five minutes.
double sessionHours(Duration lit) =>
    lit.inMinutes < 5 ? 0 : (lit.inMinutes / 6).round() / 10;

/// Past this, the world was likely left lit: it's asked before adding.
const longSession = Duration(hours: 8);

/// A clock for how long it's been lit: "42:07", "1:05:09".
String sessionClock(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}
