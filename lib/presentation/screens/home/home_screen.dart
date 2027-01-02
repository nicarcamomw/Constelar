import '../../../domain/logic/time_left.dart';
import '../../state/worlds_providers.dart' show libraryTimesProvider;
import '../../state/explore_providers.dart' show tsukiLikedProvider;
import '../game/game_related.dart' show LikedSimilarCard;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../year/year_card.dart';
import '../metas/metas_card.dart';
import '../week/week_card.dart';
import 'home_layout_sheet.dart';
import 'memory_card.dart';
import 'tsuki_card.dart';
import '../year/year_and_metas.dart';
import '../../../domain/ambiente/home_layout.dart';
import '../../state/estrenos_providers.dart'
    show notOutYetProvider, tonightProvider;
import '../../state/home_layout_providers.dart';
import '../../../domain/logic/body_tone.dart';
import '../../widgets/sky/hour_tone.dart';
import '../../widgets/glow.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../state/profile_news_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/rango.dart';
import '../../../domain/logic/greeting_moment.dart';
import '../../../domain/logic/seron.dart' show Rank;
import '../../navigation/app_shell.dart';
import '../../navigation/warm_tab.dart' show WarmUnderCover;
import '../profile/profile_screen.dart' show ProfileScreen;
import '../profile/settings_screen.dart' show SettingsScreen;
import '../../state/ambiente_providers.dart' show ambienteWave;
import '../../state/greeting_providers.dart';
import '../../state/library_providers.dart';
import '../../state/live_watch.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/travesia_providers.dart';
import '../../widgets/game/camino_sky.dart' show CaminoNames;
import '../../widgets/game/game_visuals.dart';
import '../../widgets/ambiente/ambient_crossfade.dart';
import '../../widgets/ambiente/ambiente_switch.dart';
import '../../widgets/ambiente/ambiente_warmup.dart';
import '../../widgets/ambiente/celestial_swap.dart';
import '../../widgets/ambiente/held_look.dart';
import '../../widgets/sky/home_body.dart';
import '../../widgets/sky/eclipse_body.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/lore/seron_script.dart';
import '../../widgets/racha/racha_chip.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../../widgets/sky/greeting_lights.dart';
import '../../widgets/sky/moon_phase.dart';
import '../../widgets/sky/tsuki_moon.dart';
import '../../widgets/sky/sky_constellations.dart';
import '../../widgets/travesia/travesia_card.dart';
import '../sunny/movies/movie_library_screen.dart' show movieFacts;
import '../sunny/movies/movie_visuals.dart' show MoviePoster;
import '../sunny/cine_card.dart';
import '../sunny/movies/tonight_sheet.dart' show showTonightSheet;
import '../sunny/sunny_views.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../state/movie_providers.dart'
    show movieActionsProvider, moviesProvider, nowWatchingListProvider;
import '../../../l10n/l10n.dart';
import '../../widgets/usurpador/framed_avatar.dart';
import '../../widgets/home/under_way.dart';
import '../../widgets/pressable.dart';
import '../../widgets/still_raster.dart';
import '../../state/session_providers.dart' show worldSessionProvider;
import '../game/world_session_card.dart'
    show SessionClock, lightWorld, putOutWorld;
import '../../navigation/launch_cover.dart';
import '../../perf/lab.dart';
import '../../widgets/settled_fade.dart';

