import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/back_preview.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import 'shelves.dart';

/// One way out of the arc: a status, or "Más".
class ArcOption {
  const ArcOption({
    required this.icon,
    required this.color,
    required this.label,
    this.current = false,
    this.flies = true,
  });

  final IconData icon;
  final Color color;
  final String label;

  /// Where the cover already is: touching it only closes the arc.
  final bool current;

  /// Choosing it sends the cover flying to its new shelf. One that opens
  /// something else instead ("Más") doesn't.
  final bool flies;
}

/// The finger that opened the arc, still down: where it goes and where it
/// lets go. The cover's long press drives it.
class ArcFinger {
  ArcFinger(this._from);

  /// Where it was held.
  final Offset _from;

  /// Where it goes, once it slides: a status that opens right under a finger
  /// that never moved isn't one it chose.
  final _at = ValueNotifier<Offset?>(null);
  void Function(Offset at)? _onUp;

  void move(Offset global) {
    if (_at.value != null || (global - _from).distance > kTouchSlop) {
      _at.value = global;
    }
  }

  void up(Offset global) => _onUp?.call(global);
}

/// The page [cover] is on. The cover may be gone by the time a status is
/// picked (another phone moved it meanwhile); what's said then is said
/// from here.
BuildContext pageOf(BuildContext cover) =>
    Scaffold.maybeOf(cover)?.context ?? cover;

/// Held on a cover in the library: it lifts, and the statuses open in an
/// arc around it. Slide to one and let go (or let go, then touch one):
/// the cover flies to that status's shelf, where [flyTo] says it is (or
/// melts into the status, if its shelf isn't in sight). [onPick] gets the
/// option chosen, as the flight starts.
Future<void> showStatusArc(
  BuildContext context, {
  required Rect from,
  required Widget cover,
  required List<ArcOption> options,
  required ValueChanged<int> onPick,
  required ArcFinger finger,
  required Color accent,
  String? hint,
  Rect? Function(int option)? flyTo,
}) {
  HapticFeedback.mediumImpact();
  // An overlay, not a route: pushing a route would cancel the finger
  // still down, and the slide to a status is the whole point.
  final overlay = Overlay.of(context, rootOverlay: true);
  final done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Material(
      // For its words' style; nothing painted.
      type: MaterialType.transparency,
      child: _StatusArc(
        from: from,
        cover: cover,
        options: options,
        onPick: onPick,
        finger: finger,
        accent: accent,
        hint: hint,
        flyTo: flyTo,
        onDone: () {
          entry.remove();
          entry.dispose();
          done.complete();
        },
      ),
    ),
  );
  overlay.insert(entry);
  return done.future;
}

class _StatusArc extends StatefulWidget {
  const _StatusArc({
    required this.from,
    required this.cover,
    required this.options,
    required this.onPick,
    required this.finger,
    required this.accent,
    required this.onDone,
    this.hint,
    this.flyTo,
  });

  /// Takes the arc off the screen.
  final VoidCallback onDone;
  final Rect from;
  final Widget cover;
  final List<ArcOption> options;
  final ValueChanged<int> onPick;
  final ArcFinger finger;
  final Color accent;
  final String? hint;
  final Rect? Function(int option)? flyTo;

  @override
  State<_StatusArc> createState() => _StatusArcState();
}

