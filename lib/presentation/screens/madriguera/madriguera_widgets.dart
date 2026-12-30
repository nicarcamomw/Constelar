part of 'madriguera_screen.dart';

// The web's pieces: node layout and views, badges, trail, focus card, panel, painters.

/// Places each node centred on its position, scaled by how far it has
/// appeared. Runs at paint time, so physics steps never rebuild nodes.
class _NodeFlowDelegate extends FlowDelegate {
  final List<_GraphNode> nodes;

  _NodeFlowDelegate({required this.nodes, required Listenable frame})
    : super(repaint: frame);

  @override
  Size getSize(BoxConstraints constraints) => const Size(_kCanvas, _kCanvas);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  void paintChildren(FlowPaintingContext context) {
    final count = min(context.childCount, nodes.length);
    for (var i = 0; i < count; i++) {
      final node = nodes[i];
      final appear = node.appear.clamp(0.0, 1.0);
      if (appear < 0.01) continue;
      final width = context.getChildSize(i)!.width;
      final pop = Curves.easeOutBack.transform(appear);
      // Scale around the circle's centre, which sits one radius below the top.
      final transform =
          Matrix4.translationValues(
              _kOrigin.dx + node.position.dx,
              _kOrigin.dy + node.position.dy,
              0,
            )
            ..multiply(Matrix4.diagonal3Values(pop, pop, 1))
            ..multiply(Matrix4.translationValues(-width / 2, -node.radius, 0));
      // Scale only: an opacity here would push every appearing node through
      // its own offscreen layer each frame, the costliest part of a burst of
      // a dozen pop-ins.
      context.paintChild(i, transform: transform);
    }
  }

  @override
  bool shouldRepaint(covariant _NodeFlowDelegate old) =>
      !identical(old.nodes, nodes);
}

class _NodeView extends StatelessWidget {
  final _GraphNode node;

  /// [node]'s, as it was when this was made.
  final _NodeState state;
  final bool focused;
  final bool onTrail;

  /// The library title this is, if the Controller has it.
  final BurrowOwned? owned;
  final VoidCallback onActivate;

  const _NodeView({
    required this.node,
    required this.state,
    required this.focused,
    required this.onTrail,
    required this.owned,
    required this.onActivate,
  });

  static const double _labelWidth = 104;
  static const ColorFilter _greyscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 0.7, 0,
  ]);

  static int _coverWidth(double r, double dpr) => (r * 2 * dpr).round();

  /// The provider [build]'s image resolves to (same URL and decode size), so
  /// precaching it means the cover is ready the moment the node shows.
  static ImageProvider imageProvider(BurrowTitle title, double r, double dpr) =>
      ResizeImage.resizeIfNeeded(
        _coverWidth(r, dpr),
        null,
        CachedNetworkImageProvider(title.cover!, cacheManager: coverCache),
      );

  Widget _placeholder(BurrowInk ink, double r) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: const Alignment(-0.4, -0.6),
        colors: [ink.raised, ink.deep],
      ),
    ),
    child: Center(
      child: Text(
        _initials(node.title.name),
        style: AppFonts.display(size: r * 0.55, weight: FontWeight.w600),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    final r = node.radius;
    final width = max(r * 2, _labelWidth);
    final ring = focused
        ? ink.focus
        : onTrail
        ? BurrowInk.trail
        : switch (state) {
            _NodeState.expanded => ink.expanded,
            _NodeState.deadEnd => BurrowInk.dead,
            _NodeState.error => BurrowInk.warning,
            _ => BurrowInk.idle,
          };
    final dpr = MediaQuery.devicePixelRatioOf(context);

    Widget image = node.title.cover == null
        ? _placeholder(ink, r)
        : NetImage(
            url: node.title.cover!,
            decodeWidth: _coverWidth(r, dpr),
            placeholder: _placeholder(ink, r),
            error: _placeholder(ink, r),
          );
    if (state == _NodeState.deadEnd) {
      image = ColorFiltered(colorFilter: _greyscale, child: image);
    }

    final labelAlpha = focused
        ? 1.0
        : (1.0 - node.depth * 0.08).clamp(0.55, 1.0);
    final mine = owned;

    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        selected: focused,
        label: node.title.name,
        onTap: onActivate,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: r * 2,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: GlowDecoration(
                      shape: BoxShape.circle,
                      color: ink.deep,
                      border: Border.all(
                        color: ring.withValues(alpha: focused ? 1 : 0.75),
                        width: focused ? 2.5 : 1.5,
                      ),
                      boxShadow: [
                        if (focused || onTrail)
                          BoxShadow(
                            color: ring.withValues(alpha: 0.45),
                            blurRadius: focused ? 18 : 10,
                            spreadRadius: 1,
                          ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(focused ? 3 : 2.5),
                      child: ClipOval(child: image),
                    ),
                  ),
                  if (state == _NodeState.loading)
                    CircularProgressIndicator(strokeWidth: 2, color: ink.focus),
                  if (state == _NodeState.idle)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: _Badge(icon: Icons.add_rounded, color: ring),
                    ),
                  if (state == _NodeState.error)
                    const Positioned(
                      right: -2,
                      bottom: -2,
                      child: _Badge(
                        icon: Icons.wifi_off_rounded,
                        color: BurrowInk.warning,
                      ),
                    ),
                  // In the library: its status, as in the rest of Constelar.
                  if (mine != null)
                    Positioned(
                      left: -2,
                      top: -2,
                      child: _Badge(icon: mine.icon, color: mine.color),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: ink.background.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: Text(
                node.title.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppFonts.ui(
                  size: (focused || node.depth == 0) ? 11 : 9.5,
                  weight: focused ? FontWeight.w700 : FontWeight.w600,
                  color:
                      (focused
                              ? AppColors.luna
                              : AppColors.luna.withValues(alpha: 0.85))
                          .withValues(alpha: labelAlpha),
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Hollow Knight" → "HK".
String _initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) return words.first.leading(2).toUpperCase();
  return (words[0].leading(1) + words[1].leading(1)).toUpperCase();
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _Badge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ink.background,
        border: Border.all(color: color, width: 1),
      ),
      child: Icon(icon, size: 10, color: color),
    );
  }
}

