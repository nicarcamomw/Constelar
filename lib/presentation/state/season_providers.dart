import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/logic/festivity.dart';
import 'library_providers.dart' show todayProvider;
import 'sky_providers.dart' show prefsRepositoryProvider;

const _seasonKey = 'season_touches';

final _seasonRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_seasonKey),
);

/// Whether the sky and the greeting join in the festivities. On unless
/// turned off in Ajustes. (Explorar's row stays: it's something to look
/// for, not a decoration.)
final seasonTouchesProvider = Provider<bool>(
  (ref) => ref.watch(_seasonRawProvider).value != 'off',
);

Future<void> setSeasonTouches(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_seasonKey, on ? 'on' : 'off');

/// The festivity people are getting ready for today, for Explorar and
/// Buscar. It turns over at midnight with the day.
final festivityProvider = Provider<Festivity?>(
  (ref) => Festivity.at(ref.watch(todayProvider)),
);

/// What the sky does today, or null. Nothing until the setting is read: a
/// snow turned off doesn't fall for an instant as the app opens.
final skyFestivityProvider = Provider<Festivity?>((ref) {
  if (!ref.watch(_seasonRawProvider).hasValue) return null;
  if (!ref.watch(seasonTouchesProvider)) return null;
  return Festivity.inTheSky(ref.watch(todayProvider));
});
