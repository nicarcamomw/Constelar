import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sky_providers.dart' show prefsRepositoryProvider;

const _viewKey = 'library_view';

/// How Biblioteca was last shown, as saved.
final libraryViewRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_viewKey),
);

/// How Biblioteca shows its worlds all together.
enum LibraryLayout { covers, list, spines }

/// As a grid of covers, a list or shelves of spines. Kept on the phone: it
/// opens the way it was left. A list unless changed.
final libraryLayoutProvider = Provider<LibraryLayout>(
  (ref) => switch (ref.watch(libraryViewRawProvider).value) {
    'grid' => LibraryLayout.covers,
    'spines' => LibraryLayout.spines,
    _ => LibraryLayout.list,
  },
);

Future<void> setLibraryLayout(WidgetRef ref, LibraryLayout layout) =>
    ref.read(prefsRepositoryProvider).set(_viewKey, switch (layout) {
      LibraryLayout.covers => 'grid',
      LibraryLayout.list => 'list',
      LibraryLayout.spines => 'spines',
    });

const _layoutKey = 'tsuki_library_layout';

final _layoutRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_layoutKey),
);

/// Whether Biblioteca shows its worlds by shelves, one per status (or all
/// together, as covers or a list). By shelves unless changed.
final tsukiShelvesProvider = Provider<bool>(
  (ref) => ref.watch(_layoutRawProvider).value != 'all',
);

Future<void> setTsukiShelves(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_layoutKey, on ? 'shelves' : 'all');

const _groupedKey = 'tsuki_library_grouped';
const _foldedKey = 'tsuki_library_folded';

final _groupedRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_groupedKey),
);

/// All together, in one part per status (each one folding away). Off
/// unless chosen.
final tsukiGroupedProvider = Provider<bool>(
  (ref) => ref.watch(_groupedRawProvider).value == 'on',
);

Future<void> setTsukiGrouped(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_groupedKey, on ? 'on' : 'off');

final _savedProvider = StreamProvider.family<String?, String>(
  (ref, key) => ref.watch(prefsRepositoryProvider).watch(key),
);

/// The statuses folded away, by name, kept so they open folded. Each touch
/// shows at once, whatever the saving: two quick ones both count.
class FoldedNotifier extends Notifier<Set<String>> {
  FoldedNotifier(this.key);

  /// Where it's kept.
  final String key;
  var _touched = false;

  @override
  Set<String> build() {
    final saved = _savedProvider(key);
    // What was saved, until touched here: then this is the truth.
    ref.listen(saved, (_, next) {
      if (_touched || !next.hasValue) return;
      final folded = foldedFrom(next.value);
      // The same statuses again (heard anew as the tab comes back in
      // sight): nothing changes, and the whole library isn't rebuilt.
      if (!setEquals(folded, state)) state = folded;
    });
    return foldedFrom(ref.read(saved).value);
  }

  void toggle(String status) {
    _touched = true;
    state = state.contains(status)
        ? (state.toSet()..remove(status))
        : {...state, status};
    ref.read(prefsRepositoryProvider).set(key, state.join(','));
  }
}

final tsukiFoldedProvider = NotifierProvider<FoldedNotifier, Set<String>>(
  () => FoldedNotifier(_foldedKey),
);

/// A saved list of folded statuses, read.
Set<String> foldedFrom(String? raw) => {
  for (final s in (raw ?? '').split(','))
    if (s.isNotEmpty) s,
};

/// The Controller's own order for what's under way, ids first to last,
/// kept. Each change shows at once, whatever the saving.
class OrderNotifier extends Notifier<List<String>> {
  OrderNotifier(this.key);

  /// Where it's kept.
  final String key;
  var _touched = false;

  @override
  List<String> build() {
    final saved = _savedProvider(key);
    ref.listen(saved, (_, next) {
      if (!_touched && next.hasValue) state = _ids(next.value);
    });
    return _ids(ref.read(saved).value);
  }

  static List<String> _ids(String? raw) => [
    for (final s in (raw ?? '').split(','))
      if (s.isNotEmpty) s,
  ];

  void set(List<String> ids) {
    _touched = true;
    state = List.unmodifiable(ids);
    ref.read(prefsRepositoryProvider).set(key, ids.join(','));
  }
}

/// Tsuki: the worlds being played, in the Controller's order.
final tsukiPlayingOrderProvider = NotifierProvider<OrderNotifier, List<String>>(
  () => OrderNotifier('tsuki_playing_order'),
);