/// Inicio: the switch between Tsuki and Sunny, then the ambiente's own:
/// in Tsuki, the moon drinking your Seron, what you're playing, a sleeping
/// world to wake and your sky in numbers; in Sunny, the sun.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Inicio has made its entrance this launch.
  static bool _entered = false;

  /// Whether its entrance plays now: once a launch, and never after a launch
  /// screen, under which it was simply there. That counts as entered: left
  /// for later, it played on the first change of world, in the middle of it.
  static bool get _entering {
    if (LaunchCover.up) _entered = true;
    return !_entered;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = MediaQuery.paddingOf(context).top;
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    // The entrance plays once a launch: later rebuilds (a game added, the
    // stats moving) don't fade glass in again, which costs a blur a frame.
    // Under the launch screen it's simply there when that fades.
    final first = _entering;
    if (first) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _entered = true);
    }
    var i = 0;
    Widget enter(Widget w) => _enter(w, play: first, i: i++);

    final shown = sunny ? Ambiente.sunny : Ambiente.tsuki;
    List<Widget> body() => [
      enter(const Center(child: AmbienteSwitch())),
      // The moon and the sun on one wheel: it turns as the ambiente
      // changes, one going out to its side as the other comes in. Under
      // it, each world's own, in its own colors. The one not shown waits
      // built, out of sight: the switch only shows it.
      enter(
        LabGate(
          part: LabPart.body,
          child: CelestialSwap(
            ambiente: shown,
            tsuki: const _TsukiBody(),
            sunny: const SunnyBody(),
          ),
        ),
      ),
    ];

    // Holding the sky (anywhere a card doesn't take the touch) draws a
    // real constellation there.
    final page = GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.translucent,
      onLongPressStart: (d) {
        HapticFeedback.lightImpact();
        SkyConstellations.show(d.globalPosition);
      },
      child: LabGate(
        part: LabPart.content,
        child: ListView(
          key: Lab.enabled ? Lab.inicio : null,
          // Everything kept built as it scrolls out of sight: Inicio is a
          // handful of pieces, and the header or the sun let go going down
          // were made again from nothing coming back up, a stumble right as
          // they came into view. Out of sight they're only laid out, not
          // drawn.
          scrollCacheExtent: const ScrollCacheExtent.pixels(6000),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top + AppSpacing.lg,
            AppSpacing.page,
            navBarClearance(context),
          ),
          children: [
            // Its colors pass from one world to the other with the sky, not
            // in one frame.
            enter(
              const LabGate(
                part: LabPart.header,
                child: AmbientCrossfade(child: _Header()),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!twoColumns(context)) ...[
              ...body(),
              _Worlds(
                shown: shown,
                tsuki: const _TsukiWorld(),
                sunny: const _SunnyWorld(),
              ),
            ] else
              // A tablet on its side: the body and what's under way on the
              // left, all the rest beside it, in sight without scrolling.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...body(),
                        _Worlds(
                          shown: shown,
                          tsuki: const _TsukiWorld(part: _Part.first),
                          sunny: const _SunnyWorld(part: _Part.first),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: columnGap),
                  Expanded(
                    child: _Worlds(
                      shown: shown,
                      tsuki: const _TsukiWorld(part: _Part.rest),
                      sunny: const _SunnyWorld(part: _Part.rest),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        page,
        // Perfil, opened from the avatar above, and Ajustes from its gear:
        // built once under the launch screen, so their first opening
        // doesn't stumble.
        const WarmUnderCover(order: 20, child: ProfileScreen()),
        const WarmUnderCover(order: 21, child: SettingsScreen()),
      ],
    );
  }
}

/// An entrance on Inicio: fading up, [i]th in line, the first time it's
/// built this launch ([play]).
///
/// Always in the same wrapping: a piece that lost it on the next build would
/// be made again from nothing (the moon and the sun's wheel among them,
/// which then skipped its turn on the first switch). Past the first build it
/// simply stays as it ended, and what's new shows as is. Quick and close
/// together: Inicio should feel there at once.
Widget _enter(Widget w, {required bool play, required int i}) => w
    .animate(
      // A delay only for an entrance that plays (else it warns).
      delay: play ? (30 * i).ms : Duration.zero,
      autoPlay: play,
      value: play ? null : 1,
    )
    .fadeIn(duration: AppMotion.fast, curve: AppMotion.enter)
    .slideY(begin: 0.03, curve: AppMotion.enter, duration: AppMotion.fast);

/// Where a world's own starts in Inicio's line of entrances (after the
/// header, the switch and the wheel).
const _worldsAt = 3;

/// What of a world shows here: all of it, one thing under another, or one
/// of the two columns of a wide screen.
enum _Part { all, first, rest }

/// Sunny's own on Inicio.
class _SunnyWorld extends ConsumerWidget {
  const _SunnyWorld({this.part = _Part.all});
  final _Part part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept up to date while it waits out of sight: the switch only shows it.
    final watching = ref.watchLive(nowWatchingListProvider);
    final tonight = ref.watchLive(tonightProvider);
    final first = HomeScreen._entering;
    var i = _worldsAt;
    Widget enter(Widget w) => _enter(w, play: first, i: i++);
    final kept = ref.watchLive(
      moviesProvider.select((m) => (m.value ?? const <Movie>[]).isNotEmpty),
    );
    final layout = ref.watchLive(homeLayoutProvider(Ambiente.sunny));
    List<Widget>? card(HomeCard c) => switch (c) {
      HomeCard.glance => const [
        _Replay(child: CineCard()),
        SizedBox(height: AppSpacing.xl),
      ],
      HomeCard.year => const [YearCard(onlyInSeason: true)],
      HomeCard.week => const [WeekCard(ambiente: Ambiente.sunny)],
      HomeCard.memory => const [MemoryCard(ambiente: Ambiente.sunny)],
      HomeCard.metas => const [MetasCard(ambiente: Ambiente.sunny)],
      HomeCard.travesias => const [_WeekTravesias(Ambiente.sunny)],
      HomeCard.sleeping || HomeCard.liked => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (part != _Part.rest)
          // What you're watching, right under the sun: one more episode a
          // touch away.
          enter(
            _Replay(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NowFirst(
                    child: watching.isNotEmpty
                        ? UnderWay(
                            ids: [
                              for (final m in watching.take(_nowShown)) m.id,
                            ],
                            cards: [
                              for (final m in watching.take(_nowShown))
                                _NowWatching(movie: m),
                            ],
                            accent: SunnyColors.sol,
                            all: watching.length > _nowShown
                                ? SeeAllLink(
                                    count: watching.length,
                                    color: SunnyColors.sol,
                                    route:
                                        '/biblioteca/estado/${MovieStatus.viendo.name}',
                                  )
                                : null,
                          )
                        // Nothing under way: what to watch, then.
                        : tonight.isNotEmpty
                        ? _Tonight(toSee: tonight)
                        : null,
                  ),
                  const SunnyHero(),
                ],
              ),
            ),
          ),
        if (part != _Part.first) ...[
          ..._arranged(layout, card, enter),
          if (kept) enter(const HomeLayoutButton(ambiente: Ambiente.sunny)),
        ],
      ],
    );
  }
}

/// Inicio's pieces as [layout] has them. The year and its goals, one next to
/// the other there, share a line.
List<Widget> _arranged(
  HomeLayout layout,
  List<Widget>? Function(HomeCard) card,
  Widget Function(Widget) enter,
) {
  const pair = {HomeCard.year, HomeCard.metas};
  final shown = layout.shown.toList();
  final out = <Widget>[];
  for (var i = 0; i < shown.length; i++) {
    final c = shown[i];
    if (pair.contains(c) &&
        i + 1 < shown.length &&
        pair.contains(shown[i + 1])) {
      out.add(
        _piece(HomeCard.year, [
          YearAndMetas(
            ambiente: layout.ambiente,
            yearFirst: c == HomeCard.year,
          ),
        ], enter),
      );
      i++;
    } else if (card(c) case final pieces?) {
      out.add(_piece(c, pieces, enter));
    }
  }
  return out;
}

