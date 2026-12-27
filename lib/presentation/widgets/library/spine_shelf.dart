import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../arrive.dart';
import '../settled_fade.dart';
import '../sliver_by_width.dart';
import 'status_arc.dart';

/// What a spine shows: its title along it, its picture behind, and the
/// status it's in as a mark at its foot.
class Spine {
  const Spine({
    required this.title,
    required this.picture,
    required this.color,
    required this.icon,
    required this.semantics,
    this.weight = 0.5,
  });

  final String title;

  /// The whole picture, at [height] and its own width: the spine shows the
  /// middle of it.
  final Widget Function(double height) picture;

  /// The status's color and icon.
  final Color color;
  final IconData icon;

  /// How thick it is, 0..1: the more it holds (hours, seasons), the more.
  final double weight;

  /// Read by a screen reader.
  final String semantics;
}

/// A library as shelves of spines standing side by side. A touch lifts one
/// and opens what it is under its row; held, the status arc.
class SpineShelf<T> extends StatefulWidget {
  const SpineShelf({
    super.key,
    required this.items,
    required this.idOf,
    required this.spineOf,
    required this.panelOf,
    required this.arrival,
    required this.bottom,
    required this.accent,
    this.onHold,
    this.pictureAspect = 0.7,
    this.surface = const Color(0xF20C1226),
    this.top = AppSpacing.lg,
  });

  /// Room above the first shelf.
  final double top;

  /// The panel's own color, of its ambiente's night.
  final Color surface;

  final List<T> items;
  final String Function(T item) idOf;
  final Spine Function(T item) spineOf;

  /// What opens under a row for the spine lifted; [close] puts it back.
  final Widget Function(BuildContext context, T item, VoidCallback close)
  panelOf;

  /// Held: [face] is the spine as drawn, for the arc to rise from.
  final void Function(T item, Rect from, ArcFinger finger, Widget face)? onHold;

  final ArrivalWindow arrival;
  final Color accent;

  /// Kept clear at the end, under the last shelf (the nav bar).
  final double bottom;

  /// The pictures' shape, width over height.
  final double pictureAspect;

  /// How tall every spine stands.
  static const height = 172.0;
  static const minWidth = 24.0;
  static const maxWidth = 38.0;
  static const gap = 4.0;

  /// The items in rows across [width]: each as thick as its weight, every
  /// full row stretched a little to end flush, the last one left as is.
  static List<List<(int, double)>> rows(List<double> weights, double width) {
    final rows = <List<(int, double)>>[];
    var row = <(int, double)>[];
    var used = 0.0;
    for (final (i, w) in weights.indexed) {
      final thick = minWidth + (maxWidth - minWidth) * w.clamp(0.0, 1.0);
      final need = row.isEmpty ? thick : used + gap + thick;
      if (row.isNotEmpty && need > width) {
        rows.add(_flush(row, used, width));
        row = [];
        used = 0;
      }
      used = row.isEmpty ? thick : used + gap + thick;
      row.add((i, thick));
    }
    if (row.isNotEmpty) rows.add(row);
    return rows;
  }

  static List<(int, double)> _flush(
    List<(int, double)> row,
    double used,
    double width,
  ) {
    final spines = used - gap * (row.length - 1);
    final k = math.min(1.15, (width - gap * (row.length - 1)) / spines);
    return [for (final (i, w) in row) (i, w * k)];
  }

  @override
  State<SpineShelf<T>> createState() => _SpineShelfState<T>();
}

class _SpineShelfState<T> extends State<SpineShelf<T>> {
  /// The spine lifted, by id.
  final _open = ValueNotifier<String?>(null);

