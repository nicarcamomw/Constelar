import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sky_providers.dart' show prefsRepositoryProvider;

const _animationsKey = 'animations';

final _animationsRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_animationsKey),
);

/// Whether Constelar moves: skies opening, the eclipse, covers arriving.
/// On unless turned off (the phone's own "remove animations" still wins).
final animationsOnProvider = Provider<bool>(
  (ref) => ref.watch(_animationsRawProvider).value != 'off',
);

Future<void> setAnimationsOn(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_animationsKey, on ? 'on' : 'off');
