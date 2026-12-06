import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One clock for the whole sky. Ticks only while the app is in front and
/// something is listening: in the background the sky stops costing battery.
/// It repaints at about 30 frames a second (the stars twinkle slowly, so
/// nobody sees the difference) and stands still when the phone asks for less
/// motion.
class SkyClock extends ChangeNotifier with WidgetsBindingObserver {
  SkyClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
    WidgetsBinding.instance.addObserver(this);
    _ticker.start();
  }

  late final Ticker _ticker;
  Duration _offset = Duration.zero;
  Duration _last = Duration.zero;
  Duration _painted = Duration.zero;
  bool _still = false;
  bool _foreground = true;

  static const _frame = Duration(microseconds: 33333);

  /// The sky holds still (reduce motion).
  bool get still => _still;
  set still(bool value) {
    if (value == _still) return;
    _still = value;
    _sync();
  }

  void _sync() {
    final run = _foreground && !_still;
    if (run && !_ticker.isActive) {
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _offset += _last;
      _last = Duration.zero;
      _painted = Duration.zero;
      _ticker.stop();
    }
  }

  /// Seconds since the sky began, without the time spent paused.
  double get t => (_offset + _last).inMicroseconds / 1e6;

  void _onTick(Duration elapsed) {
    _last = elapsed;
    if (elapsed - _painted < _frame) return;
    _painted = elapsed;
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
    _ticker.dispose();
    super.dispose();
  }
}
