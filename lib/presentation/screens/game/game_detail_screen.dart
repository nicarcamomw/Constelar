import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/spoilers.dart';
import '../../../domain/catalog/catalog.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/spoiler_providers.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/sky/asobi_sky.dart' show constellationHue;
import '../../widgets/boveda/keep_row.dart';
import '../../widgets/baked_backdrop.dart';
import '../../widgets/capsule_card.dart';
import '../../navigation/pop_if_shown.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/media_carousel.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/settled_fade.dart';
import '../../widgets/sky/starfield.dart';
import '../library/status_sheet.dart';
import 'hallazgos_card.dart';
import 'last_time_card.dart';
import 'logros_card.dart';
import 'game_journal.dart';
import 'game_related.dart';
import 'game_stores.dart';
import 'rango_card.dart';
import 'world_session_card.dart';
import '../bridge/bridge_cards.dart';
import 'game_release.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/pressable.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/share_card.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game_event.dart';
import '../../widgets/ficha_header.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/rating_card.dart';
import '../../widgets/hero_flight.dart';
import '../../widgets/arrive.dart';
import '../../widgets/glass/status_bar.dart';
import '../../widgets/peek_art.dart';
import '../../widgets/unfold.dart';

/// A scene of the world behind the top of its ficha: IGDB's first
/// screenshot or artwork, as sharp as the screen and in its own colors
/// (darkened toward black for the words over it), fading into the page. A
/// small one stands in until the sharp one has come. Nothing while IGDB
/// hasn't answered, or has no picture: the blurred cover stays.
class _GameBackdrop extends ConsumerWidget {
  const _GameBackdrop({required this.igdbId});

  final int igdbId;

  /// As tall as Sunny's band.
  static const height = 340.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shot = ref.watch(
      gameDetailsProvider(igdbId)
          .select((d) => d.value?.screenshots.firstOrNull),
    );
    if (shot == null) return const SizedBox.shrink();
    // Scaled to the band's height and its sides cut (IGDB's are 16:9): the
    // width needed is the picture's at that height.
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final px = decodeWidth(math.max(width, height * 16 / 9), dpr);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: IgnorePointer(
        // The cover hidden (two taps on it): the scene in its full light,
        // fading later.
        child: PeekLit(
          lit: BakedBackdrop(
            url: GameResult.screenshotUrl(
              shot,
              size: px > 1280 ? 't_1080p' : 't_720p',
            ),
            large: true,
            opacity: 1,
            fadeFrom: 0.62,
            decodeWidth: math.min(px, 1920),
          ),
          child: BakedBackdrop(
            url: GameResult.screenshotUrl(
              shot,
              size: px > 1280 ? 't_1080p' : 't_720p',
            ),
            previewUrl: GameResult.screenshotUrl(
              shot,
              size: 't_screenshot_med',
            ),
            large: true,
            opacity: 0.94,
            dim: 0.62,
            brightest: BakedBackdrop.forWords,
            fadeFrom: 0.35,
            decodeWidth: math.min(px, 1920),
          ),
        ),
      ),
    );
  }
}

