import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/spoilers.dart';
import '../../../domain/catalog/catalog.dart';
import '../../../domain/entities/boveda.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/spoiler_providers.dart';
import '../../state/boveda_providers.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../boveda/boveda_sheet.dart';
import '../../widgets/baked_backdrop.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/media_carousel.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../library/status_sheet.dart';
import 'game_journal.dart';
import 'game_related.dart';
import '../bridge/bridge_cards.dart';
import 'game_release.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/pressable.dart';
import '../../widgets/hero_flight.dart';
import '../../widgets/arrive.dart';
import '../../widgets/peek_art.dart';

/// One world, up close: its status, hours, progress, rating and notes.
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
            fadeFrom: 0.35,
            decodeWidth: math.min(px, 1920),
          ),
        ),
      ),
    );
  }
}

class GameDetailScreen extends ConsumerWidget {
  const GameDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(gameProvider(id));
    // Until the phone answers for this one world, the library already in
    // memory has it: the page is whole from its first frame, no loading
    // shape flashing before it.
    final known = async.hasValue
        ? (game: async.value)
        : ref.watch(
            gamesProvider.select(
              (all) => all.hasValue
                  ? (game: all.value!.where((g) => g.id == id).firstOrNull)
                  : null,
            ),
          );
    final game = known?.game;
    return Scaffold(
      backgroundColor: AppColors.vacio,
      // Two taps on the cover hide it for the scene behind the page.
      body: PeekScope(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Starfield(seed: 11),
            if (game != null) ...[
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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          gameHue(game).withValues(alpha: 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _Body(game: game),
            ] else if (known == null)
              const _Skeleton(),
            Positioned(
              top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
              left: AppSpacing.page,
              right: AppSpacing.page,
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: context.l.back,
                    onTap: () => Navigator.maybePop(context),
                  ),
                ],
              ),
            ),
          ],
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
    child: const Column(
      children: [
        LoadingBlock(width: 220, height: 220 / kCoverAspect, radius: 16),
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
  );
}

/// Takes the world out of the library, with an undo.
Future<void> _removeGame(BuildContext context, WidgetRef ref, Game game) async {
  final ok = await showGlassConfirm(
    context,
    title: context.l.removeTitle(game.title),
    message: context.l.removeBody,
    confirm: context.l.remove,
    confirmColor: const Color(0xFFFF8A9A),
  );
  if (!ok || !context.mounted) return;
  final actions = ref.read(libraryActionsProvider);
  await actions.delete(game);
  if (!context.mounted) return;
  Navigator.pop(context);
  showGlassSnack(
    context,
    context.l.removedSnack(game.title),
    action: context.l.undo,
    onAction: () => actions.restore(game),
  );
}

