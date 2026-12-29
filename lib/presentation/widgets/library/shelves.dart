import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../pressable.dart';
import '../glass/glass_controls.dart';
import '../settled_fade.dart';

/// Where each shelf's row is on the screen and where in it a cover would
/// go, so a cover moved to another status flies to its exact new place,
/// whatever the order. One per library screen.
class ShelfAnchors {
  final _keys = <Object, GlobalKey>{};
  final _rows = <Object, ScrollController>{};
  final _slots = <Object, Size>{};
  final _places = <Object, int? Function(Object item)>{};

  /// The key the shelf of [anchor] puts on its row.
  GlobalKey keyFor(Object anchor) => _keys.putIfAbsent(anchor, GlobalKey.new);

  /// The scroll of [anchor]'s row: it slides to show where a cover lands.
  ScrollController rowOf(Object anchor) =>
      _rows.putIfAbsent(anchor, ScrollController.new);

  void dispose() {
    for (final c in _rows.values) {
      c.dispose();
    }
  }

  /// On the screen, where [item] (already with its new status) will sit in
  /// [anchor]'s shelf, in the shelf's own order and filter. The row slides
  /// to show that place while the cover flies. Null when that shelf isn't
  /// laid out or won't show it.
  Rect? slotFor(Object anchor, Object item) {
    final box = _keys[anchor]?.currentContext?.findRenderObject();
    final size = _slots[anchor];
    // First whether it's there: one emptied, or far off the screen, is gone
    // and can't be asked for a place.
    if (box is! RenderBox || !box.attached || size == null) return null;
    final index = _places[anchor]?.call(item);
    if (index == null || index >= LibraryShelf.most) return null;
    final step = size.width + AppSpacing.md;
    final x = AppSpacing.page + index * step;
    final width = box.size.width;
    var offset = 0.0;
    final row = _rows[anchor];
    // One row at a time (not mid-fade between two of its filters).
    if (row != null && row.positions.length == 1) {
      offset = row.offset;
      // Off the row's edge: slide it so the place shows, near the middle.
      if (x - offset < 0 || x - offset + size.width > width) {
        offset = math.max(0, x + size.width / 2 - width / 2);
        final to = offset;
        // Once the cover is in the row (a frame or two), so the room for
        // it is there.
        Future.delayed(const Duration(milliseconds: 60), () {
          if (row.hasClients) {
            row.animateTo(
              to,
              duration: shelfFlight - const Duration(milliseconds: 60),
              curve: Curves.easeInOutCubic,
            );
          }
        });
      }
    }
    final at = box.localToGlobal(Offset.zero);
    return Rect.fromLTWH(at.dx + x - offset, at.dy, size.width, size.height);
  }
}

/// The cover that just moved to another shelf: it lands there instead of
/// simply showing up.
final shelfLanding = ValueNotifier<String?>(null);

/// How long a moved cover flies before it lands.
const shelfFlight = Duration(milliseconds: 520);

/// A cover in a shelf: if it's the one just moved, it lands as the flight
/// ends, growing in with a little light.
class ShelfLanding extends StatefulWidget {
  const ShelfLanding({super.key, required this.id, required this.child});
  final String id;
  final Widget child;

  @override
  State<ShelfLanding> createState() => _ShelfLandingState();
}

class _ShelfLandingState extends State<ShelfLanding>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null || shelfLanding.value != widget.id) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) return;
    final c = _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    Future.delayed(shelfFlight * 0.8, () {
      if (mounted) c.forward();
      if (shelfLanding.value == widget.id) shelfLanding.value = null;
    });
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return widget.child;
    return AnimatedBuilder(
      animation: c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(c.value);
        return Opacity(
          opacity: c.value < 0.01 ? 0 : math.min(1, c.value * 2.5),
          child: Transform.scale(scale: 0.7 + 0.3 * t, child: child),
        );
      },
    );
  }
}

/// One status of the library: its name, its counts, "Ver todo" against
/// the right edge, an optional quiet line under them, and its covers in a
/// row that slides, the third cut at the edge.
class LibraryShelf extends StatelessWidget {
  const LibraryShelf({
    super.key,
    required this.title,
    required this.accent,
    required this.seeAll,
    required this.onSeeAll,
    required this.itemCount,
    required this.itemBuilder,
    required this.tileHeight,
    required this.posterHeight,
    this.counts,
    this.footer,
    this.anchors,
    this.anchor,
    this.placeOf,
    this.rowKey,
    this.itemKey,
  });

