import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sky/sky_map.dart';
import '../../../domain/sky/sky_theme.dart';
import '../../state/library_providers.dart';
import '../../widgets/sky/moon_phase.dart';
import '../../state/seron_providers.dart';
import '../../state/sky_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/asobi_sky.dart';
import '../../widgets/sky/share_sky.dart';
import '../../widgets/sky/sky_camera.dart';
import '../../widgets/sky/sky_clock.dart';
import '../../widgets/sky/sky_genres.dart';
import '../../widgets/sky/sky_palette.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sky/tsuki_moon.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/rating_icons.dart';

/// El cielo de Asobi: Tsuki in the middle, and around her every world the
/// Controller finished, gathered by genre into constellations. Pinch to
/// zoom, drag to wander, tap a star to visit its world.
class SkyScreen extends ConsumerStatefulWidget {
  const SkyScreen({super.key});

  @override
  ConsumerState<SkyScreen> createState() => _SkyScreenState();
}

class _SkyScreenState extends ConsumerState<SkyScreen>
    with TickerProviderStateMixin {
  late final _camera = SkyCamera(this);
  late final _focus = SkyFocus(this);
  late final SkyClock _clock = SkyClock(this);
  Size? _viewport;
  var _fitted = false;

  @override
  void dispose() {
    _clock.dispose();
    _camera.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The transform that frames everything lit in the viewport, or only
  /// [constellation].
  Matrix4 _framing(SkyMap map, {Constellation? constellation}) {
    final media = MediaQuery.paddingOf(context);
    final near = constellation != null;
    return _camera.framing(
      constellation?.bounds ?? map.bounds,
      // Room at the sides for the constellations' names, and over the one
      // looked at for its own.
      clear: EdgeInsets.fromLTRB(
        near ? 60 : 75,
        media.top + (near ? 140 : 80),
        near ? 60 : 75,
        media.bottom + (near ? 220 : 120),
      ),
      min: 0.22,
      max: near ? 1.6 : 1.2,
    );
  }

  /// How small all of it is once framed.
  double _whole(SkyMap map) => _framing(map).getMaxScaleOnAxis();

  /// Looks at one constellation, or at the whole sky with null.
  void _look(SkyMap map, String? genre) {
    final c = map.constellations.where((c) => c.genre == genre).firstOrNull;
    if (c != null) HapticFeedback.selectionClick();
    setState(() => _focus.look(c?.genre));
    _camera.flyTo(_framing(map, constellation: c));
  }

  void _onTap(TapUpDetails d, SkyMap map) {
    final scale = _camera.zoom;
    final star = map.starAt(d.localPosition, reach: math.max(28, 30 / scale));
    if (star == null) {
      // Among its stars, or on its name: that constellation. Nothing there:
      // back to all of it.
      final c =
          NamesPainter.namedAt(
            map,
            context.l,
            d.localPosition,
            scale: scale,
            whole: _whole(map),
          ) ??
          map.constellationAt(d.localPosition);
      if (c?.genre != _focus.genre) _look(map, c?.genre);
      return;
    }
    showGlassSheet<void>(
      context,
      builder: (_) => SingleChildScrollView(child: _StarSheet(star: star)),
    );
  }

  Widget _card(Constellation c) {
    final lit = [
      for (final s in c.stars)
        if (s.isLit) s.game,
    ];
    final name = context.l.genre(c.genre);
    return SkyGenreCard(
      name: name,
      color: constellationHue(c.genre),
      lights: context.l.starsCount(lit.length),
      hours: lit.fold(0, (n, g) => n + g.hours),
      rating: averageOf(lit.map((g) => g.rating)),
      onClose: () => _look(ref.read(skyMapProvider), null),
      // The library's field looks for genres as they're kept: only where
      // that's the word the Controller reads.
      onLibrary: c.genre == SkyMap.errantes || name != c.genre
          ? null
          : () {
              ref.read(libraryQueryProvider.notifier).showOnly(c.genre);
              context.go('/biblioteca');
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    _clock.attach(context);
    final map = ref.watch(skyMapProvider);
    final loaded = ref.watch(gamesProvider).hasValue;
    final theme = ref.watch(skyThemeProvider);
    final palette = SkyPalette.of(theme);
    final constellations = map.constellations.where((c) => c.lit > 0).length;
    // Gone from the sky meanwhile: all of it.
    final chosen = map.constellations
        .where((c) => c.genre == _focus.genre)
        .firstOrNull;
    if (chosen == null) _focus.look(null);
    final genres = <SkyGenre>[
      for (final c in map.constellations)
        (
          genre: c.genre,
          name: context.l.genre(c.genre),
          color: constellationHue(c.genre),
          count: c.stars.length,
        ),
    ]..sort((a, b) => b.count.compareTo(a.count));

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: LayoutBuilder(
        builder: (context, box) {
          final viewport = box.biggest;
          // Frame the sky once the library is in, and again if the screen changes.
          if (!_fitted || _viewport != viewport) {
            _fitted = loaded;
            _viewport = viewport;
            _camera.viewport = viewport;
            _camera.place(_framing(map, constellation: chosen));
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              const Starfield(seed: 31),
              InteractiveViewer(
                transformationController: _camera.view,
                constrained: false,
                minScale: 0.18,
                maxScale: 3.5,
                boundaryMargin: EdgeInsets.all(viewport.longestSide),
                onInteractionStart: (_) => _camera.stop(),
                child: GestureDetector(
                  // Without the sky in sight, its genres are the way in.
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, map),
                  child: SizedBox.square(
                    dimension: SkyMap.size,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: ConstellationPainter(map, focus: _focus),
                            ),
                          ),
                        ),
                        Positioned(
                          left: SkyMap.center.dx - 220,
                          top: SkyMap.center.dy - 220,
                          // Tonight's real Moon at the sky's middle.
                          child: IgnorePointer(
                            child: SkyDetail(
                              sight: _camera.sight,
                              builder: (detail) => TsukiMoon(
                                size: 200,
                                phase: moonPhase(ref.read(clockProvider)()),
                                south: phoneInTheSouth(),
                                detail: detail,
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: StarsPainter(
                                map,
                                _clock,
                                palette,
                                zoom: () => _camera.zoom,
                                window: () => _camera.window,
                                focus: _focus,
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<SkySight>(
                              valueListenable: _camera.sight,
                              builder: (_, sight, _) => CustomPaint(
                                painter: NamesPainter(
                                  map,
                                  sight,
                                  context.l,
                                  whole: _whole(map),
                                  chosen: chosen?.genre,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Top: back, the title, and the sky to wear.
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
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l.skyOfAsobi,
                            style: AppFonts.display(size: AppFontSize.titleLg),
                          ),
                          Text(
                            '${context.l.starsCount(map.lit)} · ${context.l.constellationsCount(constellations)}',
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!map.isDark) ...[
                      GlassIconButton(
                        icon: Icons.ios_share_rounded,
                        tooltip: context.l.shareSky,
                        onTap: () => showShareSky(context, map),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    GlassIconButton(
                      icon: Icons.palette_outlined,
                      tooltip: context.l.skyThemes,
                      color: palette.accent,
                      onTap: () => showGlassSheet<void>(
                        context,
                        builder: (_) => const _ThemeSheet(),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                child: map.isDark
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                        ),
                        child:
                            GlassCard(
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome_outlined,
                                        color: AppColors.astral,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Text(
                                          context.l.skyDark,
                                          style: AppFonts.ui(
                                            color: AppColors.lunaDim,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  if ((ref.watch(gamesProvider).value ??
                                          const [])
                                      .isEmpty)
                                    SeronButton(
                                      label: context.l.addFirstGame,
                                      icon: Icons.add_rounded,
                                      onPressed: () => context.go('/buscar'),
                                    )
                                  else
                                    SeronButton(
                                      label: context.l.navLibrary,
                                      icon: Icons.auto_stories_rounded,
                                      onPressed: () =>
                                          context.go('/biblioteca'),
                                    ),
                                ],
                              ),
                            ).animate().fadeIn(
                              delay: 300.ms,
                              duration: AppMotion.slow,
                            ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.page,
                            ),
                            child: chosen != null
                                ? _card(chosen)
                                : Row(
                                    children: [
                                      Expanded(
                                        child:
                                            Text(
                                                  context.l.skyTapHint,
                                                  style: AppFonts.ui(
                                                    size: AppFontSize.caption,
                                                    color: AppColors.lunaFaint,
                                                  ),
                                                )
                                                .animate()
                                                .fadeIn(delay: 600.ms)
                                                .then(delay: 4.seconds)
                                                .fadeOut(
                                                  duration: AppMotion.slow,
                                                ),
                                      ),
                                      GlassIconButton(
                                        icon: Icons.center_focus_strong_rounded,
                                        tooltip: context.l.skySeeAll,
                                        onTap: () => _look(map, null),
                                      ),
                                    ],
                                  ),
                          ),
                          if (map.constellations.length > 1) ...[
                            const SizedBox(height: AppSpacing.md),
                            SkyGenreRow(
                              chosen: chosen?.genre,
                              onChosen: (g) => _look(map, g),
                              genres: genres,
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A star, up close: which world it is and how it shines.
class _StarSheet extends StatelessWidget {
  const _StarSheet({required this.star});
  final SkyStar star;

  @override
  Widget build(BuildContext context) {
    final g = star.game;
    final hue = star.isWhole
        ? AppColors.completo
        : constellationHue(star.constellation);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GameCover(game: g, width: 64),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      star.constellation == SkyMap.errantes
                          ? context.l.wanderingStar
                          : context.l.constellationOf(
                              context.l.genre(star.constellation).toUpperCase(),
                            ),
                      style: AppFonts.label(color: hue),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      g.title,
                      style: AppFonts.ui(
                        size: AppFontSize.headline,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      star.isLit
                          ? context.l.statusLore(g.status)
                          : context.l.darkWorldLine,
                      style: AppFonts.ui(color: AppColors.lunaDim, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              if (g.hours > 0)
                _Fact(Icons.schedule_rounded, formatHours(g.hours)),
              if (g.finishedAt != null && star.isLit)
                _Fact(
                  Icons.star_rounded,
                  context.l.litOn(formatDay(g.finishedAt!)),
                ),
              if (g.rating != null)
                _Fact(
                  Icons.favorite_rounded,
                  '${ratingText(context, g.rating!)} / 5',
                ),
              if (g.platform != null)
                _Fact(
                  Icons.sports_esports_rounded,
                  context.l.platform(g.platform!),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: SeronButton(
              label: context.l.visitWorld,
              icon: Icons.travel_explore_rounded,
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push('/juego/${g.id}');
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton.icon(
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push('/madriguera', extra: g);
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
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppColors.lunaFaint),
      const SizedBox(width: AppSpacing.xs),
      Text(
        text,
        style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
      ),
    ],
  );
}

/// The skies a Controller can wear, and the Seron each one asks for.
class _ThemeSheet extends ConsumerWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(skyThemeProvider);
    final seron = ref.watch(seronTotalProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l.skyThemes,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l.skyThemesBody,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final t in SkyTheme.values) ...[
            _ThemeTile(
              theme: t,
              worn: t == current,
              unlocked: t.unlockedAt(seron),
              onTap: () => ref.read(skyActionsProvider).wear(t),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.theme,
    required this.worn,
    required this.unlocked,
    required this.onTap,
  });
  final SkyTheme theme;
  final bool worn;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SkyPalette.of(theme);
    return GlassCard(
      tint: worn ? p.accent : null,
      glow: worn ? 0.5 : 0,
      onTap: unlocked && !worn ? onTap : null,
      child: Row(
        children: [
          // A window onto that sky.
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.chip * 1.5),
              border: Border.all(color: p.accent.withValues(alpha: 0.5)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.gradient,
              ),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.chip * 1.5),
              gradient: RadialGradient(
                center: Alignment(
                  p.nebulae.first.x * 2 - 1,
                  p.nebulae.first.y * 2 - 1,
                ),
                radius: 1.1,
                colors: [
                  p.nebulae.first.color.withValues(alpha: 0.9),
                  p.accent.withValues(alpha: 0),
                ],
              ),
            ),
            child: unlocked
                ? null
                : const Icon(
                    Icons.lock_outline_rounded,
                    size: 20,
                    color: AppColors.lunaFaint,
                  ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.skyTheme(theme),
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                    color: unlocked ? AppColors.luna : AppColors.lunaDim,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.skyThemeDescription(theme),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (worn)
            Icon(Icons.check_circle_rounded, color: p.accent)
          else if (!unlocked)
            Text(
              context.l.seronNeeded(formatSeron(theme.seron)),
              textAlign: TextAlign.right,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.seron,
                weight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