// ---------------------------------------------------------------------------
// Painters
// ---------------------------------------------------------------------------

/// Whether a thread is part of the way from the seed to where one is.
bool _isTrail(_GraphEdge e, Set<String> trail) =>
    e.isTree && trail.contains(e.a) && trail.contains(e.b);

/// The threads. Drawn again only while the web moves or changes.
class _ThreadsPainter extends CustomPainter {
  final Map<String, _GraphNode> nodes;
  final List<_GraphEdge> edges;
  final String? focusedId;
  final Set<String> trailIds;
  final BurrowInk ink;

  _ThreadsPainter({
    required this.nodes,
    required this.edges,
    required this.focusedId,
    required this.trailIds,
    required Listenable frame,
    required this.ink,
  }) : super(repaint: frame);

  /// The trail's light: a few wider, fainter strokes. A blur would be
  /// worked out again on every frame, along the whole way.
  static const _halo = [(10.0, 0.07), (7.0, 0.1), (4.5, 0.16)];

  @override
  void paint(Canvas canvas, Size size) {
    for (final e in edges) {
      final a = nodes[e.a];
      final b = nodes[e.b];
      if (a == null || b == null) continue;
      final vis = e.appear * min(a.appear, b.appear);
      if (vis <= 0.01) continue;

      final p1 = _kOrigin + a.position;
      // Threads grow out of the parent as they appear.
      final p2 = Offset.lerp(
        p1,
        _kOrigin + b.position,
        Curves.easeOut.transform(e.appear),
      )!;

      if (_isTrail(e, trailIds)) {
        final line = Paint()..strokeCap = StrokeCap.round;
        for (final (width, alpha) in [..._halo, (2.0, 0.9)]) {
          canvas.drawLine(
            p1,
            p2,
            line
              ..color = BurrowInk.trail.withValues(alpha: alpha * vis)
              ..strokeWidth = width,
          );
        }
      } else if (focusedId != null && e.touches(focusedId!)) {
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..shader = ui.Gradient.linear(p1, p2, [
              ink.focus.withValues(alpha: 0.75 * vis),
              ink.expanded.withValues(alpha: 0.35 * vis),
            ])
            ..strokeWidth = 1.4,
        );
      } else {
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = (e.isTree ? ink.expanded : ink.focus).withValues(
              alpha: (e.isTree ? 0.2 : 0.12) * vis,
            )
            ..strokeWidth = e.isTree ? 0.9 : 0.6,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ThreadsPainter old) => true;
}

/// What never rests: the beads of Seron running along the threads, and the
/// ring that goes out from the one looked at.
class _BeadsPainter extends CustomPainter {
  final Map<String, _GraphNode> nodes;
  final List<_GraphEdge> edges;
  final String? focusedId;
  final Set<String> trailIds;
  final Animation<double> pulse;
  final bool animate;
  final BurrowInk ink;

