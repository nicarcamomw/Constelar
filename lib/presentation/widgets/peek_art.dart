import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';
import 'cover_glow.dart';
import 'game/game_visuals.dart' show decodeWidth;
import 'loading_block.dart';
import 'net_image.dart';

/// A ficha's picture (a poster, a cover). Two taps turn it into a still of
/// the work, whole and sharp, framed as the picture was; two more bring the
/// picture back. Nothing floats over either.
class PeekArt extends StatefulWidget {
  const PeekArt({
    super.key,
    required this.still,
    required this.glow,
    required this.child,
    this.peek,
  });

  /// The still's address for a picture [px] wide; null when there's none.
  final String Function(int px)? still;
  final Color glow;
  final Widget child;

  /// Set while the still shows, for whoever wants to know.
  final ValueNotifier<bool>? peek;

  @override
  State<PeekArt> createState() => _PeekArtState();
}

class _PeekArtState extends State<PeekArt> {
  var _peeking = false;

  /// The still is fetched the first time it's asked for, then kept.
  var _wanted = false;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() {
      _peeking = !_peeking;
      _wanted = true;
    });
    widget.peek?.value = _peeking;
  }

  @override
  Widget build(BuildContext context) {
    final still = widget.still;
    if (still == null) return widget.child;
    final l = context.l;
    final width = MediaQuery.sizeOf(context).width - 2 * AppSpacing.page;
    final height = width * 9 / 16;
    final px = decodeWidth(width, MediaQuery.devicePixelRatioOf(context));
    return Semantics(
      button: true,
      label: _peeking ? l.posterUnpeek : l.posterPeek,
      onTap: _toggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: _toggle,
        child: AnimatedCrossFade(
          duration: AppMotion.normal,
          sizeCurve: AppMotion.move,
          firstCurve: AppMotion.enter,
          secondCurve: AppMotion.enter,
          alignment: Alignment.topCenter,
          crossFadeState: _peeking
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: widget.child,
          secondChild: !_wanted
              ? SizedBox(width: width, height: height)
              : CoverGlow(
                  color: widget.glow.withValues(alpha: 0.3),
                  radius: 16,
                  blur: 28,
                  spread: -8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: NetImage(
                      url: still(px),
                      width: width,
                      height: height,
                      decodeWidth: px,
                      placeholder: LoadingBlock(
                        width: width,
                        height: height,
                        radius: 16,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
