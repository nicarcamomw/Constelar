/// [items] with the ones [inScope] put in the Controller's own [order] (ids,
/// first the one that matters most), each in a place one of them held: the
/// rest stay where they were. One not in [order] yet (just started) goes
/// before the ordered ones, as [items] had them.
List<T> prioritized<T>(
  List<T> items,
  List<String> order, {
  required bool Function(T item) inScope,
  required String Function(T item) idOf,
}) {
  if (order.isEmpty) return items;
  final rank = {for (final (i, id) in order.indexed) id: i};
  final scoped = [
    for (final (i, item) in items.indexed)
      if (inScope(item)) (i, item),
  ];
  if (scoped.length < 2) return items;
  final sorted = [...scoped]
    ..sort((a, b) {
      final ra = rank[idOf(a.$2)], rb = rank[idOf(b.$2)];
      if (ra == null || rb == null) {
        // New ones first, in the order they came.
        if (ra == null && rb == null) return a.$1.compareTo(b.$1);
        return ra == null ? -1 : 1;
      }
      return ra.compareTo(rb);
    });
  final out = [...items];
  for (final (k, (slot, _)) in scoped.indexed) {
    out[slot] = sorted[k].$2;
  }
  return out;
}
