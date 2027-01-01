import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/frame_log.dart';
import '../widgets/net_image.dart';
import 'eclipse_mark.dart';
import 'hands_off.dart';
import 'phone_launch.dart';

/// The phone's launch screen, carried on by the app: the void and the
/// eclipse, drawn the same, at the same size and at the very same moment of
/// its life ([EclipseMark]), so the handover can't be seen. Where the phone's
/// own stays over the app until told ([PhoneLaunch]), it's the one seen
/// while the app gets ready, and this one takes it from there only to open.
///
/// Under it Inicio is built and drawn, and what the first seconds used to do
/// while the Controller was already scrolling is done now, each on a frame
/// of its own (a few on each under the phone's, whose eclipse no late frame
/// can stop): both skies painted ahead, the GPU programs of Tsuki and Sunny
/// drawn once, the other tabs built and drawn. Then the eclipse turns into
/// the moon or the sun that stands on Inicio ([LaunchLanding]) as the void
/// clears, and Inicio is simply there, still: no entrance of its own.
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

  /// The most it waits, once all else is done, for the pictures seen on
  /// Inicio ([NetImage.awaited]): on the phone already, they're there by
  /// then; from the network, they fade in with Inicio open.
  static const pictures = Duration(milliseconds: 400);

  /// The world the app isn't in is the one drawn, for a few frames under the
  /// cover: the first change to it finds its text, its pictures and its GPU
  /// programs there already. See [WorldSide].
  static final rehearsing = ValueNotifier(false);

  /// Told as it starts to lift: what's still pretending under it stops.
  static final lifting = Lifting();

  static const _fade = Duration(milliseconds: 420);

  /// How long after it's gone it's all [calm].
  static const _rest = Duration(milliseconds: 600);

  /// Becoming one with Inicio's moon or sun takes longer, most of it on the
  /// way up.
  static const _land = Duration(milliseconds: 1180);

  /// How long the phone has to say how its launch screen is: on the first
  /// opening after installing it took half a second.
  static const _told = Duration(milliseconds: 1500);

  static bool _up = false;
  static final _jobs = SplayTreeMap<int, List<VoidCallback>>();

  /// Whether it's covering the app now (Inicio skips its entrance).
  static bool get up => _up;

  /// Puts it up for this launch; not when the login opens first.
  static void raise() {
    _up = true;
    _calm ??= Completer<void>();
    _opened ??= Completer<void>();
  }

  static Completer<void>? _opened, _calm;

  /// Once it's gone and the app is there, whole; already, if it isn't up.
  static Future<void> get opened => _opened?.future ?? Future<void>.value();

  static void _open() {
    _opened?.complete();
    _opened = null;
  }

  /// Once the app has opened and nothing moves on it (or it's gone to the
  /// back): for what the phone is told that nobody waits for, its notices,
  /// its widget. Said while the app opened, the phone answered on the very
  /// thread that was getting Inicio ready. Already, if it's not opening.
  static Future<void> get calm => _calm?.future ?? Future<void>.value();

  static void _becalm() {
    _open();
    _calm?.complete();
    _calm = null;
  }

  /// From this place in line on, what's drawn on one frame is let go of on
  /// the next: never two at once.
  static const _alone = 90;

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
  static Stopwatch Function() watch = Stopwatch.new;

  @visibleForTesting
  static void reset() {
    watch = Stopwatch.new;
    _up = false;
    rehearsing.value = false;
    _jobs.clear();
    _becalm();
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

/// The body that stands on Inicio, for the eclipse to turn into as the app
/// opens.
class LaunchLanding extends StatefulWidget {
  const LaunchLanding({
    super.key,
    required this.sun,
    required this.radius,
    required this.child,
  });

  /// The sun, or else the moon.
  final bool sun;

  /// Of the body, in the middle of [child].
  final double radius;
  final Widget child;

  static final _all = <_LaunchLandingState>{};

  /// The one in sight now, on a screen of [size]; null with none (another
  /// page, or Inicio scrolled away from it).
  @visibleForTesting
  static ({Offset at, double radius, bool sun})? seen(Size size) {
    final one = _inSight(size);
    if (one == null) return null;
    return (at: one._at(size)!, radius: one.widget.radius, sun: one.widget.sun);
  }

  static _LaunchLandingState? _inSight(Size size) {
    for (final one in _all) {
      if (one._at(size) != null) return one;
    }
    return null;
  }

  @override
  State<LaunchLanding> createState() => _LaunchLandingState();
}

class _LaunchLandingState extends State<LaunchLanding> {
  @override
  void initState() {
    super.initState();
    LaunchLanding._all.add(this);
  }

  @override
  void dispose() {
    LaunchLanding._all.remove(this);
    _look?.dispose();
    _look = null;
    super.dispose();
  }

  Offset? _at(Size screen) {
    if (!TickerMode.getValuesNotifier(context).value.enabled) return null;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final at = box.localToGlobal(box.size.center(Offset.zero));
    return (Offset.zero & screen).deflate(widget.radius / 2).contains(at)
        ? at
        : null;
  }

  final _box = GlobalKey();
  ui.Image? _look;
  var _held = false;

  /// Held still, with a picture of it to become as the eclipse goes up to
  /// it ([EclipseMark.face]): it's the same one, its rocks where they were,
  /// when it takes over. Null if it hasn't been drawn.
  Paint? _hold() {
    final box = _box.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary) return null;
    // ignore: invalid_use_of_protected_member
    if (box.layer == null) return null;
    var drawn = true;
    assert(() {
      drawn = !box.debugNeedsPaint;
      return true;
    }());
    if (!drawn) return null;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    _look?.dispose();
    final look = _look = box.toImageSync(pixelRatio: ratio);
    setState(() => _held = true);
    return EclipseMark.face(look, widget.radius * ratio, sun: widget.sun);
  }

  void _release() {
    _look?.dispose();
    _look = null;
    if (mounted && _held) setState(() => _held = false);
  }

  @override
  Widget build(BuildContext context) => TickerMode(
    enabled: !_held,
    child: RepaintBoundary(key: _box, child: widget.child),
  );
}

