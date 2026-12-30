import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Whether the screen has been touched, for work that would be felt under a
/// finger (building a whole tab out of sight takes a few frames' time): it
/// notes [mark] as it starts waiting, and if when its time comes [since]
/// says there was a touch, it waits a little more.
abstract final class HandsOff {
  /// How much more: past a fling's glide after the finger lifts.
  static const more = Duration(milliseconds: 1000);

  static var _heard = false;
  static var _count = 0;
  static final _down = <int>{};

  /// Where the count of touches is now.
  static int get mark {
    listen();
    return _count;
  }

  /// Starts hearing touches, if it wasn't.
  static void listen() {
    if (_heard) return;
    _heard = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_on);
  }

  /// Whether a finger is on the screen now.
  static bool get down => _down.isNotEmpty;

  /// Whether a finger is down, or anything was touched since [mark].
  static bool since(int mark) => _down.isNotEmpty || _count != mark;

  static void _on(PointerEvent event) {
    if (event is PointerDownEvent) {
      _down.add(event.pointer);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _down.remove(event.pointer);
    } else if (event is! PointerMoveEvent) {
      return;
    }
    _count++;
  }
}

/// What's moving across the whole screen now: the tabs sliding, a world
/// coming in. What would build a page meanwhile (an answer that arrives, a
/// tab catching up) waits for it to be over: a frame of that in the middle
/// is the stumble everyone sees, and a moment later nobody does.
abstract final class BigMoves {
  static final _on = <Object>{};
  static Completer<void>? _over;

  static bool get on => _on.isNotEmpty;

  /// [who] starts moving; it says so itself when it's done ([end]).
  static void start(Object who) {
    _on.add(who);
    _over ??= Completer<void>();
  }

  static void end(Object who) {
    if (!_on.remove(who) || on) return;
    final over = _over;
    _over = null;
    over?.complete();
  }

  /// Once nothing is moving: already, if nothing is.
  static Future<void> over() => _over?.future ?? Future<void>.value();
}

/// Something to do out of sight that takes more than a frame's time, once
/// [wait] has gone by: later if the screen is touched meanwhile, something
/// big is moving on it ([BigMoves]), or the app is away.
class QuietJob {
  QuietJob(Duration wait, this._job) {
    _in(wait);
  }

  final VoidCallback _job;
  Timer? _timer;

  void _in(Duration wait) {
    final mark = HandsOff.mark;
    _timer = Timer(wait, () {
      final state = WidgetsBinding.instance.lifecycleState;
      final away = state != null && state != AppLifecycleState.resumed;
      if (HandsOff.since(mark) || BigMoves.on || away) {
        return _in(HandsOff.more);
      }
      _timer = null;
      _job();
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