/// One of Inicio's pieces, known by its card: moved to another place, it's
/// carried there as it was, not made again.
Widget _piece(
  HomeCard card,
  List<Widget> pieces,
  Widget Function(Widget) enter,
) => KeyedSubtree(
  key: ValueKey(card),
  child: enter(
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: pieces),
  ),
);

/// A movie or series being watched, as Inicio shows it: a series with its
/// episodes, a movie with what it is.
class _NowWatching extends ConsumerWidget {
  const _NowWatching({required this.movie});
  final Movie movie;

  /// One more episode, with the way back: here it's a touch away from
  /// everything, a slip included.
  void _one(BuildContext context, WidgetRef ref) {
    HapticFeedback.mediumImpact();
    final l = context.l;
    final actions = ref.read(movieActionsProvider);
    final before = movie;
    final seen = before.episodesSeen + 1;
    // What it changed, as it was saved: a second touch can come before this
    // card has heard of the first.
    final step = actions.stepEpisodes(before.id, 1);
    showGlassSnack(
      context,
      '${before.title} · ${switch (before.episodes) {
        final total? when total > 0 => l.movieEpisodesSeen(seen, total),
        _ => l.movieEpisodesSeenOpen(seen),
      }}',
      icon: Icons.live_tv_rounded,
      action: l.undo,
      onAction: () async {
        if (await step case (:final before, :final moved)) {
          await actions.takeBack(before, moved);
        }
      },
    );
  }

  /// The movie being watched, seen: one more viewing, with the way back.
  void _seen(BuildContext context, WidgetRef ref) {
    HapticFeedback.mediumImpact();
    final l = context.l;
    final actions = ref.read(movieActionsProvider);
    final before = movie;
    final moved = before.seenAgain(ref.read(clockProvider)());
    actions.seenAgain(before);
    showGlassSnack(
      context,
      '${before.title} · ${l.movieStatusVista}',
      icon: Icons.check_rounded,
      action: l.undo,
      onAction: () => actions.takeBack(before, moved),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final m = movie;
    final progress = m.seriesProgress;
    final sub = !m.isSeries
        ? movieFacts(l, m)
        : m.episodes != null && m.episodes! > 0
        ? l.movieEpisodesSeen(m.episodesSeen, m.episodes!)
        : l.movieEpisodesSeenOpen(m.episodesSeen);
    return NowCard(
      picture: (width) => MoviePoster(
        url: MovieResult.image(m.poster, 'w185'),
        title: m.title,
        width: width,
      ),
      title: m.title,
      sub: sub,
      progress: progress,
      progressLabel: progress == null
          ? null
          : formatPercent((progress * 100).round()),
      accent: SunnyColors.sol,
      label: l.homeNowWatching,
      action: !m.isSeries
          ? NowAction(
              color: SunnyColors.sol,
              caption: l.movieMarkSeen,
              semantics: l.movieMarkSeen,
              onTap: () => _seen(context, ref),
              child: const Icon(
                Icons.check_rounded,
                size: 24,
                color: SunnyColors.sol,
              ),
            )
          : NowAction(
              color: SunnyColors.sol,
              caption: l.homeEpisode,
              semantics: l.movieEpisodeNext,
              onTap: () => _one(context, ref),
              child: Text(
                '+1',
                textScaler: TextScaler.noScaling,
                style: AppFonts.ui(
                  size: AppFontSize.title,
                  weight: FontWeight.w700,
                  color: SunnyColors.sol,
                ),
              ),
            ),
      onTap: () => context.push('/pelicula/${Uri.encodeComponent(m.id)}'),
    );
  }
}

