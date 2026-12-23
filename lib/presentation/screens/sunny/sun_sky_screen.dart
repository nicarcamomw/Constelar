import 'dart:math' as math;

import 'package:flutter/material.dart';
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
import '../../widgets/sky/sky_clock.dart';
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
  final _view = TransformationController();
  late final SkyClock _clock = SkyClock(this);
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );
  Animation<Matrix4>? _flight;

  /// The zoom, rounded so the names only repaint when it really changes.
  final _scale = ValueNotifier<double>(1);
  Size? _viewport;
  var _fitted = false;

  static const _sun = 300.0;

  @override
  void initState() {
    super.initState();
    _view.addListener(() {
      final s = _stepped(_view.value.getMaxScaleOnAxis());
      if (s != _scale.value) _scale.value = s;
    });
    _fly.addListener(() {
      if (_flight != null) _view.value = _flight!.value;
    });
  }

  @override
  void dispose() {
    _view.dispose();
    _clock.dispose();
    _fly.dispose();
    _scale.dispose();
    super.dispose();
  }

  /// The zoom in small even steps (about 6 % each, however far out), so
  /// the names and rings only repaint when it really changes.
  static double _stepped(double s) =>
      math.pow(2, (math.log(s) / math.ln2 * 12).round() / 12).toDouble();

  /// The transform that frames everything in the viewport.
  Matrix4 _framing(SunMap map, Size viewport) {
    // Room past the outer ring for its name.
    final b = map.bounds.inflate(150);
    final media = MediaQuery.paddingOf(context);
    final usable = Size(
      viewport.width - 24,
      viewport.height - media.top - media.bottom - 170,
    );
    final scale = math
        .min(usable.width / b.width, usable.height / b.height)
        .clamp(0.12, 1.1);
    final dx = viewport.width / 2 - b.center.dx * scale;
    final dy = media.top + 90 + usable.height / 2 - b.center.dy * scale;
    return Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, scale, 1);
  }

  void _flyTo(Matrix4 target) {
    _flight = Matrix4Tween(
      begin: _view.value,
      end: target,
    ).animate(CurvedAnimation(parent: _fly, curve: AppMotion.move));
    _fly.forward(from: 0);
  }

  void _onTap(TapUpDetails d, SunMap map) {
    final scale = _view.value.getMaxScaleOnAxis();
    final ember = map.emberAt(d.localPosition, reach: math.max(28, 30 / scale));
    if (ember == null) return;
    showGlassSheet<void>(
      context,
      builder: (_) => SingleChildScrollView(child: _EmberSheet(ember: ember)),
    );
  }

  @override
  Widget build(BuildContext context) {
    _clock.attach(context);
    final map = ref.watch(sunMapProvider);
    final loaded = ref.watch(moviesProvider).hasValue;
    final l = context.l;
    final orbits = map.orbits.where((o) => o.lit > 0).length;

    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      body: LayoutBuilder(
        builder: (context, box) {
          final viewport = box.biggest;
          if (!_fitted || _viewport != viewport) {
            _fitted = loaded;
            _viewport = viewport;
            _view.value = _framing(map, viewport);
            _scale.value = _stepped(_view.value.getMaxScaleOnAxis());
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              const SunnySky(seed: 31),
              InteractiveViewer(
                transformationController: _view,
                constrained: false,
                minScale: 0.1,
                maxScale: 3.5,
                boundaryMargin: EdgeInsets.all(viewport.longestSide),
                onInteractionStart: (_) => _fly.stop(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, map),
                  child: SizedBox.square(
                    dimension: SunMap.size,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<double>(
                              valueListenable: _scale,
                              builder: (_, scale, _) => CustomPaint(
                                painter: OrbitsPainter(map, scale: scale),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: SunMap.center.dx - _sun / 2,
                          top: SunMap.center.dy - _sun / 2,
                          width: _sun,
                          height: _sun,
                          child: const IgnorePointer(
                            child: RepaintBoundary(
                              child: SunnySun(size: _sun, dust: false),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: EmbersPainter(
                                map,
                                _clock,
                                zoom: () => _view.value.getMaxScaleOnAxis(),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<double>(
                              valueListenable: _scale,
                              builder: (_, scale, _) => CustomPaint(
                                painter: OrbitNamesPainter(map, scale, l),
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
                  ],
                ),
              ),
              Positioned(
                left: AppSpacing.page,
                right: AppSpacing.page,
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                child: map.isDark
                    ? GlassCard(
                            child: Row(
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
                          )
                          .animate()
                          .fadeIn(delay: 300.ms, duration: AppMotion.slow)
                    : Row(
                        children: [
                          Expanded(
                            child: Stack(
                              alignment: Alignment.centerLeft,
                              children: [
                                Text(
                                      l.sunTapHint,
                                      style: AppFonts.ui(
                                        size: AppFontSize.caption,
                                        color: AppColors.lunaDim,
                                      ),
                                    )
                                    .animate()
                                    .fadeIn(delay: 600.ms)
                                    .then(delay: 3.seconds)
                                    .fadeOut(duration: AppMotion.slow),
                                const _Legend().animate().fadeIn(
                                  delay: 4.4.seconds,
                                  duration: AppMotion.slow,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          GlassIconButton(
                            icon: Icons.center_focus_strong_rounded,
                            tooltip: l.sunSeeAll,
                            color: SunnyColors.sol,
                            onTap: () => _flyTo(_framing(map, viewport)),
                          ),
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
