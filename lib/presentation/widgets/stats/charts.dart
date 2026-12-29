import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/stats/insights.dart';
import '../../../l10n/l10n.dart';
import '../arrive.dart' show waitForArrival;
import '../settled_fade.dart';

/// A big number with its name: for what is one figure, not a chart.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.accent = AppColors.seron,
    this.icon,
  });

  final String value;
  final String label;
  final Color accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    // Air on its right: a long one filled its half up to the next number
    // ("2,730時間50%").
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: accent),
            const SizedBox(height: AppSpacing.sm),
          ],
          // One line in any language ("267,5 h", "267.5時間"): shrink, never wrap.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppFonts.display(
                size: AppFontSize.display,
                weight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaDim,
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal bars, one series in one hue. Every row says its label and its
/// value in text, so the color only carries "how much"; tapping a row
/// lights it.
class HBarChart extends StatefulWidget {
  const HBarChart({
    super.key,
    required this.bars,
    required this.format,
    this.color = AppColors.seron,
    this.colorOf,
    this.leading,
    this.semanticsLabel,
  });

  final List<Bar> bars;
  final String Function(double) format;
  final Color color;

  /// Each bar in a color of its own (a status's), instead of [color].
  final Color Function(int index)? colorOf;

  /// An optional icon before each label (e.g. a status's own icon).
  final Widget? Function(int index)? leading;
  final String? semanticsLabel;

  @override
  State<HBarChart> createState() => _HBarChartState();
}

class _HBarChartState extends State<HBarChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final max = widget.bars.fold(0.0, (m, b) => math.max(m, b.value));
    return Semantics(
      label: widget.semanticsLabel,
      child: GrowOnSight(
        builder: (context, grown) => Column(
          children: [
            for (final (i, b) in widget.bars.indexed)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    setState(() => _selected = _selected == i ? null : i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (widget.leading?.call(i) case final lead?) ...[
                            lead,
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Expanded(
                            child: Text(
                              b.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.ui(
                                size: AppFontSize.body,
                                weight: _selected == i
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _selected == null || _selected == i
                                    ? AppColors.luna
                                    : AppColors.lunaDim,
                              ),
                            ),
                          ),
                          Text(
                            widget.format(b.value),
                            style: AppFonts.ui(
                              size: AppFontSize.body,
                              weight: FontWeight.w600,
                              color: AppColors.lunaDim,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _Track(
                        value: max == 0 ? 0 : b.value / max,
                        color: widget.colorOf?.call(i) ?? widget.color,
                        dim: _selected != null && _selected != i,
                        grown: grown,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Track extends StatelessWidget {
  const _Track({
    required this.value,
    required this.color,
    required this.dim,
    required this.grown,
  });
  final double value;
  final Color color;
  final bool dim;
  final Animation<double> grown;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    duration: AppMotion.fast,
    opacity: dim ? 0.35 : 1,
    child: SizedBox(
      height: 8,
      width: double.infinity,
      child: CustomPaint(
        painter: _TrackPainter(value.clamp(0, 1), color, grown),
      ),
    ),
  );
}

/// The bar, growing: only drawn again as it does, never laid out.
class _TrackPainter extends CustomPainter {
  _TrackPainter(this.value, this.color, this.grown) : super(repaint: grown);
  final double value;
  final Color color;
  final Animation<double> grown;

  @override
  void paint(Canvas canvas, Size size) {
    const round = Radius.circular(4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, round),
      Paint()..color = const Color(0x0FE4ECFF),
    );
    final v = value * grown.value;
    if (v <= 0) return;
    final bar = Rect.fromLTWH(0, 0, math.max(8, size.width * v), size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, round),
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.55), color],
        ).createShader(bar),
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.value != value || old.color != color || old.grown != grown;
}

/// What grows as it's first seen: [builder] gets how far it has, 0 to 1,
/// eased. It waits for its page to be in and for itself to be on screen,
/// then grows once: scrolled away it's kept, so scrolled back to it's
/// there, whole, instead of growing (and being made) again.
class GrowOnSight extends StatefulWidget {
  const GrowOnSight({
    super.key,
    required this.builder,
    this.duration = const Duration(milliseconds: 700),
    this.withPage = false,
  });

  /// Along with its page's coming, not after it: the figure at the top,
  /// which would stand at nothing meanwhile.
  final bool withPage;

  final Widget Function(BuildContext context, Animation<double> grown) builder;
  final Duration duration;

  @override
  State<GrowOnSight> createState() => _GrowOnSightState();
}

class _GrowOnSightState extends State<GrowOnSight>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration);
  late final _grown = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  ScrollPosition? _scroll;
  VoidCallback? _stopWaiting;
  var _started = false;
  var _asked = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _c.value = 1;
      return;
    }
    if (_asked) return;
    _asked = true;
    if (!widget.withPage) {
      _stopWaiting = waitForArrival(ModalRoute.of(context), _arrived);
    }
    // Already in: once laid out, to know where it is.
    if (_stopWaiting == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _arrived());
    }
  }

  void _arrived() {
    _stopWaiting = null;
    if (!mounted || _started) return;
    _scroll = Scrollable.maybeOf(context)?.position?..addListener(_scrolled);
    _look();
  }

  /// Looked at once that scroll is laid out: heard before it, it would be
  /// where it was, and one that lands there with nothing after it (a fling
  /// come to rest) would never start.
  var _looking = false;
  void _scrolled() {
    if (_looking) return;
    _looking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _looking = false;
      _look();
    });
  }

  /// Starts it once a good part of it is over the foot of the screen.
  void _look() {
    if (_started || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;
    final view = _scroll?.context.notificationContext?.findRenderObject();
    if (view is RenderBox && view.hasSize) {
      final at = box.localToGlobal(Offset.zero, ancestor: view).dy;
      if (at + math.min(box.size.height, 48) > view.size.height) return;
    }
    _started = true;
    _scroll?.removeListener(_scrolled);
    _c.forward();
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    _scroll?.removeListener(_scrolled);
    _grown.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.builder(context, _grown);
  }
}

