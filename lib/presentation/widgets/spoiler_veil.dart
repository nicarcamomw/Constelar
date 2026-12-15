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

  void _reveal() {
    HapticFeedback.selectionClick();
    setState(() => _shown = true);
    widget.onReveal?.call();
  }

  @override
  Widget build(BuildContext context) {
    final veiled = widget.veiled && !_shown;
    // Never veiled: nothing around it, not even a layer.
    if (!widget.veiled) return widget.child;
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: veiled ? 1 : 0),
      duration: still ? Duration.zero : AppMotion.normal,
      curve: AppMotion.enter,
      child: widget.child,
      builder: (context, k, child) {
        if (k == 0) return child!;
        final blurred = ClipRect(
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
