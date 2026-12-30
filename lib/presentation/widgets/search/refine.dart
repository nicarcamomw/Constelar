import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass_controls.dart';
import '../dust_label.dart';
import '../pressable.dart';
import '../../../core/theme/ambient_palette.dart';

/// One of a few kinds of result.
class KindItem<T> {
  const KindItem(this.value, this.label, IconData this.icon) : draw = null;

  /// One whose mark isn't in a font (the Switch's).
  const KindItem.drawn(this.value, this.label, this.draw) : icon = null;

  final T value;
  final String label;
  final IconData? icon;
  final Widget Function(double size, Color color)? draw;
}

/// Picks one kind of result (Todo, Películas, Series, Personas): a glass bar
/// of icons where the one picked opens up with its name, under a light that
/// slides and widens with it, the others stepping aside so its whole name
/// fits at its own size. Each kind is a button a reader announces by its name, as
/// selected or not, one of a group.
class KindSwitch<T> extends StatelessWidget {
  const KindSwitch({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.accent,
  });

  final List<KindItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;
  final Color accent;

  static const _height = 46.0;
  static const _pad = 4.0;

  /// The least a kind not picked is left with: its icon, still a finger's.
  static const _least = 40.0;

  /// How wide [k] is with its name out.
  static double _named(BuildContext context, KindItem<Object?> k) {
    final text = TextPainter(
      text: TextSpan(text: k.label, style: _Kind.style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = text.width;
    text.dispose();
    return width + _Kind.icon + _Kind.gap + _Kind.side * 2;
  }

  @override
  Widget build(BuildContext context) {
    final at = items.indexWhere((k) => k.value == value);
    final palette = AmbientPalette.of(context);
    // Its motion repaints only itself, never the screen around it.
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.glassFillTop, palette.glassFillBottom],
          ),
          border: Border.all(color: palette.rimBright.withValues(alpha: 0.3)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(_pad),
          // Its height said outright: the row beside it asks before laying out.
          child: SizedBox(
            height: _height,
            child: LayoutBuilder(
              builder: (context, box) {
                final n = items.length;
                // The one picked takes what its name asks for, with air
                // round it; the others share what's left.
                final w = box.maxWidth;
                final open = math.min(
                  math.max(_named(context, items[at]) + 16, w * 0.4),
                  math.max(w - _least * (n - 1), w / n),
                );
                final closed = n > 1 ? (w - open) / (n - 1) : 0.0;
                double left(int i) =>
                    i <= at ? closed * i : open + closed * (i - 1);
                double width(int i) => i == at ? open : closed;
                const motion = Curves.easeOutCubic;
                return Stack(
                  children: [
                    // The light under the kind picked.
                    AnimatedPositioned(
                      duration: AppMotion.normal,
                      curve: motion,
                      left: left(at),
                      width: width(at),
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              accent.withValues(alpha: 0.38),
                              accent.withValues(alpha: 0.14),
                            ],
                          ),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.7),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.3),
                              blurRadius: 14,
                              spreadRadius: -4,
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (final (i, k) in items.indexed)
                      AnimatedPositioned(
                        key: ValueKey(k.value),
                        duration: AppMotion.normal,
                        curve: motion,
                        left: left(i),
                        width: width(i),
                        top: 0,
                        bottom: 0,
                        child: _Kind(
                          item: k,
                          selected: i == at,
                          accent: accent,
                          onTap: () {
                            if (k.value == value) return;
                            HapticFeedback.selectionClick();
                            onChanged(k.value);
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Kind<T> extends StatelessWidget {
  const _Kind({
    required this.item,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final KindItem<T> item;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  static const icon = 20.0;
  static const gap = 7.0;
  static const side = 10.0;
  static final style = AppFonts.ui(
    size: AppFontSize.bodyLg,
    weight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: item.label,
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        // The name opens out of the icon as the light widens, and folds
        // back into it: clipped to the kind's width while it moves.
        child: ClipRect(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: selected ? 1 : 0),
            duration: AppMotion.normal,
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: side),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      switch (Color.lerp(AppColors.lunaFaint, accent, t)!) {
                        final c =>
                          item.draw?.call(icon, c) ??
                              Icon(item.icon, size: icon, color: c),
                      },
                      if (t > 0)
                        Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: t,
                          // Seen only at the end: the name going is
                          // gone before the light leaves it, the one coming
                          // shows once there's room. Faded by its own color,
                          // not a layer.
                          child: Padding(
                            padding: const EdgeInsets.only(left: gap),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: style.copyWith(
                                color: AppColors.luna.withValues(
                                  alpha: ((t - 0.7) / 0.3).clamp(0.0, 1.0),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A filter that's on, shown in the bar so it can be taken off right there.
class ActiveFilter {
  const ActiveFilter({
    required this.label,
    required this.icon,
    required this.onRemove,
  });

  final String label;
  final IconData icon;
  final VoidCallback onRemove;
}

/// The way into the filters: "Filtros" with how many are on, then each one
/// that's on as a pill with its own X. With none on, a hint of what's there.
class RefineBar extends StatefulWidget {
  const RefineBar({
    super.key,
    required this.active,
    required this.onOpen,
    required this.onClear,
    required this.hint,
    required this.accent,
    this.withButton = true,
  });

  /// The "Filtros" pill (and the hint) at its start. Off where the filters
  /// open from a square beside the field ([FilterSquare]): then the bar is
  /// only the filters that are on, and nothing at all while none is.
  final bool withButton;

  final List<ActiveFilter> active;
  final VoidCallback onOpen;
  final VoidCallback onClear;

  /// What the filters are, while none is on.
  final String hint;
  final Color accent;

  @override
  State<RefineBar> createState() => _RefineBarState();
}

class _RefineBarState extends State<RefineBar> {
  /// The ones already there as the bar comes don't open one by one.
  var _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _shown = true);
  }

  @override
  Widget build(BuildContext context) {
    final RefineBar(:withButton, :active, :accent, :onOpen, :onClear, :hint) =
        widget;
    final l = context.l;
    if (!withButton && active.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          if (withButton) ...[
            _FiltersButton(count: active.length, accent: accent, onTap: onOpen),
            const SizedBox(width: AppSpacing.sm),
          ],
          if (active.isEmpty)
            ExcludeSemantics(
              child: Pressable(
                radius: 8,
                onTap: onOpen,
                child: Text(
                  hint,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ),
            )
          else ...[
            for (final f in active)
              _Pill(
                key: ValueKey(f.label),
                filter: f,
                accent: accent,
                opens: _shown,
                alone: active.length == 1,
              ),
            if (active.length > 1)
              TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onClear();
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.lunaDim,
                  minimumSize: const Size(44, 44),
                ),
                child: Text(l.filtersClear),
              ),
          ],
        ],
      ),
    );
  }
}

/// A square of glass beside the search field: an icon, lit in [accent]
/// when [on], with a small count on its corner if [badge] isn't null. Fills
/// the height it's given (the field's), square.
class SearchSquare extends StatelessWidget {
  const SearchSquare({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.on = false,
    this.badge,
  });

  final IconData icon;

  /// What it does, for a reader and the tooltip.
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool on;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    const radius = AppRadius.card - 4;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Pressable(
          radius: radius,
          haptic: false,
          onTap: () {
            HapticFeedback.selectionClick();
            // The keyboard isn't left up under the sheet it opens.
            FocusManager.instance.primaryFocus?.unfocus();
            onTap();
          },
          child: AspectRatio(
            aspectRatio: 1,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                // The field's own glass, or the accent's light when on.
                color: on
                    ? accent.withValues(alpha: 0.2)
                    : palette.rimBright.withValues(alpha: 0.16),
                border: Border.all(
                  color: on
                      ? accent.withValues(alpha: 0.7)
                      : palette.rimBright.withValues(alpha: 0.3),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 22, color: on ? accent : AppColors.lunaDim),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: AnimatedSwitcher(
                      duration: AppMotion.fast,
                      transitionBuilder: (child, a) =>
                          ScaleTransition(scale: a, child: child),
                      child: badge == null
                          ? const SizedBox.shrink()
                          : Container(
                              key: ValueKey(badge),
                              constraints: const BoxConstraints(minWidth: 18),
                              height: 18,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                '$badge',
                                style: AppFonts.ui(
                                  size: AppFontSize.caption - 1,
                                  weight: FontWeight.w700,
                                  color: const Color(0xFF14090F),
                                ),
                              ),
                            ),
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

/// The filters as a square beside the search field: lit, with how many are
/// on, when any is.
class FilterSquare extends StatelessWidget {
  const FilterSquare({
    super.key,
    required this.count,
    required this.accent,
    required this.onTap,
  });

  final int count;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SearchSquare(
      icon: Icons.tune_rounded,
      label: count > 0 ? l.filtersOn(count) : l.filtersTitle,
      accent: accent,
      onTap: onTap,
      on: count > 0,
      badge: count > 0 ? count : null,
    );
  }
}

/// A search field with squares beside it ([FilterSquare], the history), all
/// the same height.
class FieldWithFilters extends StatelessWidget {
  const FieldWithFilters({
    super.key,
    required this.field,
    this.trailing = const [],
  });

  final Widget field;

  /// The squares, in order (none: just the field).
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    if (trailing.isEmpty) return field;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: field),
          for (final w in trailing)
            if (w is FoldingSquare)
              w
            else ...[
              const SizedBox(width: AppSpacing.sm),
              w,
            ],
        ],
      ),
    );
  }
}

/// A square of [FieldWithFilters] that isn't always there: it folds away
/// (its gap too), the field widening into its place, and opens back.
class FoldingSquare extends StatefulWidget {
  const FoldingSquare({super.key, required this.show, required this.child});

  final bool show;
  final Widget child;

  @override
  State<FoldingSquare> createState() => _FoldingSquareState();
}

class _FoldingSquareState extends State<FoldingSquare>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: widget.show ? 1 : 0,
  );

  @override
  void didUpdateWidget(FoldingSquare old) {
    super.didUpdateWidget(old);
    if (old.show == widget.show) return;
    _turn(context, _open, widget.show);
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _open,
    builder: (context, child) {
      if (_open.isDismissed) return const SizedBox.shrink();
      final t = Curves.easeInOutCubic.transform(_open.value);
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        widthFactor: t,
        child: Opacity(
          // Gone before the field reaches it.
          opacity: ((t - 0.35) / 0.65).clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
        ),
      );
    },
    child: IgnorePointer(
      ignoring: !widget.show,
      child: ExcludeSemantics(
        excluding: !widget.show,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
          child: widget.child,
        ),
      ),
    ),
  );
}

/// [turn] towards open or closed; at once with the animations off.
void _turn(BuildContext context, AnimationController turn, bool open) {
  if (MediaQuery.disableAnimationsOf(context)) {
    turn.value = open ? 1 : 0;
  } else {
    // Not animateTo: folded by it, it would end "completed", and what's
    // folded stay built out of sight.
    open ? turn.forward() : turn.reverse();
  }
}

/// A row that isn't always there (the filters that are on): it unfolds as
/// it comes, what's under it moving down, and folds away when [child] is
/// null, showing till then what it last had.
class UnfoldingRow extends StatefulWidget {
  const UnfoldingRow({super.key, required this.child});

  final Widget? child;

  @override
  State<UnfoldingRow> createState() => _UnfoldingRowState();
}

class _UnfoldingRowState extends State<UnfoldingRow>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: widget.child == null ? 0 : 1,
  );