/// Tsuki's own on Inicio.
class _TsukiWorld extends ConsumerWidget {
  const _TsukiWorld({this.part = _Part.all});
  final _Part part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept up to date while it waits out of sight: the tap only shows it.
    final stats = ref.watchLive(libraryStatsProvider);
    final loaded = ref.watchLive(gamesProvider.select((g) => g.hasValue));
    // The world lit, if one is, comes first while it's lit.
    final lit = ref.watchLive(worldSessionProvider)?.gameId;
    final playing = switch (ref.watchLive(nowPlayingListProvider)) {
      final list when lit != null && list.skip(1).any((g) => g.id == lit) => [
        ...list.where((g) => g.id == lit),
        ...list.where((g) => g.id != lit),
      ],
      final list => list,
    };
    final sleeping = ref.watchLive(sleepingWorldProvider);
    final liked = ref.watchLive(tsukiLikedProvider);
    final first = HomeScreen._entering;
    var i = _worldsAt;
    Widget enter(Widget w) => _enter(w, play: first, i: i++);
    final layout = ref.watchLive(homeLayoutProvider(Ambiente.tsuki));
    final kept = loaded && stats.total > 0;
    List<Widget>? card(HomeCard c) => switch (c) {
      // As Sunny's cinema under its sun: the worlds at a glance.
      HomeCard.glance when kept => const [
        TsukiCard(),
        SizedBox(height: AppSpacing.xl),
      ],
      HomeCard.year => const [YearCard(onlyInSeason: true)],
      HomeCard.week => const [WeekCard(ambiente: Ambiente.tsuki)],
      HomeCard.memory => const [MemoryCard(ambiente: Ambiente.tsuki)],
      HomeCard.metas => const [MetasCard(ambiente: Ambiente.tsuki)],
      HomeCard.travesias when kept => const [_WeekTravesias(Ambiente.tsuki)],
      // With nothing under way it's up under the moon instead.
      HomeCard.sleeping when sleeping != null && playing.isNotEmpty => [
        SectionLabel(context.l.homeUnharvested),
        _SleepingWorld(
          game: sleeping,
          pending: stats.count(GameStatus.pendiente),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      // Worlds like the best loved one, not kept yet.
      HomeCard.liked when liked != null => [
        LikedSimilarCard(igdbId: liked.igdbId, title: liked.title),
      ],
      HomeCard.glance ||
      HomeCard.travesias ||
      HomeCard.sleeping ||
      HomeCard.liked => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (part != _Part.rest)
          // What you're playing, right under the moon: a touch lights it.
          enter(
            _Replay(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NowFirst(
                    child: playing.isNotEmpty
                        ? UnderWay(
                            ids: [
                              for (final g in playing.take(_nowShown)) g.id,
                            ],
                            cards: [
                              for (final g in playing.take(_nowShown))
                                _NowPlaying(game: g),
                            ],
                            accent: AppColors.seron,
                            front: lit,
                            all: playing.length > _nowShown
                                ? SeeAllLink(
                                    count: playing.length,
                                    color: AppColors.seron,
                                    route:
                                        '/biblioteca/mundos/${GameStatus.jugando.name}',
                                  )
                                : null,
                          )
                        // Nothing under way: the one to wake, if it's wanted
                        // on Inicio.
                        : sleeping != null &&
                              !layout.off.contains(HomeCard.sleeping)
                        ? _SleepingWorld(
                            game: sleeping,
                            pending: stats.count(GameStatus.pendiente),
                          )
                        : null,
                  ),
                  const _SeronHero(),
                ],
              ),
            ),
          ),
        if (part != _Part.first) ...[
          // Still coming from the phone: the cards' shape, not "empty".
          if (!loaded)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.lg),
              child: LoadingBlock(height: 96, radius: AppRadius.card),
            )
          else if (!kept)
            enter(
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.lg),
                child: _FirstWorld(),
              ),
            ),
          ..._arranged(layout, card, enter),
          if (kept) enter(const HomeLayoutButton(ambiente: Ambiente.tsuki)),
        ],
      ],
    );
  }
}

/// Tsuki's own and Sunny's own on Inicio, one under the other's place: the
/// one shown, and the other built and waiting out of sight (its motion at
/// rest, its touches off), each in its own world's colors. The switch then
/// only trades which is seen, on a frame that builds next to nothing.
///
/// The one not shown is built soon after the app opens, once Inicio's
/// entrance is done, or as a finger lands on the switch (see
/// [AmbienteWarmup]).
class _Worlds extends StatefulWidget {
  const _Worlds({
    required this.shown,
    required this.tsuki,
    required this.sunny,
  });

  final Ambiente shown;
  final Widget tsuki;
  final Widget sunny;

  @override
  State<_Worlds> createState() => _WorldsState();
}

class _WorldsState extends State<_Worlds> {
  late final _built = {widget.shown};
  VoidCallback? _stop;

