import 'package:flutter/material.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';

/// A library with nothing to show as it's asked: why, and the ways out.
/// [onClear] takes the filters off; [onSearch] looks for the words outside
/// the library. What doesn't apply is null, and isn't offered.
class NothingHere extends StatelessWidget {
  const NothingHere({
    super.key,
    required this.text,
    this.onClear,
    this.onSearch,
  });

  final String text;
  final VoidCallback? onClear;
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    Widget way(IconData icon, String label, VoidCallback onTap) =>
        TextButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18, color: accent),
          label: Text(
            label,
            style: AppFonts.ui(color: accent, weight: FontWeight.w600),
          ),
        );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.blur_on_rounded,
              size: 40,
              color: AppColors.lunaFaint,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.title,
                color: AppColors.lunaDim,
              ),
            ),
            if (onClear != null || onSearch != null)
              const SizedBox(height: AppSpacing.md),
            if (onClear case final clear?)
              way(Icons.filter_alt_off_rounded, context.l.filtersClear, clear),
            if (onSearch case final search?)
              way(
                Icons.travel_explore_rounded,
                context.l.searchOutside,
                search,
              ),
          ],
        ),
      ),
    );
  }
}
