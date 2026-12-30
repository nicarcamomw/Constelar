import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'sky_mood.dart';

/// One clock for the whole sky, at about 60 frames a second while the app
/// is being used (the cards over it are held as pictures, so a frame of
/// sky is cheap), 30 once it's been left alone a while. It stops costing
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
/// GPU does. A sky inside the sheet itself keeps going (see [attach]). So too
/// under a page, from the moment it comes in until it has left: with two
/// skies on screen only the one on top moves.
class SkyClock extends ChangeNotifier with WidgetsBindingObserver {
  SkyClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
    WidgetsBinding.instance.addObserver(this);
    SkyRouteObserver.top.addListener(_cover);
    SkyMoods.now.addListener(_sync);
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

  static final _awake = <SkyClock>{};
  static Timer? _beat;

  /// From one tick to the next wake: a little short of 1/60 s, so the
  /// ticker asks for the frame just before the vsync that falls 1/60 s
  /// after the last (every frame at 60 Hz, exactly every 2nd at 120).
  /// A fixed timer would drift against the screen and tick unevenly.
  static const _wakeAfter = Duration(milliseconds: 13);

  /// After this long without a touch the sky slows to about 30 frames a
  /// second: the twinkle still reads, the phone spends half the frames.
  static const _idleAfter = Duration(seconds: 20);
  static const _idleWakeAfter = Duration(milliseconds: 27);

  /// If no clock ticked (all of them hidden), the beat still comes back.
  static const _fallback = Duration(milliseconds: 100);

  static final _sinceTouch = Stopwatch()..start();
  static bool _listening = false;

  /// Nobody has touched the screen for a moment: a list let go has come to
  /// rest, and a frame's work goes unseen.
  static bool get quiet => _sinceTouch.elapsed > const Duration(seconds: 2);

  static void _touched(PointerEvent e) {
    if (e is PointerDownEvent || e is PointerMoveEvent) {
      final wasIdle = _sinceTouch.elapsed > _idleAfter;
      _sinceTouch.reset();
      // Back to full pace at once, not on the slow beat's next turn.
      if (wasIdle && _awake.isNotEmpty) _arm(Duration.zero);
    }
  }

  static void _arm(Duration after) {
    _beat?.cancel();
    _beat = Timer(after, _fire);
  }

  static void _fire() {
    for (final c in List.of(_awake)) {
      c._wake();
    }
    // Re-armed for real by the first clock that ticks; this only keeps the
    // beat alive if none can (every sky hidden right now).
    if (_followers.isNotEmpty && !_called) {
      _called = true;
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        _called = false;
        if (_followers.isEmpty) return;
        final now = SchedulerBinding.instance.currentFrameTimeStamp;
        _ticked(now);
        for (final f in List.of(_followers)) {
          f(now);
        }
      });
    }
    if (_beating) _beat = Timer(_fallback, _fire);
  }

  /// What moves on the same beat without being a sky (the light behind the
  /// covers still loading): told of each frame of it, with a sky or without
  /// one, so it asks for no frame the sky wouldn't have drawn.
  static final _followers = <void Function(Duration frame)>{};
  static bool _called = false;
  static bool get _beating => _awake.isNotEmpty || _followers.isNotEmpty;

  static void follow(void Function(Duration frame) follower) {
    _followers.add(follower);
    if (_beat == null) _arm(Duration.zero);
  }

  static void unfollow(void Function(Duration frame) follower) {
    _followers.remove(follower);
    _rest();
  }

  /// No one left to beat for: no beat.
  static void _rest() {
    if (_beating) return;
    _beat?.cancel();
    _beat = null;
  }

  static Duration _lastArmedFor = Duration.zero;

  /// The first clock to tick in a frame sets the next beat.
  static void _ticked(Duration frame) {
    if (frame == _lastArmedFor) return;
    _lastArmedFor = frame;
    _arm(
      _sinceTouch.elapsed > _idleAfter || SkyMoods.now.value == SkyMood.calm
          ? _idleWakeAfter
          : _wakeAfter,
    );
  }

  /// The sky holds still (reduce motion, or [SkyMood.still] chosen).
  bool get still => _still || SkyMoods.now.value == SkyMood.still;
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
  /// for the clock's own pace (a shooting star).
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
    final home = _home;
    // Anything over it, sheet or page. A page that comes in or leaves fades
    // over this sky: its sun, and the light around it, were drawn whole on
    // every frame of that for a sky half gone. One that lets it through (a
    // trophy's reveal, a trailer) kept it going under an almost black screen.
    final covered =
        home != null &&
        top != null &&
        top != home &&
        top.navigator == home.navigator;
    if (covered == _covered) return;
    _covered = covered;
    _sync();
  }

  void _sync() {
    if (_foreground && !still && !_covered) {
      if (!_listening) {
        _listening = true;
        // Counting from here, not from its first look.
        _sinceTouch.start();
        GestureBinding.instance.pointerRouter.addGlobalRoute(_touched);
      }
      if (_awake.add(this)) _lastFrame = null;
      if (_beat == null) _arm(Duration.zero);
    } else {
      _awake.remove(this);
      if (_ticker.isActive) _ticker.stop();
      _rest();
    }
  }

  /// One frame's tick, unless the last one hasn't come yet (a tab that
  /// isn't showing: its ticker is muted and waits).
  void _wake() {
    if (!_ticker.isActive) {
      _ticker.start();
    } else if (_ticker.muted) {
      // Out of sight: its time stands still, and it carries on from there.
      // Caught up instead, a body seen again after a while leapt to where
      // it would have been, its pictures for that moment not even there.
      _lastFrame = null;
    }
  }

  void _onTick(Duration _) {
    _ticker.stop();
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    _ticked(now);
    final last = _lastFrame;
    _lastFrame = now;
    // Back from the background, or from out of sight, it carries on from
    // where it stood (the last frame is forgotten then).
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
    SkyMoods.now.removeListener(_sync);
    _awake.remove(this);
    _rest();
    _ticker.dispose();
    super.dispose();
  }
}