  @override
  void initState() {
    super.initState();
    _stop = whenWarm(() {
      _stop = null;
      if (mounted) setState(() => _built.addAll(Ambiente.values));
    });
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _built.add(widget.shown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in Ambiente.values)
          if (_built.contains(a))
            KeyedSubtree(
              key: ValueKey(a),
              child: WorldSide(
                shown: a == widget.shown,
                child: TickerMode(
                  enabled: a == widget.shown,
                  child: _Shown(
                    shown: a == widget.shown,
                    child: FixedLook(
                      ambiente: a,
                      child: a == Ambiente.sunny ? widget.sunny : widget.tsuki,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

/// Whether the world here is the one shown.
class _Shown extends InheritedWidget {
  const _Shown({required this.shown, required super.child});

  final bool shown;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Shown>()?.shown ?? true;

  @override
  bool updateShouldNotify(_Shown old) => old.shown != shown;
}

/// A world's first card, coming in again (fading up) each time its world is
/// switched to. Under the wave over the whole screen it's simply there,
/// inside the circle: the fade was over before the circle got to it, and it
/// kept the card out of the wave's first frame, the one drawn whole under
/// the picture of the old screen. Whatever drawing it for the first time
/// costs then fell halfway through the wave, in sight.
class _Replay extends StatefulWidget {
  const _Replay({required this.child});

  final Widget child;

  @override
  State<_Replay> createState() => _ReplayState();
}

class _ReplayState extends State<_Replay> with SingleTickerProviderStateMixin {
  late final _in = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );
  late final _curved = CurvedAnimation(parent: _in, curve: AppMotion.enter);
  late final _rise = Tween(
    begin: const Offset(0, 0.03),
    end: Offset.zero,
  ).animate(_curved);

  bool? _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = _Shown.of(context);
    if (shown && _shown == false) {
      ambienteWave.value == null ? _in.forward(from: 0) : _in.value = 1;
    }
    _shown = shown;
  }

  @override
  void dispose() {
    _curved.dispose();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SettledFade(
    opacity: _curved,
    child: SlideTransition(position: _rise, child: widget.child),
  );
}

/// This week's Travesías, in a glance; opens them all.
class _WeekTravesias extends ConsumerWidget {
  const _WeekTravesias(this.ambiente);
  final Ambiente ambiente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:season, :week, month: _) = ref.watch(
      liveTravesiasProvider(ambiente),
    );
    if (week.isEmpty) return const SizedBox.shrink();
    final done = week.where((t) => t.isDone).length;
    final now = ref.watch(clockProvider)();
    // The festivity's first, until it's crossed.
    final all = [
      for (final t in season)
        if (!t.isDone) t,
      ...week,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            context.l.travesiasTitle,
            trailing: Text(
              '$done / ${week.length} · ${context.l.timeLeft(week.first.end, now)}',
              style: AppFonts.label(
                color: AmbientPalette.of(context).secondary,
              ),
            ),
          ),
          GlassCard(
            onTap: () => context.push('/travesias'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (final (i, t) in all.indexed) ...[
                  if (i > 0)
                    Container(
                      height: 1,
                      margin: const EdgeInsets.only(left: 32 + AppSpacing.md),
                      color: AppColors.luna.withValues(alpha: 0.07),
                    ),
                  Consumer(
                    builder: (context, ref, _) => TravesiaLine(
                      travesia: t,
                      progress: ref.watch(travesiaProgressProvider(t.id)),
                      left: t.festivity == null
                          ? null
                          : context.l.timeLeft(t.end, now),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The pending game that has waited longest: the one to wake next. Not one
/// that isn't out yet: there's nothing to wake until its day.
final sleepingWorldProvider = Provider<Game?>((ref) {
  final notYet = ref.watch(notOutYetProvider) ?? const {};
  Game? oldest;
  for (final g in ref.watch(gamesProvider).value ?? const <Game>[]) {
    if (g.status != GameStatus.pendiente || notYet.contains(g.id)) continue;
    if (oldest == null || g.addedAt.isBefore(oldest.addedAt)) oldest = g;
  }
  return oldest;
});

/// Inicio's top: the name of the world, the greeting of the hour, the
/// streak and the Controller's face (to Perfil).
class _Header extends ConsumerStatefulWidget {
  const _Header();

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  // Back from the background (where timers sleep with the phone): the
  // hour is looked at again at once, so the greeting and the streak's day
  // are right from the first frame back.
  late final _life = AppLifecycleListener(
    onResume: () => ref.read(hourTurnProvider.notifier).check(),
  );

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const avatar = FramedAvatar.header * 1.42;
    // The level of the world shown: Seron in Tsuki, Solen in Sunny.
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    final standing = ref.watch(
      sunny ? solenStandingProvider : seronStandingProvider,
    );
    // Something new in Perfil since it was last opened: a dot on the face.
    final news = ref.watch(profileNewsProvider) == ProfileNews.some;
    final accent = AmbientPalette.of(context).accent;
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Wordmark(),
              SizedBox(height: AppSpacing.xs),
              _Greeting(),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const RachaChip(),
        const SizedBox(width: AppSpacing.xs),
        // The Usurpador the Controller wears (chosen, or the latest earned).
        // In the frame their rank opened.
        // Its ring fills with the Seron toward the next level.
        Semantics(
          button: true,
          label:
              '${context.l.navProfile}, ${context.l.levelShort(standing.level)}'
              '${standing.atTop ? '' : ', ${context.l.toNextLevel(formatSeron(standing.toNextLevel), standing.level + 1)}'}',
          hint: news ? context.l.navProfileNew : null,
          excludeSemantics: true,
          child: Pressable(
            // The light of a press stays inside the round frame.
            radius: avatar / 2,
            onTap: () => context.go('/inicio/perfil'),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Its own layer: the face's glow and the frame are drawn
                // once, not again each time the greeting or the streak
                // beside it moves.
                RepaintBoundary(
                  child: FramedAvatar(
                    size: FramedAvatar.header,
                    live: true,
                    level: (
                      level: standing.level,
                      progress: standing.levelProgress,
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: AnimatedScale(
                    scale: news ? 1 : 0,
                    duration: AppMotion.normal,
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                        border: Border.all(
                          color: AmbientPalette.of(context).background,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "CONSTELAR", lit from moonlight into the ambiente's own light (Seron in
/// Tsuki, the sun in Sunny). The gradient is the letters' own paint: no
/// layer, nothing redrawn while the sky moves behind.
///
/// Now and then a star glints on one of its letters, as if the name were
/// a constellation: a moment of light every several seconds, its own
/// small layer the only thing that moves, and nothing at all between.
class _Wordmark extends StatefulWidget {
  const _Wordmark();

  @override
  State<_Wordmark> createState() => _WordmarkState();
}

class _WordmarkState extends State<_Wordmark>
    with SingleTickerProviderStateMixin {
  static const _word = 'CONSTELAR';

  /// About as wide as the word at its size, for the gradient to cross it.
  static const _span = Rect.fromLTWH(0, 0, 190, 20);

  late final _glint = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  final _random = math.Random();
  Timer? _next;

  /// Where the glint sits: over one letter's upper corner.
  Offset _at = Offset.zero;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  void _wait() {
    _next?.cancel();
    _next = Timer(Duration(milliseconds: 6000 + _random.nextInt(6000)), _shine);
  }

  void _shine() {
    if (!mounted) return;
    // Not while animations are off, or Inicio isn't the screen shown.
    final still =
        MediaQuery.maybeDisableAnimationsOf(context) == true ||
        !TickerMode.getValuesNotifier(context).value.enabled;
    final box = context.findRenderObject() as RenderBox?;
    if (!still && box != null && box.hasSize) {
      final style = _style(context);
      final text = TextPainter(
        text: TextSpan(text: _word, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final i = _random.nextInt(_word.length);
      final letter = text
          .getBoxesForSelection(
            TextSelection(baseOffset: i, extentOffset: i + 1),
          )
          .first
          .toRect();
      text.dispose();
      // Letter spacing trails each letter: the glyph ends before it.
      final glyphRight = letter.right - (style.letterSpacing ?? 0);
      setState(() => _at = Offset(glyphRight - 1, letter.top + 3));
      _glint.forward(from: 0);
    }
    _wait();
  }

  TextStyle _style(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    final light = Color.lerp(AppColors.luna, accent, 0.75)!;
    return AppFonts.display(
      size: AppFontSize.titleLg + 1,
      letterSpacing: 5.4,
      foreground: Paint()
        ..shader = LinearGradient(
          colors: [AppColors.luna, AppColors.luna, light],
          stops: const [0, 0.35, 1],
        ).createShader(_span),
      shadows: [Shadow(color: accent.withValues(alpha: 0.35), blurRadius: 14)],
    );
  }

  @override
  void dispose() {
    _next?.cancel();
    _glint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    // A name, not a sentence: it keeps its size with the phone's text and
    // only shrinks, whole, where the header has no room for it.
    return Semantics(
      header: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The word and its blurred glow, taken once into a picture: the
            // blur was drawn again on every frame of the sky behind it.
            StillRaster(
              bleed: 28,
              child: Text(
                _word,
                maxLines: 1,
                softWrap: false,
                textScaler: TextScaler.noScaling,
                style: _style(context),
              ),
            ),
            Positioned(
              left: _at.dx - 7,
              top: _at.dy - 7,
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: const Size.square(14),
                    painter: _GlintPainter(_glint, accent),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A four-pointed star that opens, turns a little and closes again.
class _GlintPainter extends CustomPainter {
  _GlintPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v == 0 || v == 1) return;
    // Up fast, down slow: a glint, not a blink.
    final k = v < 0.3 ? v / 0.3 : 1 - (v - 0.3) / 0.7;
    final s = Curves.easeOut.transform(k.clamp(0.0, 1.0));
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * s;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(v * 0.6);
    canvas.drawCircle(
      Offset.zero,
      r * 0.55,
      Paint()
        ..color = color.withValues(alpha: 0.45 * s)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    final w = r * 0.16;
    final star = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(w, -w, r, 0)
      ..quadraticBezierTo(w, w, 0, r)
      ..quadraticBezierTo(-w, w, -r, 0)
      ..quadraticBezierTo(-w, -w, 0, -r)
      ..close();
    canvas
      ..drawPath(
        star,
        Paint()
          ..color = Color.lerp(
            AppColors.luna,
            color,
            0.3,
          )!.withValues(alpha: s),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GlintPainter old) => old.color != color;
}

/// "Buenas noches, Controlador": the hour's own small light, the greeting
/// soft and the name bright. At night the light is tonight's real Moon
/// (Tsuki herself), as it's seen from the phone's side of the world. It
/// turns over on its own at 5, 12, 20 and midnight, fading from one to the
/// next. A Controller who reached the last rank is greeted as one:
/// Usurpador.
///
/// A few days say something else ([GreetingMoment]): the small hours, a
/// night of falling stars, an eclipse, a festivity, the day they came to
/// Constelar.
class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Rebuilt when an hour turn comes, not on a timer of its own.
    ref.watch(hourTurnProvider);
    final now = ref.watch(clockProvider)();
    final usurpador = ref.watch(
      seronStandingProvider.select((s) => s.rank == Rank.usurpador),
    );
    final trueName = usurpador && ref.watch(trueNameKnownProvider);
    final accent = AmbientPalette.of(context).accent;
    final nameStyle = AppFonts.ui(
      weight: FontWeight.w600,
      // The last rank's name in its own light.
      color: usurpador ? accent : AppColors.luna,
    );
    final moment = ref.watch(greetingMomentProvider);
    final greeting = l.greeting(moment);
    final line = usurpador
        ? l.greetingLineUsurpador(greeting)
        : l.greetingLine(greeting);
    // The name is what follows the greeting (", Controlador",
    // "、コントローラー"): bright, its punctuation soft.
    final at = line.indexOf(greeting);
    final before = at < 0 ? '' : line.substring(0, at);
    final after = at < 0 ? line : line.substring(at + greeting.length);
    final name = after.replaceFirst(RegExp(r'^[\s,、，]+'), '');
    final Widget light = switch (moment.kind) {
      GreetingKind.morning => Icon(
        Icons.wb_twilight_rounded,
        size: 15,
        color: accent,
      ),
      GreetingKind.afternoon => Icon(
        Icons.wb_sunny_rounded,
        size: 15,
        color: accent,
      ),
      GreetingKind.night || GreetingKind.lateNight => MoonPhaseIcon(
        phase: moonPhase(now),
        color: accent,
        south: phoneInTheSouth(),
      ),
      GreetingKind.eclipseDay => SolarEclipseIcon(color: accent),
      // Full, and copper red in the Earth's shadow.
      GreetingKind.eclipseNight => const MoonPhaseIcon(
        phase: 0.5,
        color: eclipseCopper,
      ),
      GreetingKind.meteors => ShootingStarIcon(color: accent),
      GreetingKind.anniversary => Icon(
        Icons.auto_awesome_rounded,
        size: 15,
        color: accent,
      ),
      GreetingKind.festivity => FestivityGlyph(
        moment.festivity!,
        color: accent,
        size: 16,
      ),
    };
    // One line beside the streak and the face: a long greeting (or a long
    // language) gives way in size, never breaks in two.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: AnimatedSwitcher(
        transitionBuilder: SettledFade.switching,
        duration: AppMotion.slow,
        switchInCurve: AppMotion.enter,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.centerLeft,
          children: [...previous, ?current],
        ),
        child: Text.rich(
          key: ValueKey((line, name)),
          maxLines: 1,
          softWrap: false,
          TextSpan(
            style: AppFonts.ui(color: AppColors.lunaDim),
            children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: light,
                ),
              ),
              if (at >= 0) TextSpan(text: '$before$greeting'),
              TextSpan(text: after.substring(0, after.length - name.length)),
              // Once the Crónica has shown the true name, "Usurpador" is only
              // a translation, and now and then it slips.
              if (usurpador && trueName)
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: SlippingName(
                    text: name,
                    style: nameStyle,
                    color: accent,
                  ),
                )
              else
                TextSpan(text: name, style: nameStyle),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tsuki's body on Inicio: the moon as she is tonight, her stream growing
/// with the games you're playing.
class _TsukiBody extends ConsumerWidget {
  const _TsukiBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      libraryStatsProvider.select((s) => s.count(GameStatus.jugando)),
    );
    // Tonight's real Moon, seen from where the phone is: looked at again
    // each hour, as she moves about half a degree in one.
    ref.watch(hourTurnProvider);
    final now = ref.read(clockProvider)();
    final phase = moonPhase(now);
    final south = phoneInTheSouth();
    return HomeBody(
      light: AppColors.seron,
      // Where she is, she stays: only her tone follows the hour.
      child: HourTone(
        tone: BodyTone.moonAt(now),
        // Copper red on the day of a real eclipse of the Moon, or held.
        builder: (context, tone) => EclipseBody(
          solar: false,
          size: HomeBody.size,
          now: now,
          tone: tone,
          builder: (context, tone) => TsukiMoon(
            size: HomeBody.size,
            flow: (0.25 + playing * 0.25).clamp(0.25, 1.0),
            interactive: true,
            phase: phase,
            south: south,
            tone: tone,
          ),
        ),
      ),
    );
  }
}

/// Inicio in Tsuki, under the moon ([_TsukiBody]): the Seron gathered.
class _SeronHero extends ConsumerWidget {
  const _SeronHero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final next = standing.rank.next;
    return Column(
      children: [
        Transform.translate(
          offset: const Offset(0, -28),
          child: GlassCard(
            tint: AppColors.seron,
            glow: 0.6,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              children: [
                Text(context.l.seronGathered, style: AppFonts.label()),
                const SizedBox(height: AppSpacing.xs),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: standing.seron.toDouble()),
                  duration: AppMotion.slow * 2,
                  curve: AppMotion.enter,
                  builder: (context, v, _) => GlowText(
                    formatSeron(v.round()),
                    style: AppFonts.display(
                      size: AppFontSize.hero,
                      weight: FontWeight.w600,
                    ),
                    glow: AppColors.seron.withValues(alpha: 0.6),
                    blur: 24,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // The rank and what's left to the next one share the line
                // while they fit; with long words or big text the second
                // goes under, whole, never cut.
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: AppSpacing.sm,
                    runSpacing: 2,
                    children: [
                      Text(
                        context.l.rank(standing.rank),
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w600,
                        ),
                      ),
                      // The level lives in the avatar's ring, up top.
                      if (next != null)
                        Text(
                          context.l.toNextRank(
                            formatSeron(standing.toNext!),
                            context.l.rank(next),
                          ),
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaDim,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(value: standing.progress),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FirstWorld extends StatelessWidget {
  const _FirstWorld();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.astral,
      glow: 0.4,
      onTap: () => context.go('/buscar'),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.astral),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.firstWorldTitle,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.firstWorldBody,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// How many of what's under way are a swipe away on Inicio: past those, the
/// shelf has them all.
const _nowShown = 6;

/// A world being played, as Inicio shows it under the moon, or under
/// "También jugando".
class _NowPlaying extends ConsumerWidget {
  const _NowPlaying({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final session = ref.watch(worldSessionProvider);
    final lit = session?.gameId == game.id ? session : null;
    // What's still ahead, once IGDB's times are in: in place of its genre.
    final time = ref.watch(
      libraryTimesProvider.select((v) => v.value?[game.igdbId ?? -1]),
    );
    final left = timeLeft(game, time);
    // No progress given: the hours against its story, as the ficha says.
    final main = time?.main;
    final about = game.progress == 0 && main != null && main > 0
        ? (game.hours / main).clamp(0.0, 1.0)
        : null;
    final rango = game.rango;
    // One with no end has nothing to be far along of.
    final endless =
        game.progress == 0 &&
        game.camino == null &&
        (rango != null ||
            rangoKindOf(igdbId: game.igdbId, genres: game.genres) != null);
    final sub = switch (game.camino) {
      // Where they are in it, when it's been written down.
      null when rango != null => l.caminoAt(l.markName(rango, rango.here)),
      final camino? => l.caminoAt(l.stopName(camino, camino.at - 1)),
      null => [
        if (left == null && game.genres.isNotEmpty) l.genre(game.genres.first),
        if (game.hours > 0) formatHours(game.hours),
        if (left != null)
          (left.extras ? l.hoursAheadExtras : l.hoursAhead)(
            formatHours(left.hours),
          ),
      ].join(' · '),
    };
    return NowCard(
      picture: (width) => GameCover(game: game, width: width, glow: true),
      title: game.title,
      sub: sub,
      progress: endless ? null : about ?? game.progress / 100,
      progressLabel: endless
          ? null
          : about == null
          ? formatPercent(game.progress)
          : game.hours == 0
          ? formatPercent(0)
          : '~${formatPercent((about * 100).round())}',
      accent: AppColors.seron,
      label: l.homeNowPlaying,
      live: lit == null ? null : _LitNow(since: lit.since),
      action: NowAction(
        color: AppColors.seron,
        filled: lit != null,
        caption: lit == null ? l.homeLight : l.sessionEnd,
        semantics: lit == null ? l.sessionStart : l.sessionEnd,
        onTap: () => lit == null
            ? lightWorld(context, ref, game)
            : putOutWorld(context, ref, game, lit),
        child: Icon(
          Icons.power_settings_new_rounded,
          size: 22,
          color: lit == null ? AppColors.seron : AppColors.vacio,
        ),
      ),
      onTap: () => context.push('/juego/${game.id}'),
    );
  }
}

/// A world lit, on its card: since when, counting.
class _LitNow extends StatelessWidget {
  const _LitNow({required this.since});
  final DateTime since;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.ui(
      size: AppFontSize.caption,
      weight: FontWeight.w600,
      color: AppColors.seron,
    );
    // A little smaller if the letters are too big for it: the time is
    // never cut.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.power_settings_new_rounded,
            size: 14,
            color: AppColors.seron,
          ),
          const SizedBox(width: 4),
          Text('${context.l.sessionLit} · ', maxLines: 1, style: style),
          SessionClock(since: since, style: style),
        ],
      ),
    );
  }
}

/// What's under way, on Inicio: a world being played, or a movie or series
/// being watched.
class NowCard extends StatelessWidget {
  const NowCard({
    super.key,
    required this.picture,
    required this.title,
    required this.sub,
    required this.accent,
    required this.onTap,
    this.progress,
    this.progressLabel,
    this.live,
    this.label,
    this.action,
  });

  /// What it is ("Jugando ahora"), over its title.
  final String? label;

  /// What it can do at once, at its end: light it, one more episode.
  final Widget? action;

  /// What's going on right now, under [sub]: a world lit, its time.
  final Widget? live;

  /// The cover or poster, at the width given.
  final Widget Function(double width) picture;
  final String title;
  final String sub;
  final Color accent;
  final VoidCallback onTap;

  /// How far along (0..1); none for what has no measure of it.
  final double? progress;
  final String? progressLabel;

  Widget get _bar =>
      GlowProgress(value: progress!.clamp(0.0, 1.0), height: 4, color: accent);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          picture(64),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null) ...[
                  // A little smaller if big letters don't fit: never cut.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label!.toUpperCase(),
                      maxLines: 1,
                      style: AppFonts.label(color: accent),
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  // Beside a cover and a button there's little room: what
                  // doesn't fit goes on below, not away.
                  Text(
                    sub,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.body,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
                if (live != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  live!,
                ],
                if (progress != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  if (progressLabel case final said?)
                    LabeledProgress(
                      bar: _bar,
                      label: said,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: accent,
                        weight: FontWeight.w600,
                      ),
                    )
                  else
                    _bar,
                ],
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: AppSpacing.md),
            action!,
          ],
        ],
      ),
    );
  }
}

/// The place of what's under way at the top of a world, tucked under its
/// moon or its sun. Always there, empty or not: what follows it isn't made
/// again as something starts or ends.
class _NowFirst extends StatelessWidget {
  const _NowFirst({required this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) => child == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Transform.translate(
            offset: const Offset(0, -28),
            child: child,
          ),
        );
}

/// What a card can do at once: a round button, and what it does under it.
class NowAction extends StatelessWidget {
  const NowAction({
    super.key,
    required this.color,
    required this.caption,
    required this.semantics,
    required this.onTap,
    required this.child,
    this.filled = false,
  });

  final Color color;
  final String caption;
  final String semantics;
  final VoidCallback onTap;
  final Widget child;
  final bool filled;

  @override
  Widget build(BuildContext context) => Semantics(
    // A button of its own to a screen reader, not part of the card's.
    container: true,
    button: true,
    label: semantics,
    onTap: onTap,
    excludeSemantics: true,
    child: Pressable(
      radius: 16,
      color: color,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 56, maxWidth: 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? color : color.withValues(alpha: 0.12),
                border: Border.all(color: color.withValues(alpha: 0.5)),
              ),
              child: child,
            ),
            const SizedBox(height: 4),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "See all N", beside a section's name: to the whole shelf.
class SeeAllLink extends StatelessWidget {
  const SeeAllLink({
    super.key,
    required this.count,
    required this.color,
    required this.route,
  });
  final int count;
  final Color color;
  final String route;

  @override
  Widget build(BuildContext context) => SeeAll(
    label: context.l.homeSeeAll(count),
    color: color,
    onTap: () => context.push(route),
  );
}

/// Nothing under way in Sunny: its pick for today, right under the sun.
class _Tonight extends StatelessWidget {
  const _Tonight({required this.toSee});
  final List<Movie> toSee;

  @override
  Widget build(BuildContext context) => GlassCard(
    tint: SunnyColors.sol,
    glow: 0.5,
    onTap: () => showTonightSheet(context, toSee),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: SunnyColors.sol.withValues(alpha: 0.12),
            border: Border.all(color: SunnyColors.sol.withValues(alpha: 0.5)),
          ),
          child: const Icon(
            Icons.casino_rounded,
            size: 24,
            color: SunnyColors.sol,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l.movieTonight,
                style: AppFonts.ui(
                  size: AppFontSize.titleLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.l.homeTonightFrom(toSee.length),
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
      ],
    ),
  );
}

class _SleepingWorld extends StatelessWidget {
  const _SleepingWorld({required this.game, required this.pending});
  final Game game;
  final int pending;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.astral,
      glow: 0.5,
      onTap: () => context.push('/juego/${game.id}'),
      child: Row(
        children: [
          GameCover(game: game, width: 48),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.wakeTitle(game.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pending == 1
                      ? context.l.wakeOnly
                      : context.l.wakeLongest(pending),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.nightlight_round, size: 20, color: AppColors.astral),
        ],
      ),
    );
  }
}
