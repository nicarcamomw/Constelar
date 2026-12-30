import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/frame_log.dart';

/// A page over the whole screen (a ficha, someone's, a studio's): how it
/// comes and goes is its [transitionsBuilder]'s, and here is what keeps it
/// smooth.
///
/// Its time doesn't count what the page takes to be built: on the first
/// frame a ficha is made whole, and by the next one the animation had
/// already run for as long as that took, so it opened with a leap
/// ([SteadyController]).
///
/// And while it moves it says so ([moving]), for the two pages on screen to
/// be held as pictures (see SurfaceMotion).
class SurfacePage<T> extends CustomTransitionPage<T> {
  const SurfacePage({
    required super.child,
    required super.transitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
    super.key,
  });

  /// The page coming or going now, from its second frame: on the first one
  /// its cover is still in its place, and from then on it flies. Null when
  /// none is, when a finger holds it, and with the phone's animations off.
  static final moving = ValueNotifier<Route<Object?>?>(null);

  @override
  Route<T> createRoute(BuildContext context) => _SurfaceRoute<T>(this);
}

class _SurfaceRoute<T> extends PageRoute<T> {
  _SurfaceRoute(SurfacePage<T> page) : super(settings: page);

  SurfacePage<T> get _page => settings as SurfacePage<T>;

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => _page.transitionDuration;
  @override
  Duration get reverseTransitionDuration => _page.reverseTransitionDuration;

  @override
  AnimationController createAnimationController() => SteadyController(
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    vsync: navigator!,
  )..addStatusListener(_moved);

  void _moved(AnimationStatus status) {
    FrameLog.mark(
      '${switch (status) {
        AnimationStatus.forward => 'abre',
        AnimationStatus.reverse => 'cierra',
        _ => 'quieta',
      }} ${_page.child.runtimeType}',
    );
    if (!status.isAnimating) {
      if (SurfacePage.moving.value == this) SurfacePage.moving.value = null;
    } else if (!_live) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        final moving = controller?.isAnimating ?? false;
        if (moving && !_live) SurfacePage.moving.value = this;
      });
    }
  }

  /// Drawn as it is all along: a finger holds it, or nothing moves.
  bool get _live =>
      SemanticsBinding.instance.disableAnimations ||
      (navigator?.userGestureInProgress ?? true);

  @override
  void dispose() {
    if (SurfacePage.moving.value == this) SurfacePage.moving.value = null;
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _page.transitionsBuilder(context, animation, secondaryAnimation, child);
}

/// An animation whose first frames count as one each, however long they
/// took: what it sets in motion is built on them.
class SteadyController extends AnimationController {
  SteadyController({
    required super.vsync,
    super.duration,
    super.reverseDuration,
  });

  @override
  TickerFuture forward({double? from}) {
    final left = duration! * (upperBound - (from ?? value));
    if (left <= Duration.zero || SemanticsBinding.instance.disableAnimations) {
      return super.forward(from: from);
    }
    if (from != null) value = from;
    return animateWith(_Steady(value, upperBound, left));
  }

  @override
  TickerFuture reverse({double? from}) {
    final left =
        (reverseDuration ?? duration)! * ((from ?? value) - lowerBound);
    if (left <= Duration.zero || SemanticsBinding.instance.disableAnimations) {
      return super.reverse(from: from);
    }
    if (from != null) value = from;
    return animateBackWith(_Steady(value, lowerBound, left));
  }
}

class _Steady extends Simulation {
  _Steady(this.from, this.to, Duration length)
    : _length = length.inMicroseconds / Duration.microsecondsPerSecond;

  final double from;
  final double to;
  final double _length;

  /// How many frames are forgiven, what each counts for then, and past what
  /// it's no late frame but a pause (the app was away).
  static const _first = 2, _frame = 1 / 60, _pause = 0.25;

  var _last = 0.0;
  var _lost = 0.0;
  var _frames = 0;

  double _own(double time) {
    if (time > _last) {
      final took = time - _last;
      _last = time;
      if (_frames++ < _first && took > _frame && took < _pause) {
        _lost += took - _frame;
      }
    }
    return time - _lost;
  }

  @override
  double x(double time) =>
      from + (to - from) * (_own(time) / _length).clamp(0.0, 1.0);

  @override
  double dx(double time) => (to - from) / _length;

  @override
  bool isDone(double time) => _own(time) > _length;
}
