import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';
import 'edge_fade.dart';
import 'pressable.dart';
import 'settled_fade.dart';

/// The pieces of a world's card on Inicio (Tsuki's and Sunny's): three
/// numbers that count up, the week's lit days, the latest in a row.

/// How many days the week holds, today last.
const worldWeek = 7;

/// Days back from [today] to [at], by the calendar (a summer-time night is
/// no shorter a day).
int daysAgo(DateTime today, DateTime at) => DateTime.utc(
  today.year,
  today.month,
  today.day,
).difference(DateTime.utc(at.year, at.month, at.day)).inDays;

/// Sets [at]'s bit in [lit] when it falls in the week.
int lightDay(int lit, DateTime today, DateTime at) {
  final d = daysAgo(today, at);
  return d >= 0 && d < worldWeek ? lit | 1 << d : lit;
}

/// A world card's title: the world and its epithet, in its own light.
class WorldTitle extends StatelessWidget {
  const WorldTitle(this.text, {super.key, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    textAlign: TextAlign.center,
    style: AppFonts.label(color: color),
  );
}

/// A section's small caps, with something at its other end.
class WorldHeading extends StatelessWidget {
  const WorldHeading(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.label(),
        ),
      ),
      ?trailing,
    ],
  );
}

/// A small line of light with its icon after it: what the week gave.
class WorldTag extends StatelessWidget {
  const WorldTag(
    this.text, {
    super.key,
    required this.icon,
    required this.color,
  });
  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        text,
        style: AppFonts.ui(
          size: AppFontSize.caption,
          weight: FontWeight.w700,
          color: color,
        ),
      ),
      const SizedBox(width: AppSpacing.xs),
      Icon(icon, size: 14, color: color),
    ],
  );
}

/// A faint line under the numbers or the week.
class WorldNote extends StatelessWidget {
  const WorldNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint),
  );
}

/// One of a card's three numbers.
class WorldNumber {
  const WorldNumber({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.show,
  });

  final double value;
  final String label;
  final IconData icon;
  final Color color;

  /// How the value reads; whole and grouped when not given.
  final String Function(double)? show;
}

/// Hours as a card shows them: a tenth under ten, whole past it.
String Function(double) worldHours(BuildContext context, double hours) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final format = NumberFormat(hours < 10 ? '0.#' : '#,##0', locale);
  return (v) => v <= 0 ? '0' : format.format(v);
}

/// Three numbers that count up to themselves; a tap opens the world in
/// numbers.
class WorldNumbers extends StatelessWidget {
  const WorldNumbers({super.key, required this.numbers, required this.onTap});
  final List<WorldNumber> numbers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final grouped = NumberFormat('#,##0', locale);
    String read(WorldNumber n) =>
        (n.show ?? (v) => grouped.format(v.round()))(n.value);
    final divider = Container(
      width: 1,
      height: 36,
      color: AppColors.luna.withValues(alpha: 0.1),
    );
    return Semantics(
      // Its own node: read (and tapped) apart from the card's title.
      container: true,
      button: true,
      label: [for (final n in numbers) '${read(n)} ${n.label}'].join(' · '),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              for (final (i, n) in numbers.indexed) ...[
                if (i > 0) divider,
                Expanded(
                  child: _Number(
                    number: n,
                    show: n.show ?? (v) => grouped.format(v.round()),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.number, required this.show});
  final WorldNumber number;
  final String Function(double) show;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final n = number;
    return Column(
      children: [
        Icon(n.icon, size: 16, color: n.color),
        const SizedBox(height: AppSpacing.xs),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? n.value : 0, end: n.value),
          duration: still ? Duration.zero : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              show(v),
              maxLines: 1,
              style: AppFonts.display(size: AppFontSize.headline)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            n.label,
            maxLines: 1,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaDim,
            ),
          ),
        ),
      ],
    );
  }
}

/// The last seven days, today last: a lit body on each day with progress.
/// They light one after another as the card arrives: each only moved and
/// faded on the way (nothing is built again on those frames).
class WorldWeek extends StatefulWidget {
  const WorldWeek({
    super.key,
    required this.lit,
    required this.today,
    required this.icon,
    required this.colors,
  });

  /// Bit `i` set when the day `i` days back had progress.
  final int lit;
  final DateTime today;

  /// What a lit day holds (a sun, a moon).
  final IconData icon;

  /// A lit day's light, from its top-left to its bottom-right.
  final List<Color> colors;

