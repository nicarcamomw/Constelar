import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/frame_log.dart';
import '../../navigation/hands_off.dart';
import '../../navigation/launch_cover.dart';
import '../../state/ambiente_providers.dart';

/// The change between Tsuki and Sunny, done once for real where nobody sees
/// it, there and back: the screen's picture taken, the wave, the wheel with
/// the moon and the sun, everything in the other world's colors. The phone
/// makes ready what it draws with the first time it draws it, and the first
/// change had all of that at once: it froze for a third of a second.
///
/// It goes by frames, not by time: a few moments of the wave and the wheel,
/// one a frame ([step]). The Controller's own world isn't touched
/// (`ambienteProvider`), only the one shown (`shownAmbienteProvider`), so
/// nothing is kept and nothing that hears of a change does.
abstract final class WorldRehearsal {
  /// How far the wave and the wheel are in it, 0..1; null when there's no
  /// rehearsal and they go by their own time.
  static final step = ValueNotifier<double?>(null);

  static bool get on => step.value != null;
}

/// Rehearses the change ([WorldRehearsal]) under the launch screen as the
/// app opens; and again a moment after coming back from another app, which
/// takes the GPU's memory with it, under a picture of the screen as it is.
/// That one is quick, only over a still screen, and a finger ends it.
///
/// Over the whole screen, last in its stack: it's what draws the picture.
class WorldRehearser extends ConsumerStatefulWidget {
  const WorldRehearser({super.key});

  /// How long after coming back.
  static const back = Duration(milliseconds: 450);

  @override
  ConsumerState<WorldRehearser> createState() => _WorldRehearserState();
}

class _WorldRehearserState extends ConsumerState<WorldRehearser> {
  /// The moments of the wave drawn under the launch screen, and coming back.
  static const _all = [0.12, 0.45, 0.85], _few = [0.45];

  late final AppLifecycleListener _life;
  QuietJob? _soon;
  bool _away = false;

  /// The screen as it was, over all of it while it's rehearsed in sight.
  ui.Image? _held;

  /// What's left of the one going on, one a frame.
  final _left = <VoidCallback>[];
  var _listening = false;

  @override
  void initState() {
    super.initState();
    if (LaunchCover.up) {
      // After everything is built and drawn in both worlds.
      for (final turn in _turns(_all)) {
        LaunchCover.during(94, () {
          if (mounted && LaunchCover.up) turn();
        }, otherwise: Duration.zero);
      }
      LaunchCover.lifting.addListener(_stop);
    }
    _life = AppLifecycleListener(
      onHide: () {
        _away = true;
        _stop();
      },
      onResume: () {
        if (!_away) return;
        _away = false;
        _soon?.cancel();
        _soon = QuietJob(WorldRehearser.back, _again);
      },
    );
  }

  /// There and back, a frame each.
  List<VoidCallback> _turns(List<double> moments) => [
    for (final other in [true, false]) ...[
      () => _change(other: other),
      for (final v in moments)
        () {
          if (WorldRehearsal.on) WorldRehearsal.step.value = v;
        },
      () {
        if (!WorldRehearsal.on) return;
        WorldRehearsal.step.value = 1;
        if (!other) _over();
      },
    ],
  ];

  void _change({required bool other}) {
    if (other) {
      // Already changing by hand, or the switch held.
      if (ambienteWave.value != null || ambientePeek.value != null) return;
    } else if (!WorldRehearsal.on) {
      return;
    }
    final shot = ambienteSnapshot?.call();
    if (shot == null) {
      if (!other) _restore();
      return;
    }
    if (other) FrameLog.mark('ensayo');
    WorldRehearsal.step.value = 0;
    ambienteWave.value = (shot: shot, origin: null, from: 0);
    ref
        .read(rehearsedAmbienteProvider.notifier)
        .show(other ? ref.read(ambienteProvider).other : null);
  }

  /// Its last change drawn whole: the wave and the wheel are theirs again.
  void _over() {
    WorldRehearsal.step.value = null;
    FrameLog.mark('ensayado');
  }

  /// Cut short: back in its world at once, still under the wave, so nothing
  /// comes in with a motion of its own; and that over on the next frame.
  void _stop() {
    _left.clear();
    if (WorldRehearsal.on) _restore();
  }

  void _restore() {
    ref.read(rehearsedAmbienteProvider.notifier).show(null);
    _afterFrame(() {
      if (!WorldRehearsal.on) return;
      WorldRehearsal.step.value = 1;
      _over();
      _show();
    });
  }

  /// Coming back: only if the screen is the tabs' own, at rest.
  void _again() {
    if (!mounted || LaunchCover.up || WorldRehearsal.on || _held != null) {
      return;
    }
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (typing ||
        BigMoves.on ||
        MediaQuery.accessibleNavigationOf(context) ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return;
    }
    final held = ambienteSnapshot?.call();
    if (held == null) return;
    _listen(true);
    setState(() => _held = held);
    _left
      ..clear()
      ..addAll(_turns(_few));
    _afterFrame(_next);
  }

  void _next() {
    if (_left.isEmpty) return _show();
    _left.removeAt(0)();
    _afterFrame(_next);
  }

  void _touched(PointerEvent e) {
    if (e is PointerDownEvent) _stop();
  }

  void _listen(bool on) {
    if (on == _listening) return;
    _listening = on;
    final router = GestureBinding.instance.pointerRouter;
    on ? router.addGlobalRoute(_touched) : router.removeGlobalRoute(_touched);
  }

  /// The screen itself again.
  void _show() {
    _listen(false);
    // Not while the one cut short is still putting its world back.
    if (_held == null || WorldRehearsal.on) return;
    final held = _held!;
    setState(() => _held = null);
    _afterFrame(held.dispose);
  }

  void _afterFrame(VoidCallback then) {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) then();
      })
      ..scheduleFrame();
  }

  @override
  void dispose() {
    LaunchCover.lifting.removeListener(_stop);
    _life.dispose();
    _soon?.cancel();
    _listen(false);
    _held?.dispose();
    WorldRehearsal.step.value = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final held = _held;
    if (held == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: RawImage(image: held, fit: BoxFit.fill, scale: 1),
    );
  }
}
