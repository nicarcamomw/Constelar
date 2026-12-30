import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/tokens.dart';
import '../widgets/whole_pixels.dart';

/// Android's back gesture with a look at where it goes: while the finger
/// drags in from the edge, the page follows it and what's under it shows,
/// before letting go. Let go short of it, the page comes back.
///
/// [builder] draws the page's usual coming and going, by the animation it's
/// given: the route's own, or one at rest while a finger holds the page.
class BackPreview extends StatefulWidget {
  /// A page over the whole screen: it shrinks into a card toward the far
  /// edge, as Android's own screens do.
  const BackPreview({
    super.key,
    required this.animation,
    required this.builder,
    required this.child,
  }) : whole = true;

  /// A page inside a tab, over the tab's own sky: it gives way to the one
  /// under it as the finger goes, the sky staying put.
  const BackPreview.within({
    super.key,
    required this.animation,
    required this.builder,
    required this.child,
  }) : whole = false;

  final bool whole;

  /// The route's own.
  final Animation<double> animation;
  final Widget Function(Animation<double> animation, Widget child) builder;
  final Widget child;

  /// What's open over a page without being a page (the arc of statuses):
  /// while one is, back is its own, and closes it.
  static int holds = 0;

  @override
  State<BackPreview> createState() => _BackPreviewState();
}

class _BackPreviewState extends State<BackPreview> with WidgetsBindingObserver {
  final _snapshot = SnapshotController();
  late final _card = _CardPainter(widget.animation);

  /// The page, while a finger (or its letting go) moves it.
  PageRoute<Object?>? _held;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _snapshot.dispose();
    _card.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _card.rim = AmbientPalette.of(context).rimBright;
  }

  /// This page, if it's the one back would leave: the one in sight, with
  /// nothing over it here or in the navigators around, in the tab picked
  /// (one left open in another tab is still the last of its own).
  PageRoute<Object?>? _mine() {
    if (!mounted || BackPreview.holds > 0) return null;
    final route = ModalRoute.of(context);
    if (route is! PageRoute<Object?>) return null;
    if (!route.isCurrent || !route.popGestureEnabled) return null;
    if (!TickerMode.getValuesNotifier(context).value.enabled) return null;
    for (
      var around = ModalRoute.of(route.navigator!.context);
      around != null;
      around = ModalRoute.of(around.navigator!.context)
    ) {
      if (!around.isCurrent) return null;
    }
    return route;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent event) {
    // The three buttons have no gesture to follow; and with the phone's
    // animations off, the page just goes.
    if (event.isButtonEvent || MediaQuery.disableAnimationsOf(context)) {
      return false;
    }
    final route = _mine();
    if (route == null) return false;
    _card.take(event, MediaQuery.sizeOf(context));
    _snapshot.allowSnapshotting = widget.whole;
    setState(() => _held = route);
    route.handleStartBackGesture(progress: 1 - event.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent event) {
    _card.follow(event);
    _held?.handleUpdateBackGestureProgress(progress: 1 - event.progress);
  }

  @override
  void handleCancelBackGesture() {
    final route = _held;
    if (route == null) return;
    _whenStill(route, () {
      if (!mounted) return;
      _snapshot.allowSnapshotting = false;
      _card.drop();
      setState(() => _held = null);
    });
    route.handleCancelBackGesture();
  }

  @override
  void handleCommitBackGesture() {
    final route = _held;
    if (route == null) return;
    if (widget.whole) {
      // From where the finger left it, it goes in its own time.
      _card.letGo();
      return route.handleCommitBackGesture();
    }
    // It goes on from where the finger left it, without starting over: the
    // page under it is already half here.
    final navigator = route.navigator!;
    _whenStill(route, navigator.didStopUserGesture);
    navigator.pop();
  }

  /// Runs [then] once the page's animation has ended (now, if it has).
  void _whenStill(PageRoute<Object?> route, VoidCallback then) {
    final animation = route.animation!;
    var done = false;
    late final AnimationStatusListener listener;
    listener = (status) {
      if (done || status.isAnimating) return;
      done = true;
      animation.removeStatusListener(listener);
      then();
    };
    animation.addStatusListener(listener);
    // Already there: nothing will tell.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!animation.status.isAnimating) listener(animation.status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final held = _held != null;
    final page = widget.builder(
      held ? kAlwaysCompleteAnimation : widget.animation,
      widget.child,
    );
    if (!widget.whole) {
      return FadeTransition(
        opacity: held
            ? _giving.animate(widget.animation)
            : kAlwaysCompleteAnimation,
        // Along with the finger, the way it would go by itself.
        child: WholePixelSlide(
          position: held
              ? _following.animate(widget.animation)
              : const AlwaysStoppedAnimation(Offset.zero),
          child: page,
        ),
      );
    }
    // Drawn once as a picture, then only that picture moves: a page scaled
    // live would have every letter on it made again on each frame.
    return SnapshotWidget(
      controller: _snapshot,
      painter: _card,
      mode: SnapshotMode.permissive,
      child: page,
    );
  }

  /// All but gone when the page under it starts showing (see
  /// TabPageMotion.goes): never a sky with neither under the finger.
  static final _giving = CurveTween(curve: const Interval(0.3, 0.95));
  static final _following = Tween(
    begin: const Offset(0.16, 0),
    end: Offset.zero,
  );
}

