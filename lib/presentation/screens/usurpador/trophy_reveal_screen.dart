import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/repositories/seron_repository.dart' show EarnedTrophy;
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/settled_fade.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/sky/baked_paint.dart';

/// "Trofeo ganado": the void darkens, a silhouette rises in its pedestal of
/// light, the light bursts and the Usurpador stands revealed. A tap skips
/// to the end.
class TrophyRevealScreen extends ConsumerStatefulWidget {
  const TrophyRevealScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<TrophyRevealScreen> createState() => _TrophyRevealScreenState();
}

class _TrophyRevealScreenState extends ConsumerState<TrophyRevealScreen>
    with TickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );
  var _burst = false;

  // The beats, as fractions of [_c].
  static const _rise = Interval(0.0, 0.34, curve: Curves.easeOutCubic);
  static const _flash = Interval(0.34, 0.62, curve: Curves.easeOutCubic);
  static const _reveal = Interval(0.38, 0.66, curve: Curves.easeInOutCubic);
  static const _words = Interval(0.62, 0.9, curve: Curves.easeOutCubic);
  static const _buttons = Interval(0.8, 1.0, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_burst && _c.value >= _flash.begin) {
        _burst = true;
        HapticFeedback.heavyImpact();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Without motion the trophy is simply there.
      _rays.stop();
      _c.value = 1;
    } else {
      if (!_rays.isAnimating) _rays.repeat();
      if (_c.value == 0 && !_c.isAnimating) _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _rays.dispose();
    super.dispose();
  }

  /// Earned and still waiting for their reveal, this one aside.
  List<String> get _others => [
    for (final t
        in ref.watch(earnedTrophiesProvider).value ?? const <EarnedTrophy>[])
      if (t.seenAt == null &&
          t.id != widget.id &&
          UsurpadorCatalog.byId(t.id) != null)
        t.id,
  ];

  /// Leaving here already counts them all as seen (`ProgressHost`).
  void _seeAll() {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.push('/usurpadores');
  }

  void _skip() {
    if (_c.isAnimating) _c.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final u = UsurpadorCatalog.byId(widget.id);
    if (u == null) return const SizedBox.shrink();
    final c = u.rarity.color;
    // Half the screen, or what the name and the buttons leave free: on a
    // short phone they stood over its legs.
    final screen = MediaQuery.sizeOf(context).height;
    final edges = MediaQuery.paddingOf(context);
    final words = MediaQuery.textScalerOf(context).scale(136) + 154;
    final figureHeight = math
        .min(screen * 0.5, screen - edges.vertical - 96 - words)
        .clamp(180.0, 560.0);
    final raysSide =
        math.max(MediaQuery.sizeOf(context).width, figureHeight + 80) * 1.8;

    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          // Only the reveal itself: the rays turn on their own below, so
          // once the words and buttons have landed nothing is rebuilt.
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final rise = _rise.transform(t);
            final flash = _flash.transform(t);
            final reveal = _reveal.transform(t);
            final words = _words.transform(t);
            final buttons = _buttons.transform(t);
            // The flash peaks fast and fades slowly.
            final flare = flash == 0
                ? 0.0
                : math.sin(math.pi * math.pow(flash, 0.45));
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: AppColors.vacio.withValues(
                    alpha:
                        0.97 * Curves.easeOut.transform((t / 0.15).clamp(0, 1)),
                  ),
                ),
                // Rays turning slowly behind the figure once the light has burst.
                Positioned(
                  left: 0,
                  right: 0,
                  top: MediaQuery.paddingOf(context).top + 40,
                  height: figureHeight + 80,
                  // Painted once, then only turned: blurring fourteen
                  // wedges on every frame cost more than all the rest.
                  child: IgnorePointer(
                    // Its size from the screen's, not a LayoutBuilder: the
                    // turning inside would lay one out again, and draw the
                    // whole screen over, on every frame. On a layer of its
                    // own, turning touches nothing else.
                    child: reveal <= 0
                        ? null
                        : OverflowBox(
                            maxWidth: raysSide,
                            maxHeight: raysSide,
                            child: SizedBox.square(
                              dimension: raysSide,
                              child: RepaintBoundary(
                                child: RotationTransition(
                                  turns: _rays,
                                  child: BakedPaint(
                                    painter: _RaysPainter(),
                                    maxScale: 0.75,
                                    tint: c.withValues(alpha: reveal),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: MediaQuery.paddingOf(context).top + 40,
                  height: figureHeight + 80,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned(
                        bottom: 0,
                        child: PedestalLight(
                          shared: false,
                          color: c,
                          width: figureHeight * 0.8,
                          strength: 0.4 + 0.6 * math.max(rise, reveal),
                        ),
                      ),
                      Positioned(
                        bottom: 24,
                        child: Opacity(
                          opacity: rise,
                          child: Transform.translate(
                            offset: Offset(0, 40 * (1 - rise)),
                            child: Transform.scale(
                              scale: 0.92 + 0.08 * rise + 0.04 * flare,
                              child: Stack(
                                children: [
                                  UsurpadorFigure(
                                    usurpador: u,
                                    unlocked: true,
                                    height: figureHeight,
                                  ),
                                  Opacity(
                                    opacity: 1 - reveal,
                                    child: UsurpadorFigure(
                                      usurpador: u,
                                      unlocked: false,
                                      height: figureHeight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // The burst of light: its strength in its own colours, no
                // full-screen layer to fade.
                IgnorePointer(
                  child: Builder(
                    builder: (context) {
                      final f = flare.clamp(0.0, 1.0);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(
                              0,
                              -1 +
                                  (MediaQuery.paddingOf(context).top +
                                          40 +
                                          figureHeight * 0.55) /
                                      MediaQuery.sizeOf(context).height *
                                      2,
                            ),
                            radius: 0.25 + 0.9 * flash,
                            colors: [
                              Colors.white.withValues(alpha: 0.9 * f),
                              c.withValues(alpha: 0.5 * f),
                              c.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.35, 1],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + AppSpacing.xl,
                  left: 0,
                  right: 0,
                  child: Text(
                    words > 0
                        ? context.l.newUsurpador
                        : context.l.somethingCrosses,
                    textAlign: TextAlign.center,
                    style: AppFonts.label(
                      color: (words > 0 ? c : AppColors.lunaDim).withValues(
                        alpha:
                            (words > 0 ? c : AppColors.lunaDim).a *
                            (rise * (1 - words) + words).clamp(0.0, 1.0),
                      ),
                    ).copyWith(letterSpacing: 4),
                  ),
                ),
                Positioned(
                  left: AppSpacing.page,
                  right: AppSpacing.page,
                  bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Rise(
                        value: words,
                        child: Column(
                          children: [
                            RarityBadge(u.rarity, long: true),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              u.kanji,
                              style: AppFonts.kanji(
                                size: AppFontSize.headline,
                                color: c,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                loreOf(context, ref).name(u),
                                style: AppFonts.display(
                                  size: AppFontSize.hero - 4,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              loreOf(context, ref).epithet(u),
                              textAlign: TextAlign.center,
                              style: AppFonts.ui(
                                size: AppFontSize.bodyLg,
                                color: c,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _Rise(
                        value: buttons,
                        child: IgnorePointer(
                          ignoring: buttons < 1,
                          child: Column(
                            children: [
                              SeronButton(
                                label: context.l.readStory,
                                icon: Icons.auto_stories_rounded,
                                onPressed: () {
                                  final router = GoRouter.of(context);
                                  Navigator.pop(context);
                                  router.push('/usurpador/${u.id}');
                                },
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              // Later, or wear the new face at once: side by
                              // side, so the reveal grows no taller.
                              // One under the other with large letters.
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: AppSpacing.sm,
                                children: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.maybePop(context),
                                    child: Text(
                                      context.l.later,
                                      style: AppFonts.ui(
                                        color: AppColors.lunaDim,
                                      ),
                                    ),
                                  ),
                                  _WearButton(usurpador: u),
                                ],
                              ),
                              // Many at once (a big library on its first day): only
                              // this one is revealed; the rest, together.
                              if (_others.isNotEmpty)
                                TextButton(
                                  onPressed: _seeAll,
                                  child: Text(
                                    context.l.revealSeeOthers(_others.length),
                                    style: AppFonts.ui(color: AppColors.astral),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Wears the new face as the portrait, there and then; once it's worn,
/// says so.
class _WearButton extends ConsumerWidget {
  const _WearButton({required this.usurpador});
  final Usurpador usurpador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wearing = ref.watch(avatarUsurpadorProvider)?.id == usurpador.id;
    final c = usurpador.rarity.color;
    return AnimatedSwitcher(
      transitionBuilder: SettledFade.switching,
      duration: AppMotion.normal,
      child: TextButton.icon(
        key: ValueKey(wearing),
        onPressed: wearing
            ? null
            : () {
                HapticFeedback.mediumImpact();
                ref.read(avatarActionsProvider).wear(usurpador.id);
              },
        icon: Icon(
          wearing
              ? Icons.check_circle_rounded
              : Icons.face_retouching_natural_rounded,
          size: 18,
          color: c,
        ),
        label: Text(
          wearing ? context.l.avatarWearing : context.l.revealWear,
          style: AppFonts.ui(color: c, weight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _Rise extends StatelessWidget {
  const _Rise({required this.value, required this.child});
  final double value;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: value,
    child: Transform.translate(
      offset: Offset(0, 16 * (1 - value)),
      child: child,
    ),
  );
}

/// Soft wedges of light fanning out from the figure's heart, in white:
/// tinted to the rarity's color where it's drawn.
class _RaysPainter extends CustomPainter {
  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.32),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    const half = math.pi / _count * 0.35;
    for (var i = 0; i < _count; i++) {
      final a = i * 2 * math.pi / _count;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + radius * math.cos(a - half),
          center.dy + radius * math.sin(a - half),
        )
        ..lineTo(
          center.dx + radius * math.cos(a + half),
          center.dy + radius * math.sin(a + half),
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => false;
}
