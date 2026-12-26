import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';

/// A row of tiles that opens on tile [index], a little in from the left
/// (as far as the row goes): its controller made once, at its first width.
class OpensAt extends StatefulWidget {
  const OpensAt({
    super.key,
    required this.index,
    required this.count,
    required this.tileWidth,
    required this.margin,
    required this.builder,
  });
  final int index;
  final int count;
  final double tileWidth;

  /// What the row keeps at each end.
  final double margin;
  final Widget Function(ScrollController controller) builder;

  @override
  State<OpensAt> createState() => _OpensAtState();
}

class _OpensAtState extends State<OpensAt> {
  ScrollController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _controller ??= () {
        final step = widget.tileWidth + AppSpacing.md;
        final whole = widget.count * step - AppSpacing.md + widget.margin * 2;
        final most = math.max(0.0, whole - box.maxWidth);
        return ScrollController(
          initialScrollOffset: (widget.index * step - widget.tileWidth * 0.6)
              .clamp(0.0, most),
        );
      }();
      return widget.builder(_controller!);
    },
  );
}
