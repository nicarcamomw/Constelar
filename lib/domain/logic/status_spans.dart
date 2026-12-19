import '../entities/game.dart';
import '../entities/game_event.dart';

/// A stretch of a world's life in one status, from [from] to [to].
class StatusSpan {
  const StatusSpan({
    required this.status,
    required this.from,
    required this.to,
    this.current = false,
  });

  /// Null for the time before the journal knew (worlds added before it).
  final GameStatus? status;
  final DateTime from;
  final DateTime to;

  /// The one it's in now: it runs to today.
  final bool current;

  Duration get length => to.difference(from);

  @override
  bool operator ==(Object other) =>
      other is StatusSpan &&
      other.status == status &&
      other.from == from &&
      other.to == to &&
      other.current == current;

  @override
  int get hashCode => Object.hash(status, from, to, current);

  @override
  String toString() =>
      'StatusSpan($status, $from → $to${current ? ', now' : ''})';
}

/// A world's life as stretches of status, oldest first, the last running
/// to [now]: from its arrival, one for each change in its journal.
///
/// A status changed back within a minute (a slip of the finger) isn't a
/// stretch of its own; the same status twice in a row is one.
List<StatusSpan> statusSpans(Game game, List<GameEvent> events, DateTime now) {
  final changes = [
    for (final e in events)
      if (e.kind == GameEventKind.status && e.status != null) e,
  ]..sort((a, b) => a.at.compareTo(b.at));
  final added = events
      .where((e) => e.kind == GameEventKind.added)
      .fold<GameEvent?>(
        null,
        (a, e) => a == null || e.at.isBefore(a.at) ? e : a,
      );
  final start = added?.at ?? game.addedAt;
  // Arrived before the journal: what it was then is known only if it never
  // changed since.
  GameStatus? status = added?.status ?? (changes.isEmpty ? game.status : null);

  final marks = <(GameStatus?, DateTime)>[(status, start)];
  for (final c in changes) {
    final at = c.at.isBefore(start) ? start : c.at;
    marks.add((c.status, at));
  }
  // What the library says it is now, if the journal missed the last step.
  if (marks.last.$1 != game.status) {
    final at = game.updatedAt.isAfter(marks.last.$2)
        ? game.updatedAt
        : marks.last.$2;
    marks.add((game.status, at));
  }

  final end = now.isBefore(marks.last.$2) ? marks.last.$2 : now;
  final raw = <StatusSpan>[];
  for (var i = 0; i < marks.length; i++) {
    final last = i == marks.length - 1;
    final to = last ? end : marks[i + 1].$2;
    final span = StatusSpan(
      status: marks[i].$1,
      from: marks[i].$2,
      to: to,
      current: last,
    );
    if (!last && span.length < const Duration(minutes: 1)) continue;
    raw.add(span);
  }

  // Joined where a dropped slip left the same status on both sides.
  final spans = <StatusSpan>[];
  for (final s in raw) {
    final prev = spans.isEmpty ? null : spans.last;
    if (prev != null && prev.status == s.status) {
      spans[spans.length - 1] = StatusSpan(
        status: s.status,
        from: prev.from,
        to: s.to,
        current: s.current,
      );
    } else if (prev != null && prev.to != s.from) {
      // A slip dropped between them: the earlier one runs up to this one.
      spans[spans.length - 1] = StatusSpan(
        status: prev.status,
        from: prev.from,
        to: s.from,
      );
      spans.add(s);
    } else {
      spans.add(s);
    }
  }
  return spans;
}
