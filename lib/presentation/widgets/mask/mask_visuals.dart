import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/masks/mask.dart';

extension MaskRarityColor on MaskRarity {
  Color get color => switch (this) {
        MaskRarity.r => const Color(0xFF9FB4E8),
        MaskRarity.sr => AppColors.seron,
        MaskRarity.ssr => AppColors.astral,
        MaskRarity.ul => AppColors.completo,
        MaskRarity.dios => const Color(0xFFFFF4D6),
      };
}

/// A mask's art over a halo in its rarity's color. Locked masks are a
/// silhouette with a question mark.
class MaskArt extends StatelessWidget {
  const MaskArt({super.key, required this.mask, required this.unlocked, this.size = 120, this.heroTag});

  final Mask mask;
  final bool unlocked;
  final double size;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final c = mask.rarity.color;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget art = Image.asset(
      mask.asset,
      width: size,
      height: size * 637 / 510,
      fit: BoxFit.contain,
      cacheWidth: (size * dpr).round(),
      filterQuality: FilterQuality.medium,
    );
    if (!unlocked) {
      art = Stack(
        alignment: Alignment.center,
        children: [
          ColorFiltered(
            colorFilter: const ColorFilter.matrix([
              0, 0, 0, 0, 14, //
              0, 0, 0, 0, 22,
              0, 0, 0, 0, 44,
              0, 0, 0, 0.92, 0,
            ]),
            child: art,
          ),
          Text('?', style: AppFonts.display(size: size * 0.32, color: AppColors.lunaFaint)),
        ],
      );
    }
    art = Stack(
      alignment: Alignment.center,
      children: [
        // The halo.
        Container(
          width: size * 1.05,
          height: size * 1.05,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [c.withValues(alpha: unlocked ? 0.38 : 0.12), c.withValues(alpha: 0)]),
          ),
        ),
        art,
      ],
    );
    return heroTag == null ? art : Hero(tag: heroTag!, child: art);
  }
}

/// The art drifting slowly up and down, as if floating in the void.
class FloatingMask extends StatefulWidget {
  const FloatingMask({super.key, required this.child});
  final Widget child;

  @override
  State<FloatingMask> createState() => _FloatingMaskState();
}

class _FloatingMaskState extends State<FloatingMask> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, math.sin(t) * 6),
          child: Transform.rotate(angle: math.sin(t + 1) * 0.015, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// The rarity, as a small glowing tag.
class RarityBadge extends StatelessWidget {
  const RarityBadge(this.rarity, {super.key});
  final MaskRarity rarity;

  @override
  Widget build(BuildContext context) {
    final c = rarity.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        color: c.withValues(alpha: 0.16),
        border: Border.all(color: c.withValues(alpha: 0.6)),
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.3), blurRadius: 10, spreadRadius: -2)],
      ),
      child: Text(rarity.label, style: AppFonts.ui(size: AppFontSize.micro, weight: FontWeight.w800, color: c, letterSpacing: 1.5)),
    );
  }
}
