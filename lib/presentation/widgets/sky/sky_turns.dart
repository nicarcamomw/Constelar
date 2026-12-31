import 'dart:async';

import 'package:flutter/widgets.dart';

import 'sky_clock.dart';
import 'sky_parallax.dart';

/// How long a sky takes to pass from one light into the next: a quarter hour
/// is a breath, but the app may come back hours later.
const skyTurning = Duration(milliseconds: 1800);

/// What of the real sky a sky shows now (its hour's light, the Moon's):
/// one for every page wearing that sky, looked at again every few minutes.
///
/// Each new light paints the whole still sky again, a tenth of a second's
/// work: taken only while nothing on the screen moves, or it would stop
/// the list under the finger. And shared, so a page opened as the light
/// has just turned doesn't paint it anew, nor the one under it on the way
/// back.
class SkyTurns<T> extends ChangeNotifier {
  SkyTurns(this._read, {this.onBack, this.long = const Duration(minutes: 10)});

  final T Function() _read;

  /// The app is back after [long] out of sight: called before the sky is
  /// read, at once, for what may only change unseen.
  final VoidCallback? onBack;
  final Duration long;

  /// Since when it's out of sight, by the wall clock: a stopwatch stands
  /// still while the phone sleeps.
  DateTime? _hidden;
  T? _value;
  Timer? _every, _soon;
  AppLifecycleListener? _life;

  static const _apart = Duration(minutes: 3);

  /// Tried again after this while something moves.
  static const _wait = Duration(seconds: 2);

  /// The light now; read afresh if no sky is following it.
  T get value => hasListeners ? _value ??= _read() : _value = _read();

  void _look() {
    _soon?.cancel();
    if (!SkyClock.quiet || SkyParallax.moving) {
      _soon = Timer(_wait, _look);
      return;
    }
    _take();
  }

  void _take() {
    final next = _read();
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    if (!hasListeners) {
      _value = _read();
      _every = Timer.periodic(_apart, (_) => _look());
      // Hours may have gone by out there.
      _life = AppLifecycleListener(
        onHide: () => _hidden = DateTime.now(),
        onShow: () {
          final since = _hidden;
          _hidden = null;
          if (since == null || onBack == null) return;
          if (DateTime.now().difference(since).abs() < long) return;
          onBack!();
          _take();
        },
        onResume: () {
          _soon?.cancel();
          _soon = Timer(_wait, _look);
        },
      );
    }
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    _every?.cancel();
    _soon?.cancel();
    _life?.dispose();
    _life = null;
  }
}
