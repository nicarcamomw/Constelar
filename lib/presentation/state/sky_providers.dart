import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/prefs_repositories.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../../domain/sky/sky_map.dart';
import '../../domain/sky/sky_theme.dart';
import 'library_providers.dart';
import 'seron_providers.dart';

final prefsRepositoryProvider = Provider<PrefsRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryPrefsRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftPrefsRepository(ref.watch(databaseProvider));
});

const _themeKey = 'sky_theme';

final _chosenThemeProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_themeKey),
);

/// The sky the Controller wears. Seron never goes down, so a sky once worn
/// stays theirs.
final skyThemeProvider = Provider<SkyTheme>(
  (ref) => SkyTheme.byName(ref.watch(_chosenThemeProvider).value),
);

/// The sky of Asobi, laid out from the library.
final skyMapProvider = Provider<SkyMap>(
  (ref) => SkyMap.of(ref.watch(gamesProvider).value ?? const []),
);

class SkyActions {
  SkyActions(this._prefs, this._seron);

  final PrefsRepository _prefs;
  final int Function() _seron;

  /// Wears [theme] if it's been earned; returns whether it was.
  Future<bool> wear(SkyTheme theme) async {
    if (!theme.unlockedAt(_seron())) return false;
    await _prefs.set(_themeKey, theme.name);
    return true;
  }
}

final skyActionsProvider = Provider<SkyActions>(
  (ref) => SkyActions(
    ref.watch(prefsRepositoryProvider),
    () => ref.read(seronTotalProvider),
  ),
);
