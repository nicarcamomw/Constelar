import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// One status of a library laid out all together: its title, which stays
/// at the top while its part scrolls by, and under it [body], a sliver.
/// A touch on the title folds it away, down to the title alone.
class StatusGroup extends StatefulWidget {
  const StatusGroup({
    super.key,
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.folded,
    required this.onToggle,
    required this.pinnedColor,
    required this.body,
    this.action,
  });

  /// A small button beside the count (Ordenar), its own touch.
  final Widget? action;

  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final bool folded;
  final VoidCallback onToggle;

  /// Behind the title while it stays at the top, over what scrolls under.
  final Color pinnedColor;

  /// Built only while it shows.
  final Widget Function() body;

  @override
  State<StatusGroup> createState() => _StatusGroupState();
}

class _StatusGroupState extends State<StatusGroup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: widget.folded ? 0 : 1,
  );
  late final _eased = CurvedAnimation(parent: _open, curve: AppMotion.move);

  /// The title as it is pinned and not: the same widget handed back on
  /// every frame of a scroll, so it's built again only when that changes.
  final _titles = <bool, Widget>{};

  @override
  void didUpdateWidget(StatusGroup old) {
    super.didUpdateWidget(old);
    _titles.clear();
    if (old.folded != widget.folded) {
      widget.folded ? _open.reverse() : _open.forward();
    }
  }

  @override
  void dispose() {
    _eased.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Made here, once: the fold's frames only move and fade it, never
    // build what it holds again.
    final body = widget.folded && _open.isDismissed ? null : widget.body();
    return SliverMainAxisGroup(
      slivers: [
        // Pinned once its top has gone past the viewport's: only then a band
        // behind it, over what scrolls under.
        SliverLayoutBuilder(
          builder: (context, c) => PinnedHeaderSliver(
            child: _titles[c.scrollOffset > 0] ??= _Title(
              group: widget,
              pinned: c.scrollOffset > 0,
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _eased,
          child: body,
          builder: (context, body) => _eased.value == 0 || body == null
              ? const SliverToBoxAdapter(child: SizedBox.shrink())
              : SliverFold(
                  open: _eased.value,
                  // Whole, it draws straight through (no layer).
                  sliver: SliverOpacity(
                    opacity: Curves.easeIn.transform(_eased.value),
                    sliver: body,
                  ),
                ),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.group, required this.pinned});

  final StatusGroup group;
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    final g = group;
    final overlaps = pinned;
    return Semantics(
      container: true,
      button: true,
      header: true,
      expanded: !g.folded,
      label: '${g.title}, ${g.count}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          g.onToggle();
        },
        child: AnimatedContainer(
          duration: AppMotion.fast,
          decoration: BoxDecoration(
            color: overlaps
                ? g.pinnedColor
                : g.pinnedColor.withValues(alpha: 0),
            border: Border(
              bottom: BorderSide(
                color: overlaps
                    ? const Color(0x14FFFFFF)
                    : const Color(0x00FFFFFF),
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: g.color.withValues(alpha: 0.14),
                ),
                child: Icon(g.icon, size: 15, color: g.color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          g.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(weight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${g.count}',
                        style:
                            AppFonts.ui(
                              color: AppColors.lunaFaint,
                              weight: FontWeight.w600,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              if (g.action != null) ...[
                g.action!,
                const SizedBox(width: AppSpacing.xs),
              ],
              AnimatedRotation(
                turns: g.folded ? -0.25 : 0,
                duration: AppMotion.normal,
                curve: AppMotion.move,
                child: const ExcludeSemantics(
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 22,
                    color: AppColors.lunaDim,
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

/// Shows [sliver] only as far as [open] of its length (0..1), cut clean
/// there: what follows it moves up as it folds, down as it opens.
class SliverFold extends SingleChildRenderObjectWidget {
  const SliverFold({super.key, required this.open, required Widget sliver})
    : super(child: sliver);

  final double open;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverFold(open);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSliverFold).open = open;
}

class _RenderSliverFold extends RenderProxySliver {
  _RenderSliverFold(this._open);

  double _open;
  set open(double v) {
    if (v == _open) return;
    _open = v;
    markNeedsLayout();
  }

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints, parentUsesSize: true);
    final g = child.geometry!;
    if (_open >= 1 || g.scrollOffsetCorrection != null) {
      geometry = g;
      return;
    }
    final extent = g.scrollExtent * _open;
    final paint = (extent - constraints.scrollOffset).clamp(0.0, g.paintExtent);
    geometry = SliverGeometry(
      scrollExtent: extent,
      paintExtent: paint,
      layoutExtent: math.min(paint, g.layoutExtent),
      maxPaintExtent: extent,
      hitTestExtent: paint,
      cacheExtent: paint,
      hasVisualOverflow: true,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final g = geometry!;
    if (g.paintExtent <= 0) {
      _clip.layer = null;
      return;
    }
    if (_open >= 1) {
      _clip.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTWH(0, 0, constraints.crossAxisExtent, g.paintExtent),
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) =>
      mainAxisPosition < geometry!.paintExtent &&
      super.hitTestChildren(
        result,
        mainAxisPosition: mainAxisPosition,
        crossAxisPosition: crossAxisPosition,
      );

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
