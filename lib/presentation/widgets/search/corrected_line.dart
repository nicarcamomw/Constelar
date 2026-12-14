import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../pressable.dart';

/// Over results searched for other words than typed: "Resultados para
/// «Hollow Knight»". A tap puts those words in the field.
class CorrectedLine extends StatelessWidget {
  const CorrectedLine({
    super.key,
    required this.corrected,
    required this.accent,
    required this.onTap,
  });

  final String corrected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final line = l.searchCorrected(corrected);
    final at = line.indexOf(corrected);
    final plain = AppFonts.ui(size: AppFontSize.body, color: AppColors.lunaDim);
    final bold = AppFonts.ui(
      size: AppFontSize.body,
      weight: FontWeight.w700,
      color: accent,
    );
    return Semantics(
      button: true,
      label: '$line. ${l.searchCorrectedUse}',
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(Icons.auto_fix_high_rounded, size: 18, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text.rich(
                  at < 0
                      ? TextSpan(text: line, style: plain)
                      : TextSpan(
                          style: plain,
                          children: [
                            TextSpan(text: line.substring(0, at)),
                            TextSpan(text: corrected, style: bold),
                            TextSpan(
                              text: line.substring(at + corrected.length),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
