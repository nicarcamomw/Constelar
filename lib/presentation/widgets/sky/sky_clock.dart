import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One clock for the whole sky, at about 30 frames a second (the stars
/// twinkle slowly, so nobody sees the difference). It stops costing
/// anything in the background, on a tab that isn't showing, and when the
/// phone asks for less motion.
///
/// A ticker left running asks for a frame on every vsync, and each frame
/// redraws the whole screen, even when nothing moved: the sky at "30" would
/// still cost 60 full frames a second. So the clock wakes on a shared beat
/// instead, ticks once and sleeps again; every clock wakes on the same beat,
/// so the sky, the moon and the sun move in the same frame.
class SkyClock extends ChangeNotifier with WidgetsBindingObserver {
  SkyClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
    WidgetsBinding.instance.addObserver(this);
    _sync();
  }

  late final Ticker _ticker;
  double _t = 0;
  Duration? _lastFrame;
  bool _still = false;
  bool _foreground = true;

  static const _frame = Duration(microseconds: 33333);
  static final _awake = <SkyClock>{};
  static Timer? _beat;

  /// The sky holds still (reduce motion).
  bool get still => _still;
  set still(bool value) {
    if (value == _still) return;
    _still = value;
    _sync();
  }

  /// Seconds since the sky began, without the time spent paused.
  double get t => _t;

  void _sync() {
    if (_foreground && !_still) {
      if (_awake.add(this)) _lastFrame = null;
      _beat ??= Timer.periodic(_frame, (_) {
        for (final c in List.of(_awake)) {
          c._wake();
        }
      });
    } else {
      _awake.remove(this);
      if (_ticker.isActive) _ticker.stop();
      if (_awake.isEmpty) {
        _beat?.cancel();
        _beat = null;
      }
    }
  }

  /// One frame's tick, unless the last one hasn't come yet (a tab that
  /// isn't showing: its ticker is muted and waits).
  void _wake() {
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration _) {
    _ticker.stop();
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    final last = _lastFrame;
    _lastFrame = now;
    // Back from the background it carries on from where it stood (the beat
    // forgets the last frame then); a hidden tab catches up.
    if (last != null && now > last) _t += (now - last).inMicroseconds / 1e6;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _awake.remove(this);
    if (_awake.isEmpty) {
      _beat?.cancel();
      _beat = null;
    }
    _ticker.dispose();
    super.dispose();
  }
}
