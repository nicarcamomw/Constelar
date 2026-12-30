import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/frame_log.dart';
import 'hands_off.dart';

/// The phone's launch screen, carried on by the app while it gets ready:
/// the void and the eclipse, the same picture at the same size, so the
/// handover can't be seen. Under it Inicio is built and drawn, and what the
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

  /// The eclipse's box on the phone's launch screen, in logical pixels:
  /// 288 dp, the picture's own size there.
  static const markSize = 288.0;

  /// The most it stays up, from the first frame.
  static const longest = Duration(milliseconds: 3200);

  /// The most it waits for pictures once all else is done.
  static const _pictures = Duration(milliseconds: 900);

  /// The world the app isn't in is the one drawn, for a few frames under the
  /// cover: the first change to it finds its text, its pictures and its GPU
  /// programs there already. See [WorldSide].
  static final rehearsing = ValueNotifier(false);

  static const _fade = Duration(milliseconds: 420);

  static ui.Image? _mark;
  static bool _up = false;
  static final _jobs = SplayTreeMap<int, List<VoidCallback>>();

  /// Whether it's covering the app now (Inicio skips its entrance).
  static bool get up => _up;

  /// Decodes the eclipse at the screen's size, before the first frame.
  static Future<void> prepare() async {
    try {
      final view = ui.PlatformDispatcher.instance.implicitView;
      final dpr = view?.devicePixelRatio ?? 3;
      final data = await rootBundle.load('assets/brand/splash_mark.webp');
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: (markSize * dpr).round(),
      );
      _mark = (await codec.getNextFrame()).image;
      codec.dispose();
    } on Object {
      _mark = null;
    }
  }

  /// Puts it up for this launch, if the eclipse is ready ([prepare]); not
  /// when the login opens first.
  static void raise() => _up = _mark != null;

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

  @visibleForTesting
  static set markForTest(ui.Image? image) => _mark = image;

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

class _LaunchCoverState extends State<LaunchCover>
    with TickerProviderStateMixin {
  late final bool _shown = LaunchCover._up;
  var _gone = !LaunchCover._up;
  Timer? _longest;
  var _waited = Duration.zero;

  /// A slow breath while it waits: it never looks frozen, and a frame late
  /// under the work doesn't show in so slow a move.
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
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
    if (_shown && !_breath.isAnimating && !_gone) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _breath.repeat(reverse: true);
      }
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
      _breath.stop();
      setState(() => _gone = true);
      FrameLog.mark('cubierta fuera');
    });
  }

  @override
  void dispose() {
    _longest?.cancel();
    _breath.dispose();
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
                painter: _CoverPainter(
                  LaunchCover._mark!,
                  breath: _breath,
                  out: _out,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The void and the eclipse in its middle, drawn straight (no layer to fade
/// through): breathing a little, and on the way out lighter and a touch
/// larger, as if the app came up through it.
class _CoverPainter extends CustomPainter {
  _CoverPainter(this.mark, {required this.breath, required this.out})
    : super(repaint: Listenable.merge([breath, out]));

  final ui.Image mark;
  final Animation<double> breath;
  final Animation<double> out;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    final o = Curves.easeOutCubic.transform(out.value);
    final b = Curves.easeInOut.transform(breath.value);
    final left = 1 - o;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LaunchCover.void_.withValues(alpha: left),
    );
    // The mark goes a little sooner than the void: Inicio shows round it.
    final markLeft = (1 - o * 1.25).clamp(0.0, 1.0);
    if (markLeft == 0) return;
    final side = LaunchCover.markSize * (1 + 0.025 * b + 0.08 * o);
    final box = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    _paint.color = Color.fromRGBO(0, 0, 0, markLeft);
    canvas.drawImageRect(
      mark,
      Rect.fromLTWH(0, 0, mark.width.toDouble(), mark.height.toDouble()),
      box,
      _paint,
    );
  }

  @override
  bool shouldRepaint(_CoverPainter old) => old.mark != mark;
}