  late Widget? _last = widget.child;

  /// Come back while it was folding: made anew, not what was going (a pill
  /// already turned to dust).
  var _time = 0;

  @override
  void didUpdateWidget(UnfoldingRow old) {
    super.didUpdateWidget(old);
    if (widget.child case final child?) {
      _last = child;
      if (old.child == null) {
        _time++;
        _turn(context, _open, true);
      }
    } else if (old.child != null) {
      _turn(context, _open, false);
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _open,
    builder: (context, child) {
      if (_open.isDismissed) return const SizedBox.shrink();
      final whole = _open.isCompleted;
      final t = Curves.easeInOutCubic.transform(_open.value);
      return ClipRect(
        // Whole, a pill pulled out of it (and its dust) isn't cut.
        clipBehavior: whole ? Clip.none : Clip.hardEdge,
        child: Align(
          alignment: AlignmentDirectional.bottomStart,
          heightFactor: t,
          child: Opacity(opacity: t, child: child),
        ),
      );
    },
    child: IgnorePointer(
      ignoring: widget.child == null,
      child: ExcludeSemantics(
        excluding: widget.child == null,
        child: KeyedSubtree(key: ValueKey(_time), child: _last ?? _none),
      ),
    ),
  );

  static const _none = SizedBox.shrink();
}

class _FiltersButton extends StatelessWidget {
  const _FiltersButton({
    required this.count,
    required this.accent,
    required this.onTap,
  });

