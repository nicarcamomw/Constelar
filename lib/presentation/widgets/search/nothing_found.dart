import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../glass/glass_controls.dart';

/// Somewhere else to go on looking from an empty search.
typedef WayOut = ({IconData icon, String label, VoidCallback onTap});

/// Nothing came of a search: said in a line, and where it may be instead.
class NothingFound extends StatelessWidget {
  const NothingFound({
    super.key,
    required this.text,
    required this.accent,
    this.ways = const [],
  });

  final String text;
  final Color accent;
  final List<WayOut> ways;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Icon(Icons.blur_on_rounded, size: 40, color: AppColors.lunaFaint),
      const SizedBox(height: AppSpacing.md),
      Text(
        text,
        textAlign: TextAlign.center,
        style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
      ),
      if (ways.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.md,
          children: [
            for (final w in ways)
              GlassChip(
                label: w.label,
                icon: w.icon,
                color: accent,
                selected: false,
                onTap: w.onTap,
              ),
          ],
        ),
      ],
    ],
  );
}