  final String title;
  final Color accent;
  final String seeAll;
  final VoidCallback onSeeAll;
  final int itemCount;
  final Widget Function(BuildContext context, int i, double width) itemBuilder;

  /// A tile's height at a width: the cover and its lines under it.
  final double Function(BuildContext context, double width) tileHeight;

  /// The cover alone's height at a width.
  final double Function(double width) posterHeight;
  final Widget? counts;

  /// A line under the name: what's been waiting longest.
  final Widget? footer;
  final ShelfAnchors? anchors;
  final Object? anchor;

  /// Where in this row an item moved here would go, by its order and its
  /// filter; null if it wouldn't show.
  final int? Function(Object item)? placeOf;

  /// Changes when what the row holds is picked anew: it fades across.
  final Object? rowKey;

  /// Who's at [i] (an id): a cover that moves along the row, one put in
  /// or taken out before it, keeps what it had built instead of being
  /// made anew in its new place.
  final Object Function(int i)? itemKey;

  /// The most a shelf lays out; the rest wait behind "Ver todo".
  static const most = 24;

  /// A tile's width on a screen [width] wide: a little under three across,
  /// so the third is cut at the edge and it reads as a row that slides.
  /// On a tablet, or a phone on its side, more of them rather than bigger.
  static double tileWidth(double width) =>
      math.min((width - AppSpacing.page) / 2.95 - AppSpacing.md, 150);

