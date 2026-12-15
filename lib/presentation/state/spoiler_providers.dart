import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sky_providers.dart' show prefsRepositoryProvider;

const _spoilersKey = 'spoilers';

final _spoilersRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_spoilersKey),
);

/// Whether Constelar keeps spoilers under a veil: the summaries and
/// pictures of episodes not seen yet, and what seems to tell an ending.
/// On unless turned off.
final spoilerGuardProvider = Provider<bool>(
  (ref) => ref.watch(_spoilersRawProvider).value != 'off',
);

Future<void> setSpoilerGuard(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_spoilersKey, on ? 'on' : 'off');
