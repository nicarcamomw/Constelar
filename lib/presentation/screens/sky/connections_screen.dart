import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/sky/connections.dart';
import '../../../domain/sky/sky_map.dart';
import '../../state/library_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/asobi_sky.dart';
import '../../widgets/sky/sky_clock.dart';
import '../../widgets/sky/starfield.dart';

/// Conexiones: one world in the middle and, around it, the worlds of the
/// library it shares genres with, joined by threads of Seron. Tap a world
/// to see it; explore it to put it in the middle and go one step deeper.
class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);

  /// The worlds explored, the one in the middle last.
  late final List<String> _trail = [widget.id];
  String? _selected;

  String get _center => _trail.last;
  int get _depth => _trail.length - 1;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _explore(String id) => setState(() {
        _trail.add(id);
        _selected = null;
      });

  void _back() => setState(() {
        _selected = _trail.removeLast();
      });

  void _home() => setState(() {
        _trail.removeRange(1, _trail.length);
        _selected = null;
      });

  @override
  Widget build(BuildContext context) {
    final games = ref.watch(gamesProvider).value ?? const <Game>[];
    final byId = {for (final g in games) g.id: g};
    final center = byId[_center];
    final media = MediaQuery.of(context);
    final links = center == null ? const <Connection>[] : connectionsOf(center, games);
    final selected = byId[_selected] ?? center;
    final link = links.where((l) => l.game.id == selected?.id).firstOrNull;

    return PopScope(
      canPop: _depth == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.vacio,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Starfield(seed: 47),
            Column(
              children: [
                SizedBox(height: media.padding.top + AppSpacing.sm),
                _TopBar(depth: _depth, onBack: () => Navigator.maybePop(context), onHome: _home),
                Expanded(
                  child: center == null
                      ? const SizedBox.shrink()
                      : LayoutBuilder(
                          builder: (context, box) => _Graph(
                            key: ValueKey(_center),
                            size: box.biggest,
                            center: center,
                            links: links,
                            selected: selected?.id,
                            clock: _clock,
                            onTap: (g) {
                              if (g.id == _selected && g.id != _center) {
                                _explore(g.id);
                              } else {
                                setState(() => _selected = g.id);
                              }
                            },
                          ),
                        ),
                ),
                if (selected != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                    child: _WorldCard(
                      game: selected,
                      isCenter: selected.id == _center,
                      connections: links.length,
                      shared: link?.shared ?? const [],
                      depth: _depth,
                      onVisit: () => context.push('/juego/${selected.id}'),
                      onExplore: () => _explore(selected.id),
                      onBack: _back,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                _Stats(worlds: links.length + 1, depth: _depth),
                SizedBox(height: media.padding.bottom + AppSpacing.md),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.depth, required this.onBack, required this.onHome});
  final int depth;
  final VoidCallback onBack;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Volver', onTap: onBack),
          Expanded(
            child: Text(
              'CONEXIONES',
              textAlign: TextAlign.center,
              style: AppFonts.display(size: AppFontSize.titleLg, letterSpacing: 4),
            ),
          ),
          AnimatedOpacity(
            opacity: depth > 0 ? 1 : 0,
            duration: AppMotion.fast,
            child: IgnorePointer(
              ignoring: depth == 0,
              child: GlassIconButton(icon: Icons.center_focus_strong_rounded, tooltip: 'Volver al primero', color: AppColors.astral, onTap: onHome),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where each world sits: the middle one, and the rest on a ring around it,
/// every other one a little closer so names don't collide.
List<Offset> _ring(Size size, int n) {
  final c = size.center(Offset.zero);
  final r = math.max(80.0, math.min(size.width / 2 - 52, size.height / 2 - 58));
  return [
    for (var i = 0; i < n; i++)
      c +
          Offset(math.cos(-math.pi / 2 + i * 2 * math.pi / n), math.sin(-math.pi / 2 + i * 2 * math.pi / n)) *
              (n > 6 && i.isOdd ? r * 0.74 : r),
  ];
}

class _Graph extends StatelessWidget {
  const _Graph({
    super.key,
    required this.size,
    required this.center,
    required this.links,
    required this.selected,
    required this.clock,
    required this.onTap,
  });

  final Size size;
  final Game center;
  final List<Connection> links;
  final String? selected;
  final SkyClock clock;
  final ValueChanged<Game> onTap;

  @override
  Widget build(BuildContext context) {
    final mid = size.center(Offset.zero);
    final spots = _ring(size, links.length);
    const node = 62.0, hub = 108.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ThreadsPainter(
                center: mid,
                ends: spots,
                hues: [for (final l in links) _hue(l.game)],
                clock: clock,
              ),
            ).animate().fadeIn(duration: AppMotion.slow),
          ),
        ),
        for (final (i, l) in links.indexed)
          Positioned(
            left: spots[i].dx - 50,
            top: spots[i].dy - node / 2,
            width: 100,
            child: _Node(game: l.game, size: node, selected: l.game.id == selected, onTap: () => onTap(l.game))
                .animate(delay: (25 * i).ms)
                .fadeIn(duration: AppMotion.slow)
                .move(begin: mid - spots[i], end: Offset.zero, duration: AppMotion.slow, curve: AppMotion.enter),
          ),
        Positioned(
          left: mid.dx - 70,
          top: mid.dy - hub / 2,
          width: 140,
          child: _Node(game: center, size: hub, hub: true, selected: center.id == selected, onTap: () => onTap(center))
              .animate()
              .scale(begin: const Offset(0.8, 0.8), duration: AppMotion.slow, curve: AppMotion.enter)
              .fadeIn(duration: AppMotion.normal),
        ),
        if (links.isEmpty)
          Positioned(
            left: AppSpacing.page * 2,
            right: AppSpacing.page * 2,
            top: mid.dy + hub / 2 + 56,
            child: Text(
              'Este mundo todavía no comparte géneros con otro de tu biblioteca.',
              textAlign: TextAlign.center,
              style: AppFonts.ui(color: AppColors.lunaFaint, height: 1.4),
            ),
          ),
      ],
    );
  }
}

Color _hue(Game g) => g.status == GameStatus.completo ? AppColors.completo : constellationHue(SkyMap.primaryGenre(g));

/// A world: its cover in a circle, a ring of its constellation's light, a
/// star badge if it's in the sky, and its name.
class _Node extends StatelessWidget {
  const _Node({required this.game, required this.size, required this.selected, required this.onTap, this.hub = false});

  final Game game;
  final double size;
  final bool selected;
  final bool hub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hue = _hue(game);
    final dim = game.status == GameStatus.abandonado;
    final ring = hub ? AppColors.astral : (selected ? hue : hue.withValues(alpha: 0.55));
    return Semantics(
      button: true,
      label: game.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: AppMotion.normal,
                  curve: AppMotion.move,
                  width: size,
                  height: size,
                  padding: EdgeInsets.all(hub ? 4 : 2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ring, width: hub ? 3 : (selected ? 2.5 : 1.5)),
                    boxShadow: [
                      BoxShadow(color: ring.withValues(alpha: hub || selected ? 0.55 : 0.2), blurRadius: hub ? 28 : (selected ? 20 : 10)),
                    ],
                  ),
                  child: ClipOval(
                    child: Opacity(
                      opacity: dim ? 0.5 : 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(-0.4, -0.6),
                            colors: [gameHue(game).withValues(alpha: 0.9), AppColors.nebulosa, AppColors.vacio],
                            stops: const [0, 0.55, 1],
                          ),
                        ),
                        child: CoverImage(url: sizedCoverUrl(game.coverUrl, size), initials: game.initials, width: size, height: size),
                      ),
                    ),
                  ),
                ),
                if (game.status.isStar || game.status == GameStatus.jugando)
                  Positioned(
                    left: hub ? 2 : -3,
                    top: hub ? 2 : -3,
                    child: _Badge(status: game.status, size: hub ? 26 : 21),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs + 2),
            Text(
              game.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: hub ? AppFontSize.bodyLg : AppFontSize.caption + 1,
                weight: hub || selected ? FontWeight.w700 : FontWeight.w500,
                color: hub || selected ? AppColors.luna : AppColors.lunaDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.status, required this.size});
  final GameStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = status.color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.vacio,
        border: Border.all(color: c, width: 1.5),
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 8)],
      ),
      child: Icon(status.icon, size: size * 0.6, color: c),
    );
  }
}

