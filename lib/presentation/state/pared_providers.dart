import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/cloud_sync.dart' show CloudSync;
import '../../domain/lore/read_chapters.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

// Goes with the account: read on one phone, read on the other.
const _seenKey = CloudSync.paredKey;
const _dimKey = 'pared_en_penumbra';

final _seenRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_seenKey),
);

/// The chapters of the white wall read to the end. Null while it's still
/// being looked up.
final paredSeenProvider = Provider<ReadChapters?>((ref) {
  final raw = ref.watch(_seenRawProvider);
  if (raw.isLoading && !raw.hasValue) return null;
  return ReadChapters.parse(raw.value);
});

/// The chapter at [index] was read to its end. What was kept is asked for
/// here: a notice leads straight to a chapter, with nobody looking at
/// [paredSeenProvider] yet.
Future<void> markParedSeen(WidgetRef ref, int index) async {
  final prefs = ref.read(prefsRepositoryProvider);
  final seen = ReadChapters.parse(await prefs.watch(_seenKey).first);
  if (!seen.has(index)) await prefs.set(_seenKey, seen.add(index).encode());
}

final _dimRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_dimKey),
);

/// Whether the wall is read with its light down: light words on the dark,
/// for a room at night.
final paredDimProvider = Provider<bool>(
  (ref) => ref.watch(_dimRawProvider).value == '1',
);

Future<void> setParedDim(WidgetRef ref, {required bool dim}) =>
    ref.read(prefsRepositoryProvider).set(_dimKey, dim ? '1' : '0');
