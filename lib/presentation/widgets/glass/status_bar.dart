import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import 'glide_light.dart';

/// One choice of a [StatusBar].
typedef StatusOption = ({IconData icon, String label, Color color});

/// A few states side by side in one glass bar, all the same width: the
/// chosen one lit in its own color, the light sliding over when another is
/// chosen. Its icon over its name, so three or four fit on one line.
class StatusBar extends StatelessWidget {
  const StatusBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onPick,
    this.onAgain,
  });

  final List<StatusOption> options;

  /// The chosen one's index; null for none yet.
  final int? selected;
  final ValueChanged<int> onPick;

  /// The chosen one tapped again: what more there is to it (a world's
  /// hours, progress and review). None: nothing happens.
  final VoidCallback? onAgain;

  static const _height = 62.0;
  static const _radius = 20.0;
  static const _inset = 4.0;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    final at = selected;
    return Container(
      height: _height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.glassFillTop, palette.glassFillBottom],
        ),
        border: Border.all(color: palette.rimBright.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.all(_inset),
      child: Stack(
        children: [
          // One light that glides to the chosen one as the nav bar's
          // does, stretching on the way; painted, nothing relaid out.
          if (at != null)
            Positioned.fill(
              child: RepaintBoundary(
                child: GlideLight(
                  index: at,
                  count: options.length,
                  color: options[at].color,
                  radius: _radius - _inset,
                ),
              ),
            ),
          Row(
            children: [
              for (var i = 0; i < options.length; i++)
                Expanded(
                  child: _Part(
                    option: options[i],
                    on: i == at,
                    onTap: () {
                      if (i == at) {
                        onAgain?.call();
                        return;
                      }
                      HapticFeedback.selectionClick();
                      onPick(i);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({required this.option, required this.on, required this.onTap});
  final StatusOption option;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    label: option.label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: on ? 1.08 : 1,
            duration: AppMotion.normal,
            curve: AppMotion.enter,
            child: Icon(
              option.icon,
              size: 20,
              color: on ? option.color : AppColors.lunaDim,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: AppMotion.fast,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: on ? FontWeight.w600 : FontWeight.w400,
              color: on ? AppColors.luna : AppColors.lunaDim,
            ),
            child: Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );
}
