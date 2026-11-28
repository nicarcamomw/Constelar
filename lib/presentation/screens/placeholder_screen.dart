import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../widgets/glass/glass.dart';

/// A tab that's still on its way: says what it will be and when.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.kanji, required this.line, required this.phase});

  final String title;
  final String kanji;
  final String line;
  final String phase;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: GlassCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(kanji, style: AppFonts.kanji(size: 48, color: AppColors.seron)),
                const SizedBox(height: AppSpacing.lg),
                Text(title, textAlign: TextAlign.center, style: AppFonts.display(size: AppFontSize.headline)),
                const SizedBox(height: AppSpacing.sm),
                Text(line, textAlign: TextAlign.center, style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4)),
                const SizedBox(height: AppSpacing.lg),
                Text(phase.toUpperCase(), style: AppFonts.label(color: AppColors.astral)),
              ],
            ),
          ),
        ).animate().fadeIn(duration: AppMotion.slow).slideY(begin: 0.04, curve: AppMotion.enter),
      ),
    );
  }
}
