import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../widgets/ambiente/held_look.dart';
import '../widgets/sliver_fade.dart' show FadeInOnMount;
import 'hands_off.dart';
import 'launch_cover.dart';
import 'tab_carousel.dart';
import '../../domain/ambiente/ambiente.dart';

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

class _WarmTabState extends State<WarmTab> with WidgetsBindingObserver {
  var _built = false;

  /// Built with the tab already in sight: it fades in, not there at once.
  var _late = false;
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
    if (visible) {
      _timer = Timer(WarmTab.glide, _build);
    } else {
      _buildIn(WarmTab.start + WarmTab.gap * widget.order);
    }
  }

  /// Builds after [wait], out of sight: later if it's touched meanwhile.
  void _buildIn(Duration wait) {
    final mark = HandsOff.mark;
    _timer = Timer(
      wait,
      () => HandsOff.since(mark) ? _buildIn(HandsOff.more) : _build(),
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _buildIn(WarmTab.gap * (widget.order + 1));
  }

  @override
  void dispose() {
    _sight?.removeListener(_schedule);
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _built
      ? _InSight(
          child: AmbientHold(
            order: widget.order,
            child: _late ? FadeInOnMount(child: widget.child) : widget.child,
          ),
        )
      : const SizedBox.expand();
}

/// A page that isn't a tab (Perfil, pushed over Inicio), built once out of
/// sight under the launch screen and let go: what it reads is worked out
/// then, its text shaped and its pictures decoded, so the first time it's
/// opened it builds as fast as any time after. Opened first, it was one
/// frame of over 80 ms on a phone; after, under 20.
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _on = false);
    });
  }

  @override
  Widget build(BuildContext context) => _on
      ? Offstage(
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

/// A tab out of sight keeps the ambiente (and its colors) it had when it
/// was last seen, so the switch between Tsuki and Sunny, on Inicio, only
/// redoes what's on screen: on its heavy frame the tabs behind don't take
/// on the new colors too.
///
/// They catch up a moment later, once the sky has opened and nothing is
/// moving nor being touched, one tab at a time ([order] apart), each on a
/// frame of its own;
/// or at once if gone to before that. Either way going to one shows the
/// new world already built.
class AmbientHold extends StatefulWidget {
  const AmbientHold({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  /// How long after a change the tabs behind catch up: past the sky's
  /// opening and the wheel's turn.
  static const settle = Duration(milliseconds: 1600);
  static const gap = Duration(milliseconds: 350);

  @override
  State<AmbientHold> createState() => _AmbientHoldState();
}

class _AmbientHoldState extends State<AmbientHold> {
  /// The look last seen in sight, and whether it's being kept.
  (Ambiente, ThemeData)? _seen;
  var _held = false;
  Timer? _timer;

  /// Catches up after [wait]: later if it's touched meanwhile, since a whole
  /// tab built under a finger is felt.
  void _catchUpIn(Duration wait) {
    final mark = HandsOff.mark;
    _timer = Timer(
      wait,
      () => HandsOff.since(mark) ? _catchUpIn(HandsOff.more) : _catchUp(),
    );
  }

  void _catchUp() {
    if (!mounted) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) {
      _catchUpIn(AmbientHold.settle);
      return;
    }
    _timer = null;
    setState(() {
      _held = false;
      _caughtUp = true;
    });
    // Caught up out of sight: drawn there in its new colors, once quiet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) TabCarousel.drawAhead(context);
    });
  }

  /// Just let go: this build takes the new look, rather than holding it
  /// again for differing from the one last seen (which it always does).
  var _caughtUp = false;

  /// Whether it's in sight, heard without depending on it: coming in or
  /// out of sight rebuilds it (and its theme) only to let go of a hold.
  ValueListenable<TickerModeData>? _sight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sight = TickerMode.getValuesNotifier(context);
    if (identical(sight, _sight)) return;
    _sight?.removeListener(_heard);
    _sight = sight..addListener(_heard);
  }

  void _heard() {
    if (_held && _sight!.value.enabled && mounted) setState(() {});
  }

  @override
  void dispose() {
    _sight?.removeListener(_heard);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    if (_sight!.value.enabled) {
      _timer?.cancel();
      _timer = null;
      _held = false;
    } else if (!_held && !_caughtUp && _seen != null && look != _seen) {
      // Out of sight, the change waits for things to settle.
      _held = true;
      _catchUpIn(AmbientHold.settle + AmbientHold.gap * widget.order);
    }
    _caughtUp = false;
    if (!_held) _seen = look;
    // Held, it isn't drawn: a tab slid past (or come to) before it caught
    // up shows the sky there, never the other world for a moment.
    return Opacity(
      opacity: _held ? 0 : 1,
      child: HeldLook(held: _held, child: widget.child),
    );
  }
}
