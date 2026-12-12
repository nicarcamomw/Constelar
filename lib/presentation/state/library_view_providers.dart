import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sky_providers.dart' show prefsRepositoryProvider;

const _viewKey = 'library_view';

/// How Biblioteca was last shown, as saved.
final libraryViewRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_viewKey),
);

/// Whether Biblioteca shows its worlds as a grid of covers (or as a list).
/// Kept on the phone: it opens the way it was left.
final libraryGridProvider = Provider<bool>(
  (ref) => ref.watch(libraryViewRawProvider).value == 'grid',
);

Future<void> setLibraryGrid(WidgetRef ref, bool grid) =>
    ref.read(prefsRepositoryProvider).set(_viewKey, grid ? 'grid' : 'list');