  @override
  void didUpdateWidget(SpineShelf<T> old) {
    super.didUpdateWidget(old);
    // Gone from what's shown (filtered, moved away): its panel goes too.
    final open = _open.value;
    if (open != null && !widget.items.any((i) => widget.idOf(i) == open)) {
      _open.value = null;
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spines = [for (final i in widget.items) widget.spineOf(i)];
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        widget.top,
        AppSpacing.page,
        widget.bottom,
      ),
      sliver: SliverByWidth(
        builder: (context, w) {
          final rows = SpineShelf.rows([for (final s in spines) s.weight], w);
          return SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, r) => Arrive(
              key: ValueKey(widget.idOf(widget.items[rows[r].first.$1])),
              play: widget.arrival.open(),
              delay: Duration(milliseconds: r.clamp(0, 6) * 50),
              rise: 0.06,
              child: _Row<T>(
                shelf: widget,
                open: _open,
                row: [
                  for (final (i, w) in rows[r]) (widget.items[i], spines[i], w),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One shelf: its spines on a board, and under it what the lifted one is.
class _Row<T> extends StatelessWidget {
  const _Row({required this.shelf, required this.open, required this.row});

  final SpineShelf<T> shelf;
  final ValueNotifier<String?> open;
  final List<(T, Spine, double)> row;

  static const _lift = 10.0;

  /// Keeps the panel just opened in sight, above the nav bar.
  void _show(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    final scrollable = Scrollable.maybeOf(context);
    if (box == null || !box.attached || scrollable == null) return;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final top = box.localToGlobal(Offset.zero).dy;
    final media = MediaQuery.of(context);
    final room = media.size.height - shelf.bottom + AppSpacing.lg;
    final over = bottom - room;
    if (over <= 0) return;
    final position = scrollable.position;
    // Never past its own top: the lifted spine stays seen.
    final by = math.min(over, top - media.padding.top - AppSpacing.lg);
    if (by <= 0) return;
    position.animateTo(
      (position.pixels + by).clamp(0, position.maxScrollExtent),
      duration: AppMotion.normal,
      curve: AppMotion.move,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: open,
    builder: (context, id, _) {
      final at = row.indexWhere((e) => shelf.idOf(e.$1) == id);
      // The lifted one's middle, for the panel's notch to point at.
      var x = 0.0;
      for (var i = 0; i < at; i++) {
        x += row[i].$3 + SpineShelf.gap;
      }
      if (at >= 0) x += row[at].$3 / 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: SpineShelf.height + _lift,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, (item, spine, width)) in row.indexed) ...[
                  if (i > 0) const SizedBox(width: SpineShelf.gap),
                  _SpineTile(
                    key: ValueKey(shelf.idOf(item)),
                    spine: spine,
                    width: width,
                    lifted: i == at,
                    dim: at >= 0 && i != at,
                    pictureAspect: shelf.pictureAspect,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      open.value = i == at ? null : shelf.idOf(item);
                    },
                    onHold: shelf.onHold == null
                        ? null
                        : (from, finger, face) =>
                              shelf.onHold!(item, from, finger, face),
                  ),
                ],
              ],
            ),
          ),
          const _Board(),
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.enter,
            alignment: Alignment.topCenter,
            onEnd: () {
              if (at >= 0) _show(context);
            },
            child: at < 0
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: _Panel(
                      notch: x,
                      surface: shelf.surface,
                      accent: row[at].$2.color,
                      child: AnimatedSwitcher(
                        transitionBuilder: SettledFade.switching,
                        duration: AppMotion.fast,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topLeft,
                          children: [...previous, ?current],
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(id),
                          child: shelf.panelOf(
                            context,
                            row[at].$1,
                            () => open.value = null,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      );
    },
  );
}

/// What a spine stands on: a thin board, fading at its ends.
class _Board extends StatelessWidget {
  const _Board();

  @override
  Widget build(BuildContext context) => Container(
    height: 2,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(1),
      gradient: const LinearGradient(
        colors: [Color(0x00BFD6FF), Color(0x33BFD6FF), Color(0x00BFD6FF)],
        stops: [0, 0.5, 1],
      ),
    ),
  );
}

class _SpineTile extends StatelessWidget {
  const _SpineTile({
    super.key,
    required this.spine,
    required this.width,
    required this.lifted,
    required this.dim,
    required this.pictureAspect,
    required this.onTap,
    required this.onHold,
  });

  final Spine spine;
  final double width;
  final bool lifted;

  /// Another one of its row is lifted: it steps back.
  final bool dim;
  final double pictureAspect;
  final VoidCallback onTap;
  final void Function(Rect from, ArcFinger finger, Widget face)? onHold;

  @override
  Widget build(BuildContext context) {
    final face = SpineFace(
      spine: spine,
      width: width,
      pictureAspect: pictureAspect,
    );
    Widget tile = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: face,
    );
    if (onHold != null) {
      tile = ArcHold(
        aspect: width / SpineShelf.height,
        onOpen: (from, finger) => onHold!(from, finger, face),
        child: tile,
      );
    }
    return Semantics(
      button: true,
      selected: lifted,
      label: spine.semantics,
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: lifted ? 1 : 0),
        duration: AppMotion.normal,
        curve: lifted ? Curves.easeOutBack : AppMotion.enter,
        child: tile,
        builder: (context, t, child) => Transform.translate(
          offset: Offset(0, -_Row._lift * t),
          child: child,
        ),
      ),
    ).dimmed(dim);
  }
}

