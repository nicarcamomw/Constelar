/// Titles kept to see that came to one of the Controller's streaming
/// services since the last look.
///
/// [before] and [now] map a title's library id to the names of the
/// Controller's services it streams on. A title not looked at before (just
/// kept, or the very first look) is only taken note of: something that was
/// already there when it was kept didn't arrive. A title no longer in [now]
/// (seen, let go) is forgotten.
///
/// [services] are the ones looked for the last time (null: not known). What
/// streams on one chosen since was likely there already: noted, not told.
({Map<String, List<String>> seen, List<({String id, String service})> arrived})
compareLlegadas({
  required Map<String, List<String>>? before,
  required Map<String, List<String>> now,
  Set<String>? services,
}) {
  final arrived = <({String id, String service})>[];
  if (before != null) {
    for (final MapEntry(key: id, value: here) in now.entries) {
      final was = before[id];
      if (was == null) continue;
      for (final s in here) {
        if (services != null && !services.contains(s)) continue;
        if (!was.contains(s)) arrived.add((id: id, service: s));
      }
    }
  }
  return (seen: now, arrived: arrived);
}
