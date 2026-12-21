import 'package:flutter/widgets.dart';

/// A sliver made from the width it is given, and from nothing else.
///
/// A bare [SliverLayoutBuilder] runs its builder again whenever its
/// constraints change, and a scroll changes them every frame (their scroll
/// offset): a grid made in one would be made anew on every frame of a
/// scroll, and every tile in sight with it. This one makes its sliver again
/// only for another width, a new widget from above, or another text size.
class SliverByWidth extends StatefulWidget {
  const SliverByWidth({super.key, required this.builder});

  final Widget Function(BuildContext context, double width) builder;

  @override
  State<SliverByWidth> createState() => _SliverByWidthState();
}

class _SliverByWidthState extends State<SliverByWidth> {
  double? _width;
  Widget? _built;

  @override
  Widget build(BuildContext context) {
    // Builders size their cells by the text size: a new one makes it anew.
    MediaQuery.textScalerOf(context);
    _built = null;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.crossAxisExtent;
        if (_built == null || w != _width) {
          _width = w;
          _built = widget.builder(context, w);
        }
        return _built!;
      },
    );
  }
}
