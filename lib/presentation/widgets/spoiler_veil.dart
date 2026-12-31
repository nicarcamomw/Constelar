import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';

/// What might spoil, under a veil: blurred, with a little pill that says
/// why. A touch lifts it (only that one), and it clears as it goes.
class SpoilerVeil extends StatefulWidget {
  const SpoilerVeil({
    super.key,
    required this.veiled,
    required this.child,
    required this.label,
    this.accent = AppColors.luna,
    this.compact = false,
    this.onReveal,
  });

  /// False: [child] as it is.
  final bool veiled;
  final Widget child;

  /// Why it's veiled ("Not seen yet", "May tell the ending").
  final String label;
  final Color accent;

  /// A small pill at the start (in a list), not a centered one.
  final bool compact;

  /// Told when it's lifted, so what goes with it can clear too.
  final VoidCallback? onReveal;

  @override
  State<SpoilerVeil> createState() => _SpoilerVeilState();
}

class _SpoilerVeilState extends State<SpoilerVeil> {
  var _shown = false;

  /// Veiled at some time: from then on it clears (and comes back) softly,
  /// as when the episode before it is marked seen.
  late var _wasVeiled = widget.veiled;

  @override
  void didUpdateWidget(SpoilerVeil old) {
    super.didUpdateWidget(old);
    _wasVeiled |= widget.veiled;
  }

  void _reveal() {
    HapticFeedback.selectionClick();
    setState(() => _shown = true);
    widget.onReveal?.call();
  }

  @override
  Widget build(BuildContext context) {
    final veiled = widget.veiled && !_shown;
    // Never veiled: nothing around it, not even a layer.
    if (!_wasVeiled) return widget.child;
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: veiled ? 1 : 0),
      duration: still ? Duration.zero : AppMotion.normal,
      curve: AppMotion.enter,
      child: widget.child,
      builder: (context, k, child) {
        if (k == 0) return child!;
        // In a list (a season's episodes): no blur at all. The words fade
        // out under two soft bars, which cost nothing to draw: a blur per
        // row was worked out again on every frame of the scroll.
        final blurred = widget.compact
            ? Stack(
                children: [
                  Opacity(opacity: 1 - k, child: child),
                  Positioned.fill(
                    child: Opacity(
                      opacity: k,
                      child: CustomPaint(painter: _Bars(widget.accent)),
                    ),
                  ),
                ],
              )
            : ClipRect(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: 7 * k,
                    sigmaY: 7 * k,
                    tileMode: TileMode.decal,
                  ),
                  child: Opacity(opacity: 1 - 0.45 * k, child: child),
                ),
              );
        return Stack(
          children: [
            ExcludeSemantics(
              excluding: veiled,
              child: IgnorePointer(ignoring: veiled, child: blurred),
            ),
            if (veiled || k > 0.01)
              Positioned.fill(
                child: Opacity(
                  opacity: k,
                  child: Semantics(
                    button: true,
                    label: '${widget.label}. ${context.l.spoilerTap}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: veiled ? _reveal : null,
                      child: Align(
                        alignment: widget.compact
                            ? AlignmentDirectional.centerStart
                            : Alignment.center,
                        child: _Pill(
                          label: widget.label,
                          accent: widget.accent,
                          compact: widget.compact,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.accent,
    required this.compact,
  });

  final String label;
  final Color accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xB30A1124),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: compact ? 3 : AppSpacing.xs + 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.visibility_off_rounded,
              size: compact ? 13 : 15,
              color: accent,
            ),
            SizedBox(width: compact ? 5 : AppSpacing.xs + 2),
            Flexible(
              child: Text(
                compact ? label : '$label · ${l.spoilerTap}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where veiled words were: two soft bars, the second shorter, like lines
/// of text seen from far.
class _Bars extends CustomPainter {
  const _Bars(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = accent.withValues(alpha: 0.10);
    final line = (size.height / 2).clamp(0.0, 16.0);
    final h = (line * 0.55).clamp(0.0, 8.0);
    for (final (i, w) in [(0, 1.0), (1, 0.62)]) {
      final top = i * line + (line - h) / 2;
      if (top + h > size.height) break;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, top, size.width * w, h),
          Radius.circular(h / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Bars old) => old.accent != accent;
}
