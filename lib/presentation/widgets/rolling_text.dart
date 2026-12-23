import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import 'settled_fade.dart';

/// A count in words ("3 de 24 episodios") that rolls to its next one as a
/// counter's wheel: up when [value] grows, down when it goes back, the old
/// one leaving the other way. Not a jump from one to the next.
class RollingText extends StatefulWidget {
  const RollingText(this.text, {super.key, required this.value, this.style});

  final String text;

  /// What the text counts: which way it rolls.
  final num value;
  final TextStyle? style;

  @override
  State<RollingText> createState() => _RollingTextState();
}

/// Shown only past the middle of its way in (and so gone before the middle
/// of its way out).
const _alone = Interval(0.5, 1, curve: Curves.easeOut);

class _RollingTextState extends State<RollingText> {
  var _up = true;

  @override
  void didUpdateWidget(RollingText old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) _up = widget.value > old.value;
  }

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(widget.text);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: AppMotion.normal,
        switchInCurve: AppMotion.enter,
        // Run backward, the same curve mirrored: the old one leaves as
        // fast as the new one comes, so the two halves never meet.
        switchOutCurve: AppMotion.enter.flipped,
        // Both on one line, from its start, while they cross.
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...previous, ?current],
        ),
        transitionBuilder: (child, a) {
          // The new one comes from below as the count grows (from above
          // as it goes back); the old one leaves the other way.
          final coming = child.key == key;
          final from = (coming ? 1.0 : -1.0) * (_up ? 0.7 : -0.7);
          return SettledFade(
            // Each one seen alone: the old one gone before the new one
            // shows, not the two over each other.
            opacity: CurvedAnimation(parent: a, curve: _alone),
            child: SlideTransition(
              position: Tween(
                begin: Offset(0, from),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          );
        },
        child: Text(widget.text, key: key, style: widget.style),
      ),
    );
  }
}
