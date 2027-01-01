import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../domain/logic/time_left.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/camino_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/starfield.dart';
import 'camino_card.dart';
import 'camino_sheets.dart';

/// A world's whole way: its constellation, what it took, and each stop with
/// when it was reached, the time lived there and its note.
class CaminoScreen extends ConsumerWidget {
  const CaminoScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kept = ref.watch(gameProvider(id));
    final game = kept.value;
    if (game == null && kept.hasValue) return const GonePage();
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: CoverTone(
        url: game?.coverUrl,
        ground: AppColors.vacio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Starfield(seed: 11),
            if (game != null) _Way(game: game),
            const TopScrim(firm: true),
            ScreenTopBar(title: l.caminoTitle),
          ],
        ),
      ),
    );
  }
}

class _Way extends ConsumerStatefulWidget {
  const _Way({required this.game});
  final Game game;

  @override
  ConsumerState<_Way> createState() => _WayState();
}

class _WayState extends ConsumerState<_Way> {
  /// How many of those ahead show before the rest is asked for.
  static const _near = 3;
  var _all = false;

  /// The names of those ahead are asked for: until then, only numbers.
  var _named = false;

  LibraryActions get _actions => ref.read(libraryActionsProvider);

  Future<void> _clear() async {
    final undo = await _actions.walk(widget.game.id, (_) => null);
    if (undo == null || !mounted) return;
    showGlassSnack(
      context,
      context.l.caminoCleared,
      icon: Icons.delete_outline_rounded,
      action: context.l.undo,
      onAction: () => unawaited(undo()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final game = widget.game;
    final camino = game.camino;
    final color = CoverTone.of(context, AppColors.seron);
    final now = ref.watch(todayProvider);
    final guide = guideOf(ref, game, watch: true);
    final way = guide?.way(camino?.way);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        MediaQuery.paddingOf(context).top + 72,
        AppSpacing.page,
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
      ),
      children: [
        Text(
          game.title,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.md),
        if (camino == null)
          CaminoCard(game: game)
        else ...[
          _Summary(game: game, camino: camino, color: color),
          const SizedBox(height: AppSpacing.xl),
          ..._reached(l, camino, color, now, way),
          ..._ahead(l, camino, color, way),
          const SizedBox(height: AppSpacing.md),
          if (way != null && !camino.atEnd && !game.status.isStar)
            _Choice(
              title: _named ? l.caminoNamesHide : l.caminoNames,
              body: l.caminoNamesBody,
              icon: _named
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
              onTap: () => setState(() => _all = _named = !_named),
            ),
          // Written by hand, and the game has its own.
          if (way == null && guide != null && guide.ways.isNotEmpty)
            _Choice(
              title: l.caminoUse,
              body: l.caminoUseBody,
              icon: Icons.auto_awesome_rounded,
              onTap: () => followWay(context, _actions, game, guide.ways),
            ),
          if (!game.status.isStar && way == null)
            GlassCard(
              onTap: () => editCaminoTotal(context, _actions, game),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.caminoTotal,
                      style: AppFonts.ui(weight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    camino.total?.toString() ?? l.caminoUnknown,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Icon(
                    Icons.edit_rounded,
                    size: 16,
                    color: AppColors.lunaFaint,
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton(
              onPressed: _clear,
              child: Text(
                l.caminoClear,
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Iterable<Widget> _reached(
    AppLocalizations l,
    Camino camino,
    Color color,
    DateTime now,
    GuideWay? way,
  ) sync* {
    final game = widget.game;
    final whole = game.status.isStar;
    final faint = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaFaint,
    );
    for (final (i, stop) in camino.stops.indexed) {
      final here = i == camino.at - 1 && !whole;
      final spent = camino.spentAt(i, game.hours);
      final told = [
        if (stop.at case final at?) formatDay(at, now: now),
        if (spent != null) formatHours(spent),
      ].join(' · ');
      final words = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (here) ...[
            Text(
              l.caminoHereNow.toUpperCase(),
              style: AppFonts.label(color: color),
            ),
            const SizedBox(height: 2),
          ],
          Text(
            l.stopName(camino, i),
            style: AppFonts.ui(
              size: here ? AppFontSize.titleLg : AppFontSize.title,
              weight: here ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          if (way?.toldOf(i + 1) case final also?)
            Text(
              also,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
              ),
            ),
          if (told.isNotEmpty) Text(told, style: faint),
          if (stop.note case final note?)
            Text(
              note,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
              ),
            ),
        ],
      );
      void edit() => editParada(context, _actions, game, i);
      yield _Step(
        first: i == 0,
        last: i == camino.at - 1 && (whole || camino.atEnd),
        state: here ? _At.here : _At.behind,
        // The one they're at leads nowhere yet.
        next: !here && i < camino.at - 1,
        color: color,
        child: here
            ? GlassCard(
                radius: 16,
                tint: color,
                glow: 0.5,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onTap: edit,
                child: SizedBox(width: double.infinity, child: words),
              )
            : Pressable(
                radius: 12,
                onTap: edit,
                child: SizedBox(width: double.infinity, child: words),
              ),
      );
    }
  }

  Iterable<Widget> _ahead(
    AppLocalizations l,
    Camino camino,
    Color color,
    GuideWay? way,
  ) sync* {
    final game = widget.game;
    final total = camino.total;
    if (game.status.isStar) return;
    final faint = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaFaint,
    );
    final playing = game.status == GameStatus.jugando;
    Widget step(int n, {required bool last}) => _Step(
      last: last,
      state: _At.ahead,
      color: color,
      child: Pressable(
        radius: 12,
        onTap: !playing
            ? null
            : () => arriveCamino(
                context,
                _actions,
                game,
                clock: ref.read(clockProvider),
                at: n,
                way: way,
              ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (_named ? way?.nameOf(n) : null) ??
                    (n == total ? l.caminoLast : l.caminoStop(n)),
                style: AppFonts.ui(
                  size: AppFontSize.title,
                  color: AppColors.lunaFaint,
                ),
              ),
              if (_named)
                if (way?.toldOf(n) case final also?) Text(also, style: faint),
              if (playing && n == camino.at + 1)
                Text(l.caminoTap, style: faint),
            ],
          ),
        ),
      ),
    );

    // Nobody knows how many: the next one, always.
    if (total == null) {
      if (!camino.atEnd) yield step(camino.at + 1, last: true);
      return;
    }
    final hidden = _all ? 0 : total - camino.at - _near - 1;
    for (var n = camino.at + 1; n <= total; n++) {
      if (hidden > 1 && n == camino.at + _near + 1) {
        yield _Step(
          state: _At.between,
          color: color,
          child: Pressable(
            radius: 12,
            onTap: () => setState(() => _all = true),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                l.caminoMore(hidden),
                style: AppFonts.ui(
                  weight: FontWeight.w600,
                  color: AppColors.lunaDim,
                ),
              ),
            ),
          ),
        );
        n = total - 1;
        continue;
      }
      yield step(n, last: n == total);
    }
  }
}

