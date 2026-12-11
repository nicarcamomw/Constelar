import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/racha.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';

/// From this hour, a streak whose today doesn't count yet starts to waver.
const _lateHour = 20;

/// The streak, as an ember in a pill of glass: lit when today already
/// counts, dim while it waits, wavering late at night when today still
/// doesn't count. A thin ring around the ember fills toward the next
/// milestone. Hidden until the first streak.
class RachaChip extends ConsumerWidget {
  const RachaChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(rachaProvider);
    if (r.length == 0 && r.best == 0) return const SizedBox.shrink();
    // Read again at each hour turn: at 20 h a streak still waiting starts
    // to waver.
    ref.watch(hourTurnProvider);
    final now = ref.read(clockProvider)();
    final atRisk = !r.today && r.length > 0 && now.hour >= _lateHour;
    return _Chip(racha: r, atRisk: atRisk);
  }
}

class _Chip extends StatefulWidget {
  const _Chip({required this.racha, required this.atRisk});
  final Racha racha;
  final bool atRisk;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> with SingleTickerProviderStateMixin {
  // Only alive while the streak is at risk: a lit or idle chip asks for no
  // frames at all.
  AnimationController? _waver;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Chip old) {
    super.didUpdateWidget(old);
    if (old.atRisk != widget.atRisk) _sync();
  }

  void _sync() {
    if (widget.atRisk) {
      (_waver ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      )).repeat(reverse: true);
    } else {
      _waver?.stop();
      _waver?.value = 1;
    }
  }

  @override
  void dispose() {
    _waver?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.racha;
    final ember = AmbientPalette.of(context).accent;
    final lit = r.today;
    final c = lit ? ember : AppColors.lunaFaint;
    Widget flame = Icon(
      Icons.local_fire_department_rounded,
      size: 15,
      color: widget.atRisk ? ember : c,
    );
    final waver = _waver;
    if (widget.atRisk && waver != null) {
      flame = FadeTransition(
        opacity: CurvedAnimation(
          parent: waver,
          curve: Curves.easeInOut,
        ).drive(Tween(begin: 0.35, end: 1.0)),
        child: flame,
      );
    }
    return Semantics(
      button: true,
      label: widget.atRisk
          ? context.l.rachaAtRisk(r.length)
          : context.l.streakActive(r.length),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: () => showRachaSheet(context),
        child: AnimatedContainer(
          duration: AppMotion.normal,
          curve: AppMotion.move,
          height: 36,
          padding: const EdgeInsets.only(left: 6, right: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.withValues(alpha: lit ? 0.24 : 0.09),
                c.withValues(alpha: lit ? 0.06 : 0.03),
              ],
            ),
            border: Border.all(
              color: (widget.atRisk ? ember : c).withValues(
                alpha: lit ? 0.55 : (widget.atRisk ? 0.4 : 0.25),
              ),
            ),
            // Outer only: under a see-through fill a plain shadow shows
            // through as a second pill.
            boxShadow: [
              BoxShadow(
                color: ember.withValues(alpha: lit ? 0.3 : 0),
                blurRadius: 12,
                blurStyle: BlurStyle.outer,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 24,
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: r.toNext,
                    color: lit ? ember : AppColors.lunaFaint,
                    stroke: 2,
                    glow: lit,
                  ),
                  child: Center(child: flame),
                ),
              ),
              const SizedBox(width: 6),
              _Count(r.length, color: lit ? AppColors.luna : AppColors.lunaDim),
            ],
          ),
        ),
      ),
    );
  }
}

/// The number, rising in when it grows.
class _Count extends StatelessWidget {
  const _Count(this.n, {required this.color});
  final int n;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.normal,
    switchInCurve: AppMotion.enter,
    switchOutCurve: AppMotion.exit,
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: a.drive(
          Tween(begin: const Offset(0, 0.45), end: Offset.zero),
        ),
        child: child,
      ),
    ),
    child: Text(
      '$n',
      key: ValueKey(n),
      style: AppFonts.ui(
        size: AppFontSize.bodyLg,
        weight: FontWeight.w700,
        color: color,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    ),
  );
}

/// A ring filling clockwise from the top: a faint track, the arc over it.
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.stroke,
    this.glow = false,
  });
  final double progress;
  final Color color;
  final double stroke;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withValues(alpha: 0.18),
    );
    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: sweep,
        colors: [color.withValues(alpha: 0.55), color],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    if (glow) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 2.5
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.5),
      );
    }
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.stroke != stroke ||
      old.glow != glow;
}