  final int count;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final on = count > 0;
    return Semantics(
      button: true,
      label: on ? l.filtersOn(count) : l.filtersTitle,
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        haptic: false,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppMotion.fast,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: on
                  ? [
                      accent.withValues(alpha: 0.32),
                      accent.withValues(alpha: 0.12),
                    ]
                  : [
                      AmbientPalette.of(context).glassFillTop,
                      AmbientPalette.of(context).glassFillBottom,
                    ],
            ),
            border: Border.all(
              color: on
                  ? accent.withValues(alpha: 0.7)
                  : AmbientPalette.of(context).rimBright.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tune_rounded, size: 18, color: accent),
              const SizedBox(width: 6),
              Text(
                l.filtersTitle,
                style: AppFonts.ui(
                  size: AppFontSize.body,
                  weight: FontWeight.w600,
                  color: AppColors.luna,
                ),
              ),
              AnimatedSwitcher(
                duration: AppMotion.fast,
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: on
                    ? Container(
                        key: ValueKey(count),
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            weight: FontWeight.w700,
                            color: const Color(0xFF14090F),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A filter that's on, as a pill: a tap on it, or pulling it out of the
/// bar (up or down, then anywhere), takes it off, the pill coming apart
/// into dust where it was let go and the others closing the gap. Let go
/// short of that, it springs back.
class _Pill extends StatefulWidget {
  const _Pill({
    super.key,
    required this.filter,
    required this.accent,
    required this.opens,
    required this.alone,
  });

  /// The only one on: with it goes the whole bar, which folds over its
  /// dust.
  final bool alone;

  /// Added to a bar already in sight: it opens there, the others moving.
  final bool opens;

  final ActiveFilter filter;
  final Color accent;

  @override
  State<_Pill> createState() => _PillState();
}

class _PillState extends State<_Pill> with TickerProviderStateMixin {
  /// How far it's pulled before letting go takes it off.
  static const _reach = 56.0;

  var _offset = Offset.zero;
  Offset? _start;
  var _held = false;
  var _armed = false;
  var _away = false;

  /// Back into place, let go short.
  late final _back = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
  )..addListener(_springing);
  Offset _from = Offset.zero;

  /// Its width opening as it's added.
  late final _come = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: 1,
  );

  /// Turning to dust, and before that's over its width closing, the others
  /// moving in.
  late final _leave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  )..addListener(_leaving);
  static const _closing = Interval(0.45, 1, curve: AppMotion.move);
  var _told = false;

