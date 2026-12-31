import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/ambiente/ambiente.dart';
import '../../state/ambiente_providers.dart';

/// The light one world's Explorar gives the sky: its color, and how far up
/// the page is.
class HeroLight {
  final color = ValueNotifier(const Color(0x00000000));
  final scroll = ValueNotifier(0.0);
}

/// Each world's, one while the app runs: Explorar lights it ([HeroSky]), and
/// it's drawn behind the tabs ([HeroLightLayer]).
final heroLightProvider = Provider.family<HeroLight, Ambiente>(
  (_, _) => HeroLight(),
);

/// Explorar's page with the sky behind it taking the color of the large
/// card in front ([HeroTones]): it turns with them as they slide, and goes
/// out as they leave by the top.
///
/// The light isn't the page's: drawn in it, it slid away with it to another
/// tab, and its edge was seen crossing the screen.
class HeroSky extends ConsumerStatefulWidget {
  const HeroSky({super.key, required this.world, required this.child});

  final Ambiente world;
  final Widget child;

  static HeroSkyState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_HeroSkyScope>()?.sky;

  @override
  ConsumerState<HeroSky> createState() => HeroSkyState();
}

class HeroSkyState extends ConsumerState<HeroSky>
    with SingleTickerProviderStateMixin {
  static const _none = Color(0x00000000);

  /// How long it takes to cover most of the way to another color.
  static const _ease = 160.0;

  late final Ticker _ticker;
  late final HeroLight _light;
  ValueNotifier<Color> get _shown => _light.color;
  ValueNotifier<double> get _scroll => _light.scroll;
  Color _target = _none;
  Object? _owner;
  var _last = Duration.zero;
  var _still = false;

  @override
  void initState() {
    super.initState();
    // Now, not at its first color: that can come from cards let go as all of
    // this goes, too late to ask for one.
    _ticker = createTicker(_tick);
    _light = ref.read(heroLightProvider(widget.world));
  }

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _HeroSkyScope(
    sky: this,
    child: NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _moved(n.metrics, n.depth),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) => _moved(n.metrics, n.depth),
        child: widget.child,
      ),
    ),
  );
}

class _HeroSkyScope extends InheritedWidget {
  const _HeroSkyScope({required this.sky, required super.child});
  final HeroSkyState sky;

  @override
  bool updateShouldNotify(_HeroSkyScope old) => old.sky != sky;
}

/// Explorar's light, still behind the tabs as they slide: it comes in with
/// the page, growing down from the top, and goes out as it leaves.
///
/// One rectangle, drawn again only when the color, the page or the tabs
/// move; nothing at all while Explorar is out of sight.
class HeroLightLayer extends ConsumerWidget {
  const HeroLightLayer({super.key, required this.at, required this.tab});

  /// Where the tabs are ([TabCarousel.at]), and which one is Explorar.
  final ValueNotifier<double> at;
  final int tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _LightPainter(
          ref.watch(heroLightProvider(ref.watch(ambienteProvider))),
          at,
          tab,
        ),
      ),
    ),
  );
}

/// The light itself: strongest behind the cards, gone well before the foot.
class _LightPainter extends CustomPainter {
  _LightPainter(this.light, this.at, this.tab)
    : super(repaint: Listenable.merge([light.color, light.scroll, at]));

  final HeroLight light;
  final ValueNotifier<double> at;
  final int tab;

  /// How far up the page is with its large cards gone.
  static const _cards = 700.0;

  @override
  void paint(Canvas canvas, Size size) {
    final c = light.color.value;
    // How much of Explorar is in sight.
    final near = (1 - (at.value - tab).abs()).clamp(0.0, 1.0);
    // It goes out as its cards leave, and holds still meanwhile: going up at
    // a pace of its own, it slid behind the page.
    final cards = 1 - (light.scroll.value / _cards).clamp(0.0, 1.0);
    if (c.a == 0 || near == 0 || cards == 0) return;
    final seen = Curves.easeInOut.transform(near);
    final strong = c.a * seen * Curves.easeInOut.transform(cards);
    Color lit(double strength) => c.withValues(alpha: strong * strength);
    // Not as tall as the screen on a tall one: it's the cards' own.
    final height = math.min(size.height, 900.0) * (0.7 + 0.3 * seen);
    final area = Rect.fromLTWH(0, 0, size.width, height);
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lit(0.13), lit(0.3), lit(0.25), lit(0.08), lit(0)],
          stops: const [0, 0.34, 0.52, 0.78, 1],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_LightPainter old) =>
      old.light != light || old.at != at || old.tab != tab;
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