/// The page held by the finger, as a card over the one it goes back to.
class _CardPainter extends SnapshotPainter {
  _CardPainter(this._animation) {
    _animation.addListener(_moved);
  }

  final Animation<double> _animation;

  /// A finger has it: only then does it follow the animation (the page's
  /// usual coming and going is drawn by its own transition).
  bool _taken = false;

  void _moved() {
    if (_taken) notifyListeners();
  }

  Color rim = AppGlass.rimBright;

  /// As small as it gets under the finger, and how much more as it goes.
  static const _shrink = 0.1;
  static const _leaving = 0.05;
  static const _radius = 28.0;

  Size _screen = Size.zero;
  double _fromY = 0;
  double _dy = 0;
  double _side = 1;
  double _progress = 0;
  bool _gone = false;

  void take(PredictiveBackEvent event, Size screen) {
    _screen = screen;
    _side = event.swipeEdge == SwipeEdge.right ? -1 : 1;
    _fromY = event.touchOffset?.dy ?? 0;
    _dy = 0;
    _progress = 0;
    _gone = false;
    _taken = true;
  }

  void drop() {
    _taken = false;
    notifyListeners();
  }

  void follow(PredictiveBackEvent event) {
    _dy = (event.touchOffset?.dy ?? _fromY) - _fromY;
    _progress = event.progress;
  }

  void letGo() => _gone = true;

  /// How far the finger has it, 0 to 1: most of it early, as Android's.
  double get _held =>
      Curves.easeOutCubic.transform(_gone ? _progress : 1 - _animation.value);

  /// How far it has gone since it was let go.
  double get _going => _gone ? 1 - _animation.value : 0;

  double get _scale =>
      1 - _shrink * _held - _leaving * Curves.easeOut.transform(_going);

  double get _opacity => 1 - const Interval(0, 0.7).transform(_going);

  Offset get _shift {
    final h = _held;
    final x = math.max(0.0, _screen.width / 20 - 8);
    final y = math.max(0.0, _screen.height / 20 - 8);
    final pull = _screen.height == 0 ? 0.0 : _dy / _screen.height;
    return Offset(_side * x * h, y * h * pull.clamp(-1.0, 1.0));
  }

  RRect _cardIn(Rect box) => RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: box.center + _shift,
      width: box.width * _scale,
      height: box.height * _scale,
    ),
    Radius.circular(_radius * math.min(1, _held * 3)),
  );

  void _shade(Canvas canvas, Rect box) => canvas.drawRect(
    box,
    Paint()..color = Color.fromRGBO(0, 0, 0, 0.4 * _opacity),
  );

  void _edge(Canvas canvas, RRect card) => canvas.drawRRect(
    card.deflate(0.5),
    Paint()
      ..style = PaintingStyle.stroke
      ..color = rim.withValues(
        alpha: rim.a * _opacity * math.min(1, _held * 3),
      ),
  );

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final box = offset & size;
    final card = _cardIn(box);
    final canvas = context.canvas;
    _shade(canvas, box);
    canvas
      ..save()
      ..clipRRect(card)
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        card.outerRect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, _opacity),
      )
      ..restore();
    _edge(canvas, card);
  }

  /// Not held: the page as it is. Held, but with something on it that can't
  /// be drawn as a picture (a trailer playing): it moves as it is.
  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) {
    if (!_taken) return painter(context, offset);
    final box = offset & size;
    final card = _cardIn(box);
    _shade(context.canvas, box);
    final grown = Matrix4.identity()
      ..translateByDouble(card.left, card.top, 0, 1)
      ..scaleByDouble(_scale, _scale, 1, 1)
      ..translateByDouble(-offset.dx, -offset.dy, 0, 1);
    context.pushClipRRect(
      true,
      Offset.zero,
      box,
      card,
      (context, _) => context.pushOpacity(
        Offset.zero,
        (_opacity * 255).round(),
        (context, _) => context.pushTransform(
          true,
          Offset.zero,
          grown,
          (context, _) => painter(context, offset),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _animation.removeListener(_moved);
    super.dispose();
  }

  @override
  bool shouldRepaint(_CardPainter old) => old != this;
}
