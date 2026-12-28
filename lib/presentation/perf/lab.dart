import 'dart:async';
import 'dart:developer' show Timeline;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/frame_log.dart';
import '../../domain/ambiente/ambiente.dart';
import '../navigation/router.dart';
import '../state/ambiente_providers.dart';

/// A part of Inicio the lab can take away, to see what it costs; or
/// [oldWay], everything drawn as it was before the lab's first findings
/// (the sun and the moon straight on every frame, the glass in layers);
/// or [frozen], the sun and the moon only laid, never drawn again. Of the
/// wave between worlds: its [dust], its [light], and [uncut], the new screen
/// drawn whole under the old one's picture, and [unheld], Inicio's cards
/// drawn live under it instead of as one picture. And [wheel], the sun and
/// the moon each in its place at once, with no turn; [pill], the switch.
enum LabPart {
  sky,
  body,
  glass,
  header,
  bar,
  content,
  oldWay,
  frozen,
  dust,
  light,
  uncut,
  unheld,
  wheel,
  pill,
}

/// The measuring build's lab: Inicio drawn whole, then without each of its
/// parts in turn, still and scrolling, in Tsuki and in Sunny, and what
/// each frame cost the phone written down. What a part costs is the whole
/// less the whole without it. Only in a measuring build ([FrameLog]).
abstract final class Lab {
  static const enabled = FrameLog.enabled;

  /// The parts taken away now.
  static final off = ValueNotifier<Set<LabPart>>(const {});

  /// Drawing as before (see [LabPart.oldWay]). Always false outside a
  /// measuring build.
  static bool get oldWay => enabled && off.value.contains(LabPart.oldWay);

  /// The sun and the moon never drawn again (see [LabPart.frozen]).
  static bool get frozen => enabled && off.value.contains(LabPart.frozen);

  static bool _without(LabPart part) => enabled && off.value.contains(part);

  /// The wave without its dust, its light, or its cut (see [LabPart]).
  static bool get dustless => _without(LabPart.dust);
  static bool get unlit => _without(LabPart.light);
  static bool get uncut => _without(LabPart.uncut);
  static bool get unheld => _without(LabPart.unheld);
  static bool get wheelless => _without(LabPart.wheel);

  /// Running now.
  static final running = ValueNotifier<bool>(false);

  /// The last run's results, a line each.
  static final result = ValueNotifier<String?>(null);

  /// Inicio's list, to scroll it.
  static final inicio = GlobalKey(debugLabel: 'lab inicio');

  static const _nothing = {LabPart.sky, LabPart.content, LabPart.bar};
  static const _steps = <(String, Set<LabPart>)>[
    ('todo', {}),
    ('solo cielo', {LabPart.content, LabPart.bar}),
    ('nada', _nothing),
  ];

  /// The wave, whole and without each of its parts: there and back each.
  static const _waves = <(String, Set<LabPart>)>[
    ('onda', {}),
    ('onda sin esfera', {LabPart.body}),
    ('onda esfera congelada', {LabPart.frozen}),
    ('onda sin rueda', {LabPart.wheel}),
    ('onda sin interruptor', {LabPart.pill}),
    ('onda sin cielo', {LabPart.sky}),
    ('onda sin foto', {LabPart.unheld}),
  ];

  /// All of [_waves] this many times over, each round starting further
  /// along: what comes only now and then, or less the longer it runs, isn't
  /// put down to whatever happened to be measured last.
  static const _rounds = 3;

  static List<(String, Set<LabPart>)> _round(int r) => [
    for (var i = 0; i < _waves.length; i++) _waves[(i + r * 3) % _waves.length],
  ];
  static const _wave = Duration(milliseconds: 1100);
  static const _afterWave = Duration(milliseconds: 1000);

  static const _settle = Duration(milliseconds: 500);
  static const _still = Duration(milliseconds: 1600);
  static const _scroll = Duration(milliseconds: 900);

  /// How long a run takes, about.
  static Duration get length =>
      (_settle + _still + _scroll * 2 + _heardIn * 2) * _steps.length * 2 +
      (_wave + _heardIn + _afterWave) * _waves.length * _rounds * 2 +
      const Duration(seconds: 13);

  /// Frame timings come in batches, a little after.
  static const _heardIn = Duration(milliseconds: 400);

  static final _timings = <ui.FrameTiming>[];
  static void _heard(List<ui.FrameTiming> t) => _timings.addAll(t);