/// Threads from the middle to every world, with a bead of Seron running
/// along each one toward the middle.
class _ThreadsPainter extends CustomPainter {
  _ThreadsPainter({required this.center, required this.ends, required this.hues, required this.clock}) : super(repaint: clock);

  final Offset center;
  final List<Offset> ends;
  final List<Color> hues;
  final SkyClock clock;

  @override
  void paint(Canvas canvas, Size size) {
    // Faint orbits, like a chart of the sky.
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x0FBFD6FF);
    final r = math.min(size.width, size.height) / 2;
    for (final k in [0.42, 0.74, 1.0]) {
      canvas.drawCircle(center, r * k, orbit);
    }

    final t = clock.t;
    final bead = Paint();
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    for (final (i, end) in ends.indexed) {
      final hue = hues[i];
      canvas.drawLine(
        center,
        end,
        Paint()
          ..strokeWidth = 1.4
          ..shader = LinearGradient(colors: [AppColors.astral.withValues(alpha: 0.7), hue.withValues(alpha: 0.45)])
              .createShader(Rect.fromPoints(center, end)),
      );
      // From the world toward the middle, each at its own pace.
      final k = (t * 0.22 + i * 0.137) % 1;
      final p = Offset.lerp(end, center, Curves.easeInOut.transform(k))!;
      final fade = math.sin(k * math.pi);
      glow.color = hue.withValues(alpha: 0.6 * fade);
      canvas.drawCircle(p, 5, glow);
      bead.color = Color.lerp(hue, Colors.white, 0.4)!.withValues(alpha: fade);
      canvas.drawCircle(p, 2.4, bead);
    }
  }

  @override
  bool shouldRepaint(_ThreadsPainter old) => old.center != center || old.ends != ends || old.clock != clock;
}

