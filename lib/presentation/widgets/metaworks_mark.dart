import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import 'sky/sky_clock.dart';

/// "METAWORKS COMPANY", who makes Constelar: a dot at each end and its
/// light, Tsuki's blue at the left and Sunny's gold at the right, swaying
/// slowly: each comes as far as about the middle of the name and goes back. It moves
/// on the sky's own clock, so it costs no frames of its own; and each letter
/// wears one color, so it needs no mask (a mask makes the GPU draw apart).
class MetaworksMark extends StatefulWidget {
  const MetaworksMark({super.key});

  @override
  State<MetaworksMark> createState() => _MetaworksMarkState();
}

class _MetaworksMarkState extends State<MetaworksMark>
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);

  static const _name = 'METAWORKS COMPANY';

  /// Seconds to sway there and back.
  static const _round = 14.0;

  /// How far from the middle of the name the colors' own middle goes.
  static const _sway = 0.26;

  static const _colors = [
    AppColors.seron,
    Color(0xFF9FD6FF),
    SunnyColors.corazon,
    SunnyColors.sol,
    SunnyColors.solDeep,
  ];

  /// The color [x] of the way along the mark (0..1) right now. Only where
  /// they meet moves, first to the left; the ends keep theirs.
  Color _at(double x) {
    final meet = 0.5 - _sway * math.sin(_clock.t / _round * 2 * math.pi);
    final far = x < meet ? x / meet / 2 : 1 - (1 - x) / (1 - meet) / 2;
    final k = far * (_colors.length - 1);
    final i = k.floor().clamp(0, _colors.length - 2);
    return Color.lerp(_colors[i], _colors[i + 1], k - i)!;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: _clock,
        builder: (_, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Dot(_at(0)),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      for (var i = 0; i < _name.length; i++)
                        TextSpan(
                          text: _name[i],
                          style: TextStyle(
                            color: _at((i + 1) / (_name.length + 1)),
                          ),
                        ),
                    ],
                  ),
                  semanticsLabel: _name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.micro,
                    weight: FontWeight.w700,
                    letterSpacing: 2.2,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _Dot(_at(1)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small light with its halo.
class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          color,
          color,
          color.withValues(alpha: 0.35),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.3, 0.4, 1],
      ),
    ),
    child: const SizedBox.square(dimension: 14),
  );
}