  _BeadsPainter({
    required this.nodes,
    required this.edges,
    required this.focusedId,
    required this.trailIds,
    required this.pulse,
    required Listenable frame,
    required this.animate,
    required this.ink,
  }) : super(repaint: Listenable.merge([pulse, frame]));

  @override
  void paint(Canvas canvas, Size size) {
    final t = pulse.value;
    if (animate) _paintFlow(canvas, t);

    final focus = focusedId == null ? null : nodes[focusedId!];
    if (focus != null && focus.appear >= 1) {
      final ringT = animate ? t : 0.0;
      canvas.drawCircle(
        _kOrigin + focus.position,
        focus.radius + 6 + 14 * ringT,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = ink.focus.withValues(
            alpha: animate ? 0.55 * (1 - ringT) : 0.4,
          ),
      );
    }
  }

  // Beads of Seron: down the trail (seed -> focus) and outward from the focus.
  void _paintFlow(Canvas canvas, double t) {
    final dot = Paint();
    var k = 0;
    for (final e in edges) {
      if (e.appear < 1) continue;
      final a = nodes[e.a];
      final b = nodes[e.b];
      if (a == null || b == null) continue;
      final trail = _isTrail(e, trailIds);
      final touchesFocus = focusedId != null && e.touches(focusedId!);
      if (!trail && !touchesFocus) continue;

      final fromA = trail || e.a == focusedId;
      final from = fromA ? a.position : b.position;
      final to = fromA ? b.position : a.position;
      final phase = (t + k * 0.137) % 1.0;
      k++;
      dot.color = (trail ? BurrowInk.trail : ink.expanded).withValues(
        alpha: 0.9 * sin(phase * pi),
      );
      canvas.drawCircle(
        _kOrigin + Offset.lerp(from, to, phase)!,
        trail ? 2.6 : 2.0,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BeadsPainter old) => true;
}

/// Screen-space grid that follows the camera, so it stays crisp at any zoom.
/// Light, over the starfield: a chart of the sky being drawn.
class _GridPainter extends CustomPainter {
  final TransformationController transform;
  final Color light;
  _GridPainter(this.transform, this.light) : super(repaint: transform);

  @override
  void paint(Canvas canvas, Size size) {
    final m = transform.value;
    final s = m.getMaxScaleOnAxis();
    final tr = m.getTranslation();
    final origin = Offset(tr.x + _kOrigin.dx * s, tr.y + _kOrigin.dy * s);

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          origin,
          max(size.width, size.height) * 0.9,
          [light.withValues(alpha: 0.10), light.withValues(alpha: 0)],
        ),
    );

    var spacing = 64 * s;
    while (spacing < 24) {
      spacing *= 2;
    }
    final line = Paint()
      ..color = light.withValues(alpha: 0.05)
      ..strokeWidth = 0.5;
    for (var x = origin.dx % spacing; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = origin.dy % spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = light.withValues(alpha: 0.07);
    for (var k = 1; k <= 8; k++) {
      canvas.drawCircle(origin, 220.0 * k * s, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) =>
      old.transform != transform || old.light != light;
}

// ---------------------------------------------------------------------------
// Overlays
// ---------------------------------------------------------------------------

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onFitAll, required this.onRecenter});
  final VoidCallback onFitAll;
  final VoidCallback onRecenter;

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    return Row(
      children: [
        GlassIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: context.l.back,
          onTap: () => Navigator.maybePop(context),
        ),
        Expanded(
          child: Text(
            context.l.madTitle,
            textAlign: TextAlign.center,
            style: AppFonts.display(
              size: AppFontSize.titleLg,
              letterSpacing: 4,
            ),
          ),
        ),
        GlassIconButton(
          icon: Icons.zoom_out_map_rounded,
          tooltip: context.l.madSeeAll,
          color: ink.expanded,
          onTap: () {
            HapticFeedback.lightImpact();
            onFitAll();
          },
        ),
        const SizedBox(width: AppSpacing.sm),
        GlassIconButton(
          icon: Icons.center_focus_strong_rounded,
          tooltip: context.l.madCenter,
          color: ink.focus,
          onTap: () {
            HapticFeedback.lightImpact();
            onRecenter();
          },
        ),
      ],
    );
  }
}