extension on Widget {
  /// Steps back while another spine of its row is lifted.
  Widget dimmed(bool on) => AnimatedOpacity(
    opacity: on ? 0.55 : 1,
    duration: AppMotion.fast,
    child: this,
  );
}

/// A spine as drawn: the middle of its picture, shaded round like a case's
/// spine, its title read upward and its status's mark at its foot.
class SpineFace extends StatelessWidget {
  const SpineFace({
    super.key,
    required this.spine,
    required this.width,
    this.pictureAspect = 0.7,
  });

  final Spine spine;
  final double width;
  final double pictureAspect;

  static const _foot = 26.0;

  @override
  Widget build(BuildContext context) {
    const height = SpineShelf.height;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.nebulosa),
            OverflowBox(
              minWidth: 0,
              maxWidth: double.infinity,
              child: SizedBox(
                width: height * pictureAspect,
                height: height,
                child: spine.picture(height),
              ),
            ),
            // Round like a spine: darker at its edges, the title clear.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xCC05070F),
                    Color(0x8C05070F),
                    Color(0x9905070F),
                    Color(0xD905070F),
                  ],
                  stops: [0, 0.35, 0.7, 1],
                ),
              ),
            ),
            // Its edges caught by the light, thinly.
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0x1FFFFFFF), width: 0.8),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: AppSpacing.sm,
              bottom: _foot,
              child: RotatedBox(
                quarterTurns: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    spine.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                    style: AppFonts.ui(
                      size: (width * 0.42).clamp(11.0, 13.0),
                      weight: FontWeight.w600,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 6,
              right: 6,
              bottom: _foot - 1,
              child: Container(height: 1.5, color: spine.color),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _foot - 1,
              child: Icon(spine.icon, size: 13, color: spine.color),
            ),
          ],
        ),
      ),
    );
  }
}

/// What opens under a row: a card whose notch points at the spine lifted.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.notch,
    required this.surface,
    required this.accent,
    required this.child,
  });

  final double notch;
  final Color surface;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: notch),
    duration: AppMotion.normal,
    curve: AppMotion.move,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg + _NotchedCard.notch,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: child,
    ),
    builder: (context, x, child) => DecoratedBox(
      decoration: ShapeDecoration(
        color: surface,
        shape: _NotchedCard(
          x: x,
          side: BorderSide(color: accent.withValues(alpha: 0.35)),
        ),
      ),
      child: child,
    ),
  );
}

/// A rounded card with a small notch on its top edge at [x].
class _NotchedCard extends ShapeBorder {
  const _NotchedCard({required this.x, this.side = BorderSide.none});

  final double x;
  final BorderSide side;

  static const notch = 7.0;
  static const _radius = AppRadius.card - 4;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  Path _path(Rect r) {
    final body = Rect.fromLTRB(r.left, r.top + notch, r.right, r.bottom);
    final cx = (r.left + x).clamp(
      body.left + _radius + notch,
      body.right - _radius - notch,
    );
    return Path()
      ..moveTo(body.left + _radius, body.top)
      ..lineTo(cx - notch, body.top)
      ..lineTo(cx, r.top)
      ..lineTo(cx + notch, body.top)
      ..lineTo(body.right - _radius, body.top)
      ..arcToPoint(
        Offset(body.right, body.top + _radius),
        radius: const Radius.circular(_radius),
      )
      ..lineTo(body.right, body.bottom - _radius)
      ..arcToPoint(
        Offset(body.right - _radius, body.bottom),
        radius: const Radius.circular(_radius),
      )
      ..lineTo(body.left + _radius, body.bottom)
      ..arcToPoint(
        Offset(body.left, body.bottom - _radius),
        radius: const Radius.circular(_radius),
      )
      ..lineTo(body.left, body.top + _radius)
      ..arcToPoint(
        Offset(body.left + _radius, body.top),
        radius: const Radius.circular(_radius),
      )
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(
      _path(rect.deflate(side.width / 2)),
      side.toPaint()..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  ShapeBorder scale(double t) => _NotchedCard(x: x, side: side.scale(t));
}
