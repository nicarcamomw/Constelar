import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/cronica.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/pressable.dart';

/// A tome of one of the two Crónicas, with its chapters: the lit ones to
/// read, the others with the level they wait for.
class TomoCard extends ConsumerWidget {
  const TomoCard({
    super.key,
    required this.chapters,
    required this.level,
    required this.color,
    required this.path,
    this.locked,
    this.unseenFrom,
  });

  /// The tome's own, one after the other.
  final List<CronicaChapter> chapters;
  final int level;
  final Color color;

  /// Where its chapters open: `path/index`.
  final String path;

  /// What a dark chapter says, from its level.
  final String Function(int level)? locked;

  /// Lit chapters from this index on haven't been read: they carry a dot.
  final int? unseenFrom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lore = loreOf(context, ref);
    final tomo = chapters.first.tomo;
    final anyOpen = chapters.any((c) => c.openAt(level));
    return GlassCard(
      tint: anyOpen ? color : null,
      glow: anyOpen ? 0.25 : 0,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l.tomoLabel(tomo.numeral).toUpperCase(),
            style: AppFonts.label(color: color),
          ),
          const SizedBox(height: 2),
          Text(
            lore.tomoTitle(tomo),
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          Text(
            lore.tomoSubtitle(tomo),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final c in chapters) _row(context, lore.chapter(c).title, c),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String title, CronicaChapter chapter) {
    final open = chapter.openAt(level);
    final from = unseenFrom;
    final unseen = open && from != null && chapter.index >= from;
    return Semantics(
      button: open,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: open ? () => context.push('$path/${chapter.index}') : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: open
                      ? color.withValues(alpha: 0.18)
                      : const Color(0x0DBFD6FF),
                  border: Border.all(
                    color: open
                        ? color.withValues(alpha: 0.6)
                        : const Color(0x26BFD6FF),
                  ),
                ),
                child: Text(
                  '${chapter.index + 1}',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w700,
                    color: open ? AppColors.luna : AppColors.lunaFaint,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  open
                      ? title
                      : (locked ?? context.l.chapterLocked)(chapter.level),
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: open ? FontWeight.w600 : FontWeight.w400,
                    color: open ? AppColors.luna : AppColors.lunaFaint,
                  ),
                ),
              ),
              if (unseen) ...[
                Semantics(
                  label: context.l.chapterUnread,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Icon(
                open ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