/// The chosen world: what it is, and where to go from it.
class _WorldCard extends StatelessWidget {
  const _WorldCard({
    required this.game,
    required this.isCenter,
    required this.connections,
    required this.shared,
    required this.depth,
    required this.onVisit,
    required this.onExplore,
    required this.onBack,
  });

  final Game game;
  final bool isCenter;
  final int connections;
  final List<String> shared;
  final int depth;
  final VoidCallback onVisit;
  final VoidCallback onExplore;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final hue = _hue(game);
    final line = isCenter
        ? '$connections ${connections == 1 ? 'CONEXIÓN' : 'CONEXIONES'} · ${game.status.lore.toUpperCase()}'
        : 'COMPARTEN ${shared.join(' · ').toUpperCase()}';
    final second = !isCenter
        ? _Action(label: 'EXPLORAR', icon: Icons.hub_rounded, color: AppColors.astral, filled: true, onTap: onExplore)
        : depth > 0
            ? _Action(label: 'ATRÁS', icon: Icons.undo_rounded, color: AppColors.astral, filled: true, onTap: onBack)
            : null;
    return GlassPanel(
      tint: hue,
      glow: 0.35,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GameCover(game: game, width: 52),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(game.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.display(size: AppFontSize.headline)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(line, maxLines: 2, style: AppFonts.label(color: hue)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _Action(label: 'VISITAR MUNDO', icon: Icons.travel_explore_rounded, color: AppColors.terminado, onTap: onVisit),
              ),
              if (second != null) ...[const SizedBox(width: AppSpacing.md), Expanded(child: second)],
            ],
          ),
        ],
      ),
    ).animate(key: ValueKey(game.id)).fadeIn(duration: AppMotion.fast).slideY(begin: 0.05, duration: AppMotion.normal, curve: AppMotion.enter);
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.icon, required this.color, required this.onTap, this.filled = false});
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.chip * 1.5),
            color: filled ? color.withValues(alpha: 0.2) : color.withValues(alpha: 0.06),
            border: Border.all(color: color.withValues(alpha: filled ? 0.35 : 0.6), width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(size: AppFontSize.body, weight: FontWeight.w700, letterSpacing: 1.6, color: AppColors.luna),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.worlds, required this.depth});
  final int worlds;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.ui(size: AppFontSize.body, weight: FontWeight.w600, letterSpacing: 2.5, color: AppColors.lunaDim);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.hub_rounded, size: 16, color: AppColors.seron),
        const SizedBox(width: AppSpacing.sm),
        Text('$worlds ${worlds == 1 ? 'MUNDO' : 'MUNDOS'}', style: style),
        const SizedBox(width: AppSpacing.xl),
        const Icon(Icons.south_rounded, size: 16, color: AppColors.astral),
        const SizedBox(width: AppSpacing.xs),
        Text('PROFUNDIDAD $depth', style: style),
      ],
    );
  }
}
