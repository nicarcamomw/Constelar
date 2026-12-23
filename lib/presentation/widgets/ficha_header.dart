import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';

/// How far a ficha has been scrolled down, for the two that follow it:
/// its cover, shrinking away up into the top bar ([ShrinkAway]), and the
/// bar, where a small cover and the title come in as it goes ([FichaBar]).
///
/// Wraps the whole page, list and bar: it hears the page's own list (not
/// the rows across it) and keeps how far along, past [reach] all the way:
/// scrolling further down the page redraws nothing.
class FichaScroll extends StatefulWidget {
  const FichaScroll({super.key, required this.reach, required this.child});

  /// The cover's height: scrolled that far, it has gone into the bar.
  final double reach;
  final Widget child;

  static _FichaScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FichaScope>();

  @override
  State<FichaScroll> createState() => _FichaScrollState();
}

class _FichaScrollState extends State<FichaScroll> {
  final _gone = ValueNotifier<double>(0);
  final _titled = ValueNotifier(false);
  ScrollableState? _list;

  /// From the cover gone to the title under it half behind the bar.
  static const _titleUnder = 52.0;

  bool _heard(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final pixels = n.metrics.pixels;
    _gone.value = (pixels / widget.reach).clamp(0.0, 1.0);
    // The page's own title, under the cover, has gone under the bar: only
    // then the bar's. A short page that never gets there keeps the one.
    _titled.value = pixels > widget.reach + _titleUnder;
    if (n.context case final c?) _list = Scrollable.maybeOf(c);
    return false;
  }

  /// Back to the top, as the bar's title is tapped.
  void _toTop() {
    final list = _list;
    if (list == null || !list.mounted) return;
    list.position.animateTo(
      0,
      duration: AppMotion.slow,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _gone.dispose();
    _titled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _heard,
        child: _FichaScope(
          gone: _gone,
          titled: _titled,
          toTop: _toTop,
          child: widget.child,
        ),
      );
}

class _FichaScope extends InheritedWidget {
  const _FichaScope({
    required this.gone,
    required this.titled,
    required this.toTop,
    required super.child,
  });

  /// How far along the cover has gone into the bar, 0 to 1.
  final ValueNotifier<double> gone;

  /// The page's title is behind the bar.
  final ValueNotifier<bool> titled;
  final VoidCallback toTop;

  @override
  bool updateShouldNotify(_FichaScope old) => old.gone != gone;
}

/// The ficha's cover, shrinking toward the top as the page goes down and
/// fading on the way, as if into the bar. Only its scale and fade follow
/// the finger: the cover itself isn't redrawn.
class ShrinkAway extends StatelessWidget {
  const ShrinkAway({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = FichaScroll._of(context);
    if (scope == null) return child;
    return ValueListenableBuilder<double>(
      valueListenable: scope.gone,
      child: child,
      builder: (context, p, child) {
        if (p == 0) return child!;
        final fade = 1 - const Interval(0.35, 0.9).transform(p);
        return Transform.scale(
          scale: 1 - 0.28 * Curves.easeOut.transform(p),
          alignment: Alignment.topCenter,
          child: Opacity(opacity: fade, child: child),
        );
      },
    );
  }
}

/// The ficha's top bar: back on the left, [trailing] on the right, and,
/// once the page's title has gone under it, the small [thumb] and the
/// [title] between them, over a shade of the page's [color] so what scrolls under
/// stays out of the way. Tapping the title goes back to the top.
class FichaBar extends StatelessWidget {
  const FichaBar({
    super.key,
    required this.back,
    this.trailing,
    this.thumb,
    this.title,
    required this.color,
  });

  final Widget back;
  final Widget? trailing;
  final Widget? thumb;
  final String? title;
  final Color color;

  /// The bar's own height under the status bar.
  static const height = 44.0 + AppSpacing.sm * 2;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final scope = FichaScroll._of(context);
    final title = this.title;
    final thumb = this.thumb;
    // What comes in, whole or not at all: never left halfway.
    final middle = title == null
        ? null
        : Semantics(
            button: true,
            label: title,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: scope?.toTop,
              child: Row(
                children: [
                  if (thumb != null) ...[
                    thumb,
                    const SizedBox(width: AppSpacing.sm + 2),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.body,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
    Widget bar(double gone) {
      final shade = const Interval(0.25, 0.85).transform(gone);
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0.96 * shade),
                      color.withValues(alpha: 0.9 * shade),
                      color.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.78, 1],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              top + AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.sm + 16,
            ),
            child: Row(
              children: [
                back,
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: middle == null || scope == null
                        ? null
                        : ValueListenableBuilder<bool>(
                            valueListenable: scope.titled,
                            child: middle,
                            builder: (context, titled, middle) =>
                                AnimatedSwitcher(
                                  duration: AppMotion.fast,
                                  switchInCurve: AppMotion.enter,
                                  switchOutCurve: AppMotion.exit,
                                  transitionBuilder: (child, a) =>
                                      FadeTransition(
                                        opacity: a,
                                        child: SlideTransition(
                                          position: Tween(
                                            begin: const Offset(0, 0.25),
                                            end: Offset.zero,
                                          ).animate(a),
                                          child: child,
                                        ),
                                      ),
                                  child: titled ? middle : null,
                                ),
                          ),
                  ),
                ),
                if (trailing case final t?) ...[
                  const SizedBox(width: AppSpacing.md),
                  t,
                ],
              ],
            ),
          ),
        ],
      );
    }

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: scope == null
          ? bar(0)
          : ValueListenableBuilder<double>(
              valueListenable: scope.gone,
              builder: (context, gone, _) => bar(gone),
            ),
    );
  }
}
