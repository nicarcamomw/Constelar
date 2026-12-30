import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../widgets/sliver_fade.dart' show FadeInOnMount;
import 'hands_off.dart';
import 'launch_cover.dart';
import 'tab_carousel.dart';

/// A tab's screen, built ahead of time so that going to it never stutters.
///
/// Out of sight (go_router keeps the tabs built, off stage) it costs
/// nothing at first: a few seconds after the app opens, once things are
/// quiet, the tabs build one at a time ([order] apart), each on a frame of
/// its own, and never while the screen is being touched. The first tap on
/// the tab then only shows what's there.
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

class _WarmTabState extends State<WarmTab> {
  var _built = false;

  /// Built with the tab already in sight: it fades in, not there at once.
  var _late = false;
  Timer? _timer;
  QuietJob? _ahead;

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

  /// Waiting under the launch screen for its turn.
  var _queued = false;

  void _schedule() {
    if (_built) return;
    final visible = _sight!.value.enabled;
    // As the app starts, built under the launch screen, not seconds later
    // while the Controller is already scrolling Inicio.
    if (!visible && LaunchCover.up) {
      if (!_queued) {
        _queued = true;
        LaunchCover.during(10 + widget.order, _build, otherwise: Duration.zero);
      }
      return;
    }
    _timer?.cancel();
    _ahead?.cancel();
    if (visible) {
      _timer = Timer(WarmTab.glide, _build);
    } else {
      _ahead = QuietJob(WarmTab.start + WarmTab.gap * widget.order, _build);
    }
  }

  void _build() {
    if (!mounted || _built) return;
    _sight?.removeListener(_schedule);
    setState(() {
      _built = true;
      _late = _sight?.value.enabled ?? false;
    });
    _drawAfter();
  }

  /// Built out of sight: drawn there too, once quiet.
  void _drawAfter() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && !_sight!.value.enabled) TabCarousel.drawAhead(context);
  });

  @override
  void dispose() {
    _sight?.removeListener(_schedule);
    _timer?.cancel();
    _ahead?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _built
      ? _InSight(
          child: _late ? FadeInOnMount(child: widget.child) : widget.child,
        )
      : const SizedBox.expand();
}

/// A page that isn't a tab (Perfil, pushed over Inicio), built once out of
/// sight under the launch screen and let go: what it reads is worked out
/// then, its text shaped and its pictures decoded, so the first time it's
/// opened it builds as fast as any time after. Opened first, it was one
/// frame of over 80 ms on a phone; after, under 20. And drawn once there,
/// under the launch screen: only built, its first drawing was still a frame
/// of 90 ms for the GPU, halfway through its coming in.
///
/// Only while the launch screen is up: with none, nothing at all.
class WarmUnderCover extends StatefulWidget {
  const WarmUnderCover({super.key, required this.order, required this.child});

  /// Its place in line under the launch screen.
  final int order;
  final Widget child;

  @override
  State<WarmUnderCover> createState() => _WarmUnderCoverState();
}

class _WarmUnderCoverState extends State<WarmUnderCover> {
  var _on = false;
  var _drawn = false;

  @override
  void initState() {
    super.initState();
    if (LaunchCover.up) {
      LaunchCover.during(widget.order, _build, otherwise: Duration.zero);
    }
  }

  void _build() {
    // Lifted already: not now, in the middle of the first touches.
    if (!mounted || !LaunchCover.up) return;
    setState(() => _on = true);
    void then(VoidCallback next) =>
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) next();
        });
    void gone() => setState(() => _on = _drawn = false);
    // Built on one frame, drawn on the next, gone on the one after.
    then(() {
      if (!LaunchCover.up) return gone();
      setState(() => _drawn = true);
      then(gone);
    });
  }

  @override
  Widget build(BuildContext context) => _on
      ? Offstage(
          offstage: !_drawn,
          child: TickerMode(
            enabled: false,
            child: HeroMode(
              enabled: false,
              child: ExcludeSemantics(child: widget.child),
            ),
          ),
        )
      : const SizedBox.shrink();
}

/// Only the tab in sight takes part in a cover's flight to its ficha and
/// back. The tabs behind are still the pages on top of their own
/// navigators, and a poster in two of them (kept in Biblioteca, found in
/// Buscar) would be two heroes with one tag.
///
/// Heard without depending on it, as [WarmTab] does: switching tabs
/// rebuilds this switch alone.
class _InSight extends StatefulWidget {
  const _InSight({required this.child});
  final Widget child;

  @override
  State<_InSight> createState() => _InSightState();
}

class _InSightState extends State<_InSight> {
  ValueListenable<TickerModeData>? _sight;
  var _on = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sight = TickerMode.getValuesNotifier(context);
    if (identical(sight, _sight)) return;
    _sight?.removeListener(_heard);
    _sight = sight..addListener(_heard);
    _on = sight.value.enabled;
  }

  void _heard() {
    final on = _sight!.value.enabled;
    if (on != _on && mounted) setState(() => _on = on);
  }

  @override
  void dispose() {
    _sight?.removeListener(_heard);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HeroMode(enabled: _on, child: widget.child);
}
