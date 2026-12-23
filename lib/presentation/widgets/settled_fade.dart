import 'package:flutter/widgets.dart';

/// A fade that's gone once it has faded in: while [opacity] runs, a
/// [FadeTransition]; arrived, [child] alone. A finished fade left in place
/// keeps a layer of its own for good, for nothing, and keeps the card
/// around it from being held as a picture (see Still).
///
/// For a child without state of its own (a label): the wrapping changes
/// as it settles.
class SettledFade extends StatefulWidget {
  const SettledFade({super.key, required this.opacity, required this.child});

  final Animation<double> opacity;
  final Widget child;

  @override
  State<SettledFade> createState() => _SettledFadeState();
}

class _SettledFadeState extends State<SettledFade> {
  bool get _settled =>
      widget.opacity.status == AnimationStatus.completed &&
      widget.opacity.value >= 1;

  void _status(AnimationStatus _) {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.opacity.addStatusListener(_status);
  }

  @override
  void didUpdateWidget(SettledFade old) {
    super.didUpdateWidget(old);
    if (old.opacity != widget.opacity) {
      old.opacity.removeStatusListener(_status);
      widget.opacity.addStatusListener(_status);
    }
  }

  @override
  void dispose() {
    widget.opacity.removeStatusListener(_status);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _settled
      ? widget.child
      : FadeTransition(opacity: widget.opacity, child: widget.child);
}
