import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sky_providers.dart' show prefsRepositoryProvider;

const _trueNameKey = 'lore_nombre_verdadero';

final _trueNameRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_trueNameKey),
);

/// Whether the Controller has seen the Usurpadores' true name, at the end
/// of the Crónica. From then on the greeting's "Usurpador" sometimes lets
/// the translation slip.
final trueNameKnownProvider = Provider<bool>(
  (ref) => ref.watch(_trueNameRawProvider).value != null,
);

/// Marks the true name as seen, once.
Future<void> markTrueNameKnown(WidgetRef ref) async {
  if (ref.read(trueNameKnownProvider)) return;
  await ref
      .read(prefsRepositoryProvider)
      .set(_trueNameKey, DateTime.now().toIso8601String());
}
