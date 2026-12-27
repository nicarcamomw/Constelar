import 'package:flutter/widgets.dart';

/// Tells once when what's inside was scrolled to its end (or fits whole).
class ReadToTheEnd extends StatefulWidget {
  const ReadToTheEnd({super.key, required this.child, this.onEnd});
  final Widget child;
  final VoidCallback? onEnd;

  @override
  State<ReadToTheEnd> createState() => _ReadToTheEndState();
}

class _ReadToTheEndState extends State<ReadToTheEnd> {
  var _done = false;

  bool _look(ScrollMetrics m) {
    // The buttons after the last word don't have to be reached. A list that
    // hasn't laid out its foot yet only guesses where it ends.
    if (!_done && widget.onEnd != null && m.extentAfter < 120) {
      _done = true;
      widget.onEnd!();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _look(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _look(n.metrics),
          child: widget.child,
        ),
      );
}
