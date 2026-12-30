import 'dart:math' as math;

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../even_row.dart';
import '../page_dots.dart';

/// What's under way, one card beside another: swiped from one to the next,
/// the following one peeking in at the edge. A single one is just its card,
/// from side to side.
///
/// As the order changes (one lit, one more episode) the card in sight stays
/// in sight, wherever it went.
class UnderWay extends StatefulWidget {
  const UnderWay({
    super.key,
    required this.ids,
    required this.cards,
    required this.accent,
    this.front,
    this.all,
  });

  /// Whose each of [cards] is.
  final List<String> ids;
  final List<Widget> cards;
  final Color accent;

  /// The one to bring into sight as it comes to be (the world just lit).
  final String? front;

  /// The way to all of them, when there are more than these.
  final Widget? all;

  @override
  State<UnderWay> createState() => _UnderWayState();
}

class _UnderWayState extends State<UnderWay> {
  static const _gap = AppSpacing.sm;

  /// How much narrower than the page a card is, for the next to peek in.
  static const _less = 24.0;

  final _scroll = ScrollController();
  final _at = ValueNotifier(0.0);

  /// From one card to the next, as last laid out.
  var _step = 1.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_tell);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _at.dispose();
    super.dispose();
  }

  /// The last one ends at the page's edge, a little before a whole step.
  void _tell() {
    final last = widget.cards.length - 1;
    final p = _scroll.position.pixels / _step;
    _at.value = p <= last - 1
        ? p
        : last - 1 + (p - last + 1) * _step / (_step - _less);
  }

  double _placeOf(int i, int count) =>
      math.max(0, i * _step - (i > 0 && i == count - 1 ? _less : 0));

  @override
  void didUpdateWidget(UnderWay old) {
    super.didUpdateWidget(old);
    if (!_scroll.hasClients || !_scroll.position.hasPixels) {
      _at.value = 0;
      return;
    }
    final position = _scroll.position;
    // Under a finger, it's the finger's.
    if (position.isScrollingNotifier.value) return;
    final was = _at.value.round().clamp(0, old.ids.length - 1);
    final front = widget.front;
    final to = widget.ids.indexOf(
      front != null && front != old.front ? front : old.ids[was],
    );
    final i = to >= 0 ? to : math.min(was, widget.ids.length - 1);
    if (i == was && widget.ids.length == old.ids.length) return;
    position.correctPixels(_placeOf(i, widget.ids.length));
    _at.value = i.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    if (cards.length == 1) return cards.single;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final width = c.maxWidth - _less;
            _step = width + _gap;
            final whole = c.maxWidth + AppSpacing.page * 2;
            // To both edges of the screen, past the page's margins.
            return OverflowBox(
              minWidth: whole,
              maxWidth: whole,
              fit: OverflowBoxFit.deferToChild,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: _CardByCard(_step),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: EvenRow(
                  gap: _gap,
                  itemWidth: width,
                  children: [
                    for (final (i, card) in cards.indexed)
                      RepaintBoundary(
                        key: ValueKey(widget.ids[i]),
                        child: card,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Spacer(),
            PageDots(count: cards.length, at: _at, accent: widget.accent),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: widget.all,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Comes to rest on a card, one at a time.
class _CardByCard extends ScrollPhysics {
  const _CardByCard(this.step, {super.parent});

  final double step;

  @override
  _CardByCard applyTo(ScrollPhysics? ancestor) =>
      _CardByCard(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Past an end: whatever the platform does there.
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final nudge = velocity.abs() < tolerance.velocity
        ? 0.0
        : 0.5 * velocity.sign;
    final target = ((position.pixels / step + nudge).roundToDouble() * step)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}