  /// The filter is off once the pill has gone; alone, as soon as it's
  /// plainly going: what's under it answers without a wait.
  void _leaving() {
    if (_told || _leave.value < (widget.alone ? 0.46 : 1)) return;
    _told = true;
    // The filter as it's then, not as it was when it was let go: another
    // taken off meanwhile would come back.
    widget.filter.onRemove();
  }

  @override
  void initState() {
    super.initState();
    if (widget.opens) _come.forward(from: 0);
  }

  @override
  void dispose() {
    _back.dispose();
    _come.dispose();
    _leave.dispose();
    super.dispose();
  }

  void _springing() => setState(
    () => _offset = Offset.lerp(
      _from,
      Offset.zero,
      Curves.easeOutBack.transform(_back.value),
    )!,
  );

  void _take() {
    if (_away) return;
    HapticFeedback.selectionClick();
    setState(() {
      _away = true;
      _held = false;
    });
    _leave.forward();
  }

  void _onStart(DragStartDetails d) {
    if (_away) return;
    _back.stop();
    HapticFeedback.selectionClick();
    setState(() {
      _start = d.globalPosition - _offset;
      _held = true;
    });
  }

  void _onUpdate(DragUpdateDetails d) {
    final start = _start;
    if (start == null || _away) return;
    final offset = d.globalPosition - start;
    final armed = offset.distance > _reach;
    if (armed != _armed) HapticFeedback.selectionClick();
    setState(() {
      _offset = offset;
      _armed = armed;
    });
  }