class _HintPill extends StatelessWidget {
  final String text;
  const _HintPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.slow,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, -8 * (1 - v)),
          child: child,
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: ink.deep.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(AppRadius.sheet),
            border: Border.all(color: ink.expanded.withValues(alpha: 0.35)),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w600,
              color: AppColors.luna,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final _SeedProblem problem;
  final VoidCallback onRetry;
  const _EmptyState({required this.problem, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    final l = context.l;
    final (icon, title, message) = switch (problem) {
      _SeedProblem.offline => (
        Icons.wifi_off_rounded,
        context.l.madOfflineTitle,
        sunny ? l.madOfflineBodySunny : l.madOfflineBody,
      ),
      _SeedProblem.notConnected => (
        Icons.cloud_off_rounded,
        context.l.searchNotConnected,
        sunny ? l.madNotConnectedBodySunny : l.madNotConnectedBody,
      ),
      _SeedProblem.notFound => (
        Icons.search_off_rounded,
        sunny ? l.madNotFoundTitleSunny : l.madNotFoundTitle,
        sunny ? l.madNotFoundBodySunny : l.madNotFoundBody,
      ),
      _ => (
        Icons.link_off_rounded,
        sunny ? l.madEmptyTitleSunny : l.madEmptyTitle,
        sunny ? l.madEmptyBodySunny : l.madEmptyBody,
      ),
    };
    return Container(
      color: ink.background.withValues(alpha: 0.6),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: ink.focus),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
            ),
            const SizedBox(height: AppSpacing.xl),
            // It answered, and knows nothing alike: asking again won't change
            // that.
            if (problem == _SeedProblem.empty)
              BovedaButton(
                ambiente: AmbientScope.of(context),
                label: l.navExplore,
                icon: Icons.explore_rounded,
                onPressed: () => context.go('/explorar'),
              )
            else
              BovedaButton(
                ambiente: AmbientScope.of(context),
                label: l.retry,
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom panel
// ---------------------------------------------------------------------------

class _BottomPanel extends StatelessWidget {
  final _GraphNode? focused;
  final BurrowOwned? owned;
  final List<_GraphNode> trail;
  final int nodeCount;
  final VoidCallback? onOpen;
  final VoidCallback? onDetails;
  final VoidCallback onRestart;
  final ValueChanged<_GraphNode> onTrailTap;

  const _BottomPanel({
    required this.focused,
    required this.owned,
    required this.trail,
    required this.nodeCount,
    required this.onOpen,
    required this.onDetails,
    required this.onRestart,
    required this.onTrailTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final node = focused;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        28,
        AppSpacing.page,
        12 + bottom,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ink.background.withValues(alpha: 0),
            ink.background.withValues(alpha: 0.9),
            ink.background,
          ],
          stops: const [0, 0.25, 1],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (trail.length > 1) ...[
            _Breadcrumbs(trail: trail, onTap: onTrailTap),
            const SizedBox(height: 8),
          ],
          if (node != null)
            AnimatedSwitcher(
              transitionBuilder: SettledFade.switching,
              duration: AppMotion.fast,
              child: _FocusCard(
                key: ValueKey(node.id),
                node: node,
                owned: owned,
                onOpen: onOpen,
                onDetails: onDetails,
                onRestart: onRestart,
              ),
            ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Stat(
                icon: Icons.hub_rounded,
                label: AmbientScope.of(context) == Ambiente.sunny
                    ? context.l.titlesCount(nodeCount)
                    : context.l.gamesCount(nodeCount),
                color: ink.expanded,
              ),
              const SizedBox(width: 18),
              _Stat(
                icon: Icons.south_rounded,
                label: context.l.depthLabel(node?.depth ?? 0),
                color: BurrowInk.trail,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  final List<_GraphNode> trail;
  final ValueChanged<_GraphNode> onTap;

  const _Breadcrumbs({required this.trail, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true, // keep the newest step in view
        child: Row(
          children: [
            for (final (i, n) in trail.indexed) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: AppColors.lunaFaint,
                  ),
                ),
              Semantics(
                button: true,
                label: n.title.name,
                child: Pressable(
                  radius: AppRadius.pill,
                  onTap: () => onTap(n),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      border: Border.all(
                        color:
                            (i == trail.length - 1
                                    ? BurrowInk.trail
                                    : AppColors.lunaFaint)
                                .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      n.title.name,
                      style: AppFonts.ui(
                        size: AppFontSize.micro,
                        weight: FontWeight.w700,
                        color: i == trail.length - 1
                            ? AppColors.luna
                            : AppColors.lunaDim,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  final _GraphNode node;
  final BurrowOwned? owned;
  final VoidCallback? onOpen;
  final VoidCallback? onDetails;
  final VoidCallback onRestart;

  const _FocusCard({
    super.key,
    required this.node,
    required this.owned,
    required this.onOpen,
    required this.onDetails,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    final ink = BurrowInk.of(context);
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    final l = context.l;
    final (state, statusColor) = switch (node.state) {
      _NodeState.loading => (
        sunny ? l.madLoadingSunny : l.madLoading,
        ink.focus,
      ),
      _NodeState.expanded => (
        context.l.madSimilarCount(node.connections),
        ink.expanded,
      ),
      _NodeState.deadEnd => (
        sunny ? l.madDeadEndSunny : l.madDeadEnd,
        BurrowInk.dead,
      ),
      _NodeState.error => (context.l.madError, BurrowInk.warning),
      _NodeState.idle => (sunny ? l.madIdleSunny : l.madIdle, ink.focus),
    };
    final mine = owned;
    final status = mine != null
        ? '$state · ${mine.status(context.l).toUpperCase()}'
        : state;
    final g = node.title;
    final facts = [
      if (g.year != null) '${g.year}',
      ...g.genres(context.l).take(2),
    ].join(' · ');

    // Two tiers: what it is (full name, up to two lines), then what to do.
    return GlassPanel(
      // Frosted: it sits over what keeps moving, and a live blur would be
      // worked out again on every frame.
      frosted: true,
      radius: AppRadius.card,
      tint: ink.focus,
      glow: 0.25,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 40,
                  height: 57,
                  child: CoverImage(
                    url: g.cover,
                    icon: sunny
                        ? Icons.movie_rounded
                        : Icons.sports_esports_rounded,
                    width: 40,
                    height: 57,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      g.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        facts,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.micro,
                        weight: FontWeight.w700,
                        color: statusColor,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _FocusAction(
                  icon: mine != null
                      ? Icons.travel_explore_rounded
                      : Icons.add_circle_outline_rounded,
                  label: mine != null
                      ? (sunny ? l.yourTitle : l.yourWorld)
                      : context.l.add.toUpperCase(),
                  color: AppColors.terminado,
                  onTap: onOpen,
                ),
              ),
              if (node.depth > 0) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _FocusAction(
                    icon: Icons.filter_center_focus_rounded,
                    label: context.l.startHere.toUpperCase(),
                    color: ink.expanded,
                    onTap: onRestart,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Expanded(
                child: _FocusAction(
                  icon: Icons.arrow_forward_rounded,
                  label: sunny ? l.seeTitle : l.seeGame,
                  color: ink.focus,
                  onTap: onDetails,
                  filled: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One of the focus card's actions: icon and label in a small button.
class _FocusAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final bool filled;

  const _FocusAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final tint = enabled ? color : AppColors.lunaFaint;
    return Material(
      color: filled ? tint.withValues(alpha: 0.18) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        side: BorderSide(color: tint.withValues(alpha: filled ? 0 : 0.4)),
      ),
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: tint),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppFonts.ui(
                      size: AppFontSize.micro,
                      weight: FontWeight.w700,
                      color: enabled ? AppColors.luna : AppColors.lunaFaint,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Stat({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color.withValues(alpha: 0.75)),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.micro,
            weight: FontWeight.w700,
            color: AppColors.lunaFaint,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}
