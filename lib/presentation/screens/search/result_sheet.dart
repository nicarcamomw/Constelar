import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'search_screen.dart';
import '../../../l10n/l10n.dart';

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

/// From the IGDB page to the world's own page, now that it's kept.
void _toLibraryPage(BuildContext context, String id) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    router.pushReplacement('/juego/$id');
  } else {
    Navigator.of(context).pop();
  }
}

/// What the IGDB page is opened with.
typedef ResultPageArgs = ({GameResult result, bool similar});

/// A game from IGDB, up close, with the buttons to bring it home.
class ResultSheet extends ConsumerStatefulWidget {
  const ResultSheet({
    super.key,
    required this.result,
    this.similar = true,
    this.page = false,
  });
  final GameResult result;
  final bool similar;

  /// On a page of its own (the big cover is above it): no small cover, and
  /// what it opens replaces the page instead of closing a sheet.
  final bool page;

  @override
  ConsumerState<ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends ConsumerState<ResultSheet> {
  late String? _platform = widget.result.platforms.length == 1
      ? widget.result.platforms.single
      : null;
  bool _expanded = false;

  Future<void> _add(GameStatus status) async {
    final game = await ref
        .read(libraryActionsProvider)
        .addFromResult(widget.result, status: status, platform: _platform);
    if (!mounted) return;
    if (widget.page) {
      // Now it's in the library: its full page takes this one's place.
      _toLibraryPage(context, game.id);
    } else {
      Navigator.pop(context);
    }
    showGlassSnack(
      context,
      game.title,
      detail: context.l.statusLore(status),
      icon: status.icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final details = ref.watch(gameDetailsProvider(r.id)).value;
    final owned = ref.watch(libraryByIgdbProvider)[r.id];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.page) ...[
                ResultCover(result: r, width: 104),
                const SizedBox(width: AppSpacing.lg),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: AppFonts.display(size: AppFontSize.titleLg + 1),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      [
                        if (r.year != null) '${r.year}',
                        ...r.platforms.take(3).map(context.l.platform),
                      ].join(' · '),
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                    if (r.rating != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _RatingBadge(rating: r.rating!),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (r.genres.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs + 2,
              children: [
                for (final g in r.genres)
                  GenreChip(genre: g, label: context.l.genre(g)),
              ],
            ),
          ],
          // The details' summary is in the app's language; the list's, in English.
          if ((details?.summary ?? r.summary) case final summary?) ...[
            const SizedBox(height: AppSpacing.lg),
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: AnimatedSize(
                duration: AppMotion.normal,
                alignment: Alignment.topCenter,
                child: Text(
                  summary,
                  maxLines: _expanded ? null : 3,
                  overflow: _expanded ? null : TextOverflow.ellipsis,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (owned != null) ...[
            GlassCard(
              tint: owned.status.color,
              glow: 0.4,
              onTap: () {
                if (widget.page) {
                  _toLibraryPage(context, owned.id);
                  return;
                }
                Navigator.pop(context);
                context.push('/juego/${owned.id}');
              },
              child: Row(
                children: [
                  Icon(owned.status.icon, color: owned.status.color),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      context.l.alreadyInLibrary(
                        context.l.status(owned.status),
                      ),
                      style: AppFonts.ui(
                        size: AppFontSize.bodyLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.lunaFaint,
                  ),
                ],
              ),
            ),
          ] else ...[
            if (r.platforms.length > 1) ...[
              SectionLabel(context.l.whereDoYouPlay),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final p in r.platforms)
                    GlassChip(
                      label: context.l.platform(p),
                      selected: _platform == p,
                      onTap: () =>
                          setState(() => _platform = _platform == p ? null : p),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
            Center(
              child: SeronButton(
                label: context.l.imPlayingIt,
                icon: Icons.sports_esports_rounded,
                onPressed: () => _add(GameStatus.jugando),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (final s in [
                  GameStatus.pendiente,
                  GameStatus.terminado,
                  GameStatus.completo,
                ]) ...[
                  if (s != GameStatus.pendiente)
                    const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.xs,
                      ),
                      radius: AppRadius.card - 6,
                      onTap: () => _add(s),
                      child: Column(
                        children: [
                          Icon(s.icon, size: 18, color: s.color),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            context.l.status(s),
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (widget.similar) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  final router = GoRouter.of(context);
                  if (!widget.page) Navigator.pop(context);
                  router.push('/madriguera', extra: widget.result);
                },
                icon: const Icon(
                  Icons.hub_rounded,
                  size: 18,
                  color: AppColors.astral,
                ),
                label: Text(
                  context.l.seeSimilar,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ),
            ),
          ],
          if (igdbProxyUrl.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.l.igdbCredit,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.micro,
                color: AppColors.lunaFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) {
    final c = rating >= 85
        ? AppColors.completo
        : (rating >= 70 ? AppColors.terminado : AppColors.lunaDim);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: c.withValues(alpha: 0.12),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 14, color: c),
          const SizedBox(width: 4),
          Text(
            '$rating',
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: c,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            ' / 100',
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ),
    );
  }
}

/// A game from IGDB on a page of its own: its cover whole and large, then
/// everything the sheet had (what it is, where it's out, how to keep it).
class GameResultPage extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    // Opened without what Buscar knew (a link, a restore): ask for it.
    final result = initial ?? ref.watch(gameDetailsProvider(igdbId)).value;
    final top = MediaQuery.paddingOf(context).top;
    final width = HeroArt.widthFor(context);
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 13),
          if (result != null)
            ListView(
              padding: EdgeInsets.only(
                top: top + 72,
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Center(
                  child: HeroArt(
                    url: heroCoverUrl(result.coverUrl()),
                    width: width,
                    aspect: kCoverAspect,
                    glow: AppColors.seron.withValues(alpha: 0.3),
                    fallback: ResultCover(result: result, width: width),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ResultSheet(result: result, similar: similar, page: true),
              ],
            ),
          const TopScrim(),
          Positioned(
            top: top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: context.l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
}
