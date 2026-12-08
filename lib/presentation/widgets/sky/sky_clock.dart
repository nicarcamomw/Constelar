import 'dart:async';
import 'dart:math' as math;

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
///
/// Under a sheet or a dialog the sky holds still too: it shows only dimmed
/// and blurred there, and blurring a moving sky is the dearest thing the
/// GPU does. A sky inside the sheet itself keeps going (see [attach]).
class SkyClock extends ChangeNotifier with WidgetsBindingObserver {
  SkyClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
    WidgetsBinding.instance.addObserver(this);
    SkyRouteObserver.top.addListener(_cover);
    _sync();
  }

  late final Ticker _ticker;
  double _t = 0;
  Duration? _lastFrame;
  bool _still = false;
  bool _foreground = true;
  bool _covered = false;

  /// The page of the app's main navigator this sky is drawn in.
  Route<dynamic>? _home;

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

  /// Whether the sky is moving now (not paused, hidden or still).
  bool get running => _awake.contains(this);

  /// The sky's time at the frame of [stamp]: [t] carried forward to a
  /// frame between two of the clock's own ticks, for what moves too fast
  /// for 30 frames a second (a shooting star).
  double tAt(Duration stamp) {
    final last = _lastFrame;
    if (last == null || stamp <= last) return _t;
    return _t + math.min(0.1, (stamp - last).inMicroseconds / 1e6);
  }

  /// Where this sky is drawn, so it can rest while a sheet or a dialog
  /// covers that page. Called from its widget's build.
  void attach(BuildContext context) {
    final home = _rootRouteOf(context);
    if (identical(home, _home)) return;
    _home = home;
    _cover();
  }

  /// The route of the main navigator that holds [context]: inside a tab,
  /// the route of the whole shell, not the tab's own page.
  static Route<dynamic>? _rootRouteOf(BuildContext context) {
    final root = Navigator.maybeOf(context, rootNavigator: true);
    var ctx = context;
    for (var depth = 0; depth < 8; depth++) {
      final nav = Navigator.maybeOf(ctx);
      if (nav == null) return null;
      if (identical(nav, root)) return ModalRoute.of(ctx);
      // Step out of the tab's navigator.
      Element? parent;
      nav.context.visitAncestorElements((e) {
        parent = e;
        return false;
      });
      if (parent == null) return null;
      ctx = parent!;
    }
    return null;
  }

  void _cover() {
    final top = SkyRouteObserver.top.value;
    final covered = _home != null && top is PopupRoute && top != _home;
    if (covered == _covered) return;
    _covered = covered;
    _sync();
  }

  void _sync() {
    if (_foreground && !_still && !_covered) {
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
    SkyRouteObserver.top.removeListener(_cover);
    _awake.remove(this);
    if (_awake.isEmpty) {
      _beat?.cancel();
      _beat = null;
    }
    _ticker.dispose();
    super.dispose();
  }
}

/// Follows the top of the app's main navigator, so skies know when a sheet
/// or a dialog covers them. Given to the router.
class SkyRouteObserver extends NavigatorObserver {
  /// The route on top of the main navigator.
  static final top = ValueNotifier<Route<dynamic>?>(null);

  final _stack = <Route<dynamic>>[];

  void _changed() => top.value = _stack.isEmpty ? null : _stack.last;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.add(route);
    _changed();
  }

  // On pop the sky wakes as the sheet starts to leave, not after.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (newRoute != null) {
      if (i >= 0) {
        _stack[i] = newRoute;
      } else {
        _stack.add(newRoute);
      }
    } else if (i >= 0) {
      _stack.removeAt(i);
    }
    _changed();
  }
}