Future<void> showRachaSheet(BuildContext context) =>
    showGlassSheet(context, still: true, builder: (_) => const RachaSheet());

/// What the chip opens: the ember with its ring, the week, the milestones
/// and the best streak. Everything in it is still: no blurred glyphs, no
/// clocks, so it slides in on the first frame.
class RachaSheet extends ConsumerWidget {
  const RachaSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ember = AmbientPalette.of(context).accent;
    final r = ref.watch(rachaProvider);
    final now = ref.read(clockProvider)();
    final atRisk = !r.today && r.length > 0 && now.hour >= _lateHour;
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          _Ember(racha: r, ember: ember),
          const SizedBox(height: AppSpacing.md),
          Text(
            l.rachaDaysInARow(r.length),
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            r.today
                ? l.rachaTodayCounts
                : r.length == 0
                ? l.rachaRelight
                : l.rachaUntilMidnight,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              color: r.today || atRisk ? ember : AppColors.lunaDim,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.rachaWeek),
          GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: _Week(racha: r, now: now, ember: ember),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              l.rachaLore,
              textAlign: TextAlign.center,
              style: AppFonts.ui(color: AppColors.lunaFaint, height: 1.55),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.rachaMilestones),
          GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: _Milestones(racha: r, ember: ember),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: AppColors.lunaDim,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l.rachaBest(r.best),
                style: AppFonts.ui(
                  color: AppColors.lunaDim,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The big ember: a soft halo (a gradient, not a blur), the ring toward the
/// next milestone and the flame.
class _Ember extends StatelessWidget {
  const _Ember({required this.racha, required this.ember});
  final Racha racha;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final lit = racha.today;
    final c = lit ? ember : AppColors.lunaFaint;
    return SizedBox.square(
      dimension: 116,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              ember.withValues(alpha: lit ? 0.38 : 0.12),
              ember.withValues(alpha: lit ? 0.10 : 0.03),
              ember.withValues(alpha: 0),
            ],
            stops: const [0, 0.55, 1],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: CustomPaint(
            painter: _RingPainter(
              progress: racha.toNext,
              color: c,
              stroke: 4,
              glow: lit,
            ),
            child: Center(
              child: Icon(
                Icons.local_fire_department_rounded,
                size: 46,
                color: c,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The last seven days, oldest on the left: an ember on each day with
/// progress, joined to its neighbors while the run holds; today ringed.
class _Week extends StatelessWidget {
  const _Week({required this.racha, required this.now, required this.ember});
  final Racha racha;
  final DateTime now;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final narrow = DateFormat('EEEEE', locale);
    const n = Racha.week;
    return Row(
      children: [
        for (var col = 0; col < n; col++)
          () {
            final ago = n - 1 - col;
            final day = DateTime(now.year, now.month, now.day - ago);
            final on = racha.activeAgo(ago);
            return Expanded(
              child: _Day(
                label: narrow.format(day).toUpperCase(),
                on: on,
                today: ago == 0,
                linkLeft: on && col > 0 && racha.activeAgo(ago + 1),
                linkRight: on && ago > 0 && racha.activeAgo(ago - 1),
                ember: ember,
              ),
            );
          }(),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.label,
    required this.on,
    required this.today,
    required this.linkLeft,
    required this.linkRight,
    required this.ember,
  });
  final String label;
  final bool on, today, linkLeft, linkRight;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    const dot = 30.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            weight: today ? FontWeight.w700 : FontWeight.w500,
            color: today ? ember : AppColors.lunaFaint,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: dot,
          child: CustomPaint(
            painter: _LinkPainter(
              left: linkLeft,
              right: linkRight,
              color: ember.withValues(alpha: 0.28),
              thickness: dot * 0.42,
            ),
            child: Center(
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: on
                      ? RadialGradient(
                          colors: [
                            ember.withValues(alpha: 0.55),
                            ember.withValues(alpha: 0.22),
                          ],
                        )
                      : null,
                  border: on
                      ? null
                      : Border.all(
                          color: today
                              ? ember.withValues(alpha: 0.7)
                              : AppColors.lunaFaint.withValues(alpha: 0.35),
                          width: today ? 1.5 : 1,
                        ),
                ),
                child: on
                    ? const Icon(
                        Icons.local_fire_department_rounded,
                        size: 17,
                        color: AppColors.luna,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The band joining two lit days, drawn half on each side of a cell.
class _LinkPainter extends CustomPainter {
  const _LinkPainter({
    required this.left,
    required this.right,
    required this.color,
    required this.thickness,
  });
  final bool left, right;
  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    if (!left && !right) return;
    final paint = Paint()..color = color;
    final mid = size.width / 2;
    final top = (size.height - thickness) / 2;
    if (left) {
      canvas.drawRect(Rect.fromLTWH(0, top, mid, thickness), paint);
    }
    if (right) {
      canvas.drawRect(
        Rect.fromLTWH(mid, top, size.width - mid, thickness),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_LinkPainter old) =>
      old.left != left ||
      old.right != right ||
      old.color != color ||
      old.thickness != thickness;
}

/// The milestones as a path: a line from the first to the last, lit as far
/// as the streak goes; each node an ember once reached, the next one
/// ringed with how far along it is.
class _Milestones extends StatelessWidget {
  const _Milestones({required this.racha, required this.ember});
  final Racha racha;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final marks = Racha.milestones.entries.toList();
    final next = racha.nextMilestone;
    return Column(
      children: [
        for (var i = 0; i < marks.length; i++)
          _Mark(
            days: marks[i].key,
            seron: marks[i].value,
            reached: racha.length >= marks[i].key,
            next: marks[i].key == next,
            progress: marks[i].key == next ? racha.toNext : 0,
            left: marks[i].key - racha.length,
            first: i == 0,
            last: i == marks.length - 1,
            // The line below a node is lit once the streak has passed it.
            litAbove: racha.length >= marks[i].key,
            litBelow: i + 1 < marks.length && racha.length >= marks[i + 1].key,
            ember: ember,
          ),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({
    required this.days,
    required this.seron,
    required this.reached,
    required this.next,
    required this.progress,
    required this.left,
    required this.first,
    required this.last,
    required this.litAbove,
    required this.litBelow,
    required this.ember,
  });
  final int days, seron, left;
  final bool reached, next, first, last, litAbove, litBelow;
  final double progress;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = reached ? ember : (next ? AppColors.luna : AppColors.lunaFaint);
    const node = 22.0;
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          SizedBox(
            width: node,
            child: CustomPaint(
              painter: _PathPainter(
                above: !first,
                below: !last,
                litAbove: litAbove,
                litBelow: litBelow,
                ember: ember,
                gap: node / 2 + 3,
              ),
              child: Center(
                child: SizedBox.square(
                  dimension: node,
                  child: reached
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ember.withValues(alpha: 0.24),
                          ),
                          child: Icon(
                            Icons.local_fire_department_rounded,
                            size: 14,
                            color: ember,
                          ),
                        )
                      : CustomPaint(
                          painter: _RingPainter(
                            progress: progress,
                            color: next ? ember : AppColors.lunaFaint,
                            stroke: 2,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.rachaMilestoneDays(days),
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: next || reached ? FontWeight.w700 : FontWeight.w500,
                    color: c,
                  ),
                ),
                if (next)
                  Text(
                    l.rachaDaysLeft(left),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: ember,
                      weight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              color: (reached ? ember : AppColors.seron).withValues(
                alpha: reached ? 0.16 : 0.08,
              ),
            ),
            child: Text(
              '+${formatSeron(seron)}',
              style: AppFonts.ui(
                size: AppFontSize.body,
                color: reached
                    ? ember
                    : AppColors.seron.withValues(alpha: next ? 1 : 0.6),
                weight: FontWeight.w700,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }
}

/// The milestone path's line through one row, leaving a gap at the node.
class _PathPainter extends CustomPainter {
  const _PathPainter({
    required this.above,
    required this.below,
    required this.litAbove,
    required this.litBelow,
    required this.ember,
    required this.gap,
  });
  final bool above, below, litAbove, litBelow;
  final Color ember;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final mid = size.height / 2;
    Paint line(bool lit) => Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = lit
          ? ember.withValues(alpha: 0.6)
          : AppColors.lunaFaint.withValues(alpha: 0.18);
    if (above) {
      canvas.drawLine(Offset(x, 0), Offset(x, mid - gap), line(litAbove));
    }
    if (below) {
      canvas.drawLine(
        Offset(x, mid + gap),
        Offset(x, size.height),
        line(litBelow),
      );
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.above != above ||
      old.below != below ||
      old.litAbove != litAbove ||
      old.litBelow != litBelow ||
      old.ember != ember ||
      old.gap != gap;
}
