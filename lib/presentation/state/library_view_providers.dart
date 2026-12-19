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