  @override
  Widget build(BuildContext context) {
    final tile = tileWidth(MediaQuery.sizeOf(context).width);
    // Big text on the phone: the name takes the line, and the counts go on
    // one of their own rather than shrinking until they can't be read.
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.2;
    if (anchors case final a? when anchor != null) {
      a._slots[anchor!] = Size(tile, posterHeight(tile));
      if (placeOf != null) a._places[anchor!] = placeOf!;
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: [
                // The name and its counts take what's left: "Ver todo" sits
                // against the right edge on every shelf. The name goes
                // whole; the counts shrink if they must.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => Row(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: c.maxWidth * (big ? 1 : 0.7),
                          ),
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.display(
                                size: AppFontSize.headline + 2,
                              ),
                            ),
                          ),
                        ),
                        if (counts != null && !big) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: counts,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                SeeAll(
                  label: seeAll,
                  color: accent,
                  onTap: onSeeAll,
                  tall: true,
                ),
              ],
            ),
          ),
          if (counts != null && big)
            Padding(
              // Its first count's own margin lines it up with the name.
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page - 7,
                0,
                AppSpacing.page,
                0,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: counts,
              ),
            ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.xs,
              ),
              child: footer,
            ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            key: anchor == null ? null : anchors?.keyFor(anchor!),
            height: tileHeight(context, tile),
            child: AnimatedSwitcher(
              transitionBuilder: SettledFade.switching,
              duration: AppMotion.fast,
              child: ListView.separated(
                key: ValueKey(rowKey),
                controller: anchor == null ? null : anchors?.rowOf(anchor!),
                scrollDirection: Axis.horizontal,
                // The next screenful built ahead: its covers are on their way before
                // the row is swiped to them, sharp as they come into sight.
                scrollCacheExtent: const ScrollCacheExtent.viewport(1),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                itemCount: math.min(itemCount, most),
                findItemIndexCallback: itemKey == null
                    ? null
                    : (key) {
                        if (key is! ValueKey<Object>) return null;
                        final n = math.min(itemCount, most);
                        for (var i = 0; i < n; i++) {
                          if (itemKey!(i) == key.value) return i;
                        }
                        return null;
                      },
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, i) => SizedBox(
                  key: itemKey == null ? null : ValueKey<Object>(itemKey!(i)),
                  width: tile,
                  child: itemBuilder(context, i, tile),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A count by a shelf's name: an icon and a number. One that filters the
/// shelf can be touched: lit, the shelf shows only those.
class ShelfCount extends StatelessWidget {
  const ShelfCount({
    super.key,
    required this.icon,
    required this.text,
    required this.label,
    this.accent,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;
  final String text;

  /// What it counts, for a screen reader: "Películas, 3".
  final String label;

  /// Its light when it's the filter on.
  final Color? accent;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? accent ?? AppColors.luna : AppColors.lunaDim;
    final body = AnimatedContainer(
      duration: AppMotion.fast,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: selected
            ? (accent ?? AppColors.luna).withValues(alpha: 0.16)
            : Colors.transparent,
        border: Border.all(
          color: selected
              ? (accent ?? AppColors.luna).withValues(alpha: 0.6)
              : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: AppFonts.ui(
              size: AppFontSize.bodyLg,
              weight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      selected: onTap != null ? selected : null,
      label: label,
      excludeSemantics: true,
      child: onTap == null
          ? body
          : Pressable(
              radius: AppRadius.pill,
              color: accent,
              onTap: onTap,
              // A wider target than it looks, without moving it.
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: body,
              ),
            ),
    );
  }
}

/// The quiet line under a waiting shelf: an hourglass and who's waited
/// longest. A touch opens it.
class ShelfWaiting extends StatelessWidget {
  const ShelfWaiting({
    super.key,
    required this.text,
    required this.accent,
    required this.onTap,
  });

  final String text;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: text,
    excludeSemantics: true,
    child: Pressable(
      radius: AppRadius.chip,
      color: accent,
      haptic: false,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              Icons.hourglass_bottom_rounded,
              size: 14,
              color: accent.withValues(alpha: 0.75),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(
                  size: AppFontSize.caption + 1,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A whole shelf's statuses in a row that scrolls, the chosen one always
/// brought to the middle: come in by "Terminados", its pill stood half off
/// the edge.
class ShelfPills extends StatefulWidget {
  const ShelfPills({super.key, required this.top, required this.pills});

  /// The room over them, for the page's title.
  final double top;

  /// Each status' pill, left to right.
  final List<GlassChip> pills;

  @override
  State<ShelfPills> createState() => _ShelfPillsState();
}

class _ShelfPillsState extends State<ShelfPills> {
  final _scroll = ScrollController();
  final _chosen = GlobalKey();

  int get _at => widget.pills.indexWhere((p) => p.selected);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(Duration.zero));
  }

  @override
  void didUpdateWidget(ShelfPills old) {
    super.didUpdateWidget(old);
    if (_at == old.pills.indexWhere((p) => p.selected)) return;
    final still = MediaQuery.disableAnimationsOf(context);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _show(still ? Duration.zero : AppMotion.normal),
    );
  }

  /// Only this row moves, not the page it's in.
  void _show(Duration duration) {
    if (!mounted || !_scroll.hasClients) return;
    final pill = _chosen.currentContext?.findRenderObject();
    if (pill == null) return;
    _scroll.position.ensureVisible(
      pill,
      alignment: 0.5,
      duration: duration,
      curve: AppMotion.move,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _scroll,
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      widget.top,
      AppSpacing.page,
      AppSpacing.xs,
    ),
    child: Row(
      children: [
        for (final (i, pill) in widget.pills.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          KeyedSubtree(key: i == _at ? _chosen : null, child: pill),
        ],
      ],
    ),
  );
}

/// One of the statuses in a [LibraryStatusStrip]: null [value] is "all".
typedef StripItem<T> = ({
  T? value,
  String label,
  IconData icon,
  Color color,
  int count,
});

/// The statuses side by side, filling the row: the chosen one wide enough
/// for its name, the rest their icon and count. Choosing another slides the
/// room over to it; a chosen one touched again goes back to all. A status
/// with nothing in it stays out (unless it's the one chosen).
class LibraryStatusStrip<T extends Object> extends StatelessWidget {
  const LibraryStatusStrip({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<StripItem<T>> items;
  final T? selected;
  final ValueChanged<T?> onSelect;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final i in items)
        if (i.value == null || i.count > 0 || i.value == selected) i,
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final n = shown.length;
        final room = c.maxWidth - _gap * (n - 1);
        final wide = n == 1 ? room : room * (n > 4 ? 0.38 : 0.42);
        final narrow = n == 1 ? 0.0 : (room - wide) / (n - 1);
        return SizedBox(
          height: 38,
          child: Row(
            children: [
              for (var i = 0; i < n; i++) ...[
                if (i > 0) const SizedBox(width: _gap),
                _StripPill(
                  key: ValueKey(shown[i].value ?? 'all'),
                  item: shown[i],
                  narrow: narrow,
                  wide: wide,
                  selected: shown[i].value == selected,
                  onTap: () {
                    final s = shown[i].value;
                    onSelect(s == selected ? null : s);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StripPill<T> extends StatelessWidget {
  const _StripPill({
    super.key,
    required this.item,
    required this.narrow,
    required this.wide,
    required this.selected,
    required this.onTap,
  });

  final StripItem<T> item;

  /// Its room, not chosen and chosen.
  final double narrow;
  final double wide;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    final color = item.color;
    // One turn from not chosen to chosen for all of it: its room, its light
    // and its name, which opens out of the pill as this widens.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: selected ? 1 : 0),
      duration: AppMotion.normal,
      curve: AppMotion.move,
      builder: (context, t, name) {
        Color lit(Color off, Color on) => Color.lerp(off, on, t)!;
        // Its share of the row, not a width of its own: while the room
        // moves, or a status comes in or goes, they always fill it exactly.
        return Expanded(
          flex: math.max(1, ((narrow + (wide - narrow) * t) * 100).round()),
          child: Semantics(
            button: true,
            selected: selected,
            label: '${item.label}, ${item.count}',
            excludeSemantics: true,
            child: Pressable(
              radius: AppRadius.pill,
              onTap: onTap,
              child: Container(
                height: 38,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      lit(palette.glassFillTop, color.withValues(alpha: 0.30)),
                      lit(
                        palette.glassFillBottom,
                        color.withValues(alpha: 0.10),
                      ),
                    ],
                  ),
                  border: Border.all(
                    color: lit(
                      palette.rimBright.withValues(alpha: 0.3),
                      color.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                // Shrinks rather than spills with large letters.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 15,
                        // Without its name, its color says which it is.
                        color: color.withValues(alpha: 0.7 + 0.3 * t),
                      ),
                      const SizedBox(width: 5),
                      if (t > 0)
                        ClipRect(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: t,
                            child: Opacity(
                              opacity: ((t - 0.35) / 0.65).clamp(0.0, 1.0),
                              child: name,
                            ),
                          ),
                        ),
                      SizedBox(width: 5 * t),
                      Text(
                        '${item.count}',
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          weight: FontWeight.w600,
                          color: lit(AppColors.lunaFaint, color),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: Text(
        item.label,
        style: AppFonts.ui(
          size: AppFontSize.body,
          weight: FontWeight.w600,
          color: AppColors.luna,
        ),
      ),
    );
  }
}

/// How the library is laid out, as a square in its corner: by shelves (an
/// open book, one page filled) or all together (four squares, the last one
/// empty). A tap turns it to the other.
class ViewSquare extends StatelessWidget {
  const ViewSquare({
    super.key,
    required this.shelves,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final bool shelves;
  final Color color;
  final String label;
  final VoidCallback onTap;

  static const size = 48.0;
  static const radius = AppRadius.card - 6;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Pressable(
          radius: radius,
          color: color,
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.18),
                  color.withValues(alpha: 0.06),
                ],
              ),
              border: Border.all(color: color.withValues(alpha: 0.45)),
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.move,
              transitionBuilder: (child, a) => SettledFade(
                opacity: a,
                child: ScaleTransition(
                  scale: Tween(begin: 0.7, end: 1.0).animate(a),
                  child: child,
                ),
              ),
              child: CustomPaint(
                key: ValueKey(shelves),
                size: const Size.square(22),
                painter: shelves ? _BookGlyph(color) : _GridGlyph(color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four rounded squares, the lower right one only its outline.
class _GridGlyph extends CustomPainter {
  const _GridGlyph(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final gap = s * 0.14;
    final cell = (s - gap) / 2;
    final r = Radius.circular(s * 0.09);
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08;
    for (var k = 0; k < 4; k++) {
      final x = (k % 2) * (cell + gap), y = (k ~/ 2) * (cell + gap);
      final rect = Rect.fromLTWH(x, y, cell, cell);
      if (k == 3) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(line.strokeWidth / 2), r),
          line,
        );
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, r), fill);
      }
    }
  }

  @override
  bool shouldRepaint(_GridGlyph old) => old.color != color;
}

/// An open book seen from the front: the left page filled, the right one
/// its outline, each rising a little toward its outer edge.
class _BookGlyph extends CustomPainter {
  const _BookGlyph(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final w = s * 0.08;
    final cx = s / 2;
    final top = s * 0.14, bottom = s * 0.9, outer = s * 0.04;
    Path page(double edge) => Path()
      ..moveTo(cx, top + s * 0.1)
      ..quadraticBezierTo(cx + (edge - cx) * 0.45, top - s * 0.02, edge, top)
      ..lineTo(edge, bottom - s * 0.1)
      ..quadraticBezierTo(
        cx + (edge - cx) * 0.45,
        bottom - s * 0.12,
        cx,
        bottom,
      )
      ..close();
    canvas.drawPath(page(outer + w / 2), Paint()..color = color);
    canvas.drawPath(
      page(s - outer - w / 2),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BookGlyph old) => old.color != color;
}
