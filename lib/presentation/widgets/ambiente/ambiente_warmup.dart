import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../navigation/launch_cover.dart';

/// When the other world (Inicio's own, the header's and the nav bar's side
/// of it) is made ready, built and waiting out of sight, so that the switch
/// between Tsuki and Sunny only shows it.
///
/// Under the launch screen as the app opens, or soon after with none, once
/// Inicio's entrance is done: the switch then
/// never has to build a world on its touch. And at once if a finger lands on
/// the switch before that: it's built while the finger is still down, before
/// the change asks for it.
abstract final class AmbienteWarmup {
  /// Ready now: everything waiting on it builds its other world.
  static final ready = ValueNotifier(false);

  /// How long after the app opens it's ready on its own.
  static const after = Duration(milliseconds: 1300);

  /// The switch was touched: ready now, whatever the time.
  static void now() => ready.value = true;
}

/// Calls [then] once the other world should be built: at
/// [AmbienteWarmup.after] (plus [delay]) once the app is in front, or as
/// soon as [AmbienteWarmup.now] is called. Returns how to stop waiting.
VoidCallback whenWarm(VoidCallback then, {Duration delay = Duration.zero}) {
  Timer? timer;
  var done = false;
  void fire() {
    if (done) return;
    done = true;
    timer?.cancel();
    AmbienteWarmup.ready.removeListener(fire);
    then();
  }

  void wait() {
    timer = Timer(AmbienteWarmup.after + delay, () {
      // Not while the app is away: a little after it's back.
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != null && state != AppLifecycleState.resumed) {
        wait();
      } else {
        fire();
      }
    });
  }

  if (LaunchCover.up) {
    // While the app opens, under its launch screen: one thing a frame.
    AmbienteWarmup.ready.addListener(fire);
    LaunchCover.during(5, fire, otherwise: Duration.zero);
  } else if (AmbienteWarmup.ready.value) {
    // Already called for: on the next frame, not inside this one's build.
    WidgetsBinding.instance.addPostFrameCallback((_) => fire());
  } else {
    AmbienteWarmup.ready.addListener(fire);
    wait();
  }
  return () {
    done = true;
    timer?.cancel();
    AmbienteWarmup.ready.removeListener(fire);
  };
}
