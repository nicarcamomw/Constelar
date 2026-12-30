import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/frame_log.dart';
import 'eclipse_mark.dart';
import 'hands_off.dart';

/// The phone's launch screen, carried on by the app while it gets ready:
/// the void and the eclipse, drawn the same and at the same size
/// ([EclipseMark]), so the handover can't be seen. Under it Inicio is built and drawn, and what the
/// first seconds used to do while the Controller was already scrolling is
/// done now, each on a frame of its own: both skies painted ahead, the GPU
/// programs of Tsuki and Sunny drawn once, the other tabs built and drawn.
/// Then it fades, and Inicio is simply there, still: no entrance of its own.
///
/// Only as the app starts from nothing. If a step takes too long, it goes
/// anyway ([longest]) and what's left is done as it always was, a little
/// later and apart.
class LaunchCover extends StatefulWidget {
  const LaunchCover({super.key, required this.child});

  final Widget child;

  /// The same as the phone's launch screen (`@color/vacio`).
  static const void_ = Color(0xFF04060D);

  /// The most it stays up, from the first frame.
  static const longest = Duration(milliseconds: 4200);

  /// The most it waits for pictures once all else is done.
  static const _pictures = Duration(milliseconds: 900);

  /// The world the app isn't in is the one drawn, for a few frames under the
  /// cover: the first change to it finds its text, its pictures and its GPU
  /// programs there already. See [WorldSide].
  static final rehearsing = ValueNotifier(false);

  /// Told as it starts to lift: what's still pretending under it stops.
  static final lifting = Lifting();

  static const _fade = Duration(milliseconds: 420);

  static bool _up = false;
  static final _jobs = SplayTreeMap<int, List<VoidCallback>>();

  /// Whether it's covering the app now (Inicio skips its entrance).
  static bool get up => _up;

  /// Puts it up for this launch; not when the login opens first.
  static void raise() => _up = true;

  /// Runs [job] under the cover, [order]th in line, each on a frame of its
  /// own; with no cover, after [otherwise] as before.
  static void during(
    int order,
    VoidCallback job, {
    required Duration otherwise,
  }) {
    if (_up) {
      (_jobs[order] ??= []).add(job);
    } else {
      Timer(otherwise, job);
    }
  }

  @visibleForTesting
  static void reset() {
    _up = false;
    rehearsing.value = false;
    _jobs.clear();
  }

  @override
  State<LaunchCover> createState() => _LaunchCoverState();
}

/// One world's side of something that keeps both built: drawn when it's the
/// one [shown], and once more while the app opens, out of sight
/// ([LaunchCover.rehearsing]).
class WorldSide extends StatelessWidget {
  const WorldSide({super.key, required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: LaunchCover.rehearsing,
    builder: (context, other, child) =>
        Offstage(offstage: other == shown, child: child),
    child: child,
  );
}

/// See [LaunchCover.lifting].
class Lifting extends ChangeNotifier {
  void tell() => notifyListeners();
}

class _LaunchCoverState extends State<LaunchCover>
    with TickerProviderStateMixin {
  late final bool _shown = LaunchCover._up;
  var _gone = !LaunchCover._up;
  Timer? _longest;
  var _waited = Duration.zero;

  /// Seconds the eclipse has been at rest: its lights breathe and its stars
  /// twinkle while it waits, so it never looks frozen. Counted from when the
  /// phone's launch screen, still over it, has let go of it ([_handover]),
  /// and never by more than a frame's worth: a frame late under the work
  /// doesn't show in so slow a move.
  final _rest = ValueNotifier(0.0);
  late final _ticker = createTicker(_tick);
  var _last = Duration.zero;
  static const _handover = Duration(milliseconds: 700);

  void _tick(Duration elapsed) {
    final step = elapsed - _last;
    _last = elapsed;
    if (elapsed < _handover) return;
    _rest.value += math.min(0.034, step.inMicroseconds / 1e6);
  }

  late final _out = AnimationController(
    vsync: this,
    duration: LaunchCover._fade,
  );

  @override
  void initState() {
    super.initState();
    if (!_shown) return;
    FrameLog.mark('cubierta arriba');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _longest = Timer(LaunchCover.longest, _lift);
      _next();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown && !_ticker.isActive && !_gone) {
      if (!MediaQuery.disableAnimationsOf(context)) _ticker.start();
    }
  }

