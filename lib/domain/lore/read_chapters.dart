import 'dart:math' as math;

/// Which chapters were read to their end: every one up to a point, and those
/// read further on, out of turn (the notice of a level leads straight to the
/// newest one).
class ReadChapters {
  const ReadChapters([this.upTo = 0, this.beyond = const {}]);

  /// How many were read in a row from the first: the one at this index is
  /// where the reading goes on.
  final int upTo;

  /// Those read past [upTo], with some skipped before them.
  final Set<int> beyond;

  bool get isEmpty => upTo == 0 && beyond.isEmpty;

  bool has(int index) => index < upTo || beyond.contains(index);

  ReadChapters add(int index) =>
      has(index) ? this : _of(upTo, {...beyond, index});

  /// What was read on either of two phones.
  ReadChapters join(ReadChapters other) =>
      _of(math.max(upTo, other.upTo), {...beyond, ...other.beyond});

  static ReadChapters _of(int upTo, Set<int> beyond) {
    var from = upTo;
    while (beyond.contains(from)) {
      from++;
    }
    return ReadChapters(from, {
      for (final i in beyond)
        if (i > from) i,
    });
  }

  /// "3", or "3+5,7" with some read out of turn.
  String encode() =>
      beyond.isEmpty ? '$upTo' : '$upTo+${(beyond.toList()..sort()).join(',')}';

  static ReadChapters parse(String? raw) {
    final parts = (raw ?? '').split('+');
    return _of(math.max(0, int.tryParse(parts.first) ?? 0), {
      if (parts.length > 1)
        for (final p in parts[1].split(','))
          if (int.tryParse(p) case final i? when i >= 0) i,
    });
  }
}
