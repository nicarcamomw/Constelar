import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../navigation/hands_off.dart';
import '../navigation/launch_cover.dart';

extension LiveWatch on WidgetRef {
  /// [watch], but heard while the tab is out of sight too.
  ///
  /// Riverpod pauses what a widget watches while its ticker is off (a tab
  /// behind), and hands it every change at once when the tab comes back:
  /// a world changed on Inicio, or rows that came meanwhile, were all
  /// built on the frame the tab was tapped. Heard live, a screen behind
  /// takes them in quietly, once nothing is moving, and the tap only shows
  /// it. In sight, a change rebuilds it at once, as [watch] would.
  ///
  /// For a screen's few big inputs, from its build: not for small parts.
  T watchLive<T>(ProviderListenable<T> provider) {
    final element = this as Element;
    listen(provider, (_, _) => _CatchUp.of(element).changed());
    return read(provider);
  }
}

/// A screen behind with a change waiting: rebuilt on the first frame with
/// nothing moving, or as soon as it comes into sight, whichever is first.
class _CatchUp {
  _CatchUp(this.element);
  final Element element;

  static final _all = Expando<_CatchUp>();
  static _CatchUp of(Element element) => _all[element] ??= _CatchUp(element);

  /// The longest it waits for things to be still, with something that
  /// never is (a twinkle on screen): then it's taken in all the same.
  static const _most = Duration(milliseconds: 1600);

  Stopwatch? _waiting;
  ValueListenable<TickerModeData>? _sight;

  void changed() {
    if (!element.mounted) return _done();
    final sight = TickerMode.getValuesNotifier(element);
    if (sight.value.enabled) return _now();
    if (!identical(sight, _sight)) {
      _sight?.removeListener(_shown);
      _sight = sight..addListener(_shown);
    }
    if (_waiting != null) return;
    HandsOff.listen();
    _waiting = Stopwatch()..start();
    // Frames only: no timer is left behind when the screen goes.
    SchedulerBinding.instance
      ..addPostFrameCallback(_frame)
      ..scheduleFrame();
  }

  void _shown() {
    if (_sight?.value.enabled ?? false) _now();
  }

  void _frame(Duration _) {
    final waiting = _waiting;
    if (waiting == null) return;
    if (!element.mounted) return _done();
    // An animation on screen: not on its frames, on the first one after. A
    // finger on it, about to move something: not on that frame either.
    final touched = HandsOff.down;
    // Under the launch screen nothing is seen: at once.
    if (!LaunchCover.up &&
        (BigMoves.on ||
            ((touched ||
                    SchedulerBinding.instance.transientCallbackCount > 0) &&
                waiting.elapsed < _most))) {
      SchedulerBinding.instance.addPostFrameCallback(_frame);
      // A finger held still brings no frame of its own.
      if (touched) SchedulerBinding.instance.scheduleFrame();
      return;
    }
    _now();
  }

  void _now() {
    _done();
    if (element.mounted) element.markNeedsBuild();
  }

  void _done() {
    _waiting = null;
    _sight?.removeListener(_shown);
    _sight = null;
  }
}
