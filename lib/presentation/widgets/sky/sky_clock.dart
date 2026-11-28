import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One clock for the whole sky. Ticks only while the app is in front and
/// something is listening: in the background the sky stops costing battery.
class SkyClock extends ChangeNotifier with WidgetsBindingObserver {
  SkyClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
    WidgetsBinding.instance.addObserver(this);
    _ticker.start();
  }

  late final Ticker _ticker;
  Duration _offset = Duration.zero;
  Duration _last = Duration.zero;

  /// Seconds since the sky began, without the time spent paused.
  double get t => (_offset + _last).inMicroseconds / 1e6;

  void _onTick(Duration elapsed) {
    _last = elapsed;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _offset += _last;
      _last = Duration.zero;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }
}