/// Something to do with the whole way, under its stops.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
  });
  final String title, body;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppFonts.ui(weight: FontWeight.w600)),
                Text(
                  body,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Icon(icon, size: 20, color: AppColors.lunaFaint),
        ],
      ),
    ),
  );
}

/// The constellation, and in numbers: how far along, the hours, and about
/// how many are left at this pace.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.game,
    required this.camino,
    required this.color,
  });
  final Game game;
  final Camino camino;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final whole = game.status.isStar;
    final pace = paceLeft(game);
    final numbers = [
      if (!whole && (game.progress > 0 || camino.total != null))
        (formatPercent(game.progress), l.caminoDone),
      if (whole) ('${camino.total ?? camino.at}', l.caminoTotal),
      if (game.hours > 0) (formatHours(game.hours), l.caminoPlayed),
      if (pace != null) ('~${formatHours(pace)}', l.caminoPace),
    ];
    return GlassCard(
      tint: color,
      child: Column(
        children: [
          CaminoSky(
            id: game.id,
            camino: camino,
            whole: whole,
            color: color,
            height: 104,
          ),
          if (numbers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (value, what) in numbers)
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              value,
                              style: AppFonts.display(
                                size: AppFontSize.titleLg,
                              ),
                            ),
                          ),
                          Text(
                            what,
                            textAlign: TextAlign.center,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

enum _At { behind, here, ahead, between }

/// A stop beside its star, joined to the ones over and under it.
class _Step extends StatelessWidget {
  const _Step({
    required this.state,
    required this.color,
    required this.child,
    this.first = false,
    this.last = false,
    this.next = false,
  });

  final _At state;
  final Color color;

  /// Nothing over it, or under it.
  final bool first, last;

  /// The one under it was reached too.
  final bool next;
  final Widget child;

  static const _side = 54.0;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: 44,
        child: CustomPaint(
          painter: _StepPainter(
            state: state,
            first: first,
            last: last,
            next: next,
            color: color,
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.only(
          left: _side,
          bottom: state == _At.here ? AppSpacing.xl : AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: child,
        ),
      ),
    ],
  );
}

class _StepPainter extends CustomPainter {
  const _StepPainter({
    required this.state,
    required this.first,
    required this.last,
    required this.next,
    required this.color,
  });

  final _At state;
  final bool first, last, next;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final star = Offset(x, state == _At.here ? 34 : 10);
    void join(double from, double to, {required bool lit}) {
      if (lit) {
        final a = Offset(x, from), b = Offset(x, to);
        canvas
          ..drawLine(
            a,
            b,
            Paint()
              ..strokeWidth = 5
              ..color = color.withValues(alpha: 0.15),
          )
          ..drawLine(
            a,
            b,
            Paint()
              ..strokeWidth = 1.5
              ..color = color,
          );
        return;
      }
      final dot = Paint()..color = AppColors.luna.withValues(alpha: 0.3);
      for (var y = from; y < to; y += 6) {
        canvas.drawCircle(Offset(x, y), 0.8, dot);
      }
    }

    final behind = state == _At.behind || state == _At.here;
    if (state == _At.between) return join(0, size.height, lit: false);
    if (!first) join(0, star.dy, lit: behind);
    if (!last) join(star.dy, size.height, lit: next);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    switch (state) {
      case _At.behind:
        paintCaminoStar(canvas, star, 3.4, color);
      case _At.here:
        paintCaminoStar(canvas, star, 5.4, color, glow: 1.5);
        canvas.drawCircle(star, 15, rim..color = color.withValues(alpha: 0.7));
      case _:
        canvas
          ..drawCircle(star, 4, Paint()..color = AppColors.vacio)
          ..drawCircle(
            star,
            4,
            rim..color = AppColors.luna.withValues(alpha: 0.5),
          );
    }
  }

  @override
  bool shouldRepaint(_StepPainter old) =>
      old.state != state ||
      old.first != first ||
      old.last != last ||
      old.next != next ||
      old.color != color;
}
