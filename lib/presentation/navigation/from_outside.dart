import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import '../../domain/sunny/movie.dart';
import '../screens/sunny/movies/tonight_sheet.dart';
import '../state/ambiente_providers.dart';
import '../state/estrenos_providers.dart' show notOutYetProvider;
import '../state/movie_providers.dart';
import '../state/read_awake.dart';
import 'router.dart';

/// "¿Qué veo hoy?", as a place to go: Sunny's Inicio with its pick open.
const tonightRoute = '/hoy';

const _tabs = {'/inicio', '/biblioteca', '/buscar', '/explorar'};

/// Goes to [route], asked for from outside the app: the home-screen widget,
/// or the shortcuts of the app's icon.
void goFromOutside(ProviderContainer c, String? route) {
  if (route == null || route.isEmpty) return;
  if (route != tonightRoute) return openRoute(route);
  WidgetsBinding.instance
    ..addPostFrameCallback((_) => _tonight(c).ignore())
    ..scheduleFrame();
}

/// Opens [route] once the app is drawing, whatever is open and whoever asks
/// for it (a phone notice, a link shared from another app, the widget; also
/// when that is what launched the app). A tab is gone to, never put on top:
/// that would be the whole app a second time, over itself.
void openRoute(String route) {
  WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (_tabs.contains(route)) return appRouter.go(route);
      // Tapped again with its page already open: not a second one on it.
      // By its parts: 'tv%3A1' opened inside is 'tv:1' from the widget.
      if (listEquals(
        appRouter.state.uri.pathSegments,
        Uri.parse(route).pathSegments,
      )) {
        return;
      }
      appRouter.push(route);
    })
    ..scheduleFrame();
}

Future<void> _tonight(ProviderContainer c) async {
  await c.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
  appRouter.go('/inicio');
  // Opened cold, the cinema may still be on its way.
  final movies = await c
      .readAwake(moviesProvider.future)
      .timeout(const Duration(seconds: 15), onTimeout: () => const []);
  await WidgetsBinding.instance.endOfFrame;
  // Read by now: Inicio's cinema card asks for it too.
  final notYet = c.read(notOutYetProvider) ?? const {};
  final toSee = [
    for (final m in movies)
      if (m.status == MovieStatus.porVer && !notYet.contains(m.id)) m,
  ];
  final here = appRouter.routerDelegate.navigatorKey.currentContext;
  if (here == null || !here.mounted || toSee.isEmpty) return;
  await showTonightSheet(here, toSee);
}