  @override
  State<WorldWeek> createState() => _WorldWeekState();
}

class _WorldWeekState extends State<WorldWeek>
    with SingleTickerProviderStateMixin {
  late final _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  /// Each day's own stretch of the whole, left to right, settling a little
  /// past its place.
  late final _days = [
    for (var col = 0; col < worldWeek; col++)
      CurvedAnimation(
        parent: _arrive,
        curve: Interval(
          col * 0.08,
          math.min(1, col * 0.08 + 0.44),
          curve: Curves.easeOutBack,
        ),
      ),
  ];

  /// Arrived: the days drawn plainly, without a fade or a scale around
  /// each (a layer apiece, kept for good, for nothing).
  var _settled = false;

  @override
  void initState() {
    super.initState();
    _arrive.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _settled = true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrive.isAnimating || _arrive.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _arrive.value = 1;
    } else {
      _arrive.forward();
    }
  }

  @override
  void dispose() {
    for (final d in _days) {
      d.dispose();
    }
    _arrive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final narrow = DateFormat('EEEEE', locale);
    final full = DateFormat('EEEE', locale);
    final today = widget.today;
    bool on(int ago) => widget.lit >> ago & 1 == 1;
    return Row(
      children: [
        for (var col = 0; col < worldWeek; col++)
          () {
            final ago = worldWeek - 1 - col;
            final day = DateTime(today.year, today.month, today.day - ago);
            final name = full.format(day);
            return Expanded(
              child: Semantics(
                label: on(ago) ? l.rachaDayLit(name) : l.rachaDayDark(name),
                excludeSemantics: true,
                child: _Day(
                  label: narrow.format(day).toUpperCase(),
                  on: on(ago),
                  today: ago == 0,
                  linkLeft: on(ago) && col > 0 && on(ago + 1),
                  t: _settled ? null : _days[col],
                  icon: widget.icon,
                  colors: widget.colors,
                ),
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
    required this.t,
    required this.icon,
    required this.colors,
  });

  final String label;
  final bool on, today, linkLeft;

  /// How far it has arrived, 0 to 1 (a little past, as it settles); null
  /// once it has.
  final Animation<double>? t;
  final IconData icon;
  final List<Color> colors;

  static const _dot = 28.0;
  static final _grow = Tween<double>(begin: 0.4, end: 1);

  Widget _arriving(Widget child, {bool grow = true}) {
    final t = this.t;
    if (t == null) return child;
    return SettledFade(
      opacity: t,
      child: grow
          ? ScaleTransition(scale: t.drive(_grow), child: child)
          : child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = colors.first;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            weight: today ? FontWeight.w700 : FontWeight.w500,
            color: today ? light : AppColors.lunaFaint,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          height: _dot,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Two days in a row hold hands.
              if (linkLeft)
                Positioned.fill(
                  // Half a day back: from the edge of the one before to the
                  // edge of this one, however wide the row is.
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, 0),
                    child: Center(
                      child: _arriving(
                        Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(
                            horizontal: _dot / 2,
                          ),
                          color: light.withValues(alpha: 0.35),
                        ),
                        grow: false,
                      ),
                    ),
                  ),
                ),
              if (on)
                _arriving(
                  Container(
                    width: _dot,
                    height: _dot,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: colors,
                      ),
                    ),
                    child: Icon(icon, size: 15, color: const Color(0xE6050608)),
                  ),
                )
              else
                Container(
                  width: _dot,
                  height: _dot,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: today ? 1.5 : 1,
                      color: today
                          ? light.withValues(alpha: 0.7)
                          : AppColors.luna.withValues(alpha: 0.12),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The latest, to the card's own edges and fading there: the row reads as
/// one that goes on, not as a cover cut short.
class WorldRecentRow extends StatelessWidget {
  const WorldRecentRow({
    super.key,
    required this.height,
    required this.count,
    required this.itemBuilder,
  });

  final double height;
  final int count;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, c) => OverflowBox(
        maxWidth: c.maxWidth + AppSpacing.xl * 2,
        minWidth: c.maxWidth + AppSpacing.xl * 2,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          scrollDirection: Axis.horizontal,
          // The next screenful built ahead: its covers are on their way before
          // the row is swiped to them, sharp as they come into sight.
          scrollCacheExtent: const ScrollCacheExtent.viewport(1),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
          itemBuilder: (context, i) =>
              EdgeFade(start: 0.07, end: 0.9, child: itemBuilder(context, i)),
        ),
      ),
    ),
  );
}