class _StatusArcState extends State<_StatusArc> with TickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: AppMotion.fast,
  );
  late final _fly = AnimationController(vsync: this, duration: shelfFlight);

  int? _hover;
  int? _picked;
  Rect? _target;
  var _closing = false;
  List<Offset> _spots = const [];

  /// The half moon the statuses sit on, drawn faintly under them.
  ({Offset center, double radius, double start, double sweep})? _moon;

  static const _button = 54.0;
  static const _reach = 40.0;

  @override
  void initState() {
    super.initState();
    widget.finger._at.addListener(_moved);
    widget.finger._onUp = _up;
    // Back is its own while it's open: the page under it stays.
    BackPreview.holds++;
    _open.forward();
  }

  @override
  void dispose() {
    widget.finger._at.removeListener(_moved);
    widget.finger._onUp = null;
    BackPreview.holds--;
    _open.dispose();
    _fly.dispose();
    super.dispose();
  }

  int? _under(Offset at) {
    int? best;
    var near = _reach;
    for (var i = 0; i < _spots.length; i++) {
      final d = (_spots[i] - at).distance;
      if (d < near) {
        near = d;
        best = i;
      }
    }
    return best;
  }

  void _moved() {
    if (_picked != null || _closing) return;
    final at = widget.finger._at.value;
    final next = at == null ? null : _under(at);
    if (next != _hover) {
      if (next != null) HapticFeedback.selectionClick();
      setState(() => _hover = next);
    }
  }

  /// Let go over a status: that one. Anywhere else, the arc stays open to
  /// be touched.
  void _up(Offset at) {
    if (_picked != null || _closing) return;
    final i = widget.finger._at.value == null ? null : _under(at);
    if (i != null) {
      _pick(i);
    } else if (_hover != null) {
      setState(() => _hover = null);
    }
  }

  Future<void> _pick(int i) async {
    if (_picked != null || _closing) return;
    final option = widget.options[i];
    if (option.current) return _close();
    if (!option.flies) {
      await _close();
      widget.onPick(i);
      return;
    }
    HapticFeedback.mediumImpact();
    final target = widget.flyTo?.call(i);
    setState(() {
      _picked = i;
      _hover = i;
      _target = target == null ? null : _onScreen(target);
    });
    widget.onPick(i);
    if (MediaQuery.disableAnimationsOf(context)) {
      _fly.value = 1;
    } else {
      await _fly.forward();
    }
    if (mounted) widget.onDone();
  }

  /// A shelf above or below the screen: the cover flies to that edge.
  Rect _onScreen(Rect r) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final top = pad.top + 8, bottom = size.height - pad.bottom - r.height * 0.4;
    return r.shift(
      Offset(0, (r.top.clamp(top - r.height * 0.6, bottom)) - r.top),
    );
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _open.reverse();
    if (mounted) widget.onDone();
  }

  /// The statuses around the lifted cover as a half moon, opening toward
  /// the room the screen has: a cover on the left opens it to the right,
  /// one in the middle upward (downward if it's too near the top), one on
  /// the right to the left. Turned a little if an end would leave the
  /// screen; apart enough for their names.
  List<Offset> _layout(Size screen, EdgeInsets pad, Rect cover) {
    final n = widget.options.length;
    final c = cover.center;
    const gap = 78.0;
    // A half moon: a full half turn for three or more, less for fewer.
    final sweep = n <= 1
        ? 0.0
        : n == 2
        ? math.pi * 0.5
        : math.pi;
    final step = n == 1 ? 0.0 : sweep / (n - 1);
    final reach = math.max(
      n <= 1 ? 0.0 : gap / (2 * math.sin(step / 2)),
      cover.longestSide / 2 * 1.04 + _button / 2 + 8,
    );
    final safe = Rect.fromLTRB(
      _button / 2 + 10,
      pad.top + _button / 2 + 44,
      screen.width - _button / 2 - 10,
      screen.height - pad.bottom - _button / 2 - 30,
    );
    List<Offset> around(double mid) => [
      for (var i = 0; i < n; i++)
        c +
            Offset.fromDirection(
              n == 1 ? mid : mid - sweep / 2 + step * i,
              reach,
            ),
    ];
    double out(List<Offset> spots) {
      var o = 0.0;
      for (final s in spots) {
        o += math.max(0, safe.left - s.dx) + math.max(0, s.dx - safe.right);
        o += math.max(0, safe.top - s.dy) + math.max(0, s.dy - safe.bottom);
      }
      return o;
    }

    final third = screen.width / 3;
    final List<double> faces = c.dx < third
        ? const [0]
        : c.dx > third * 2
        ? const [math.pi]
        : const [-math.pi / 2, math.pi / 2];
    var best = <Offset>[];
    var bestMid = faces.first;
    var cost = double.infinity;
    for (final (f, face) in faces.indexed) {
      // Its own way first; turned by twelfths only as far as needed.
      for (var k = -3; k <= 3; k++) {
        final mid = face + k * math.pi / 12;
        final spots = around(mid);
        final c = out(spots) * 10 + k.abs() * 30 + f * 400;
        if (c < cost) {
          cost = c;
          best = spots;
          bestMid = mid;
        }
      }
    }
    _moon = (
      center: c,
      radius: reach,
      start: bestMid - sweep / 2,
      sweep: sweep,
    );
    // Top to bottom down the side, left to right across the top: in the
    // order the arc is drawn, as the names read.
    final sideways = faces.length == 1;
    best.sort((a, b) => sideways ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx));
    return [
      for (final s in best)
        Offset(
          s.dx.clamp(safe.left, safe.right),
          s.dy.clamp(safe.top, safe.bottom),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final from = widget.from;
    final lifted = Rect.fromCenter(
      center: from.center,
      width: from.width * 1.08,
      height: from.height * 1.08,
    );
    _spots = _layout(size, pad, from);
    final arc = AnimatedBuilder(
      animation: Listenable.merge([_open, _fly]),
      builder: (context, _) {
        final open = AppMotion.enter.transform(_open.value);
        final fly = _fly.value;
        final picked = _picked;
        // The cover: lifted, then off to its shelf (or into its status).
        Rect cover;
        var coverFade = 1.0;
        if (picked == null) {
          cover = Rect.lerp(from, lifted, open)!;
        } else {
          final t = Curves.easeInOutCubic.transform(fly);
          final to =
              _target ??
              Rect.fromCenter(center: _spots[picked], width: 8, height: 12);
          final mid = Offset(
            lerpDouble(lifted.center.dx, to.center.dx, 0.5)!,
            math.min(lifted.center.dy, to.center.dy) - 60,
          );
          // Along a curve, not a straight line: thrown, not slid.
          final p = _bezier(lifted.center, mid, to.center, t);
          cover = Rect.fromCenter(
            center: p,
            width: lerpDouble(lifted.width, to.width, t)!,
            height: lerpDouble(lifted.height, to.height, t)!,
          );
          coverFade = _target != null
              ? 1 - ((fly - 0.8) / 0.2).clamp(0.0, 1.0)
              : 1 - ((fly - 0.5) / 0.5).clamp(0.0, 1.0);
        }
        final dim = (picked == null ? open : 1 - fly) * 0.6;
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: MaterialLocalizations.of(context)
                    .modalBarrierDismissLabel,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                  child: ColoredBox(color: Colors.black.withValues(alpha: dim)),
                ),
              ),
            ),
            if (widget.hint != null && picked == null)
              Positioned(
                left: AppSpacing.page,
                right: AppSpacing.page,
                top: pad.top + AppSpacing.xs,
                child: Opacity(
                  opacity: open,
                  // On a plate of its own: the page's name is under it.
                  child: Center(
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: AmbientPalette.of(context).background,
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: widget.accent.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          widget.hint!,
                          textAlign: TextAlign.center,
                          style: AppFonts.ui(
                            size: AppFontSize.caption + 1,
                            color: AppColors.luna,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fromRect(
              rect: cover,
              child: IgnorePointer(
                child: Opacity(
                  opacity: coverFade,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(cover.width * 0.08),
                      boxShadow: [
                        BoxShadow(
                          color: widget.accent.withValues(
                            alpha: 0.4 * (picked == null ? open : 1 - fly),
                          ),
                          blurRadius: 28,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: FittedBox(
                      fit: BoxFit.fill,
                      child: SizedBox.fromSize(
                        size: from.size,
                        child: widget.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_moon case final moon? when moon.sweep > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _Moon(
                      moon: moon,
                      color: widget.accent,
                      // Drawn out along with the statuses; gone as one is
                      // picked.
                      t: picked == null ? open : 1 - (fly * 3).clamp(0, 1),
                    ),
                  ),
                ),
              ),
            for (var i = 0; i < widget.options.length; i++)
              _place(i, from.center, open, fly),
          ],
        );
      },
    );
    // Back closes it, as it would a sheet.
    return Router.maybeOf(context)?.backButtonDispatcher == null
        ? arc
        : BackButtonListener(
            onBackButtonPressed: () async {
              if (_picked == null) _close();
              return true;
            },
            child: arc,
          );
  }

  static Offset _bezier(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return a * (u * u) + b * (2 * u * t) + c * (t * t);
  }

  Widget _place(int i, Offset center, double open, double fly) {
    final option = widget.options[i];
    final n = widget.options.length;
    // Out from under the cover one after another, overshooting a little.
    final start = n == 1 ? 0.0 : 0.35 * i / (n - 1);
    final own = ((_open.value - start) / (1 - start)).clamp(0.0, 1.0);
    final out = Curves.easeOutBack.transform(own);
    final at = Offset.lerp(center, _spots[i], out)!;
    final picked = _picked == i;
    final hover = _hover == i;
    var fade = _open.status == AnimationStatus.reverse ? open : own;
    if (_picked != null) fade = picked ? 1 - fly : 1 - (fly * 3).clamp(0, 1);
    final scale = picked
        ? 1.25 + 0.2 * math.sin(fly * math.pi)
        : hover
        ? 1.18
        : 1.0;
    return Positioned(
      left: at.dx - 50,
      top: at.dy - _button / 2,
      width: 100,
      child: Opacity(
        opacity: fade.clamp(0.0, 1.0),
        child: Semantics(
          button: true,
          selected: option.current,
          label: option.label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _pick(i),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: scale,
                  duration: AppMotion.micro,
                  child: _Bubble(option: option, lit: hover || picked),
                ),
                const SizedBox(height: 5),
                Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style:
                      AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: FontWeight.w600,
                        color: hover || picked ? option.color : AppColors.luna,
                      ).copyWith(
                        shadows: const [
                          Shadow(color: Colors.black, blurRadius: 6),
                        ],
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The half moon under the statuses: a thin crescent of the ambiente's
/// light, drawn out from its middle as they open.
class _Moon extends CustomPainter {
  _Moon({required this.moon, required this.color, required this.t});

  final ({Offset center, double radius, double start, double sweep}) moon;
  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final grow = moon.sweep * t;
    final rect = Rect.fromCircle(center: moon.center, radius: moon.radius);
    final from = moon.start + (moon.sweep - grow) / 2;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10
      ..color = color.withValues(alpha: 0.16 * t)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6
      ..color = color.withValues(alpha: 0.55 * t);
    canvas
      ..drawArc(rect, from, grow, false, glow)
      ..drawArc(rect, from, grow, false, line);
  }

  @override
  bool shouldRepaint(_Moon old) =>
      old.t != t || old.moon != moon || old.color != color;
}

/// A status as a disc of night glass, its icon in its color; lit while the
/// finger is over it. The one the cover already has wears a small check.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.option, required this.lit});
  final ArcOption option;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final color = option.color;
    return SizedBox.square(
      dimension: _StatusArcState._button,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    color.withValues(alpha: lit ? 0.45 : 0.22),
                    AppColors.vacio.withValues(alpha: 0.9),
                  ],
                ),
                border: Border.all(
                  color: color.withValues(alpha: lit ? 1 : 0.7),
                  width: option.current ? 2 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: lit ? 0.55 : 0.18),
                    blurRadius: lit ? 22 : 10,
                  ),
                ],
              ),
              child: Icon(option.icon, size: 24, color: color),
            ),
          ),
          if (option.current)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: AppColors.vacio, width: 2),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 11,
                  color: AppColors.vacio,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A cover that opens the status arc when held: its long press carries the
