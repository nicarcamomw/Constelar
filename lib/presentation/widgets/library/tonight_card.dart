import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/tonight.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass.dart';
import '../pressable.dart';

/// One pick: its cover, its name and why it was picked.
class TonightEntry {
  const TonightEntry({
    required this.cover,
    required this.title,
    required this.icon,
    required this.reason,
    required this.onTap,
  });

  /// The cover, already sized to [TonightCard.coverWidth].
  final Widget cover;
  final String title;
  final IconData icon;
  final String reason;
  final VoidCallback onTap;
}

/// "Para esta noche", or for whichever part of the day it is, and its mark.
(String, IconData) dayPartName(AppLocalizations l, DayPart part) =>
    switch (part) {
      DayPart.morning => (l.tonightMorning, Icons.wb_twilight_rounded),
      DayPart.afternoon => (l.tonightAfternoon, Icons.wb_sunny_rounded),
      DayPart.night => (l.tonightNight, Icons.nights_stay_rounded),
    };

/// "Para esta noche": a few of the library's own, picked for now, each
/// with the reason it was picked. Above the shelves.
class TonightCard extends StatelessWidget {
  const TonightCard({
    super.key,
    required this.part,
    required this.accent,
    required this.entries,
  });

  final DayPart part;
  final Color accent;
  final List<TonightEntry> entries;

  static const coverWidth = 42.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (title, icon) = dayPartName(l, part);
    return GlassCard(
      tint: accent,
      glow: 0.18,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppFonts.display(size: AppFontSize.titleLg),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(
                  left: coverWidth + AppSpacing.md,
                  right: AppSpacing.sm,
                ),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.luna.withValues(alpha: 0.06),
                ),
              ),
            _Row(entry: entries[i], accent: accent),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.accent});
  final TonightEntry entry;
  final Color accent;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${entry.title}, ${entry.reason}',
    excludeSemantics: true,
    child: Pressable(
      radius: AppRadius.chip,
      color: accent,
      onTap: entry.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox(width: TonightCard.coverWidth, child: entry.cover),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(entry.icon, size: 13, color: accent),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          entry.reason,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.caption + 1,
                            color: AppColors.lunaDim,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.lunaFaint,
            ),
          ],
        ),
      ),
    ),
  );
}
