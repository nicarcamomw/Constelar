import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';

/// A sliver that comes in fading as it's made, and dims while [dim] (what
/// it shows is about to be replaced), brightening back when it isn't.
/// Nothing jumps: new results fade up out of the old ones' dim instead of
/// snapping in. Only opacity moves, on a layer of its own while it does.
class SliverFadeIn extends StatefulWidget {
  const SliverFadeIn({
    super.key,
    required this.sliver,
    this.dim = false,
    this.from = 0,
    this.snapUp = false,
    this.away = false,
  });

  final Widget sliver;
  final bool dim;

  /// Where it starts as it's made: above 0, what it replaces never leaves
  /// an empty moment.
  final double from;

  /// Undimmed at once: what replaces the dimmed sliver brightens on its
  /// own (its tiles arriving), and fading it too would dip it first.
  final bool snapUp;

  /// Kept built but out of sight: back in it, it comes in again.
  final bool away;

  static const dimmed = 0.45;

  @override
  State<SliverFadeIn> createState() => _SliverFadeInState();
}

class _SliverFadeInState extends State<SliverFadeIn>
    with SingleTickerProviderStateMixin {
  late final _opacity = AnimationController(vsync: this, value: widget.from);
  var _started = false;

  double get _target => widget.dim ? SliverFadeIn.dimmed : 1;

  void _go(Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _opacity.value = _target;
    } else {
      _opacity.animateTo(_target, duration: duration, curve: AppMotion.enter);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _go(AppMotion.normal);
  }

  @override
  void didUpdateWidget(SliverFadeIn old) {
    super.didUpdateWidget(old);
    if (old.away && !widget.away) {
      _opacity.value = widget.from;
      _go(AppMotion.normal);
      return;
    }
    if (widget.away) return;
    if (old.dim != widget.dim) {
      if (!widget.dim && widget.snapUp) {
        _opacity.value = 1;
      } else {
        _go(widget.dim ? AppMotion.fast : AppMotion.normal);
      }
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SliverFadeTransition(opacity: _opacity, sliver: widget.sliver);
}

/// [child] fading in as it's made: a message, a part that came late.
class FadeInOnMount extends StatelessWidget {
  const FadeInOnMount({
    super.key,
    required this.child,
    this.duration = AppMotion.normal,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: AppMotion.enter,
      child: child,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
    );
  }
}
