import 'dart:async';
import 'dart:developer' show Timeline;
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
/// or [frozen], the sun and the moon only laid, never drawn again.
enum LabPart { sky, body, glass, header, bar, content, oldWay, frozen }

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

  /// Running now.
  static final running = ValueNotifier<bool>(false);

  /// The last run's results, a line each.
  static final result = ValueNotifier<String?>(null);

  /// Inicio's list, to scroll it.
  static final inicio = GlobalKey(debugLabel: 'lab inicio');

  static const _steps = <(String, Set<LabPart>)>[
    ('todo', {}),
    ('como antes', {LabPart.oldWay}),
    ('esfera congelada', {LabPart.frozen}),
    ('sin cielo', {LabPart.sky}),
    ('sin esfera', {LabPart.body}),
    ('sin vidrio', {LabPart.glass}),
    ('sin encabezado', {LabPart.header}),
    ('sin barra', {LabPart.bar}),
    ('solo cielo', {LabPart.content, LabPart.bar}),
    ('nada', {LabPart.sky, LabPart.content, LabPart.bar}),
  ];

  static const _settle = Duration(milliseconds: 500);
  static const _still = Duration(milliseconds: 1600);
  static const _scroll = Duration(milliseconds: 900);

  /// How long a run takes, about.
  static Duration get length =>
      (_settle + _still + _scroll * 2) * _steps.length * 2 +
      const Duration(seconds: 3);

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
    // Frame timings come in batches, a little after.
    await Future<void>.delayed(const Duration(milliseconds: 400));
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

  static String _line(
    Ambiente world,
    String name,
    String phase,
    List<ui.FrameTiming> frames,
  ) {
    if (frames.isEmpty) return '${world.name}\t$name\t$phase\t0';
    double ms(Duration d) => d.inMicroseconds / 1000;
    final raster = [for (final f in frames) ms(f.rasterDuration)]..sort();
    final build = [for (final f in frames) ms(f.buildDuration)]..sort();
    double avg(List<double> v) => v.reduce((a, b) => a + b) / v.length;
    double p90(List<double> v) => v[((v.length - 1) * 0.9).round()];
    String f1(double v) => v.toStringAsFixed(1);
    return '${world.name}\t$name\t$phase\t${frames.length}\t'
        'gpu ${f1(avg(raster))} p90 ${f1(p90(raster))}\t'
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
