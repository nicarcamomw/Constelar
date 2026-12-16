import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A tab's screen, built ahead of time so that going to it never stutters.
///
/// Out of sight (go_router keeps the tabs built, off stage) it costs
/// nothing at first: a few seconds after the app opens, once things are
/// quiet, the tabs build one at a time ([order] apart), each on a frame of
/// its own. The first tap on the tab then only shows what's there.
///
/// Gone to before that, it waits for the nav bar's light to finish gliding
/// before it builds: a moment later, but nothing hitches on the way.
class WarmTab extends StatefulWidget {
  const WarmTab({super.key, required this.order, required this.child});

  /// Which one builds first (0), second...
  final int order;
  final Widget child;

  /// When the first tab builds after the app opens, and the gap between.
  static const start = Duration(milliseconds: 2600);
  static const gap = Duration(milliseconds: 800);

  /// How long the nav bar's light glides to a tab.
  static const glide = Duration(milliseconds: 460);

  @override
  State<WarmTab> createState() => _WarmTabState();
}

class _WarmTabState extends State<WarmTab> with WidgetsBindingObserver {
  var _built = false;
  Timer? _timer;

  /// Whether the tab is in sight, heard without depending on it: built,
  /// the tab isn't rebuilt every time it's switched to or away.
  ValueListenable<TickerModeData>? _sight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_built) return;
    final sight = TickerMode.getValuesNotifier(context);
    if (identical(sight, _sight)) return;
    _sight?.removeListener(_schedule);
    _sight = sight..addListener(_schedule);
    _schedule();
  }

  void _schedule() {
    if (_built) return;
    final visible = _sight!.value.enabled;
    _timer?.cancel();
    _timer = Timer(
      visible ? WarmTab.glide : WarmTab.start + WarmTab.gap * widget.order,
      _build,
    );
  }

  void _build() {
    if (!mounted || _built) return;
    // Not while the app is away: when it's back.
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) {
      WidgetsBinding.instance.addObserver(this);
      return;
    }
    _sight?.removeListener(_schedule);
    setState(() => _built = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = Timer(WarmTab.gap * (widget.order + 1), _build);
  }

  @override
  void dispose() {
    _sight?.removeListener(_schedule);
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _built ? widget.child : const SizedBox.expand();
}
