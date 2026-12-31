import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/game.dart';
import '../../domain/sunny/movie.dart';
import '../../l10n/l10n.dart';
import '../navigation/from_outside.dart' show tonightRoute;
import '../navigation/launch_cover.dart';
import 'estrenos_providers.dart' show notOutYetProvider;
import 'language_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'session_providers.dart';

const _channel = MethodChannel('constelar/shortcuts');

/// What holding the app's icon offers: going on with [playing], what to
/// watch today (while something waits to be seen) and Buscar.
List<Map<String, String>> appShortcuts(
  AppLocalizations l, {
  required Game? playing,
  required bool toSee,
}) => [
  if (playing != null)
    {
      'id': 'seguir',
      'label': l.shortcutContinue,
      'long': l.shortcutContinueWith(playing.title),
      'route': '/juego/${playing.id}',
    },
  if (toSee) {'id': 'hoy', 'label': l.movieTonight, 'route': tonightRoute},
  {'id': 'buscar', 'label': l.navSearch, 'route': '/buscar'},
];

String? _sent;

/// Keeps them in step with the app. Watched once, above every screen; quiet
/// everywhere but Android.
final appShortcutsKeeperProvider = Provider<void>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  if (!ref.watch(gamesProvider).hasValue ||
      !ref.watch(moviesProvider).hasValue) {
    return;
  }
  // The world lit goes before the one that comes first.
  final lit = ref.watch(worldSessionProvider)?.gameId;
  final playing = ref.watch(nowPlayingListProvider);
  final notYet = ref.watch(notOutYetProvider) ?? const {};
  final items = appShortcuts(
    lookupAppLocalizations(
      resolveLocale(
        ref.watch(appLanguageProvider),
        PlatformDispatcher.instance.locale,
      ),
    ),
    playing:
        playing.where((g) => g.id == lit).firstOrNull ?? playing.firstOrNull,
    toSee: ref.watch(
      moviesProvider.select(
        (m) => m.value!.any(
          (m) => m.status == MovieStatus.porVer && !notYet.contains(m.id),
        ),
      ),
    ),
  );
  // An hour more on the world changes none of it: only what does is sent.
  final json = jsonEncode(items);
  if (json == _sent) return;
  _sent = json;
  // Once the app has opened, and only the latest.
  LaunchCover.calm.then((_) {
    if (_sent != json) return;
    _channel.invokeMethod<void>('set', items).catchError((Object _) {
      _sent = null;
    });
  });
});