/// Columns over a line of time, one series in one hue. The header says the
/// one touched (or the tallest); a finger along them goes from one to the
/// next.
class ColumnsChart extends StatefulWidget {
  const ColumnsChart({
    super.key,
    required this.values,
    required this.tick,
    required this.header,
    required this.semantics,
    required this.color,
    this.gap = 6,
    this.widest = 26,
  });

  final List<double> values;

  /// What's written under column [i], short.
  final String Function(int i) tick;

  /// What the header says of column [i].
  final String Function(int i) header;

  /// What a screen reader says, given the header.
  final String Function(String header) semantics;
  final Color color;
  final double gap;

  /// As wide as a column gets, when there are few.
  final double widest;

  @override
  State<ColumnsChart> createState() => _ColumnsChartState();
}

class _ColumnsChartState extends State<ColumnsChart> {
  int? _selected;

  static const _tall = 104.0;

  void _touch(double x, double width, {bool toggle = false}) {
    final n = widget.values.length;
    final i = (x / width * n).floor().clamp(0, n - 1);
    if (i == _selected) {
      if (toggle) setState(() => _selected = null);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _selected = i);
  }

  @override
  Widget build(BuildContext context) {
    final values = widget.values;
    final max = values.fold(0.0, math.max);
    final selected = _selected;
    final focus = selected != null && selected < values.length
        ? selected
        : values.lastIndexOf(max);
    final header = widget.header(focus);
    return Semantics(
      label: widget.semantics(header),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            transitionBuilder: SettledFade.switching,
            duration: AppMotion.fast,
            layoutBuilder: (child, leaving) => Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [...leaving, ?child],
            ),
            child: Text(
              header,
              key: ValueKey(header),
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                weight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, c) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) =>
                  _touch(d.localPosition.dx, c.maxWidth, toggle: true),
              onHorizontalDragStart: (d) =>
                  _touch(d.localPosition.dx, c.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  _touch(d.localPosition.dx, c.maxWidth),
              child: Column(
                children: [
                  SizedBox(
                    height: _tall,
                    width: double.infinity,
                    child: GrowOnSight(
                      builder: (context, grown) => _Focused(
                        focus: focus,
                        builder: (from, moved) => RepaintBoundary(
                          child: CustomPaint(
                            painter: _ColumnsPainter(
                              values: values,
                              max: max,
                              color: widget.color,
                              gap: widget.gap,
                              widest: widget.widest,
                              focus: focus,
                              from: from,
                              grown: grown,
                              moved: moved,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (var i = 0; i < values.length; i++)
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.tick(i),
                              style: AppFonts.ui(
                                size: AppFontSize.micro,
                                weight: focus == i
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: focus == i
                                    ? AppColors.luna
                                    : AppColors.lunaFaint,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The light going from the column it was on to the one it's on now.
class _Focused extends StatefulWidget {
  const _Focused({required this.focus, required this.builder});
  final int focus;
  final Widget Function(int from, Animation<double> moved) builder;

  @override
  State<_Focused> createState() => _FocusedState();
}

class _FocusedState extends State<_Focused>
    with SingleTickerProviderStateMixin {
  late final _moved = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );
  late var _from = widget.focus;

  @override
  void didUpdateWidget(_Focused old) {
    super.didUpdateWidget(old);
    if (old.focus == widget.focus) return;
    _from = old.focus;
    if (MediaQuery.disableAnimationsOf(context)) {
      _moved.value = 1;
    } else {
      _moved.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _moved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_from, _moved);
}

class _ColumnsPainter extends CustomPainter {
  _ColumnsPainter({
    required this.values,
    required this.max,
    required this.color,
    required this.gap,
    required this.widest,
    required this.focus,
    required this.from,
    required this.grown,
    required this.moved,
  }) : super(repaint: Listenable.merge([grown, moved]));

  final List<double> values;
  final double max;
  final Color color;
  final double gap;
  final double widest;
  final int focus;
  final int from;
  final Animation<double> grown;
  final Animation<double> moved;

  static const _dim = 0.38;

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    final slot = size.width / n;
    final width = math.min(widest, math.max(2.0, slot - gap));
    final foot = size.height - 1;
    canvas.drawRect(
      Rect.fromLTWH(0, foot, size.width, 1),
      Paint()..color = const Color(0x1FE4ECFF),
    );
    if (max <= 0) return;
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      if (values[i] <= 0) continue;
      // Each a little after the one before it, all whole at the end.
      final late = n == 1 ? 0.0 : 0.35 * i / (n - 1);
      final t = ((grown.value - late) / (1 - 0.35)).clamp(0.0, 1.0);
      if (t == 0) continue;
      final tall = math.max(4.0, (foot - 2) * values[i] / max) * t;
      final r = Rect.fromLTWH(
        slot * i + (slot - width) / 2,
        foot - tall,
        width,
        tall,
      );
      final on = i == focus
          ? _dim + (1 - _dim) * moved.value
          : i == from
          ? 1 - (1 - _dim) * moved.value
          : _dim;
      paint.shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          color.withValues(alpha: 0.5 * on),
          color.withValues(alpha: on),
        ],
      ).createShader(r);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ColumnsPainter old) =>
      !listEquals(old.values, values) ||
      old.color != color ||
      old.focus != focus ||
      old.from != from ||
      old.grown != grown ||
      old.moved != moved;
}

/// Columns for the last twelve months.
class MonthColumns extends StatelessWidget {
  const MonthColumns({
    super.key,
    required this.bars,
    required this.count,
    this.color = AppColors.terminado,
  });

  /// Labels like "2026-11", oldest first.
  final List<Bar> bars;

  /// How a month's number reads, e.g. "3 estrellas".
  final String Function(int) count;
  final Color color;

  static DateTime _month(String label) {
    final p = label.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]));
  }

  @override
  Widget build(BuildContext context) {
    // Nothing in the whole year: its line says it, with no empty chart.
    if (bars.every((b) => b.value == 0)) {
      return Text(
        context.l.statsNoneInYear,
        style: AppFonts.ui(color: AppColors.lunaDim),
      );
    }
    final locale = Intl.getCurrentLocale();
    final letter = DateFormat('MMMMM', locale);
    final whole = DateFormat.yMMMM(locale);
    return ColumnsChart(
      values: [for (final b in bars) b.value],
      tick: (i) => letter.format(_month(bars[i].label)),
      header: (i) =>
          '${whole.format(_month(bars[i].label))}: '
          '${count(bars[i].value.round())}',
      semantics: context.l.statsByMonthA11y,
      color: color,
    );
  }
}

/// What a whole is made of, as one bar in parts, each named under it with
/// its icon and its number.
class SegmentBar extends StatelessWidget {
  const SegmentBar({super.key, required this.parts, this.semanticsLabel});

  final List<({String label, int count, Color color, IconData icon})> parts;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 14,
          width: double.infinity,
          child: GrowOnSight(
            builder: (context, grown) => RepaintBoundary(
              child: CustomPaint(
                painter: _SegmentsPainter([
                  for (final p in parts) (p.count, p.color),
                ], grown),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.xl,
          runSpacing: AppSpacing.md,
          children: [
            for (final p in parts)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(p.icon, size: 16, color: p.color),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        text: '${p.label}  ',
                        style: AppFonts.ui(
                          size: AppFontSize.body,
                          color: AppColors.lunaDim,
                        ),
                        children: [
                          TextSpan(
                            text: '${p.count}',
                            style: AppFonts.ui(
                              size: AppFontSize.body,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    ),
  );
}

class _SegmentsPainter extends CustomPainter {
  _SegmentsPainter(this.parts, this.grown) : super(repaint: grown);
  final List<(int, Color)> parts;
  final Animation<double> grown;

  static const _gap = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final total = parts.fold(0, (sum, p) => sum + p.$1);
    if (total == 0) return;
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width * grown.value, size.height),
          const Radius.circular(4),
        ),
      );
    final room = size.width - _gap * (parts.length - 1);
    var x = 0.0;
    for (final (count, color) in parts) {
      final w = room * count / total;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w, size.height),
        Paint()..color = color,
      );
      x += w + _gap;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SegmentsPainter old) =>
      !listEquals(old.parts, parts) || old.grown != grown;
}
