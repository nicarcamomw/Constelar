import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';
import 'cover_glow.dart';
import 'game/game_visuals.dart' show decodeWidth;
import 'loading_block.dart';
import 'net_image.dart';

/// Where a ficha's picture and the scene behind its top meet: with one
/// around the page, two taps on the picture hide it, right where it is,
/// and the scene behind ([PeekLit]) lights up in its own colors; two more
/// bring the picture back.
class PeekScope extends StatefulWidget {
  const PeekScope({super.key, required this.child});

  final Widget child;

  /// Whether the picture is hidden for the scene now, if there's a scope.
  static ValueNotifier<bool>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PeekScopeData>()?.peeking;

  @override
  State<PeekScope> createState() => _PeekScopeState();
}

class _PeekScopeState extends State<PeekScope> {
  final _peeking = ValueNotifier(false);

  @override
  void dispose() {
    _peeking.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _PeekScopeData(peeking: _peeking, child: widget.child);
}

class _PeekScopeData extends InheritedWidget {
  const _PeekScopeData({required this.peeking, required super.child});

  final ValueNotifier<bool> peeking;

  @override
  bool updateShouldNotify(_PeekScopeData old) => old.peeking != peeking;
}

/// The scene behind a ficha's top: [child] as it always is (darkened for
/// the words over it), and [lit] over it while the picture is hidden (see
/// [PeekScope]), fading in. [lit] is only built the first time it's asked
/// for, then kept.
class PeekLit extends StatefulWidget {
  const PeekLit({super.key, required this.lit, required this.child});

  final Widget lit;
  final Widget child;

  @override
  State<PeekLit> createState() => _PeekLitState();
}

class _PeekLitState extends State<PeekLit> {
  var _wanted = false;

  @override
  Widget build(BuildContext context) {
    final peeking = PeekScope.maybeOf(context);
    if (peeking == null) return widget.child;
    return ValueListenableBuilder<bool>(
      valueListenable: peeking,
      builder: (context, on, _) {
        if (on) _wanted = true;
        return Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (_wanted)
              AnimatedOpacity(
                opacity: on ? 1 : 0,
                duration: AppMotion.slow,
                curve: AppMotion.enter,
                child: widget.lit,
              ),
          ],
        );
      },
    );
  }
}

/// A ficha's picture (a poster, a cover). Two taps turn it into a still of
/// the work, whole and sharp, framed as the picture was; two more bring the
/// picture back. Nothing floats over either. Inside a [PeekScope] two taps
/// hide the picture instead, and the scene behind the page shows.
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

  /// The picture stays the very same one when its still comes (often while
  /// it's flying in from the page before) and more is put around it: made
  /// anew, it blinked, and going back right then lost its way.
  final _art = GlobalKey();

  void _toggle() {
    HapticFeedback.selectionClick();
    // In a scope the page holds whether it's hidden: the picture can be
    // dropped while scrolled away and made again, and still be hidden when
    // it's back (as the scene behind still is).
    final scope = PeekScope.maybeOf(context);
    if (scope != null) {
      scope.value = !scope.value;
      widget.peek?.value = scope.value;
      return;
    }
    setState(() {
      _peeking = !_peeking;
      _wanted = true;
    });
    widget.peek?.value = _peeking;
  }

  @override
  Widget build(BuildContext context) {
    final still = widget.still;
    final art = KeyedSubtree(key: _art, child: widget.child);
    if (still == null) return art;
    final l = context.l;
    if (PeekScope.maybeOf(context) case final scope?) {
      // The picture steps back where it is (the page doesn't move), and
      // the scene behind shows; it takes no touch but the two that bring
      // it back. Made again hidden, it starts hidden: no flash.
      return ValueListenableBuilder<bool>(
        valueListenable: scope,
        child: art,
        builder: (context, peeking, child) => Semantics(
          button: true,
          label: peeking ? l.posterUnpeek : l.posterPeek,
          onTap: _toggle,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: _toggle,
            child: IgnorePointer(
              ignoring: peeking,
              child: AnimatedScale(
                scale: peeking ? 0.94 : 1,
                duration: AppMotion.slow,
                curve: AppMotion.move,
                child: AnimatedOpacity(
                  opacity: peeking ? 0 : 1,
                  duration: AppMotion.normal,
                  curve: AppMotion.enter,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    }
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
          firstChild: art,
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
