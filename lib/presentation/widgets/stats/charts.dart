import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/stats/insights.dart';
import '../../../l10n/l10n.dart';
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
      child: Column(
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

class _Track extends StatelessWidget {
  const _Track({required this.value, required this.color, required this.dim});
  final double value;
  final Color color;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 8,
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0x0FE4ECFF),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            // As it grows only its length is new on each frame.
            AnimatedOpacity(
              duration: AppMotion.fast,
              opacity: dim ? 0.35 : 1,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.clamp(0, 1)),
                duration: AppMotion.slow,
                curve: AppMotion.enter,
                builder: (context, v, bar) => SizedBox(
                  width: math.max(v > 0 ? 8 : 0, c.maxWidth * v),
                  height: double.infinity,
                  child: bar,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      colors: [color.withValues(alpha: 0.55), color],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Columns for the last twelve months, one series in one hue. The header
/// says the month you tap (or the busiest one).
class MonthColumns extends StatefulWidget {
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

  @override
  State<MonthColumns> createState() => _MonthColumnsState();
}

class _MonthColumnsState extends State<MonthColumns> {
  int? _selected;

  ({int year, int month}) _parse(String label) {
    final p = label.split('-');
    return (year: int.parse(p[0]), month: int.parse(p[1]));
  }

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    final max = bars.fold(0.0, (m, b) => math.max(m, b.value));
    var focus = _selected;
    if (focus == null && max > 0) {
      focus = bars.lastIndexWhere((b) => b.value == max);
    }
    final locale = Intl.getCurrentLocale();
    String header;
    if (focus == null) {
      header = context.l.statsNoneInYear;
    } else {
      final d = _parse(bars[focus].label);
      final n = bars[focus].value.round();
      header =
          '${DateFormat.yMMMM(locale).format(DateTime(d.year, d.month))}: ${widget.count(n)}';
    }
    // Nothing in the whole year: its line says it, with no empty chart.
    if (max == 0) {
      return Text(header, style: AppFonts.ui(color: AppColors.lunaDim));
    }
    return Semantics(
      label: context.l.statsByMonthA11y(header),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            transitionBuilder: SettledFade.switching,
            duration: AppMotion.fast,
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
          SizedBox(
            // The tallest column, and its letter at any text size.
            height: math.max(
              120,
              92 +
                  AppSpacing.sm +
                  MediaQuery.textScalerOf(context).scale(AppFontSize.micro) *
                      1.5,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, b) in bars.indexed)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          setState(() => _selected = _selected == i ? null : i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedOpacity(
                              duration: AppMotion.fast,
                              opacity: focus == null || focus == i ? 1 : 0.4,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(
                                  begin: 0,
                                  end: max == 0 ? 0 : b.value / max,
                                ),
                                duration: AppMotion.slow,
                                curve: AppMotion.enter,
                                builder: (context, v, bar) => SizedBox(
                                  width: double.infinity,
                                  height: b.value == 0
                                      ? 2
                                      : math.max(6, 92 * v),
                                  child: bar,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: b.value == 0
                                        ? const Color(0x1FE4ECFF)
                                        : null,
                                    gradient: b.value == 0
                                        ? null
                                        : LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              widget.color.withValues(
                                                alpha: 0.5,
                                              ),
                                              widget.color,
                                            ],
                                          ),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                DateFormat('MMMMM', locale).format(
                                  DateTime(
                                    _parse(b.label).year,
                                    _parse(b.label).month,
                                  ),
                                ),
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
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
