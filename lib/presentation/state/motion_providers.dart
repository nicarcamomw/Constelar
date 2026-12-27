import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/sky/sky_mood.dart';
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

/// How alive the sky is (see [SkyMood]). Kept on this phone: it's about
/// what the phone can spend, not about the Controller.
const skyMoodKey = 'sky_mood';

final _skyMoodRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(skyMoodKey),
);

final skyMoodProvider = Provider<SkyMood>(
  (ref) => SkyMood.byName(ref.watch(_skyMoodRawProvider).value),
);

/// Hands the mood chosen to the skies, and hears the phone's battery saver.
/// Watched once, above every screen.
final skyMoodKeeperProvider = Provider<void>((ref) {
  SkyMoods.hearPhone();
  // Not mid-build: the skies hear it, and some would redraw.
  final mood = ref.watch(skyMoodProvider);
  Future.microtask(() => SkyMoods.choose(mood));
});

Future<void> setSkyMood(WidgetRef ref, SkyMood mood) =>
    ref.read(prefsRepositoryProvider).set(skyMoodKey, mood.name);