  /// The next job, on a frame of its own; once none are left, two quiet
  /// frames for the last of them to be drawn, and the pictures on screen
  /// decoded, then it lifts.
  void _next() {
    if (!mounted || _out.isAnimating || _gone) return;
    final jobs = LaunchCover._jobs;
    if (jobs.isNotEmpty) {
      final order = jobs.firstKey()!;
      final list = jobs[order]!;
      final job = list.removeAt(0);
      if (list.isEmpty) jobs.remove(order);
      job();
      _afterFrame(_next);
      return;
    }
    _afterFrame(() => _afterFrame(_waitPictures));
  }

  void _waitPictures() {
    if (!mounted || _out.isAnimating || _gone) return;
    if (PaintingBinding.instance.imageCache.pendingImageCount > 0 &&
        _waited < LaunchCover._pictures) {
      const step = Duration(milliseconds: 32);
      _waited += step;
      Timer(step, _waitPictures);
      return;
    }
    // A job that came in late (a tab that asked while the others were
    // being built) goes too.
    if (LaunchCover._jobs.isNotEmpty) return _next();
    _lift();
  }

  void _afterFrame(VoidCallback then) {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => then())
      ..scheduleFrame();
  }

  /// Fades away; what's still waiting is done as before, apart.
  void _lift() {
    if (!mounted || _out.isAnimating || _gone) return;
    _longest?.cancel();
    LaunchCover._up = false;
    LaunchCover.rehearsing.value = false;
    LaunchCover.lifting.tell();
    final left = [for (final jobs in LaunchCover._jobs.values) ...jobs];
    LaunchCover._jobs.clear();
    // One after another, apart, and not under a finger.
    void next() {
      if (left.isEmpty) return;
      QuietJob(const Duration(milliseconds: 600), () {
        left.removeAt(0)();
        next();
      });
    }

    next();
    FrameLog.mark('cubierta se va');
    // Touches go through to Inicio as soon as it starts to fade.
    setState(() {});
    _out.forward().whenComplete(() {
      if (!mounted) return;
      _ticker.stop();
      setState(() => _gone = true);
      FrameLog.mark('cubierta fuera');
    });
  }

  @override
  void dispose() {
    _longest?.cancel();
    _ticker.dispose();
    _rest.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Always the same Stack with the app first: shaped otherwise once gone,
    // the whole app under it would be built again from nothing.
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        widget.child,
        // Nothing under it is touched while it's up; as it fades, all is.
        if (!_gone)
          IgnorePointer(
            ignoring: _out.isAnimating,
            child: AbsorbPointer(
              child: CustomPaint(
                painter: _CoverPainter(rest: _rest, out: _out),
              ),
            ),
          ),
      ],
    );
  }
}

/// The void and the eclipse in its middle, drawn straight (no layer to fade
/// through), and on the way out lighter and a touch larger, its light
/// spreading, as if the app came up through it.
class _CoverPainter extends CustomPainter {
  _CoverPainter({required this.rest, required this.out})
    : super(repaint: Listenable.merge([rest, out]));

  final ValueListenable<double> rest;
  final Animation<double> out;

  @override
  void paint(Canvas canvas, Size size) {
    final o = Curves.easeOutCubic.transform(out.value);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LaunchCover.void_.withValues(alpha: 1 - o),
    );
    // The eclipse goes a little sooner than the void: Inicio shows round it.
    final left = (1 - o * 1.25).clamp(0.0, 1.0);
    if (left == 0) return;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(1 + 0.08 * o);
    EclipseMark.draw(canvas, seconds: rest.value, left: left, spread: 0.5 * o);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoverPainter old) => old.rest != rest || old.out != out;
}