/// finger on to the arc, so one slide and release picks.
class ArcHold extends StatefulWidget {
  const ArcHold({
    super.key,
    required this.onOpen,
    required this.aspect,
    required this.child,
    this.cover,
  });

  /// The key of the cover inside [child], where it isn't the top of it (a
  /// wide card with its poster in a corner).
  final GlobalKey? cover;

  /// The cover's shape, width over height: it's the top of the child.
  final double aspect;

  /// Opens the arc from where the cover is ([from], on the screen), with
  /// the finger still down.
  final void Function(Rect from, ArcFinger finger) onOpen;
  final Widget child;

  @override
  State<ArcHold> createState() => _ArcHoldState();
}

class _ArcHoldState extends State<ArcHold> {
  final _cover = GlobalKey();
  ArcFinger? _finger;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPressStart: (d) {
      final box =
          (widget.cover ?? _cover).currentContext?.findRenderObject()
              as RenderBox?;
      if (box == null || !box.attached) return;
      final w = box.size.width;
      final from = box.localToGlobal(Offset.zero) & Size(w, w / widget.aspect);
      final finger = _finger = ArcFinger(d.globalPosition);
      widget.onOpen(from, finger);
    },
    onLongPressMoveUpdate: (d) => _finger?.move(d.globalPosition),
    onLongPressEnd: (d) {
      _finger?.up(d.globalPosition);
      _finger = null;
    },
    onLongPressCancel: () => _finger = null,
    child: KeyedSubtree(key: _cover, child: widget.child),
  );
}