  /// Runs it on Inicio, in both worlds, and comes back to the one it was.
  static Future<void> run(ProviderContainer container) async {
    if (!enabled || running.value) return;
    running.value = true;
    final lines = <String>[];
    final first = container.read(ambienteProvider);
    SchedulerBinding.instance.addTimingsCallback(_heard);
    // A frame on every vsync, as when something moves: each is drawn whole.
    final ticker = Ticker((_) {})..start();
    try {
      appRouter.go('/inicio');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      // From where the switch is, as a touch on it.
      final view = ui.PlatformDispatcher.instance.implicitView;
      final wide = view == null
          ? 360.0
          : view.physicalSize.width / view.devicePixelRatio;
      // The phone itself first: a screen with nothing on it.
      off.value = _nothing;
      await Future<void>.delayed(_settle);
      lines.add(
        _line(first, 'base', 'quieto', await _window('base quieto', _still)),
      );
      final drawn = <(Ambiente, String), List<ui.FrameTiming>>{};
      final worst = <(Ambiente, String), List<double>>{};
      Future<void> change(Ambiente to, String name) async {
        final frames = await _window(
          '${to.name} $name',
          _wave,
          during: (length) async {
            final done = Future<void>.delayed(length);
            await container
                .read(ambienteActionsProvider)
                .switchTo(to, from: Offset(wide * 0.6, 80));
            await done;
          },
        );
        (drawn[(to, name)] ??= []).addAll(frames);
        (worst[(to, name)] ??= []).add(
          frames.fold(0, (m, f) => math.max(m, _ms(f.rasterDuration))),
        );
      }

      for (var r = 0; r < _rounds; r++) {
        for (final (name, parts) in _round(r)) {
          off.value = parts;
          await Future<void>.delayed(_afterWave);
          await change(first.other, name);
          await Future<void>.delayed(_afterWave);
          await change(first, name);
        }
      }
      for (final (name, _) in _waves) {
        for (final to in [first.other, first]) {
          final peaks = [for (final w in worst[(to, name)]!) w.round()]
              .join(' ');
          lines.add(
            '${_line(to, name, 'onda', drawn[(to, name)]!)}\tpeores $peaks',
          );
        }
      }
      off.value = const {};
      for (final world in [first, first.other]) {
        if (container.read(ambienteProvider) != world) {
          await container.read(ambienteActionsProvider).switchTo(world);
          await Future<void>.delayed(const Duration(milliseconds: 2500));
        }
        for (final (name, parts) in _steps) {
          off.value = parts;
          await Future<void>.delayed(_settle);
          final still = await _window('${world.name} $name quieto', _still);
          final moving = await _window(
            '${world.name} $name scroll',
            _scroll * 2,
            during: _scrollDownAndUp,
          );
          lines
            ..add(_line(world, name, 'quieto', still))
            ..add(_line(world, name, 'scroll', moving));
        }
        off.value = const {};
        // All of it back before the next world: what comes back at once is
        // no part of a change.
        await Future<void>.delayed(const Duration(milliseconds: 1500));
      }
      if (container.read(ambienteProvider) != first) {
        await container.read(ambienteActionsProvider).switchTo(first);
      }
    } finally {
      off.value = const {};
      ticker.dispose();
      SchedulerBinding.instance.removeTimingsCallback(_heard);
      for (final l in lines) {
        FrameLog.mark('lab $l');
      }
      result.value = lines.join('\n');
      running.value = false;
      // Back to Perfil, where the results show and the file is shared.
      appRouter.go('/inicio/perfil');
    }
  }

  /// The frames drawn over [length] (after [during] starts, if given).
  static Future<List<ui.FrameTiming>> _window(
    String name,
    Duration length, {
    Future<void> Function(Duration)? during,
  }) async {
    FrameLog.mark('lab empieza $name');
    final from = Timeline.now;
    await (during?.call(length) ?? Future<void>.delayed(length));
    final to = Timeline.now;
    await Future<void>.delayed(_heardIn);
    final frames = [
      for (final t in _timings)
        if (t.timestampInMicroseconds(ui.FramePhase.vsyncStart) case final v
            when v >= from && v <= to)
          t,
    ];
    _timings.removeWhere(
      (t) => t.timestampInMicroseconds(ui.FramePhase.vsyncStart) <= to,
    );
    return frames;
  }

  static Future<void> _scrollDownAndUp(Duration length) async {
    final position = _position();
    if (position == null) {
      await Future<void>.delayed(length);
      return;
    }
    final half = Duration(microseconds: length.inMicroseconds ~/ 2);
    final far = (position.maxScrollExtent).clamp(0.0, 900.0);
    await position.animateTo(far, duration: half, curve: Curves.easeInOut);
    await position.animateTo(0, duration: half, curve: Curves.easeInOut);
  }

  static ScrollPosition? _position() {
    ScrollPosition? found;
    void visit(Element e) {
      if (found != null) return;
      if (e is StatefulElement && e.state is ScrollableState) {
        final s = e.state as ScrollableState;
        if (s.position.axis == Axis.vertical) {
          found = s.position;
          return;
        }
      }
      e.visitChildren(visit);
    }

    final root = inicio.currentContext as Element?;
    if (root != null) visit(root);
    return found;
  }

  static double _ms(Duration d) => d.inMicroseconds / 1000;

  static String _line(
    Ambiente world,
    String name,
    String phase,
    List<ui.FrameTiming> frames,
  ) {
    if (frames.isEmpty) return '${world.name}\t$name\t$phase\t0';
    final raster = [for (final f in frames) _ms(f.rasterDuration)]..sort();
    final build = [for (final f in frames) _ms(f.buildDuration)]..sort();
    double avg(List<double> v) => v.reduce((a, b) => a + b) / v.length;
    double p90(List<double> v) => v[((v.length - 1) * 0.9).round()];
    String f1(double v) => v.toStringAsFixed(1);
    return '${world.name}\t$name\t$phase\t${frames.length}\t'
        'gpu ${f1(avg(raster))} p90 ${f1(p90(raster))} '
        'max ${f1(raster.last)}\t'
        'dart ${f1(avg(build))} p90 ${f1(p90(build))}';
  }
}

/// [child], or in the lab with its [part] taken away, the same room with
/// nothing drawn in it. Outside a measuring build, just [child].
class LabGate extends StatelessWidget {
  const LabGate({super.key, required this.part, required this.child});

  final LabPart part;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!Lab.enabled) return child;
    return ValueListenableBuilder<Set<LabPart>>(
      valueListenable: Lab.off,
      child: child,
      builder: (context, off, child) => Visibility(
        visible: !off.contains(part),
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: child!,
      ),
    );
  }
}