/// What's behind a world's ficha: its cover blurred into the sky, a scene
/// of it once IGDB answers, and its own light. The page's, and the bar's
/// again over what scrolls under it.
class _Ground extends StatelessWidget {
  const _Ground({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final game = this.game;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The cover itself, blurred into the sky behind it.
        if (game.coverUrl != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 460,
            child: IgnorePointer(
              child: BakedBackdrop(
                url: game.coverUrl!,
                opacity: 0.45,
                brightest: BakedBackdrop.forWordsOverSky,
                blur: 40,
                decodeWidth: 200,
              ),
            ),
          ),
        // And over it, once IGDB has answered, a scene of the world,
        // sharp, as Sunny's fichas have their film's still.
        if (game.igdbId case final igdbId?) _GameBackdrop(igdbId: igdbId),
        // The world's own light, spilling from behind the cover.
        Positioned(
          top: -120,
          left: -80,
          right: -80,
          height: 520,
          child: IgnorePointer(
            child: Toned(
              gameHue(game),
              builder: (context, tone) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [tone.withValues(alpha: 0.28), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One world, up close: its status, hours, progress, rating and notes.
class GameDetailScreen extends ConsumerStatefulWidget {
  const GameDetailScreen({
    super.key,
    this.id,
    this.igdbId,
    this.initial,
    this.similar = true,
  }) : assert(id != null || igdbId != null);

  /// A world in the library.
  final String? id;

  /// Or one from IGDB, kept or not: not kept, the same page shows it with
  /// its states to choose, and choosing one keeps it right here, the
  /// page unfolding what a kept world has.
  final int? igdbId;

  /// What Buscar already knew of it, to show at once.
  final GameResult? initial;

  /// Its similar worlds, with the way into its Madriguera (off when it's
  /// opened from one).
  final bool similar;

  /// How wide the cover is: half the screen, the scene behind it in sight
  /// around it, and the title and status within the first look.
  static double coverWidth(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * 0.5).clamp(170.0, 270.0);

  @override
  ConsumerState<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends ConsumerState<GameDetailScreen> {
  /// The page as last drawn: handed back as is while the world is the
  /// same (the phone answering with the copy the library already showed),
  /// so that costs nothing below it.
  _Body? _body;

  _Body _bodyFor(Game game, {required bool kept}) {
    final last = _body;
    if (last != null && last.game == game && last.kept == kept) return last;
    return _body = _Body(
      game: game,
      kept: kept,
      similar: widget.similar,
      known: widget.initial,
      onPlatform: _pickPlatform,
    );
  }

  /// The world not kept, as last made from what it was made from.
  (Object, (String?,)?, Game)? _seen;

  /// Its platform, picked before it's kept (none picked: as IGDB has it).
  (String?,)? _platform;

  void _pickPlatform(String? platform) =>
      setState(() => _platform = (platform,));

  Game _seenAs(Object from, Game Function() make) {
    final had = _seen;
    if (had != null && identical(had.$1, from) && had.$2 == _platform) {
      return had.$3;
    }
    var game = make();
    if (_platform case (final p,)) game = game.copyWith(platform: p);
    _seen = (from, _platform, game);
    return game;
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    // Until the phone answers for this one world, the library already in
    // memory has it: the page is whole from its first frame, no loading
    // shape flashing before it.
    ({Game? game})? known;
    // The phone looked for it and it isn't there (a link, a notice or a
    // widget older than its goodbye).
    var gone = false;
    if (id != null) {
      final async = ref.watch(gameProvider(id));
      gone = async.hasValue && async.value == null;
      known = async.hasValue
          ? (game: async.value)
          : ref.watch(
              gamesProvider.select(
                (all) => all.hasValue
                    ? (game: all.value!.where((g) => g.id == id).firstOrNull)
                    : null,
              ),
            );
    }
    var game = known?.game;
    // The same world kept under another name: kept from this page, or
    // kept again after it was retired from it.
    final igdb = widget.igdbId ?? _last?.igdbId;
    if (game == null && igdb != null) {
      game = ref.watch(libraryByIgdbProvider.select((all) => all[igdb]));
    }
    if (game != null) _last = game;
    // Not kept: shown all the same, to be kept from here. Retired from
    // here, it stays in sight, clean (or comes back with the undo).
    Game? seen;
    Object? failed;
    if (game == null) {
      final last = _last;
      if (last != null && last.igdbId != null) {
        seen = _seenAs(
          last,
          () => previewOf(
            GameResult(id: last.igdbId!, name: last.title, genres: last.genres),
            platform: last.platform,
          ).copyWith(coverUrl: last.coverUrl),
        );
      } else if (widget.igdbId case final igdbId?) {
        var result = widget.initial;
        if (result == null) {
          final details = ref.watch(gameDetailsProvider(igdbId));
          result = details.value;
          // Tried again: its shape while it's asked.
          if (!details.isLoading) {
            failed = details.error;
            gone = details.hasValue && result == null;
          }
        }
        if (result case final r?) seen = _seenAs(r, () => previewOf(r));
      }
    }
    return _page(
      context,
      game ?? seen,
      kept: game != null,
      gone: gone,
      failed: failed,
    );
  }

  @override
  void initState() {
    super.initState();
    // A failure left from an earlier visit is tried again on opening.
    if (widget.igdbId case final igdbId? when widget.initial == null) {
      final details = gameDetailsProvider(igdbId);
      if (ref.read(details).hasError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.invalidate(details);
        });
      }
    }
  }

  /// The world kept, the last one seen, while the page shows it.
  Game? _last;

  Widget _page(
    BuildContext context,
    Game? game, {
    required bool kept,
    required bool gone,
    required Object? failed,
  }) {
    final coverWidth = GameDetailScreen.coverWidth(context);
    return Scaffold(
      backgroundColor: AppColors.vacio,
      // Two taps on the cover hide it for the scene behind the page;
      // scrolled down, the cover goes up into the bar, beside the title.
      body: CoverTone(
        url: game?.coverUrl,
        ground: AppColors.vacio,
        child: PeekScope(
          child: FichaScroll(
            reach: coverWidth / kCoverAspect,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Starfield(seed: 11),
                if (game != null) ...[
                  _Ground(game: game),
                  _bodyFor(game, kept: kept),
                ] else if (failed != null)
                  // Not kept and IGDB not reachable: why, and a way to try
                  // again, instead of its shape for ever.
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      child: _IgdbTrouble(
                        error: failed,
                        igdbId: widget.igdbId!,
                      ),
                    ),
                  )
                else if (gone)
                  const GoneNote()
                else
                  const _Skeleton(),
                FichaBar(
                  color: AppColors.vacio,
                  ground: game == null
                      ? null
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            const Starfield(seed: 11),
                            _Ground(game: game),
                          ],
                        ),
                  back: GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: context.l.back,
                    onTap: () => Navigator.maybePop(context),
                  ),
                  title: game?.title,
                  trailing: game == null || !kept
                      ? null
                      : GlassIconButton(
                          icon: Icons.ios_share_rounded,
                          tooltip: context.l.shareCard,
                          onTap: () => _shareGame(context, ref, game),
                        ),
                  thumb: game == null
                      ? null
                      : GameCover(game: game, width: 28, dimAbandoned: false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The page's shape while the world comes from the phone: the cover in
/// the middle, its title, the status chips, then what it's about.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      MediaQuery.paddingOf(context).top + 72,
      AppSpacing.page,
      0,
    ),
    // Cut at the screen's foot, never overflowing it on a short one.
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        children: [
          LoadingBlock(
            width: GameDetailScreen.coverWidth(context),
            height: GameDetailScreen.coverWidth(context) / kCoverAspect,
            radius: 16,
          ),
          SizedBox(height: AppSpacing.xl),
          LoadingBlock(width: 220, height: 26),
          SizedBox(height: AppSpacing.sm),
          LoadingBlock(width: 140, height: 14),
          SizedBox(height: AppSpacing.xl),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              LoadingBlock(width: 96, height: 36, radius: 18),
              LoadingBlock(width: 96, height: 36, radius: 18),
              LoadingBlock(width: 96, height: 36, radius: 18),
            ],
          ),
          SizedBox(height: AppSpacing.xl),
          SummarySkeleton(),
        ],
      ),
    ),
  );
}

/// The world as a card to share: its cover, its note and the latest
/// review written of it.
Future<void> _shareGame(BuildContext context, WidgetRef ref, Game game) async {
  final l = context.l;
  final events =
      ref.read(gameEventsProvider(game.id)).value ?? const <GameEvent>[];
  final review = events
      .where((e) => e.isReview && (e.text ?? '').trim().isNotEmpty)
      .lastOrNull;
  await showShareCard(
    context,
    ShareCardData(
      id: game.id,
      ambiente: Ambiente.tsuki,
      title: game.title,
      cover: heroCoverUrl(game.coverUrl) ?? game.coverUrl,
      line: [
        for (final g in game.genres.take(2)) l.genre(g),
        if (game.hours > 0) formatHours(game.hours),
      ].join(' · '),
      status: l.status(game.status),
      statusIcon: game.status.icon,
      statusColor: game.status.color,
      rating: game.rating,
      review: review?.text,
    ),
  );
}

/// Takes the world out of the library, with an undo. A world from IGDB
/// stays in sight, clean, as Buscar shows it (to be kept again from
/// there); one added by hand has nothing to show once out, and the page
/// goes.
Future<void> _removeGame(BuildContext context, WidgetRef ref, Game game) async {
  final actions = ref.read(libraryActionsProvider);
  final l = context.l;
  // Shown from the page while it's still here: the notice outlives it.
  showGlassSnack(
    context,
    l.removedSnack(game.title),
    icon: Icons.remove_circle_outline_rounded,
    action: l.undo,
    onAction: () => actions.restore(game),
  );
  await actions.delete(game);
  if (context.mounted && game.igdbId == null) popIfShown(context);
}

class _Body extends ConsumerStatefulWidget {
  const _Body({
    required this.game,
    required this.kept,
    required this.similar,
    this.known,
    this.onPlatform,
  });

  /// What Buscar already knew of it.
  final GameResult? known;

  /// Its platform picked while it's not kept.
  final ValueChanged<String?>? onPlatform;

  final Game game;

  /// In the library. Not yet: what it is, and its states to keep it in;
  /// what only a kept world has unfolds once it's kept.
  final bool kept;
  final bool similar;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  /// Each part as last made, and what it was made from: the same part is
  /// handed back while that is unchanged, so a change to the world (its
  /// status, an hour more) rebuilds only what shows it, not the pictures,
  /// the summary and the covers IGDB sent.
  final _made = <Object, (List<Object?>, Widget)>{};

  Widget _keep(Object part, List<Object?> of, Widget Function() make) {
    // The language too: the phone's can change with the page open.
    final from = [...of, context.l];
    final had = _made[part];
    if (had != null && _same(had.$1, from)) return had.$2;
    // Keyed: what comes in above it moves it down the list without its
    // being made again.
    final made = KeyedSubtree(key: ValueKey(part), child: make());
    _made[part] = (from, made);
    return made;
  }

  static bool _same(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i]) && a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final kept = widget.kept;
    final actions = ref.read(libraryActionsProvider);
    final top = MediaQuery.paddingOf(context).top;
    // What only a kept world has: unfolding when it's kept, folding away
    // if it's retired (what it showed staying while it folds).
    Widget ifKept(Object part, Widget Function() make) => _keep(part, [
      game,
      kept,
    ], () => Unfold(open: kept, child: kept ? make() : null));

    // Not had yet: where to get it is worth showing.
    final shopping = !kept || game.status == GameStatus.pendiente;
    final children = <Widget>[
      // The cover whole and large, at its own shape. Two taps turn it
      // into a scene of the world, and back.
      _keep(#cover, [
        game.id,
        game.coverUrl,
        game.igdbId,
        game.title,
        game.status,
      ], () => _Cover(game: game)),
      const SizedBox(height: AppSpacing.xl),
      _keep(
        #title,
        [game, kept],
        () => _Title(
          game: game,
          kept: kept,
          known: widget.known,
          onPlatform: widget.onPlatform,
        ),
      ),
      // What it is, all together under its name, as a film's.
      _keep(#genres, [game.genres], () => _GenresRow(game: game)),
      const SizedBox(height: AppSpacing.lg),
      _keep(#status, [game, kept], () => _StatusRow(game: game, kept: kept)),
      // The hours and how far along, in sight, with one more hour a tap
      // away. A world still waiting has none to show.
      // It unfolds when the world starts (and folds back if it waits
      // again), not appearing at once.
      _keep(
        #progress,
        [game, kept],
        () => Unfold(
          open:
              kept &&
              (game.status != GameStatus.pendiente ||
                  game.hours > 0 ||
                  game.progress > 0),
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: _ProgressCard(game: game),
          ),
        ),
      ),
      // Back after some days: when it was last, and what they did.
      _keep(#last, [game, kept], () => LastTimeSection(game: game, kept: kept)),
      // Where they are in it: each stop reached, or each change of rank,
      // lights a star.
      _keep(#camino, [
        game,
        kept,
      ], () => StandingSection(game: game, kept: kept)),
      // Its achievements, if they're known.
      _keep(#logros, [game, kept], () => LogrosSection(game: game, kept: kept)),
      // Its collectibles, its bosses and its endings, if they're known.
      _keep(#hallazgos, [
        game,
        kept,
      ], () => HallazgosSection(game: game, kept: kept)),
      // Lighting it while it's lived: the time goes to its hours.
      _keep(
        #session,
        [game, kept],
        () => Unfold(
          open: kept && game.status == GameStatus.jugando,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: WorldSessionCard(game: game),
          ),
        ),
      ),
      // The note, in sight as a film's: once there's something to rate.
      _keep(
        #rating,
        [game, kept],
        () => Unfold(
          open:
              kept &&
              (game.status != GameStatus.pendiente || game.rating != null),
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: RatingCard(
              label: context.l.movieYourRating,
              rating: game.rating,
              color: AppColors.completo,
              child: RatingStars(
                rating: game.rating,
                size: 26,
                onChanged: (r) => actions.rate(game.id, r),
              ),
            ),
          ),
        ),
      ),
      // What's expected of it, closed until it's finished.
      _keep(
        #capsule,
        [game, kept],
        () => Unfold(
          open:
              kept &&
              (game.capsule != null ||
                  game.status == GameStatus.pendiente ||
                  game.status == GameStatus.jugando),
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: CapsuleCard(
              id: game.id,
              capsule: game.capsule,
              open: game.status.isStar,
              title: game.title,
              ambiente: Ambiente.tsuki,
              now: ref.read(clockProvider),
              onChanged: (c) =>
                  actions.edit(game.id, (g) => g.copyWith(capsule: c)),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      // Finished: its movies and series in sight, right away (and further
      // down otherwise): one folds as the other opens, nothing jumps.
      Unfold(
        key: const ValueKey('bridgeCrossed'),
        open: game.status.isStar,
        child: AdaptationsCard(game: game),
      ),
      if (game.igdbId case final igdbId?)
        _keep(
          #igdb,
          [igdbId, game.hours, game.status.isStar, shopping, game.platform],
          () => _RetryStale(
            igdbId: igdbId,
            child: _FromIgdb(
              igdbId: igdbId,
              hours: game.hours,
              crossed: game.status.isStar,
              shopping: shopping,
              platform: game.platform,
            ),
          ),
        ),
      // The Controller's own words: reviews, then the notes.
      ifKept(#reviews, () => ReviewsCard(game: game)),
      ifKept(
        #notes,
        () => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: _NotesCard(
            game: game,
            // On the world as it's saved when it's written, never on the
            // copy this page last drew: a status changed meanwhile stays.
            onSave: (notes) => actions.edit(
              game.id,
              (g) => g.copyWith(notes: notes.trim().isEmpty ? null : notes),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      // Then its movies and series, its DLCs and other versions, and
      // similar games.
      Unfold(
        key: const ValueKey('bridge'),
        open: !game.status.isStar,
        child: AdaptationsCard(game: game),
      ),
      if (game.igdbId case final igdbId?)
        _keep(#extras, [igdbId], () => ExtrasCard(igdbId: igdbId)),
      if (game.igdbId case final igdbId?)
        _keep(#saga, [igdbId], () => SagaCard(igdbId: igdbId)),
      if (kept || widget.similar)
        _keep(#similar, [game], () => SimilarCard(game: game)),
      ifKept(
        #keep,
        () => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: KeepRow(id: game.id),
        ),
      ),
      ifKept(
        #info,
        () => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: _InfoCard(game: game),
        ),
      ),
      ifKept(
        #history,
        () => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: HistoryCard(game: game),
        ),
      ),
      // Where what it is comes from.
      if (game.igdbId != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(
            context.l.igdbCredit,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ),
    ];
    return AheadOfScroll(
      builder: (context, ahead) => ListView(
        scrollCacheExtent: ahead,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          top + 72,
          AppSpacing.page,
          MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
        ),
        children: children,
      ),
    );
  }
}

/// The cover whole and large, at its own shape. Two taps turn it into a
/// scene of the world, and back. It follows only IGDB's first scene: the
/// rest of what IGDB sends doesn't redraw it.
class _Cover extends ConsumerWidget {
  const _Cover({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shot = switch (game.igdbId) {
      final id? => ref.watch(
        gameDetailsProvider(id).select((d) => d.value?.screenshots.firstOrNull),
      ),
      null => null,
    };
    final width = GameDetailScreen.coverWidth(context);
    final tone = CoverTone.of(context, gameHue(game));
    return Center(
      child: ShrinkAway(
        child: PeekArt(
          still: shot == null
              ? null
              : (px) => GameResult.screenshotUrl(
                  shot,
                  size: px > 1280 ? 't_1080p' : 't_720p',
                ),
          glow: tone,
          child: Hero(
            tag: 'cover-${game.id}',
            flightShuttleBuilder: flyFromBelow,
            child: HeroArt(
              url: heroCoverUrl(game.coverUrl),
              thumb: sizedCoverUrl(game.coverUrl, 100),
              width: width,
              aspect: kCoverAspect,
              glow: tone.withValues(alpha: 0.4),
              fallback: GameCover(game: game, width: width, glow: true),
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends ConsumerWidget {
  const _Title({
    required this.game,
    required this.kept,
    this.known,
    this.onPlatform,
  });
  final Game game;
  final bool kept;
  final GameResult? known;

  /// Not kept: where its platform picked goes until it is.
  final ValueChanged<String?>? onPlatform;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Text(
          game.title,
          textAlign: TextAlign.center,
          style: AppFonts.display(size: AppFontSize.headline + 2),
        ),
        if (game.igdbId != null) ...[
          const SizedBox(height: AppSpacing.xs),
          ReleaseInfo(
            igdbId: game.igdbId!,
            known: known?.id == game.igdbId ? known : null,
            mine: game.platform,
            // Its platform, picked by a tap on it: the Controller's own.
            onPick: (p) {
              if (!kept) return onPlatform?.call(p);
              HapticFeedback.selectionClick();
              ref
                  .read(libraryActionsProvider)
                  .edit(game.id, (g) => g.copyWith(platform: p));
            },
          ),
        ],
        // Its status in words, once it has one (kept): unfolding then.
        Unfold(
          open: kept,
          child: kept
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: AnimatedSwitcher(
                    transitionBuilder: SettledFade.switching,
                    duration: AppMotion.normal,
                    switchInCurve: AppMotion.enter,
                    switchOutCurve: AppMotion.exit,
                    child: Text(
                      context.l.statusLore(game.status),
                      key: ValueKey(game.status),
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(
                        color: game.status.color,
                        weight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                )
              : null,
        ),
        // Bought: said under its status, as the status button used to.
        if (game.owned) ...[
          const SizedBox(height: AppSpacing.sm),
          const _Owned(),
        ],
      ],
    );
  }
}

/// "Comprado", small: the world is the Controller's own.
class _Owned extends StatelessWidget {
  const _Owned();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      color: AppColors.comprado.withValues(alpha: 0.14),
      border: Border.all(color: AppColors.comprado.withValues(alpha: 0.5)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.shopping_bag_rounded,
          size: 14,
          color: AppColors.comprado,
        ),
        const SizedBox(width: 5),
        Text(
          context.l.ownedOn,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            weight: FontWeight.w600,
            color: AppColors.comprado,
          ),
        ),
      ],
    ),
  );
}

/// The status as the big button (tap to change it), and beside it a square
/// one with everything else: a Bóveda, its platform, retiring it.
/// Its status, as a film's in Sunny: each state side by side in one glass
/// bar, the chosen one lit in its own color; a tap changes it, and the lit
/// one tapped again opens the rest (hours, progress, bought, a review).
class _StatusRow extends ConsumerWidget {
  const _StatusRow({required this.game, required this.kept});
  final Game game;

  /// Not kept yet: none lit, and choosing one keeps it in that state.
  final bool kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Dropping is only for a world already kept: its place opens then.
    final choices = [
      for (final s in kStatusOrder)
        if (kept || s != GameStatus.abandonado) s,
    ];
    return StatusBar(
      options: [
        for (final s in choices)
          (icon: s.icon, label: l.status(s), color: s.color),
      ],
      selected: kept ? choices.indexOf(game.status) : null,
      onPick: (i) {
        final s = choices[i];
        final actions = ref.read(libraryActionsProvider);
        if (kept) {
          actions.setStatusOf(game.id, s);
          return;
        }
        // Kept: this same page becomes its full ficha, which says so (its
        // light, its state in words, what a kept world has unfolding): no
        // notice over its top as well.
        actions.keep(game, s);
      },
      // The lit one again: its hours, progress, whether it's bought, and
      // a review.
      onAgain: kept ? () => showStatusSheet(context, ref, game) : null,
      // Under it, out of its section (with a way back).
      onRemove: kept ? () => _removeGame(context, ref, game) : null,
      removeLabel: l.retireFrom(l.statusPlural(game.status)),
    );
  }
}

/// What IGDB knows that the library doesn't keep: trailers and pictures,
/// and the summary in the app's language. Nothing while it loads, or for a
/// world added by hand.
/// A failure is remembered while the app is open: one left from an earlier
/// visit (offline then, say) is tried again as the page opens, not shown
/// again as if for good.
class _RetryStale extends ConsumerStatefulWidget {
  const _RetryStale({required this.igdbId, required this.child});

  final int igdbId;
  final Widget child;

  @override
  ConsumerState<_RetryStale> createState() => _RetryStaleState();
}

class _RetryStaleState extends ConsumerState<_RetryStale> {
  @override
  void initState() {
    super.initState();
    final details = gameDetailsProvider(widget.igdbId);
    if (ref.read(details).hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(details);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// IGDB couldn't be reached for a world: why, and a way to try again; by
/// itself too, once the app comes back with internet.
class _IgdbTrouble extends ConsumerWidget {
  const _IgdbTrouble({required this.error, required this.igdbId});

  final Object error;
  final int igdbId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SearchTroubleNotice(
    error: error,
    onRetry: () => ref.invalidate(gameDetailsProvider(igdbId)),
    accent: AppColors.seron,
    unreachable: context.l.searchUnreachable,
    notConnectedBody: context.l.searchNotConnectedBody,
  );
}

class _FromIgdb extends ConsumerWidget {
  const _FromIgdb({
    required this.igdbId,
    required this.hours,
    this.crossed = false,
    this.shopping = false,
    this.platform,
  });
  final int igdbId;

  /// Not had yet: its stores are shown.
  final bool shopping;

  /// The Controller's platform for it: its stores come first.
  final String? platform;

  /// Crossed already: nothing left to spoil.
  final bool crossed;

  /// The Controller's hours, to set against how long it takes.
  final double hours;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(gameDetailsProvider(igdbId));
    final d = async.value;
    if (d == null) {
      // On its way: its shape. Failed: why, and a way to try again (by
      // itself too, once the app comes back with internet).
      if (async.isLoading) {
        return const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.md),
          child: SummarySkeleton(),
        );
      }
      if (async.error case final e?) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: _IgdbTrouble(error: e, igdbId: igdbId),
        );
      }
      return const SizedBox.shrink();
    }
    final l = context.l;
    final app = Localizations.localeOf(context).languageCode;
    // Under a text: that it was translated, or that it's only in English.
    String? note(String? lang) => lang == null || lang == app
        ? (lang != null && lang != 'en' ? l.summaryTranslated : null)
        : (lang == 'en' ? l.summaryOnlyEnglish : null);
    final summary = d.summary?.trim();
    final story = d.storyline?.trim();
    final guard = ref.watch(spoilerGuardProvider) && !crossed;
    String? veil(String? text) =>
        guard && Spoilers.summaryTells(text) ? l.spoilerEnding : null;
    const skeleton = Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.md),
      child: SummarySkeleton(),
    );
    final pictures = d.videos.isNotEmpty || d.screenshots.isNotEmpty;
    // It waits out the page's opening, then fades in where it goes: the
    // pictures on one frame, the words on the next (one fade each, not
    // one per card).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pictures)
          AfterArrival(
            placeholder: const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.lg),
              child: MediaCarouselSkeleton(),
            ),
            child: Arrive(
              play: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Toned(
                  AppColors.seron,
                  builder: (context, tone) => MediaCarousel(
                    accent: tone,
                    videos: d.videos,
                    images: [
                      for (final id in d.screenshots)
                        (
                          thumb: GameResult.screenshotUrl(id, size: 't_720p'),
                          full: GameResult.screenshotUrl(id, size: 't_1080p'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        AfterArrival(
          placeholder: skeleton,
          child: Arrive(
            play: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (summary != null && summary.isNotEmpty) ...[
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.summaryTitle.toUpperCase(),
                          style: AppFonts.label(),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Toned(
                          AppColors.seron,
                          builder: (context, tone) => SummaryText(
                            summary,
                            note: note(d.summaryLang),
                            accent: tone,
                            veil: veil(summary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (d.developers.isNotEmpty || d.publishers.isNotEmpty) ...[
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (d.developers.isNotEmpty)
                          _CompanyRow(
                            icon: Icons.handyman_rounded,
                            label: l.developers(d.developers.length),
                            names: d.developers,
                            ids: d.companyIds,
                          ),
                        if (d.developers.isNotEmpty && d.publishers.isNotEmpty)
                          const Divider(
                            height: AppSpacing.xl,
                            color: Color(0x1ABFD6FF),
                          ),
                        if (d.publishers.isNotEmpty)
                          _CompanyRow(
                            icon: Icons.storefront_rounded,
                            label: l.publishers(d.publishers.length),
                            names: d.publishers,
                            ids: d.companyIds,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                // The story it tells: the summary says what the game is.
                if (story != null && story.isNotEmpty) ...[
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_stories_rounded,
                              size: 15,
                              color: AppColors.astral,
                            ),
                            const SizedBox(width: AppSpacing.xs + 2),
                            Text(
                              l.storyTitle.toUpperCase(),
                              style: AppFonts.label(),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SummaryText(
                          story,
                          note: note(d.storylineLang),
                          accent: AppColors.astral,
                          veil: veil(story),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (d.onlineOnly || d.timeToBeat != null)
                  _Durations(details: d, hours: hours),
                if (shopping && d.stores.isNotEmpty) ...[
                  StoresCard(stores: d.stores, platform: platform),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// How long it takes: the main story, story and side content, and 100 %,
/// from IGDB players. A game only played online has no story to finish,
/// so it says that instead.
class _Durations extends StatelessWidget {
  const _Durations({required this.details, required this.hours});
  final GameResult details;
  final double hours;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = details.timeToBeat;
    final modes = [for (final m in details.modes) ?_modeName(l, m)].join(' · ');
    final caption = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaFaint,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.durationTitle.toUpperCase(), style: AppFonts.label()),
            const SizedBox(height: AppSpacing.md),
            if (details.onlineOnly)
              Row(
                children: [
                  Icon(
                    Icons.wifi_rounded,
                    size: 26,
                    color: CoverTone.of(context, AppColors.seron),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.onlineOnlyTitle,
                          style: AppFonts.ui(
                            size: AppFontSize.title,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l.onlineOnlyBody,
                          style: AppFonts.ui(
                            color: AppColors.lunaDim,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else if (t != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DurationTile(
                    icon: Icons.flag_rounded,
                    color: CoverTone.of(context, AppColors.seron),
                    hours: t.main,
                    label: l.durationMain,
                  ),
                  _DurationTile(
                    icon: Icons.explore_rounded,
                    color: AppColors.astral,
                    hours: t.extras,
                    label: l.durationExtras,
                  ),
                  _DurationTile(
                    icon: Icons.star_rounded,
                    color: AppColors.completo,
                    hours: t.complete,
                    label: l.durationComplete,
                  ),
                ],
              ),
              if (hours > 0 && t.main != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l.durationYours(formatHours(hours), formatHours(t.main!)),
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ],
            ],
            if (modes.isNotEmpty || (t != null && t.count > 0)) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  if (modes.isNotEmpty) ...[
                    const Icon(
                      Icons.sports_esports_rounded,
                      size: 14,
                      color: AppColors.lunaFaint,
                    ),
                    const SizedBox(width: 6),
                    Flexible(child: Text(modes, style: caption)),
                  ],
                  if (modes.isNotEmpty &&
                      t != null &&
                      t.count > 0 &&
                      !details.onlineOnly)
                    Text('  ·  ', style: caption),
                  if (t != null && t.count > 0 && !details.onlineOnly)
                    Flexible(
                      child: Text(l.durationCount(t.count), style: caption),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String? _modeName(AppLocalizations l, String m) => switch (m) {
    'single' => l.modeSingle,
    'multi' => l.modeMulti,
    'coop' => l.modeCoop,
    'split' => l.modeSplit,
    'mmo' => l.modeMmo,
    'royale' => l.modeRoyale,
    _ => null,
  };
}

class _DurationTile extends StatelessWidget {
  const _DurationTile({
    required this.icon,
    required this.color,
    required this.hours,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final double? hours;
  final String label;

  @override
  Widget build(BuildContext context) {
    final value = hours == null ? '—' : '~${formatHours(hours!)}';
    return Expanded(
      child: Semantics(
        label: '$label: $value',
        child: ExcludeSemantics(
          child: Column(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: AppSpacing.xs),
              Text(value, style: AppFonts.display(size: AppFontSize.titleLg)),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaDim,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "DESARROLLADORA" over its names, with an icon.
///
/// A name IGDB knows the company of opens its page of worlds.
class _CompanyRow extends StatelessWidget {
  const _CompanyRow({
    required this.icon,
    required this.label,
    required this.names,
    this.ids = const {},
  });
  final IconData icon;
  final String label;
  final List<String> names;
  final Map<String, int> ids;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.ui(
      size: AppFontSize.bodyLg,
      weight: FontWeight.w500,
    );
    return Semantics(
      label: '$label: ${names.join(', ')}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              icon,
              size: 20,
              color: CoverTone.of(context, AppColors.seron),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(label.toUpperCase(), style: AppFonts.label()),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final name in names)
                      if (ids[name] case final id?)
                        Semantics(
                          button: true,
                          label: name,
                          excludeSemantics: true,
                          child: Pressable(
                            radius: 8,
                            onTap: () =>
                                context.push('/estudio/$id', extra: name),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(child: Text(name, style: style)),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: CoverTone.of(context, AppColors.seron),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Text(name, style: style),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The world's genres, right under its name: each with its icon, in the
/// color of its constellation. As
/// IGDB has them: they're not the Controller's to change.
class _GenresRow extends StatelessWidget {
  const _GenresRow({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    if (game.genres.isEmpty) return const SizedBox.shrink();
    final l = context.l;
    return Semantics(
      label: '${l.fieldGenres}: ${game.genres.map(l.genre).join(', ')}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [
              for (final g in game.genres)
                GenreChip(
                  genre: g,
                  label: l.genre(g),
                  color: constellationHue(g),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends ConsumerWidget {
  const _InfoCard({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EditRow(
            label: context.l.fieldPlatform.toUpperCase(),
            onEdit: () => editGamePlatform(context, ref, game),
            child: Text(
              game.platform == null
                  ? context.l.notChosen
                  : context.l.platform(game.platform!),
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: game.platform == null
                    ? AppColors.lunaFaint
                    : AppColors.luna,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where a game is played, picked from a list.
Future<void> editGamePlatform(
  BuildContext context,
  WidgetRef ref,
  Game game,
) async {
  final picked = await _pick(
    context,
    context.l.fieldPlatform,
    // A world saved before a platform split keeps its old name on the list.
    {...Catalog.platforms, ?game.platform}.toList(),
    {?game.platform},
    context.l.platform,
    multi: false,
  );
  if (picked != null) {
    await ref
        .read(libraryActionsProvider)
        .edit(game.id, (g) => g.copyWith(platform: picked.firstOrNull));
  }
}

class _EditRow extends StatelessWidget {
  const _EditRow({
    required this.label,
    required this.child,
    required this.onEdit,
  });
  final String label;
  final Widget child;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      radius: 12,
      onTap: onEdit,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppFonts.label()),
                const SizedBox(height: AppSpacing.sm),
                child,
              ],
            ),
          ),
          const Icon(Icons.edit_rounded, size: 16, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Picks one ([multi] false) or several options in a glass sheet. Returns
/// null if dismissed.
Future<Set<String>?> _pick(
  BuildContext context,
  String title,
  List<String> options,
  Set<String> initial,
  String Function(String) display, {
  required bool multi,
}) {
  return showGlassSheet<Set<String>>(
    context,
    builder: (context) {
      final chosen = {...initial};
      return StatefulBuilder(
        builder: (context, setState) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AppFonts.ui(
                  size: AppFontSize.titleLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final o in options)
                    GlassChip(
                      label: display(o),
                      color: multi ? AppColors.astral : AppColors.seron,
                      selected: chosen.contains(o),
                      onTap: () {
                        if (!multi) {
                          Navigator.pop(
                            context,
                            chosen.contains(o) ? <String>{} : {o},
                          );
                          return;
                        }
                        setState(
                          () => chosen.contains(o)
                              ? chosen.remove(o)
                              : chosen.add(o),
                        );
                      },
                    ),
                ],
              ),
              if (multi) ...[
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: SeronButton(
                    label: context.l.done,
                    onPressed: () => Navigator.pop(context, chosen),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _NotesCard extends StatefulWidget {
  const _NotesCard({required this.game, required this.onSave});
  final Game game;
  final Future<void> Function(String notes) onSave;

  @override
  State<_NotesCard> createState() => _NotesCardState();
}

/// The notes save themselves: a moment after the last key, when the app
/// goes to the background (Android may close it there), and when the page
/// closes. A small "Guardado" says it's kept. Notes that change elsewhere
/// (the cloud, another phone) show here while nobody is typing.
class _NotesCardState extends State<_NotesCard> {
  late final _controller = TextEditingController(text: widget.game.notes ?? '');
  final _focus = FocusNode();
  final _saved = ValueNotifier(false);
  Timer? _debounce;
  Timer? _fade;
  late final _life = AppLifecycleListener(onInactive: _flush, onHide: _flush);

  /// What was last written, saved or on its way.
  late String _written;

  @override
  void initState() {
    super.initState();
    _written = _controller.text;
    _life;
  }

  @override
  void didUpdateWidget(_NotesCard old) {
    super.didUpdateWidget(old);
    final now = widget.game.notes ?? '';
    if (!_focus.hasFocus &&
        _debounce == null &&
        now != (old.game.notes ?? '') &&
        now != _controller.text) {
      _controller.text = now;
      _written = now;
    }
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), _flush);
  }

  void _flush() {
    _debounce?.cancel();
    _debounce = null;
    final text = _controller.text;
    if (text == _written) return;
    _written = text;
    widget.onSave(text).then((_) {
      if (!mounted) return;
      _saved.value = true;
      _fade?.cancel();
      _fade = Timer(const Duration(milliseconds: 1600), () {
        if (mounted) _saved.value = false;
      });
    }).ignore();
  }

  @override
  void dispose() {
    if (_controller.text != _written) widget.onSave(_controller.text).ignore();
    _debounce?.cancel();
    _fade?.cancel();
    _life.dispose();
    _focus.dispose();
    _saved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l.notesLabel.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _saved,
                builder: (context, saved, _) => AnimatedOpacity(
                  opacity: saved ? 1 : 0,
                  duration: AppMotion.fast,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color: AppColors.terminado,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.l.notesSaved,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.terminado,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _controller,
            focusNode: _focus,
            hint: context.l.notesHint,
            maxLines: null,
            onChanged: _changed,
          ),
        ],
      ),
    );
  }
}

/// The hours and the progress, large: the hours count up as they grow,
/// the bar fills, and "+1 h" adds one without opening anything (with a
/// "−" beside it from then on, to take back one too many). The rest of the
/// card opens the status sheet, where both are set exactly.
class _ProgressCard extends ConsumerStatefulWidget {
  const _ProgressCard({required this.game});
  final Game game;

  @override
  ConsumerState<_ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends ConsumerState<_ProgressCard> {
  /// Hours added from here since the page opened: what "−" takes back.
  var _added = 0;

  void _step(int by) {
    HapticFeedback.lightImpact();
    setState(() => _added += by);
    // On the world as it's saved now: two fast taps make two.
    ref
        .read(libraryActionsProvider)
        .edit(
          widget.game.id,
          (g) => g.copyWith(hours: (g.hours + by).clamp(0, 99999).toDouble()),
        );
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final l = context.l;
    final color = game.status.color;
    final star = game.status.isStar;
    final progress = game.progress.clamp(0, 100);
    // No progress given: the hours against how long its story takes,
    // when IGDB knows, said as about that much. A finished one has no way
    // left to go: its ring is whole, whatever it was left at.
    // One with no end has nothing to be far along of: only its hours.
    final endless = progress == 0 && !star && standingOf(ref, game).endless;
    final main = switch (game.igdbId) {
      final id? when progress == 0 && !star && !endless => ref.watch(
        gameDetailsProvider(id).select((d) => d.value?.timeToBeat?.main),
      ),
      _ => null,
    };
    final about = main == null ? null : (game.hours / main).clamp(0.0, 1.0);
    final ring = star ? 1.0 : about ?? progress / 100;
    // "About" only once there's something to be about: none yet, 0 %.
    final percent = about == null
        ? formatPercent(progress)
        : game.hours == 0
        ? formatPercent(0)
        : '~${formatPercent((about * 100).round())}';
    final number = AppFonts.ui(
      size: AppFontSize.caption,
      weight: FontWeight.w700,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final said = star
        ? l.status(game.status)
        : endless
        ? null
        : about == null
        ? '${l.progressLabel}: $percent'
        : l.progressAbout(formatHours(main!));
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => showStatusSheet(context, ref, game),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: [
                '${l.hoursLabel}: ${formatHours(game.hours)}',
                ?said,
              ].join(', '),
              hint: l.progressCardHint,
              excludeSemantics: true,
              child: Row(
                children: [
                  AnimatedSize(
                    duration: AppMotion.normal,
                    curve: AppMotion.move,
                    child: endless
                        ? const SizedBox(width: AppSpacing.sm)
                        : Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.lg,
                            ),
                            child: ProgressRing(
                              value: ring,
                              color: color,
                              child: star
                                  ? Icon(
                                      game.status.icon,
                                      size: 24,
                                      color: color,
                                    )
                                  : Text(percent, style: number),
                            ),
                          ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(end: game.hours),
                          duration: AppMotion.slow,
                          curve: AppMotion.enter,
                          builder: (context, h, _) => Text(
                            formatHours(
                              // Counting up in tenths, then the true value.
                              (h - game.hours).abs() < 0.05
                                  ? game.hours
                                  : (h * 10).round() / 10,
                            ),
                            style: AppFonts.display(size: AppFontSize.headline)
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        // The pencil: both are changed by a tap here.
                        Text.rich(
                          TextSpan(
                            text:
                                (star || endless
                                        ? l.hoursLabel
                                        : main == null
                                        ? '${l.hoursLabel} · ${l.progressLabel}'
                                        : l.progressAbout(formatHours(main)))
                                    .toUpperCase(),
                            children: const [
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: EdgeInsets.only(left: AppSpacing.xs),
                                  child: Icon(
                                    Icons.edit_rounded,
                                    size: 13,
                                    color: AppColors.lunaFaint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          style: AppFonts.label(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // One back: there once one is added, making its room.
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            child: _added > 0 && game.hours > 0
                ? IconButton(
                    tooltip: l.takeOneHour,
                    onPressed: () => _step(-1),
                    icon: const Icon(
                      Icons.remove_rounded,
                      color: AppColors.lunaDim,
                    ),
                  )
                : const SizedBox(width: AppSpacing.md),
          ),
          _AddHour(color: color, onTap: () => _step(1)),
        ],
      ),
    );
  }
}

/// "+1 h": one more hour.
class _AddHour extends StatelessWidget {
  const _AddHour({required this.color, required this.onTap});
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.l.addOneHour,
      child: Pressable(
        radius: 16,
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 20, color: color),
              Text(
                formatHours(1),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