  void _onEnd(DragEndDetails d) {
    if (_start == null || _away) return;
    _start = null;
    if (_armed || d.velocity.pixelsPerSecond.distance > 900) {
      _take();
    } else {
      setState(() => _held = false);
      _from = _offset;
      _back.forward(from: 0);
    }
  }

  void _onCancel() {
    if (_start == null || _away) return;
    _start = null;
    setState(() => _held = false);
    _from = _offset;
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    final accent = widget.accent;
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.only(left: AppSpacing.md, right: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.12),
          _held ? const Color(0xF20C1226) : const Color(0x00000000),
        ),
        border: Border.all(
          color: accent.withValues(alpha: _armed ? 0.2 : 0.45),
        ),
        boxShadow: _held
            ? const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(filter.icon, size: 15, color: accent),
          const SizedBox(width: 6),
          Text(
            filter.label,
            style: AppFonts.ui(
              size: AppFontSize.body,
              weight: FontWeight.w500,
              color: AppColors.luna,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.luna.withValues(alpha: 0.1),
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.lunaDim,
            ),
          ),
        ],
      ),
    );
    // Held: up a little, tilting the way it's pulled; past its reach, it
    // fades a little, ready to go.
    final tilt = (_offset.dx / 600).clamp(-0.08, 0.08);
    final moved = Transform.translate(
      offset: _offset,
      child: Transform.rotate(
        angle: _held ? tilt : 0,
        child: AnimatedScale(
          scale: _held ? (_armed ? 0.96 : 1.06) : 1,
          duration: AppMotion.fast,
          curve: AppMotion.move,
          child: AnimatedOpacity(
            opacity: _armed ? 0.75 : 1,
            duration: AppMotion.fast,
            child: DustAway(
              away: _away,
              dust: accent,
              duration: const Duration(milliseconds: 480),
              child: pill,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: context.l.filterRemove(filter.label),
      excludeSemantics: true,
      onTap: _take,
      child: AnimatedBuilder(
        animation: Listenable.merge([_come, _leave]),
        // Narrowing without clipping: the dust still drifts over the gap.
        builder: (context, child) => Align(
          alignment: Alignment.centerLeft,
          widthFactor:
              AppMotion.move.transform(_come.value) *
              (1 - _closing.transform(_leave.value)),
          child: Opacity(opacity: _come.value, child: child),
        ),
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _take,
            onVerticalDragStart: _onStart,
            onVerticalDragUpdate: _onUpdate,
            onVerticalDragEnd: _onEnd,
            onVerticalDragCancel: _onCancel,
            child: moved,
          ),
        ),
      ),
    );
  }
}

/// Every filter at once, in sections: each choice applies as it's tapped
/// (the results behind follow), one tap again takes it off.
class RefineSheet extends StatelessWidget {
  const RefineSheet({
    super.key,
    required this.sections,
    required this.onClear,
    required this.canClear,
    this.found,
    this.done,
  });

  final List<Widget> sections;
  final VoidCallback onClear;
  final bool canClear;

  /// How many pass the filters, told again on each tap.
  final String? found;

  /// The button that closes the sheet, in the ambiente's own style. None:
  /// each tap has already filtered, and the sheet closes like any other.
  final Widget? done;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      // Its own margins: the sheet brings none, and the title and chips
      // were touching the edge.
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.filtersTitle,
                          style: AppFonts.display(size: AppFontSize.headline),
                        ),
                      ),
                      if (found case final found?)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            found,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaDim,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedOpacity(
                  opacity: canClear ? 1 : 0.35,
                  duration: AppMotion.fast,
                  child: TextButton.icon(
                    onPressed: canClear
                        ? () {
                            HapticFeedback.selectionClick();
                            onClear();
                          }
                        : null,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: Text(l.filtersClear),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.lunaDim,
                      minimumSize: const Size(44, 44),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            // A handful of sections: all built at once, so every choice is
            // there for a reader to reach.
            // The choices scroll under soft edges, so the last row fades
            // out instead of being cut straight off above the button.
            Flexible(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0, 0.03, 0.92, 1],
                ).createShader(r),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, section) in sections.indexed) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.lg),
                        section,
                      ],
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
            if (done case final done?) ...[
              const SizedBox(height: AppSpacing.md),
              Center(child: done),
            ],
          ],
        ),
      ),
    );
  }
}