/// A [SkyClock] for what's too quick for its own pace: the same
/// time, ticking about 60 times. It falls in step with the clock, so its
/// ticks are the clock's own frames and none is drawn for nothing. Left
/// alone for a minute it goes on at about 30.
class SkyPace extends ChangeNotifier {
  SkyPace(this.clock, TickerProvider vsync) : _t = clock.t {
    _ticker = vsync.createTicker((_) {
      _ticker.stop();
      _tick();
    });
    clock.addListener(_tick);
  }

  final SkyClock clock;
  late final Ticker _ticker;
  Timer? _next;
  Duration? _last;
  double _t;

  /// Short of two vsyncs at 120 Hz, or of one at 60.
  static const _wakeAfter = Duration(milliseconds: 12);
  static const _restAfter = Duration(minutes: 1);
  static const _restWakeAfter = Duration(milliseconds: 27);

  /// The clock's time at the frame being drawn.
  double get t => _t;

  void _tick() {
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    if (now == _last) return;
    _last = now;
    _t = math.max(_t, clock.tAt(now));
    _next?.cancel();
    _next = null;
    if (clock.running) {
      final resting =
          SkyClock._sinceTouch.elapsed > _restAfter ||
          SkyMoods.now.value == SkyMood.calm;
      _next = Timer(resting ? _restWakeAfter : _wakeAfter, () {
        if (clock.running && !_ticker.isActive) _ticker.start();
      });
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _next?.cancel();
    clock.removeListener(_tick);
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

  // On pop the sky wakes as the sheet starts to leave, not after; under a
  // page, once it has left: until then that page's own sky moves.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    if (route is ModalRoute && route.opaque) {
      route.completed.whenComplete(_changed);
    } else {
      _changed();
    }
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

/// A slow breath on a [SkyClock]'s beat, for what pulses forever (a flame
/// at risk, coals along the horizon): from [low] to [high] and back every
/// [period] seconds, easing in and out. A repeating animation of its own
/// would ask for a frame on every vsync, and every frame draws the whole
/// screen again; on the sky's beat it costs only the frames the sky already
/// draws. At [high] while the clock holds still (reduce motion).
class SkyBreath extends Animation<double> {
  SkyBreath(this.clock, {required this.period, this.low = 0, this.high = 1});

  final SkyClock clock;

  /// Seconds for one breath, out and back.
  final double period;
  final double low, high;

  @override
  double get value {
    if (clock.still) return high;
    final k = 0.5 - 0.5 * math.cos(2 * math.pi * clock.t / period);
    return low + (high - low) * k;
  }

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  void addListener(VoidCallback listener) => clock.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => clock.removeListener(listener);

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}
}
