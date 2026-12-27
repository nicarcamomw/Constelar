import 'package:flutter/gestures.dart';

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
