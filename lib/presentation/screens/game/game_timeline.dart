import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/status_spans.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/settled_fade.dart';

/// "3 semanas", "2 meses": how long a stretch lasted, rounded as said.
String spanLength(AppLocalizations l, Duration d) {
  if (d.inHours < 24) return l.timelineSpanUnderDay;
  final days = d.inHours / 24;
  if (days < 14) return l.timelineSpanDays(days.round());
  if (days < 60) return l.timelineSpanWeeks((days / 7).round());
  if (days < 730) return l.timelineSpanMonths((days / 30.44).round());
  return l.timelineSpanYears((days / 365.25).round());
}

/// A world's life on one line: a stretch for each status it was in, in its
/// color and as long as it lasted, from its arrival to today. One is told
/// above it (the one it's in, at first); a touch or a slide along the line
/// tells another.
class StatusTimeline extends StatefulWidget {
  const StatusTimeline({super.key, required this.spans, required this.now});

  final List<StatusSpan> spans;
  final DateTime now;

  /// The shortest a stretch is drawn, however brief, so it can be touched.
  static const minWidth = 12.0;
  static const gap = 3.0;

  /// Where each stretch lies across [width]: as long as it lasted, none
  /// shorter than [minWidth].
  static List<(double, double)> layout(List<StatusSpan> spans, double width) {
    final n = spans.length;
    if (n == 0) return const [];
    final room = math.max(0.0, width - gap * (n - 1));
    final extra = room - minWidth * n;
    final weights = [
      for (final s in spans) math.max(1, s.length.inMinutes).toDouble(),
    ];
    final total = weights.fold(0.0, (a, w) => a + w);
    final out = <(double, double)>[];
    var x = 0.0;
    for (var i = 0; i < n; i++) {
      final w = extra <= 0 ? room / n : minWidth + extra * weights[i] / total;
      out.add((x, x + w));
      x += w + gap;
    }
    return out;
  }

  @override
  State<StatusTimeline> createState() => _StatusTimelineState();
}

class _StatusTimelineState extends State<StatusTimeline>
    with SingleTickerProviderStateMixin {
  /// The stretch told, and the one before it (for the change between).
  late int _picked = widget.spans.length - 1;
  late int _was = _picked;
  late final _shift = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );
  List<(double, double)> _places = const [];

  @override
  void didUpdateWidget(StatusTimeline old) {
    super.didUpdateWidget(old);
    // A new stretch begun (its status just changed): that one, told.
    if (old.spans.length != widget.spans.length ||
        _picked >= widget.spans.length) {
      _picked = _was = widget.spans.length - 1;
      _shift.value = 1;
    }
  }

  @override
  void dispose() {
    _shift.dispose();
    super.dispose();
  }

  void _touch(double x) {
    if (_places.isEmpty) return;
    var i = 0;
    for (var k = 0; k < _places.length; k++) {
      // Each owns half the gap on either side.
      if (x >= _places[k].$1 - StatusTimeline.gap / 2) i = k;
    }
    if (i == _picked) return;
    HapticFeedback.selectionClick();
    setState(() {
      _was = _picked;
      _picked = i;
    });
    _shift.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final spans = widget.spans;
    if (spans.isEmpty) return const SizedBox.shrink();
    final span = spans[_picked];
    final status = span.status;
    final color = status?.color ?? AppColors.lunaFaint;
    final caption = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaFaint,
    );
    final range =
        '${formatDay(span.from, now: widget.now)} – '
        '${span.current ? l.timelineToday.toLowerCase() : formatDay(span.to, now: widget.now)}';

    // What's told: the stretch's status, how long, and when.
    final told = Row(
      key: ValueKey(_picked),
      children: [
        Icon(status?.icon ?? Icons.history_rounded, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: status == null ? l.timelineUnknown : l.status(status),
                  style: AppFonts.ui(weight: FontWeight.w600, color: color),
                ),
                TextSpan(
                  text: ' · ${spanLength(l, span.length)}',
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(range, style: caption),
      ],
    );

    return Semantics(
      label: l.timelineSemantics(
        [
          for (final s in spans)
            '${s.status == null ? l.timelineUnknown : l.status(s.status!)}, '
                '${spanLength(l, s.length)}',
        ].join('; '),
      ),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              transitionBuilder: SettledFade.switching,
              duration: AppMotion.fast,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, ?current],
              ),
              child: told,
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, c) {
                _places = StatusTimeline.layout(spans, c.maxWidth);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _touch(d.localPosition.dx),
                  onHorizontalDragUpdate: (d) => _touch(d.localPosition.dx),
                  child: SizedBox(
                    height: 22,
                    width: c.maxWidth,
                    child: CustomPaint(
                      painter: _LinePainter(
                        spans: spans,
                        places: _places,
                        picked: _picked,
                        was: _was,
                        shift: _shift,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Text(
                  formatDay(spans.first.from, now: widget.now),
                  style: caption,
                ),
                const Spacer(),
                Text(l.timelineToday, style: caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The stretches as rounded bars, the told one thicker and whole, the rest
/// quieter; today's end marked by a small ring.
class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.spans,
    required this.places,
    required this.picked,
    required this.was,
    required this.shift,
  }) : super(repaint: shift);

  final List<StatusSpan> spans;
  final List<(double, double)> places;
  final int picked;
  final int was;
  final Animation<double> shift;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final t = Curves.easeOutCubic.transform(shift.value);
    final fill = Paint();
    for (var i = 0; i < spans.length && i < places.length; i++) {
      final on = lerpDouble(i == was ? 1 : 0, i == picked ? 1 : 0, t)!;
      final h = 6 + 4 * on;
      final (x0, x1) = places[i];
      final color = spans[i].status?.color ?? AppColors.lunaFaint;
      fill.color = color.withValues(alpha: 0.42 + 0.58 * on);
      canvas.drawRRect(
        RRect.fromLTRBR(x0, cy - h / 2, x1, cy + h / 2, Radius.circular(h / 2)),
        fill,
      );
    }
    // Today, at the line's end: where it still goes on.
    if (places.isNotEmpty) {
      final end = Offset(places.last.$2 - 5, cy);
      canvas
        ..drawCircle(end, 2.4, Paint()..color = AppColors.vacio)
        ..drawCircle(end, 1.4, Paint()..color = AppColors.luna);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.spans != spans ||
      old.places != places ||
      old.picked != picked ||
      old.was != was;
}
