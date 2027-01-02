import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/camino_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/settled_fade.dart';
import '../../widgets/unfold.dart';
import 'camino_sheets.dart';

/// What's known of [game]'s ways and achievements, if it came already.
GameGuide? guideOf(WidgetRef ref, Game game, {bool watch = false}) {
  final id = game.igdbId;
  if (id == null) return null;
  final guide = gameGuideProvider(id);
  return (watch ? ref.watch(guide) : ref.read(guide)).value;
}

/// Where the Controller is in a world, on its ficha: its constellation, the
/// stop they're at and what they were about to do. With none yet, the way
/// to write it down.
class CaminoCard extends ConsumerStatefulWidget {
  const CaminoCard({super.key, required this.game});
  final Game game;

  @override
  ConsumerState<CaminoCard> createState() => _CaminoCardState();
}

class _CaminoCardState extends ConsumerState<CaminoCard> {
  /// What its words tell: where they were, until the light lands.
  late Game _told = widget.game;
  Timer? _landing;

  @override
  void didUpdateWidget(CaminoCard old) {
    super.didUpdateWidget(old);
    final on = (widget.game.camino?.at ?? 0) - (old.game.camino?.at ?? 0);
    final camino = widget.game.camino;
    // Finished: told as all of it lights up.
    if (widget.game.status.isStar &&
        !old.game.status.isStar &&
        camino != null &&
        math.max(camino.at, camino.total ?? 0) > 1 &&
        caminoMoves(context)) {
      _landing?.cancel();
      _landing = Timer(
        CaminoFinale.crowns(math.max(camino.at, camino.total ?? 0)),
        () {
          _landing = null;
          if (mounted) setState(() => _told = widget.game);
        },
      );
    } else if (on > 0 &&
        old.game.camino != null &&
        !widget.game.status.isStar &&
        caminoMoves(context)) {
      _landing?.cancel();
      _landing = Timer(CaminoFlight.lands(on), () {
        _landing = null;
        if (mounted) setState(() => _told = widget.game);
      });
    } else if (on != 0 ||
        widget.game.status.isStar != old.game.status.isStar ||
        _landing == null) {
      _landing?.cancel();
      _landing = null;
      _told = widget.game;
    }
  }

  @override
  void dispose() {
    _landing?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final l = context.l;
    final color = CoverTone.of(context, AppColors.seron);
    final camino = game.camino;
    final guide = guideOf(ref, game, watch: true);
    final way = guide?.way(camino?.way);
    final actions = ref.read(libraryActionsProvider);
    final clock = ref.read(clockProvider);
    if (camino == null) {
      return GlassCard(
        onTap: () => startCamino(
          context,
          actions,
          game,
          clock: clock,
          ways: guide?.ways ?? const [],
        ),
        child: Row(
          children: [
            Icon(Icons.route_rounded, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.caminoTitle,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    guide == null || guide.ways.isEmpty
                        ? l.caminoInvite
                        : l.caminoOffer,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      );
    }
    final told = _told.camino ?? camino;
    final whole = game.status.isStar && _told.status.isStar;
    final note = whole ? null : told.here.note;
    // In the Controller's language too, if it says more.
    final also = whole ? null : way?.toldOf(told.at);
    return GlassCard(
      tint: color,
      glow: 0.35,
      onTap: () => GoRouter.maybeOf(context)?.push(caminoRoute(game)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.caminoTitle.toUpperCase(),
                  style: AppFonts.label(color: color),
                ),
              ),
              Text(
                _count(l, told, whole: whole),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: AppColors.lunaDim,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          CaminoSky(
            id: game.id,
            camino: camino,
            whole: game.status.isStar,
            color: color,
          ),
          const SizedBox(height: AppSpacing.xs),
          Unfold(
            open: !whole,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  l.caminoHere,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ),
            ),
          ),
          // Where they are now, told as the light lands there.
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: AppMotion.slow,
              switchInCurve: const Interval(0.3, 1, curve: AppMotion.enter),
              switchOutCurve: const Interval(0.6, 1),
              transitionBuilder: (child, t) => SettledFade(
                opacity: t,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.14),
                    end: Offset.zero,
                  ).animate(t),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(
                children: [
                  for (final p in previous)
                    Positioned(left: 0, right: 0, top: 0, child: p),
                  ?current,
                ],
              ),
              child: Column(
                key: ValueKey((whole, told.at)),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    whole ? l.caminoWhole : l.stopName(told, told.at - 1),
                    style: AppFonts.display(size: AppFontSize.headline),
                  ),
                  // From the day it began to the last one, and what it took.
                  if (whole && _lived(l, game) != null)
                    Text(
                      _lived(l, game)!,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  if (also != null)
                    Text(also, style: AppFonts.ui(color: AppColors.lunaDim)),
                  if (note != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.edit_note_rounded,
                            size: 16,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            note,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(color: AppColors.lunaDim),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Unfold(
            open: game.status == GameStatus.jugando,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: camino.atEnd
                        ? CaminoButton(
                            label: l.caminoEnd,
                            icon: Icons.star_rounded,
                            color: color,
                            onTap: () => actions.setStatusOf(
                              game.id,
                              GameStatus.terminado,
                            ),
                          )
                        : CaminoButton(
                            label: l.caminoNext,
                            icon: Icons.auto_awesome_rounded,
                            color: color,
                            onTap: () => arriveCamino(
                              context,
                              actions,
                              game,
                              clock: clock,
                              way: way,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: CaminoButton(
                      label: l.sessionNote,
                      icon: Icons.edit_rounded,
                      color: color,
                      filled: false,
                      onTap: () =>
                          editParada(context, actions, game, camino.at - 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _lived(AppLocalizations l, Game game) {
    final from = game.camino?.stops.first.at, to = game.finishedAt;
    final now = ref.watch(todayProvider);
    final told = [
      if (from != null && to != null)
        DateUtils.isSameDay(from, to)
            ? formatDay(to, now: now)
            : '${formatDay(from, now: now)} – ${formatDay(to, now: now)}',
      if (game.hours > 0) formatHours(game.hours),
    ];
    return told.isEmpty ? null : told.join(' · ');
  }

  static String _count(AppLocalizations l, Camino c, {required bool whole}) =>
      whole || c.total == null
      ? l.caminoStops(whole ? c.total ?? c.at : c.at)
      : l.caminoOf(c.at, c.total!);
}
