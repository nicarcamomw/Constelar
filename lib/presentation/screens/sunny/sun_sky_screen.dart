import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../domain/sunny/sun_map.dart';
import '../../../l10n/l10n.dart';
import '../../state/movie_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/rating_icons.dart';
import '../../widgets/sky/share_sky.dart';
import '../../widgets/sky/sky_camera.dart';
import '../../widgets/sky/sky_clock.dart';
import '../../widgets/sky/sky_genres.dart';
import '../../widgets/sky/sun_orbits.dart';
import '../../widgets/sky/sunny_sky.dart';
import '../../widgets/sky/sunny_sun.dart';
import 'movies/movie_library_screen.dart' show movieFacts;
import 'movies/movie_visuals.dart';

/// Sunny's sky: the sun in the middle, and round it everything the
/// Controller has seen, each genre an orbit, the most watched nearest.
/// Pinch to zoom, drag to wander, tap an ember to see its title.
class SunSkyScreen extends ConsumerStatefulWidget {
  const SunSkyScreen({super.key});

  @override
  ConsumerState<SunSkyScreen> createState() => _SunSkyScreenState();
}

class _SunSkyScreenState extends ConsumerState<SunSkyScreen>
    with TickerProviderStateMixin {
  late final _camera = SkyCamera(this);
  late final _focus = SkyFocus(this);
  late final SkyClock _clock = SkyClock(this);
  Size? _viewport;
  var _fitted = false;

  /// Found their way round already: the marks' meaning at once, without
  /// the hint first.
  var _told = false;

  static const _sun = 300.0;

  @override
  void dispose() {
    _clock.dispose();
    _camera.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The transform that frames everything in the viewport, or only the
  /// orbits up to [orbit].
  Matrix4 _framing(SunMap map, {SunOrbit? orbit}) {
    final media = MediaQuery.paddingOf(context);
    return _camera.framing(
      // Room past the outer ring for its name.
      orbit == null
          ? map.bounds.inflate(150)
          : Rect.fromCircle(center: SunMap.center, radius: orbit.radius + 110),
      clear: EdgeInsets.fromLTRB(
        12,
        media.top + 80,
        12,
        media.bottom + (orbit == null ? 120 : 200),
      ),
      min: 0.12,
      max: 1.1,
    );
  }

  /// Looks at one orbit, or at the whole sky with null.
  void _look(SunMap map, String? genre) {
    final orbit = map.orbits.where((o) => o.genre == genre).firstOrNull;
    if (orbit != null) HapticFeedback.selectionClick();
    setState(() {
      _told = true;
      _focus.look(orbit?.genre);
    });
    _camera.flyTo(_framing(map, orbit: orbit));
  }

  void _onTap(TapUpDetails d, SunMap map) {
    final scale = _camera.zoom;
    final ember = map.emberAt(d.localPosition, reach: math.max(28, 30 / scale));
    if (ember == null) {
      // A ring, or its name: that orbit. Nothing there: back to all of it.
      final orbit = map.orbitAt(d.localPosition, reach: 20 / scale);
      if (orbit?.genre != _focus.genre) _look(map, orbit?.genre);
      return;
    }
    showGlassSheet<void>(
      context,
      builder: (_) => SingleChildScrollView(child: _EmberSheet(ember: ember)),
    );
  }

  Widget _card(SunOrbit o) {
    final lit = [
      for (final e in o.embers)
        if (e.isLit) e.movie,
    ];
    return SkyGenreCard(
      name: orbitName(context.l, o.genre),
      color: orbitHue(o.genre),
      lights: context.l.sunEmbers(lit.length),
      hours: lit.fold(0, (n, m) => n + m.minutesWatched) / 60,
      rating: averageOf(lit.map((m) => m.rating)),
      onClose: () => _look(ref.read(sunMapProvider), null),
      onLibrary: o.genre == SunMap.errantes
          ? null
          : () {
              ref.read(movieQueryProvider.notifier).showGenre(o.genre);
              context.go('/biblioteca');
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    _clock.attach(context);
    final map = ref.watch(sunMapProvider);
    final loaded = ref.watch(moviesProvider).hasValue;
    final l = context.l;
    final orbits = map.orbits.where((o) => o.lit > 0).length;
    // Gone from the sky meanwhile (its last title was taken out): all of it.
    final chosen = map.orbits.where((o) => o.genre == _focus.genre).firstOrNull;
    if (chosen == null) _focus.look(null);

    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      body: LayoutBuilder(
        builder: (context, box) {
          final viewport = box.biggest;
          if (!_fitted || _viewport != viewport) {
            _fitted = loaded;
            _viewport = viewport;
            _camera.viewport = viewport;
            _camera.place(_framing(map, orbit: chosen));
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              const SunnySky(seed: 31),
              InteractiveViewer(
                transformationController: _camera.view,
                constrained: false,
                minScale: 0.1,
                maxScale: 3.5,
                boundaryMargin: EdgeInsets.all(viewport.longestSide),
                onInteractionStart: (_) => _camera.stop(),
                child: GestureDetector(
                  // Without the sky in sight, its genres are the way in.
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, map),
                  child: SizedBox.square(
                    dimension: SunMap.size,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<SkySight>(
                              valueListenable: _camera.sight,
                              builder: (_, sight, _) => CustomPaint(
                                painter: OrbitsPainter(
                                  map,
                                  scale: sight.scale,
                                  focus: _focus,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: SunMap.center.dx - _sun / 2,
                          top: SunMap.center.dy - _sun / 2,
                          width: _sun,
                          height: _sun,
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: SkyDetail(
                                sight: _camera.sight,
                                builder: (detail) => SunnySun(
                                  size: _sun,
                                  dust: false,
                                  detail: detail,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: EmbersPainter(
                                map,
                                _clock,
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
                                painter: OrbitNamesPainter(
                                  map,
                                  sight,
                                  l,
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
              Positioned(
                top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                left: AppSpacing.page,
                right: AppSpacing.page,
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: l.back,
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.sunSky,
                            style: AppFonts.display(size: AppFontSize.titleLg),
                          ),
                          Text(
                            '${l.sunEmbers(map.lit)} · ${l.sunOrbits(orbits)}',
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!map.isDark)
                      GlassIconButton(
                        icon: Icons.ios_share_rounded,
                        tooltip: l.shareSky,
                        onTap: () => showShareSunSky(context, map),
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
                                        Icons.wb_sunny_outlined,
                                        color: SunnyColors.sol,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Text(
                                          l.sunDark,
                                          style: AppFonts.ui(
                                            color: AppColors.lunaDim,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  if ((ref.watch(moviesProvider).value ??
                                          const [])
                                      .isEmpty)
                                    SunButton(
                                      label: l.movieGoSearch,
                                      icon: Icons.add_rounded,
                                      onPressed: () => context.go('/buscar'),
                                    )
                                  else
                                    SunButton(
                                      label: l.navLibrary,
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
                                        child: _told
                                            ? const _Legend()
                                            : Stack(
                                                alignment: Alignment.centerLeft,
                                                children: [
                                                  Text(
                                                        l.sunTapHint,
                                                        style: AppFonts.ui(
                                                          size: AppFontSize
                                                              .caption,
                                                          color:
                                                              AppColors.lunaDim,
                                                        ),
                                                      )
                                                      .animate()
                                                      .fadeIn(delay: 600.ms)
                                                      .then(delay: 3.seconds)
                                                      .fadeOut(
                                                        duration:
                                                            AppMotion.slow,
                                                      ),
                                                  const _Legend()
                                                      .animate()
                                                      .fadeIn(
                                                        delay: 4.4.seconds,
                                                        duration:
                                                            AppMotion.slow,
                                                      ),
                                                ],
                                              ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      GlassIconButton(
                                        icon: Icons.center_focus_strong_rounded,
                                        tooltip: l.sunSeeAll,
                                        color: SunnyColors.sol,
                                        onTap: () => _look(map, null),
                                      ),
                                    ],
                                  ),
                          ),
                          if (map.orbits.length > 1) ...[
                            const SizedBox(height: AppSpacing.md),
                            SkyGenreRow(
                              chosen: chosen?.genre,
                              onChosen: (g) => _look(map, g),
                              genres: [
                                for (final o in map.orbits)
                                  (
                                    genre: o.genre,
                                    name: orbitName(l, o.genre),
                                    color: orbitHue(o.genre),
                                    count: o.embers.length,
                                  ),
                              ],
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

/// What the marks mean: seen, loved, left halfway.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget item(_Mark mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: const Size.square(14), painter: _MarkPainter(mark)),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        item(_Mark.seen, l.sunKeySeen),
        item(_Mark.loved, l.sunKeyLoved),
        item(_Mark.ash, l.sunKeyAsh),
      ],
    );
  }
}

enum _Mark { seen, loved, ash }

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.mark);
  final _Mark mark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ember = Color.lerp(SunnyColors.sol, SunnyColors.corazon, 0.35)!;
    switch (mark) {
      case _Mark.seen:
        canvas.drawCircle(c, 3.4, Paint()..color = ember);
      case _Mark.loved:
        canvas
          ..drawCircle(c, 3.4, Paint()..color = ember)
          ..drawCircle(
            c,
            6.2,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = ember.withValues(alpha: 0.7),
          );
      case _Mark.ash:
        canvas.drawCircle(
          c,
          3.6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = const Color(0xFFB3A29E),
        );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.mark != mark;
}

/// An ember, up close: which title it is, and a way to its ficha.
class _EmberSheet extends StatelessWidget {
  const _EmberSheet({required this.ember});
  final SunEmber ember;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final m = ember.movie;
    final hue = orbitHue(ember.genre);
    final seen = m.seenAt;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MoviePoster(
                url: MovieResult.image(m.poster, 'w185'),
                title: m.title,
                width: 64,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ember.genre == SunMap.errantes
                          ? l.sunWandering
                          : l.sunOrbitOf(
                              orbitName(l, ember.genre).toUpperCase(),
                            ),
                      style: AppFonts.label(color: hue),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      m.title,
                      style: AppFonts.ui(
                        size: AppFontSize.headline,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      ember.isLit ? movieFacts(l, m) : l.sunAshLine,
                      style: AppFonts.ui(color: AppColors.lunaDim, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((seen != null && ember.isLit) || m.rating != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                if (seen != null && ember.isLit)
                  _Fact(Icons.wb_sunny_rounded, l.sunSeenOn(formatDay(seen))),
                if (m.rating != null)
                  _Fact(
                    Icons.favorite_rounded,
                    '${ratingText(context, m.rating!)} / 5',
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: SunButton(
              label: l.movieOpen,
              icon: Icons.arrow_forward_rounded,
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push('/pelicula/${Uri.encodeComponent(m.id)}');
              },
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
