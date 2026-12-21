import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/game_result.dart';
import '../../state/search_providers.dart';
import '../game/game_detail_screen.dart';

/// Opens a game from IGDB on its own page (not a sheet): its library page
/// if it's already there, otherwise a page to see it and bring it home.
/// [similar] offers to open the game's Madriguera (off when already in one).
Future<void> showResultSheet(
  BuildContext context,
  GameResult result, {
  bool similar = true,
}) async {
  final owned = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(libraryByIgdbProvider)[result.id];
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    // Outside the app's router (a test, a preview): the page all the same.
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameResultPage(
          igdbId: result.id,
          initial: result,
          similar: similar,
        ),
      ),
    );
    return;
  }
  if (owned != null) {
    await router.push('/juego/${owned.id}');
  } else {
    await router.push(
      '/juego/igdb/${result.id}',
      extra: (result: result, similar: similar),
    );
  }
}

/// What the IGDB page is opened with.
typedef ResultPageArgs = ({GameResult result, bool similar});

/// A game from IGDB on a page of its own: the same ficha a kept world has,
/// with its states to keep it in; kept, the page becomes its full ficha
/// right there.
class GameResultPage extends StatelessWidget {
  const GameResultPage({
    super.key,
    required this.igdbId,
    this.initial,
    this.similar = true,
  });

  final int igdbId;
  final GameResult? initial;
  final bool similar;

  @override
  Widget build(BuildContext context) =>
      GameDetailScreen(igdbId: igdbId, initial: initial, similar: similar);
}
