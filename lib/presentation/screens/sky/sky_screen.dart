import 'dart:math' as math;

import 'package:flutter/material.dart';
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
import '../../widgets/sky/sky_clock.dart';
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
  final _view = TransformationController();
  late final SkyClock _clock = SkyClock(this);
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );
  Animation<Matrix4>? _flight;

  /// The zoom, rounded so the titles only repaint when it really changes.
  final _scale = ValueNotifier<double>(1);
  Size? _viewport;
  var _fitted = false;

  /// The zoom in small even steps (about 6 % each, however far out), so
  /// the names only repaint when it really changes, at their true size.
  static double _stepped(double s) =>
      math.pow(2, (math.log(s) / math.ln2 * 12).round() / 12).toDouble();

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

  /// The transform that frames everything lit in the viewport.
  Matrix4 _framing(SkyMap map, Size viewport) {
    final b = map.bounds;
    final media = MediaQuery.paddingOf(context);
    // Room at the sides for the constellations' names.
    final usable = Size(
      viewport.width - 150,
      viewport.height - media.top - media.bottom - 160,
    );
    final scale = math
        .min(usable.width / b.width, usable.height / b.height)
        .clamp(0.22, 1.2);
    final dx = viewport.width / 2 - b.center.dx * scale;
    final dy = media.top + 80 + usable.height / 2 - b.center.dy * scale;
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

  void _onTap(TapUpDetails d, SkyMap map) {
    final scale = _view.value.getMaxScaleOnAxis();
    final star = map.starAt(d.localPosition, reach: math.max(28, 30 / scale));
    if (star == null) return;
    showGlassSheet<void>(
      context,
      builder: (_) => SingleChildScrollView(child: _StarSheet(star: star)),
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

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: LayoutBuilder(
        builder: (context, box) {
          final viewport = box.biggest;
          // Frame the sky once the library is in, and again if the screen changes.
          if (!_fitted || _viewport != viewport) {
            _fitted = loaded;
            _viewport = viewport;
            _view.value = _framing(map, viewport);
            _scale.value = _stepped(_view.value.getMaxScaleOnAxis());
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              const Starfield(seed: 31),
              InteractiveViewer(
                transformationController: _view,
                constrained: false,
                minScale: 0.18,
                maxScale: 3.5,
                boundaryMargin: EdgeInsets.all(viewport.longestSide),
                onInteractionStart: (_) => _fly.stop(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, map),
                  child: SizedBox.square(
                    dimension: SkyMap.size,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: ConstellationPainter(map),
                            ),
                          ),
                        ),
                        Positioned(
                          left: SkyMap.center.dx - 220,
                          top: SkyMap.center.dy - 220,
                          // Tonight's real Moon at the sky's middle.
                          child: IgnorePointer(
                            child: TsukiMoon(
                              size: 200,
                              phase: moonPhase(ref.read(clockProvider)()),
                              south: phoneInTheSouth(),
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
                                painter: NamesPainter(map, scale, context.l),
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
                left: AppSpacing.page,
                right: AppSpacing.page,
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                child: map.isDark
                    ? GlassCard(
                            child: Row(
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
                          )
                          .animate()
                          .fadeIn(delay: 300.ms, duration: AppMotion.slow)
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
                                    .fadeOut(duration: AppMotion.slow),
                          ),
                          GlassIconButton(
                            icon: Icons.center_focus_strong_rounded,
                            tooltip: context.l.skySeeAll,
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