/// A part of the [RefineSheet]: its title and its choices.
class RefineSection extends StatelessWidget {
  const RefineSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.accent,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Color? accent;

  /// Across from the title ("See all").
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent ?? AmbientPalette.of(context).accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: AppFonts.label(color: accent),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        // A button there is taller than the title: its own room is enough.
        if (trailing == null) const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}

/// A section's chips, each made once for its value and whether it's on:
/// handed back as they were while neither changes, so a tap redraws only
/// the chip it turned on and the one it turned off. What a chip does on a
/// tap must read the filters then, not when it was made.
class ChipKeep {
  final _kept = <Object, (bool, Object?, Widget)>{};

  Widget call(Object value, bool on, Object? look, Widget Function() make) {
    final had = _kept[value];
    if (had != null && had.$1 == on && had.$2 == look) return had.$3;
    final chip = KeyedSubtree(key: ValueKey(value), child: make());
    _kept[value] = (on, look, chip);
    return chip;
  }
}

/// Choices that flow in rows.
class RefineChoices extends StatelessWidget {
  const RefineChoices({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: children,
  );
}

/// One choice in a [RefineSection].
class RefineChip extends StatelessWidget {
  const RefineChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.accent,
    this.icon,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accent;
  final IconData? icon;

  /// Drawn in place of [icon] (a platform's glyph, a service's logo).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final lead =
        leading ??
        (icon == null
            ? null
            : Icon(
                icon,
                size: 15,
                color: selected ? accent : AppColors.lunaDim,
              ));
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        haptic: false,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.move,
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.only(
            left: lead == null ? AppSpacing.md + 2 : AppSpacing.md,
            right: AppSpacing.md + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? [
                      accent.withValues(alpha: 0.34),
                      accent.withValues(alpha: 0.12),
                    ]
                  : [
                      AmbientPalette.of(context).glassFillTop,
                      AmbientPalette.of(context).glassFillBottom,
                    ],
            ),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.75)
                  : AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (lead != null) ...[lead, const SizedBox(width: 6)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.body,
                    weight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? AppColors.luna : AppColors.lunaDim,
                  ),
                ),
              ),
              AnimatedSize(
                duration: AppMotion.fast,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: accent,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Choices that can be ticked together, in two columns: a box that fills
/// with a tick, and its name. Each tap applies at once.
class RefineChecks extends StatelessWidget {
  const RefineChecks({super.key, required this.children});
  final List<RefineCheck> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // Two to a row; one whose words need more than half takes it.
      final half = BoxConstraints(
        minWidth: (c.maxWidth - AppSpacing.sm) / 2,
        maxWidth: c.maxWidth,
      );
      return Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final child in children)
            ConstrainedBox(constraints: half, child: child),
        ],
      );
    },
  );
}

/// One box of [RefineChecks].
class RefineCheck extends StatelessWidget {
  const RefineCheck({
    super.key,
    required this.label,
    required this.checked,
    required this.onTap,
    required this.accent,
    this.icon,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;
  final Color accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    return Semantics(
      checked: checked,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        radius: AppRadius.chip,
        haptic: false,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: AppMotion.fast,
                curve: AppMotion.move,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: checked
                      ? accent
                      : palette.rimBright.withValues(alpha: 0.08),
                  border: Border.all(
                    color: checked
                        ? accent
                        : palette.rimBright.withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                ),
                child: AnimatedScale(
                  scale: checked ? 1 : 0,
                  duration: AppMotion.fast,
                  curve: Curves.easeOutBack,
                  child: const Icon(
                    Icons.check_rounded,
                    size: 17,
                    color: Color(0xFF14090F),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: checked ? accent : AppColors.lunaDim,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.body,
                    weight: checked ? FontWeight.w600 : FontWeight.w400,
                    color: checked ? AppColors.luna : AppColors.lunaDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens [sheet] as a glass sheet.
Future<void> showRefineSheet(BuildContext context, Widget sheet) {
  // The keyboard goes, and stays gone once the results show: the field
  // isn't handed the focus back as the sheet closes.
  FocusManager.instance.primaryFocus?.unfocus();
  return showGlassSheet<void>(
    context,
    builder: (_) => sheet,
    followKeyboard: false,
  );
}
