import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// An animation that doesn't leap over the frames that come late as it sets
/// off: what it sets in motion is built and drawn on them. A page counts
/// its first two frames as one each, however long they took; one that moves
/// the whole screen for longer ([SteadyController.long]), any late frame,
/// up to a quarter of a second in all.
class SteadyController extends AnimationController {
  SteadyController({
    required super.vsync,
    super.duration,
    super.reverseDuration,
    super.value,
  }) : _forgiven = 2;

  SteadyController.long({required super.vsync, super.duration, super.value})
    : _forgiven = 1 << 30;

  /// How many of its first frames can be late.
  final int _forgiven;

  /// Whether to leave it to the plain animation: nothing to go, or the
  /// phone's animations off.
  bool _plain(Duration length) =>
      length <= Duration.zero || SemanticsBinding.instance.disableAnimations;

  _Steady _to(double target, Duration length, [Curve curve = Curves.linear]) =>
      _Steady(value, target, length, curve, _forgiven);

  @override
  TickerFuture forward({double? from}) {
    final left = duration! * (upperBound - (from ?? value));
    if (_plain(left)) return super.forward(from: from);
    if (from != null) value = from;
    return animateWith(_to(upperBound, left));
  }

  @override
  TickerFuture reverse({double? from}) {
    final left =
        (reverseDuration ?? duration)! * ((from ?? value) - lowerBound);
    if (_plain(left)) return super.reverse(from: from);
    if (from != null) value = from;
    return animateBackWith(_to(lowerBound, left));
  }

  @override
  TickerFuture animateTo(
    double target, {
    Duration? duration,
    Curve curve = Curves.linear,
  }) {
    final length = duration ?? this.duration! * (target - value).abs();
    if (target == value || _plain(length)) {
      return super.animateTo(target, duration: duration, curve: curve);
    }
    return animateWith(_to(target, length, curve));
  }
}

class _Steady extends Simulation {
  _Steady(this.from, this.to, Duration length, this.curve, this.forgiven)
    : _length = length.inMicroseconds / Duration.microsecondsPerSecond;

  final double from;
  final double to;
  final Curve curve;
  final int forgiven;
  final double _length;

  /// What a late frame counts for, from when it's late, and the most it
  /// forgives in all: past that it's no late frame but a pause (the app was
  /// away).
  static const _frame = 1 / 60, _late = 0.025, _most = 0.25;

  var _last = 0.0;
  var _lost = 0.0;
  var _frames = 0;

  double _own(double time) {
    if (time > _last) {
      final over = time - _last - _frame;
      _last = time;
      if (_frames++ < forgiven &&
          over > _late - _frame &&
          _lost + over <= _most) {
        _lost += over;
      }
    }
    return time - _lost;
  }

  @override
  double x(double time) {
    final t = (_own(time) / _length).clamp(0.0, 1.0);
    return from + (to - from) * curve.transform(t);
  }

  @override
  double dx(double time) => (to - from) / _length;

  @override
  bool isDone(double time) => _own(time) > _length;
}
