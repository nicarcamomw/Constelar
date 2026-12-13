import 'dart:async';

/// What [read] gives now, then again on each of [changes]: for the
/// repositories kept in memory. It listens to [changes] before giving the
/// first value, so a change right after it isn't lost.
Stream<T> liveValue<T>(Stream<void> changes, T Function() read) {
  StreamSubscription<void>? sub;
  late final StreamController<T> out;
  out = StreamController<T>(
    onListen: () {
      sub = changes.listen((_) => out.add(read()));
      out.add(read());
    },
    // Not waited for: what's read so far is already given.
    onCancel: () {
      sub?.cancel();
    },
  );
  return out.stream;
}