class _Body extends ConsumerWidget {
  const _Body({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(libraryActionsProvider);
    final top = MediaQuery.paddingOf(context).top;

    final children = <Widget>[
      // The cover whole and large, at its own shape. Two taps turn it
      // into a scene of the world, and back.
      Center(
        child: PeekArt(
          still: switch (game.igdbId) {
            final id? => switch (ref
                .watch(gameDetailsProvider(id))
                .value
                ?.screenshots
                .firstOrNull) {
              final shot? => (px) => GameResult.screenshotUrl(
                shot,
                size: px > 1280 ? 't_1080p' : 't_720p',
              ),
              null => null,
            },
            null => null,
          },
          glow: gameHue(game),
          child: Hero(
            tag: 'cover-${game.id}',
            flightShuttleBuilder: flyFromBelow,
            child: HeroArt(
              url: heroCoverUrl(game.coverUrl),
              thumb: game.coverUrl,
              width: HeroArt.widthFor(context),
              aspect: kCoverAspect,
              glow: gameHue(game).withValues(alpha: 0.4),
              fallback: GameCover(game: game, width: HeroArt.widthFor(context)),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      _Title(game: game),
      const SizedBox(height: AppSpacing.xl),
      _StatusRow(game: game),
      // The hours and how far along, in sight, with one more hour a tap
      // away. A world still waiting has none to show.
      if (game.status != GameStatus.pendiente) ...[
        const SizedBox(height: AppSpacing.md),
        _ProgressCard(game: game),
      ],
      const SizedBox(height: AppSpacing.md),
      // Finished: its movies and series in sight, right away. The same
      // key wherever it stands, so it moves without asking again.
      if (game.status.isStar)
        AdaptationsCard(key: const ValueKey('bridge'), game: game),
      _GenresRow(game: game),
      const SizedBox(height: AppSpacing.md),
      if (game.igdbId != null)
        _RetryStale(
          igdbId: game.igdbId!,
          child: _FromIgdb(
            igdbId: game.igdbId!,
            hours: game.hours,
            crossed: game.status.isStar,
          ),
        ),
      // The Controller's own words: reviews, then the notes.
      ReviewsCard(game: game),
      const SizedBox(height: AppSpacing.md),
      _NotesCard(
        game: game,
        // On the world as it's saved when it's written, never on the copy
        // this page last drew: a status changed meanwhile stays.
        onSave: (notes) => actions.edit(
          game.id,
          (g) => g.copyWith(notes: notes.trim().isEmpty ? null : notes),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      // Then its movies and series, its DLCs and other versions, and
      // similar games.
      if (!game.status.isStar)
        AdaptationsCard(key: const ValueKey('bridge'), game: game),
      if (game.igdbId != null) ExtrasCard(igdbId: game.igdbId!),
      SimilarCard(game: game),
      const SizedBox(height: AppSpacing.md),
      _KeepRow(game: game),
      const SizedBox(height: AppSpacing.md),
      _InfoCard(game: game),
      const SizedBox(height: AppSpacing.md),
      HistoryCard(game: game),
      const SizedBox(height: AppSpacing.lg),
      _Dates(game: game),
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

class _Title extends ConsumerWidget {
  const _Title({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Pressable(
          radius: 12,
          onTap: () => _rename(context, ref, game),
          child: Text(
            game.title,
            textAlign: TextAlign.center,
            style: AppFonts.display(size: AppFontSize.headline + 2),
          ),
        ),
        if (game.igdbId != null) ...[
          const SizedBox(height: AppSpacing.xs),
          ReleaseInfo(igdbId: game.igdbId!),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l.statusLore(game.status),
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            color: game.status.color,
            weight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

Future<void> _rename(BuildContext context, WidgetRef ref, Game game) async {
  final controller = TextEditingController(text: game.title);
  final name = await showGlassSheet<String>(
    context,
    builder: (context) => Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l.rename,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassTextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: SeronButton(
              label: context.l.save,
              onPressed: () => Navigator.pop(context, controller.text),
            ),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  if (name != null && name.trim().isNotEmpty && name.trim() != game.title) {
    await ref
        .read(libraryActionsProvider)
        .edit(game.id, (g) => g.copyWith(title: name.trim()));
  }
}

/// The status as the big button (tap to change it), and beside it a square
/// one with everything else: retire, edit, keep it in a Bóveda.
class _StatusRow extends ConsumerWidget {
  const _StatusRow({required this.game});
  final Game game;

  static const _height = 58.0;
  static const _radius = 18.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = game.status.color;
    final ink = _inkOn(color);
    // Hours and progress have their own card under it; a world waiting
    // shows them here if it has any.
    final played =
        game.status == GameStatus.pendiente &&
            (game.hours > 0 || game.progress > 0)
        ? '${formatHours(game.hours)} · ${game.progress} %'
        : null;
    final radius = BorderRadius.circular(_radius);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: [
              '${context.l.fieldStatus}: ${context.l.status(game.status)}',
              ?played,
              if (game.owned) context.l.ownedOn,
            ].join(', '),
            child: DecoratedBox(
              // The status's own light, solid, glowing a little around it.
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(color, Colors.white, 0.18)!, color],
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Pressable(
                  radius: AppRadius.pill,
                  onTap: () => showStatusSheet(context, ref, game),
                  child: SizedBox(
                    height: _height,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(game.status.icon, size: 24, color: ink),
                          const SizedBox(width: AppSpacing.md),
                          Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l.status(game.status),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.ui(
                                    size: AppFontSize.titleLg,
                                    weight: FontWeight.w700,
                                    color: ink,
                                    height: 1.15,
                                  ),
                                ),
                                if (played != null)
                                  Text(
                                    played,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.ui(
                                      size: AppFontSize.caption,
                                      weight: FontWeight.w600,
                                      color: ink.withValues(alpha: 0.75),
                                      height: 1.2,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (game.owned) ...[
                            const SizedBox(width: AppSpacing.md),
                            _OwnedTag(ink: ink),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Tooltip(
          message: context.l.moreOptions,
          child: SizedBox.square(
            dimension: _height,
            child: GlassCard(
              radius: _radius,
              padding: EdgeInsets.zero,
              onTap: () => _showOptions(context, ref, game),
              child: const Center(
                child: Icon(Icons.more_vert_rounded, color: AppColors.luna),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Night ink on a light status, moonlight on a dark one (Abandonado):
  /// whichever reads better.
  static Color _inkOn(Color fill) {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    return contrast(fill, AppColors.vacio) >= contrast(fill, AppColors.luna)
        ? AppColors.vacio
        : AppColors.luna;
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

class _FromIgdb extends ConsumerWidget {
  const _FromIgdb({
    required this.igdbId,
    required this.hours,
    this.crossed = false,
  });
  final int igdbId;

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
          child: SearchTroubleNotice(
            error: e,
            onRetry: () => ref.invalidate(gameDetailsProvider(igdbId)),
            accent: AppColors.seron,
            unreachable: context.l.searchUnreachable,
            notConnectedBody: context.l.searchNotConnectedBody,
          ),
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
                child: MediaCarousel(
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
                        SummaryText(
                          summary,
                          note: note(d.summaryLang),
                          veil: veil(summary),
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
                  const Icon(
                    Icons.wifi_rounded,
                    size: 26,
                    color: AppColors.seron,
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
                    color: AppColors.seron,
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
class _CompanyRow extends StatelessWidget {
  const _CompanyRow({
    required this.icon,
    required this.label,
    required this.names,
  });
  final IconData icon;
  final String label;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: ${names.join(', ')}',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 20, color: AppColors.seron),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label.toUpperCase(), style: AppFonts.label()),
                  const SizedBox(height: 2),
                  Text(
                    names.join(' · '),
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The world's genres, right under its status: each with its icon. Tap
/// to choose them.
class _GenresRow extends ConsumerWidget {
  const _GenresRow({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Semantics(
      button: true,
      label:
          '${l.fieldGenres}: ${game.genres.isEmpty ? l.notChosen : game.genres.map(l.genre).join(', ')}',
      child: Material(
        type: MaterialType.transparency,
        child: Pressable(
          radius: AppRadius.chip,
          onTap: () => _editGenres(context, ref, game),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: ExcludeSemantics(
              child: Wrap(
                spacing: AppSpacing.xs + 2,
                runSpacing: AppSpacing.xs + 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final g in game.genres)
                    GenreChip(genre: g, label: l.genre(g)),
                  _AddGenre(empty: game.genres.isEmpty),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The last pill: "Añadir géneros" when there are none, a pencil otherwise.
class _AddGenre extends StatelessWidget {
  const _AddGenre({required this.empty});
  final bool empty;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: empty ? 12 : 8, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.lunaFaint.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            empty ? Icons.add_rounded : Icons.edit_rounded,
            size: 15,
            color: AppColors.lunaDim,
          ),
          if (empty) ...[
            const SizedBox(width: 6),
            Text(
              context.l.addGenres,
              style: AppFonts.ui(
                size: AppFontSize.caption + 1,
                color: AppColors.lunaDim,
                height: 1.1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Comprado", small, inside the status button.
class _OwnedTag extends StatelessWidget {
  const _OwnedTag({required this.ink});
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: ink.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: ink.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_bag_rounded, size: 13, color: ink),
            const SizedBox(width: 4),
            Text(
              context.l.ownedOn,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w700,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Under the status: which Bóvedas keep this world, and a way to keep it
/// in one more.
class _KeepRow extends ConsumerWidget {
  const _KeepRow({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kept = ref.watch(
      bovedasProvider.select(
        (v) =>
            (v.value ?? const <Boveda>[]).where((b) => b.holds(game.id)).length,
      ),
    );
    return _KeepButton(
      icon: kept > 0 ? Icons.inventory_2_rounded : Icons.inventory_2_outlined,
      label: kept > 0 ? l.inBovedas(kept) : l.bovedaKeep,
      color: AppColors.astral,
      on: kept > 0,
      onTap: () {
        HapticFeedback.selectionClick();
        showBovedaSheet(context, game);
      },
    );
  }
}

class _KeepButton extends StatelessWidget {
  const _KeepButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.on,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GlassCard(
        radius: 16,
        padding: EdgeInsets.zero,
        tint: on ? color : null,
        glow: on ? 0.35 : 0,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? color.withValues(alpha: 0.55) : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: on ? color : AppColors.lunaDim),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    weight: FontWeight.w600,
                    color: on ? AppColors.luna : AppColors.lunaDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ⋮ menu: retire the world, edit it, keep it in a Bóveda.
Future<void> _showOptions(
  BuildContext context,
  WidgetRef ref,
  Game game,
) async {
  HapticFeedback.selectionClick();
  final l = context.l;
  final picked = await showGlassSheet<int>(
    context,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MenuRow(
            icon: Icons.inventory_2_outlined,
            color: AppColors.seron,
            title: l.addToBoveda,
            subtitle: l.addToBovedaHint,
            onTap: () => Navigator.pop(context, 0),
          ),
          _MenuRow(
            icon: Icons.edit_rounded,
            color: AppColors.astral,
            title: l.edit,
            subtitle: l.editHint,
            onTap: () => Navigator.pop(context, 1),
          ),
          _MenuRow(
            icon: Icons.remove_circle_outline_rounded,
            color: const Color(0xFFFF8A9A),
            title: l.retireFrom(l.status(game.status)),
            subtitle: l.retireHint,
            onTap: () => Navigator.pop(context, 2),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  switch (picked) {
    case 0:
      await showBovedaSheet(context, game);
    case 1:
      await _showEdit(context, ref, game);
    case 2:
      await _removeGame(context, ref, game);
  }
}

/// Edit: the name, the platform and the genres, each in its own sheet.
Future<void> _showEdit(BuildContext context, WidgetRef ref, Game game) async {
  final l = context.l;
  final picked = await showGlassSheet<int>(
    context,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              0,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Text(
              l.edit,
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
          ),
          _MenuRow(
            icon: Icons.title_rounded,
            color: AppColors.seron,
            title: l.rename,
            subtitle: game.title,
            onTap: () => Navigator.pop(context, 0),
          ),
          _MenuRow(
            icon: Icons.sports_esports_outlined,
            color: AppColors.seron,
            title: l.fieldPlatform,
            subtitle: game.platform == null
                ? l.notChosen
                : l.platform(game.platform!),
            onTap: () => Navigator.pop(context, 1),
          ),
          _MenuRow(
            icon: Icons.auto_awesome_outlined,
            color: AppColors.astral,
            title: l.fieldGenres,
            subtitle: game.genres.isEmpty
                ? l.notChosen
                : game.genres.map(l.genre).join(', '),
            onTap: () => Navigator.pop(context, 2),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  switch (picked) {
    case 0:
      await _rename(context, ref, game);
    case 1:
      await _editPlatform(context, ref, game);
    case 2:
      await _editGenres(context, ref, game);
  }
}

/// A row in a menu sheet: an icon in a soft circle, a title and a line.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Pressable(
        radius: AppRadius.card - 6,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm + 2),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.14),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppFonts.ui(
                        size: AppFontSize.bodyLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaFaint,
                      ),
                    ),
                  ],
                ),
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
            onEdit: () => _editPlatform(context, ref, game),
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

Future<void> _editPlatform(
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

Future<void> _editGenres(BuildContext context, WidgetRef ref, Game game) async {
  final picked = await _pick(
    context,
    context.l.fieldGenres,
    Catalog.genres,
    game.genres.toSet(),
    context.l.genre,
    multi: true,
  );
  if (picked != null) {
    await ref
        .read(libraryActionsProvider)
        .edit(
          game.id,
          (current) => current.copyWith(
            genres: [
              for (final g in Catalog.genres)
                if (picked.contains(g)) g,
            ],
          ),
        );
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
/// the bar fills, and "+1 h" adds one without opening anything. The rest
/// of the card opens the status sheet, where both are set exactly.
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final color = game.status.color;
    final progress = game.progress.clamp(0, 100);
    return Semantics(
      button: true,
      label:
          '${l.hoursLabel}: ${formatHours(game.hours)}, '
          '${l.progressLabel}: $progress %',
      hint: l.progressCardHint,
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
        ),
        onTap: () => showStatusSheet(context, ref, game),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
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
                        const Spacer(),
                        Text(
                          '$progress %',
                          style:
                              AppFonts.ui(
                                size: AppFontSize.bodyLg,
                                weight: FontWeight.w700,
                                color: color,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: progress / 100),
                      duration: AppMotion.slow,
                      curve: AppMotion.enter,
                      builder: (context, v, _) =>
                          GlowProgress(value: v, color: color, height: 5),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      '${l.hoursLabel} · ${l.progressLabel}'.toUpperCase(),
                      style: AppFonts.label(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              _AddHour(id: game.id, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// "+1 h": one more hour, on the world as it's saved now (two fast taps
/// make two).
class _AddHour extends ConsumerWidget {
  const _AddHour({required this.id, required this.color});
  final String id;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Tooltip(
      message: context.l.addOneHour,
      child: Pressable(
        radius: 16,
        onTap: () {
          HapticFeedback.lightImpact();
          ref
              .read(libraryActionsProvider)
              .edit(
                id,
                (g) =>
                    g.copyWith(hours: (g.hours + 1).clamp(0, 99999).toDouble()),
              );
        },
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

class _Dates extends StatelessWidget {
  const _Dates({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final lines = [
      context.l.arrivedOn(formatDate(game.addedAt)),
      if (game.finishedAt != null)
        context.l.starSince(formatDate(game.finishedAt!)),
    ];
    return Column(
      children: [
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              l,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ),
      ],
    );
  }
}
