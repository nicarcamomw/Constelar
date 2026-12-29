import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Explorar's page with the sky behind it taking the color of the large
/// card in front ([HeroTones]): it turns with them as they slide, and stays
/// behind as the page goes up.
class HeroSky extends StatefulWidget {
  const HeroSky({super.key, required this.child});

  final Widget child;

  static HeroSkyState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_HeroSkyScope>()?.sky;

  @override
  State<HeroSky> createState() => HeroSkyState();
}

class HeroSkyState extends State<HeroSky> with SingleTickerProviderStateMixin {
  static const _none = Color(0x00000000);

  /// How long it takes to cover most of the way to another color.
  static const _ease = 160.0;

  late final Ticker _ticker = createTicker(_tick);
  final _shown = ValueNotifier(_none);
  final _scroll = ValueNotifier(0.0);
  Color _target = _none;
  Object? _owner;
  var _last = Duration.zero;
  var _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// The color now, for tests.
  @visibleForTesting
  Color get target => _target;

  /// [owner]'s cards are the ones in front now.
  void take(Object owner) => _owner = owner;

  /// They're gone; if no others took their place, so is the color.
  void leave(Object owner) {
    if (_owner == owner) tint(owner, null);
  }

  /// The sky goes to [color] (none: its own).
  void tint(Object owner, Color? color) {
    if (_owner != owner || !mounted) return;
    // From or to nothing it's a color coming or going, not turning black.
    _target = color ?? _shown.value.withValues(alpha: 0);
    if (_shown.value.a == 0) _shown.value = _target.withValues(alpha: 0);
    if (_shown.value == _target) return;
    if (_still) {
      _shown.value = _target;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    final ms = (now - _last).inMicroseconds / 1000;
    _last = now;
    final next = Color.lerp(_shown.value, _target, 1 - math.exp(-ms / _ease))!;
    bool near(double a, double b) => (a - b).abs() < 0.004;
    final there =
        near(next.a, _target.a) &&
        near(next.r, _target.r) &&
        near(next.g, _target.g) &&
        near(next.b, _target.b);
    _shown.value = there ? _target : next;
    if (there) _ticker.stop();
  }

  bool _moved(ScrollMetrics metrics, int depth) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      _scroll.value = metrics.pixels;
    }
    return false;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shown.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _HeroSkyScope(
    sky: this,
    child: Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: ClipRect(
            child: ValueListenableBuilder(
              valueListenable: _scroll,
              // Farther than the page: it goes up slower.
              builder: (context, at, child) => Transform.translate(
                offset: Offset(0, -math.max(0, at) * 0.7),
                child: child,
              ),
              child: RepaintBoundary(
                child: CustomPaint(painter: _Light(_shown)),
              ),
            ),
          ),
        ),
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) => _moved(n.metrics, n.depth),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) => _moved(n.metrics, n.depth),
            child: widget.child,
          ),
        ),
      ],
    ),
  );
}

class _HeroSkyScope extends InheritedWidget {
  const _HeroSkyScope({required this.sky, required super.child});
  final HeroSkyState sky;

  @override
  bool updateShouldNotify(_HeroSkyScope old) => old.sky != sky;
}

/// The light itself: strongest behind the cards, gone well before the foot.
class _Light extends CustomPainter {
  _Light(this.color) : super(repaint: color);
  final ValueNotifier<Color> color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = color.value;
    if (c.a == 0) return;
    Color at(double strength) => c.withValues(alpha: c.a * strength);
    // Not as tall as the screen on a tall one: it's the cards' own.
    final area = Offset.zero & Size(size.width, math.min(size.height, 900));
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [at(0.13), at(0.3), at(0.25), at(0.08), at(0)],
          stops: const [0, 0.34, 0.52, 0.78, 1],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_Light old) => old.color != color;
}

/// The colors of the large cards, as each comes to be known, and where they
/// are: the sky behind takes the one in front, or what's between two.
class HeroTones {
  HeroTones(this._sky) {
    _sky?.take(this);
  }

  final HeroSkyState? _sky;
  final _tones = <int, ({Color? tone})>{};
  final _cards = <int, Object>{};
  var _at = 0.0;

  /// [card] is the one at [index] now: one leaving it says nothing more.
  void take(int index, Object card) => _cards[index] = card;

  void show(int index, Object card, Color? tone) {
    if (_cards[index] != card) return;
    _tones[index] = (tone: tone);
    _tell();
  }

  /// [card] is no longer at [index], unless another took its place.
  void drop(int index, Object card) {
    if (_cards[index] != card) return;
    _cards.remove(index);
    _tones.remove(index);
  }

  void move(double page) {
    _at = page;
    _tell();
  }

  void _tell() {
    final from = _tones[_at.floor()], to = _tones[_at.ceil()];
    // Not known yet: what there was stays till it is.
    final near = _at - _at.floor() < 0.5 ? from ?? to : to ?? from;
    if (near == null) return;
    final a = (from ?? near).tone, b = (to ?? near).tone;
    _sky?.tint(
      this,
      Color.lerp(
        a ?? b?.withValues(alpha: 0),
        b ?? a?.withValues(alpha: 0),
        _at - _at.floor(),
      ),
    );
  }

  void dispose() => _sky?.leave(this);
}

/// Where a large card is among the others.
class HeroSlot extends InheritedWidget {
  const HeroSlot({
    super.key,
    required this.index,
    required this.at,
    required this.tones,
    required super.child,
  });

  final int index;

  /// The page the cards are at, between two while they slide.
  final ValueNotifier<double> at;
  final HeroTones tones;

  static HeroSlot? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeroSlot>();

  @override
  bool updateShouldNotify(HeroSlot old) =>
      old.index != index || old.at != at || old.tones != tones;
}

/// Part of a large card that slides by [far] pixels of its own as the card
/// goes one place over: with the card (positive) it looks behind it,
/// against it, in front.
class HeroDrift extends StatelessWidget {
  const HeroDrift({super.key, required this.far, required this.child});

  final double far;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final slot = HeroSlot.maybeOf(context);
    if (slot == null || MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: slot.at,
      builder: (context, child) => Transform.translate(
        offset: Offset((slot.at.value - slot.index).clamp(-1.0, 1.0) * far, 0),
        child: child,
      ),
      child: child,
    );
  }
}
