import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/cloud_sync.dart' show CloudSync;
import '../../domain/lore/cronica_sunny.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

// Goes with the account: read on one phone, read on the other.
const _seenKey = CloudSync.paredKey;
const _dimKey = 'pared_en_penumbra';

final _seenRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_seenKey),
);

/// How many chapters of the white wall were read to the end: the next one to
/// read is the one at this index. Null while it's still being looked up.
final paredSeenProvider = Provider<int?>((ref) {
  final raw = ref.watch(_seenRawProvider);
  if (raw.isLoading && !raw.hasValue) return null;
  return (int.tryParse(raw.value ?? '') ?? 0).clamp(
    0,
    CronicaSunny.chapters.length,
  );
});

/// The chapter at [index] was read to its end. Reading an old one again
/// doesn't take the Controller back.
Future<void> markParedSeen(WidgetRef ref, int index) async {
  final seen = ref.read(paredSeenProvider);
  if (seen == null || index < seen) return;
  await ref.read(prefsRepositoryProvider).set(_seenKey, '${index + 1}');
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