/// See [LaunchCover.lifting].
class Lifting extends ChangeNotifier {
  void tell() => notifyListeners();
}

class _LaunchCoverState extends State<LaunchCover>
    with TickerProviderStateMixin {
  late final bool _up = LaunchCover._up;
  var _gone = !LaunchCover._up;
  Timer? _longest;
  var _waited = Duration.zero;

  /// How long ago the eclipse started, in milliseconds; null while there's
  /// only the void to draw: the phone's own is still over it.
  final _ms = ValueNotifier<double?>(null);
  late final _ticker = createTicker(_tick);
  AppLifecycleListener? _life;
  QuietJob? _quiet;
  var _last = Duration.zero;

  /// Where the phone's is and since when, once told; the app's goes by the
  /// same clock from then on.
  PhoneEclipse? _phone;
  final _since = LaunchCover.watch();
  Timer? _untold;

  /// Taken from a picture of it, not from the one that lives.
  var _fromStill = false;

  /// Not lifted before all of it has arrived.
  var _waiting = false;

  void _tick(Duration elapsed) {
    final step = elapsed - _last;
    _last = elapsed;
    if (_phone != null) {
      _ms.value = _now;
    } else {
      // Never by more than a frame's worth: a frame late under the work
      // doesn't show in so slow a move.
      _ms.value = _ms.value! + math.min(34, step.inMicroseconds / 1e3);
    }
    if (_waiting && _ms.value! >= EclipseMark.settled) {
      _waiting = false;
      _lift();
    }
  }

  double get _now => _phone!.ms + _since.elapsedMicroseconds / 1e3;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _start(double ms) {
    _ms.value = _still ? math.max(ms, EclipseMark.settled) : ms;
    if (!_still && !_ticker.isActive) _ticker.start();
  }

  /// The phone says how its launch screen is: with none, the eclipse arrives
  /// here.
  void _shown(PhoneEclipse? phone) {
    if (!mounted || _gone || _out.isAnimating) return;
    _untold?.cancel();
    if (phone == null) {
      if (_ms.value == null) _start(0);
      return;
    }
    FrameLog.mark(
      'eclipse del teléfono: ${phone.ms.round()} ms, '
      '${phone.width.round()} px en ${phone.center.dx.round()},'
      '${phone.center.dy.round()}',
    );
    _phone = phone;
    _since.start();
    // The phone's is the one seen: what this one had begun to draw rests
    // under it, and leaves the time to what the app is getting ready.
    if (!_leaving) {
      _ticker.stop();
      _ms.value = null;
    }
    if (_waiting && !_ticker.isActive) _lift();
  }

  late final _out = AnimationController(
    vsync: this,
    duration: LaunchCover._fade,
  );

  @override
  void initState() {
    super.initState();
    if (!_up) return;
    FrameLog.mark('cubierta arriba');
    _life = AppLifecycleListener(onHide: LaunchCover._becalm);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _longest = Timer(LaunchCover.longest, _goNow);
      if (PhoneLaunch.stays) {
        _untold = Timer(LaunchCover._told, () => _shown(null));
      }
      _next();
    });
    if (PhoneLaunch.stays) PhoneLaunch.onShown(_shown);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // With no launch screen of the phone's that lives, this one goes on from
    // the picture of it, all in its place.
    if (_up && !PhoneLaunch.stays && _ms.value == null) {
      _fromStill = true;
      _start(EclipseMark.settled);
    }
  }

  /// Only the phone's eclipse is seen, which goes on by itself however late
  /// the app's frames are.
  bool get _unseen => PhoneLaunch.stays && _ms.value == null;

  /// The next job, on a frame of its own, or with the others of its ten
  /// while the app isn't seen; once none are left, two quiet frames for the
  /// last of them to be drawn, and the pictures on screen decoded, then it
  /// lifts.
  void _next() {
    if (!mounted || _out.isAnimating || _gone) return;
    final jobs = LaunchCover._jobs;
    if (jobs.isNotEmpty) {
      final ten = jobs.firstKey()! ~/ 10;
      final together = _unseen && ten < LaunchCover._alone ~/ 10;
      do {
        final order = jobs.firstKey()!;
        final list = jobs[order]!;
        final job = list.removeAt(0);
        if (list.isEmpty) jobs.remove(order);
        job();
        FrameLog.mark('hecho bajo la cubierta: $order');
      } while (together && jobs.isNotEmpty && jobs.firstKey()! ~/ 10 == ten);
      _afterFrame(_next);
      return;
    }
    _afterFrame(() => _afterFrame(_waitPictures));
  }

  void _waitPictures() {
    if (!mounted || _out.isAnimating || _gone) return;
    if (_waited < LaunchCover.pictures && NetImage.awaited) {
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

  /// All is ready: it opens, once the eclipse has arrived.
  void _lift() {
    if (!mounted || _out.isAnimating || _gone || _leaving) return;
    final ms = _phone != null ? _now : _ms.value;
    if (ms == null || ms < EclipseMark.settled) {
      _waiting = true;
      // The phone's is the one seen: this one only keeps the time.
      if (ms != null && !_ticker.isActive) {
        Timer(Duration(milliseconds: (EclipseMark.settled - ms).ceil()), _lift);
      }
      return;
    }
    _goNow();
  }

  /// The phone's launch screen goes, with the app's already drawn under it
  /// at the same moment, and then this one opens.
  void _goNow() {
    if (!mounted || _out.isAnimating || _gone || _leaving) return;
    _leaving = true;
    _longest?.cancel();
    _untold?.cancel();
    if (!PhoneLaunch.stays) {
      _afterFrame(() {
        _take();
        _open();
      });
      return;
    }
    if (_phone != null) {
      _start(_now);
    } else if (_ms.value == null) {
      _start(EclipseMark.settled);
    }
    _afterFrame(
      () => _afterFrame(() {
        // Under the phone's still, where its cost isn't seen.
        _take();
        FrameLog.mark('la pantalla del teléfono se va');
        PhoneLaunch.letGo().then((_) => _open());
      }),
    );
  }

  var _leaving = false;

  /// The body on Inicio it's going to turn into, and its picture.
  _LaunchLandingState? _body;
  Paint? _face;

  void _take() {
    if (!mounted || _still || _out.isAnimating || _gone) return;
    final body = LaunchLanding._inSight(MediaQuery.sizeOf(context));
    _face = body?._hold();
    if (_face != null) _body = body;
  }

  void _letGoOfBody() {
    _body?._release();
    _body = null;
    _face = null;
  }

  /// Opens; what's still waiting is done as before, apart.
  void _open() {
    if (!mounted || _out.isAnimating || _gone) return;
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
    final size = MediaQuery.sizeOf(context);
    final body = _body, face = _face;
    final at = body != null && body.mounted ? body._at(size) : null;
    if (at != null) {
      _into = (
        center: at - _middle(size),
        radius: body!.widget.radius,
        sun: body.widget.sun,
        face: face!,
      );
      _out.duration = LaunchCover._land;
    } else {
      _letGoOfBody();
    }
    // What an answer would build waits for it to be over.
    BigMoves.start(this);
    // Touches go through to Inicio as soon as it starts to fade.
    setState(() {});
    _out.forward().whenComplete(() {
      if (!mounted) return;
      _ticker.stop();
      setState(() => _gone = true);
      _into = null;
      _letGoOfBody();
      BigMoves.end(this);
      LaunchCover._open();
      _quiet = QuietJob(LaunchCover._rest, LaunchCover._becalm);
      FrameLog.mark('cubierta fuera');
    });
  }

  /// What it turns into as it opens; null when it only fades.
  EclipseLanding? _into;

  /// The middle of the eclipse: where the phone has its own, or the middle
  /// of the screen.
  Offset _middle(Size size) {
    final phone = _phone;
    if (phone == null) return size.center(Offset.zero);
    return phone.center / MediaQuery.devicePixelRatioOf(context);
  }

  /// How large the phone draws it, next to its [EclipseMark.box]. Its
  /// picture is the box, or, on most, the two thirds of it that no mask can
  /// cut: the one that comes nearer is it.
  double get _scale {
    final phone = _phone;
    if (phone == null || phone.width <= 0) return 1;
    final box =
        phone.width / MediaQuery.devicePixelRatioOf(context) / EclipseMark.box;
    final k = (box - 1).abs() < (box * 1.5 - 1).abs() ? box : box * 1.5;
    return k > 0.7 && k < 1.4 ? k : 1;
  }

  @override
  void dispose() {
    _longest?.cancel();
    _untold?.cancel();
    _life?.dispose();
    _quiet?.cancel();
    BigMoves.end(this);
    if (_up) LaunchCover._becalm();
    _ticker.dispose();
    _ms.dispose();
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
              child: Builder(
                builder: (context) => CustomPaint(
                  painter: _CoverPainter(
                    ms: _ms,
                    out: _out,
                    into: _into,
                    middle: _middle(MediaQuery.sizeOf(context)),
                    scale: _scale,
                    fromStill: _fromStill,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The void and the eclipse in its middle, drawn straight (no layer to fade
/// through). On the way out the eclipse turns into the body on Inicio as the
/// void clears; with none in sight it goes lighter and a touch larger, its
/// light spreading, as if the app came up through it.
class _CoverPainter extends CustomPainter {
  _CoverPainter({
    required this.ms,
    required this.out,
    required this.into,
    required this.middle,
    required this.scale,
    required this.fromStill,
  }) : super(repaint: Listenable.merge([ms, out]));

  final ValueListenable<double?> ms;
  final Animation<double> out;
  final EclipseLanding? into;
  final Offset middle;
  final double scale;
  final bool fromStill;

  /// Once the body is in its place, whole.
  static const _clears = Interval(0.58, 0.94, curve: Curves.easeInOut);

  @override
  void paint(Canvas canvas, Size size) {
    final o = into == null
        ? Curves.easeOutCubic.transform(out.value)
        : out.value;
    final clear = into == null ? o : _clears.transform(o);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LaunchCover.void_.withValues(alpha: 1 - clear),
    );
    final now = ms.value;
    if (now == null) return;
    final to = into;
    canvas
      ..save()
      ..translate(middle.dx, middle.dy)
      ..scale(scale);
    EclipseMark.draw(
      canvas,
      ms: now,
      gone: o,
      fromStill: fromStill,
      into: to == null
          ? null
          : (
              center: to.center / scale,
              radius: to.radius / scale,
              sun: to.sun,
              face: to.face,
            ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoverPainter old) =>
      old.ms != ms ||
      old.out != out ||
      old.into != into ||
      old.middle != middle ||
      old.scale != scale;
}
