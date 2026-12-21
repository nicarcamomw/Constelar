import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';

/// Under a world's name: the day it came out (tap for every platform's day)
/// and the platforms it's on. From IGDB; nothing while unknown or offline.
class ReleaseInfo extends ConsumerWidget {
  const ReleaseInfo({super.key, required this.igdbId, this.known});
  final int igdbId;

  /// What Buscar already knew of it: shown until IGDB's answer comes.
  final GameResult? known;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(gameDetailsProvider(igdbId)).value ?? known;
    if (details == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final date = details.releaseDate;
    final dateText = date != null
        ? (date.isAfter(now)
              ? context.l.releaseUpcoming(formatLongDate(date))
              : formatLongDate(date))
        : details.year?.toString();
    final platforms = details.platformNames.isNotEmpty
        ? details.platformNames
        : details.platforms;

    return Column(
      children: [
        if (dateText != null)
          Semantics(
            button: details.releases.isNotEmpty,
            child: Pressable(
              radius: AppRadius.chip,
              onTap: details.releases.isEmpty
                  ? null
                  : () => showReleasesSheet(context, details),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        dateText,
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w600,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ),
                    if (details.releases.isNotEmpty) ...[
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.lunaFaint,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (platforms.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [for (final p in platforms) _PlatformTag(p)],
          ),
        ],
      ],
    );
  }
}

class _PlatformTag extends StatelessWidget {
  const _PlatformTag(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm + 2,
      vertical: 4,
    ),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      color: const Color(0x0FBFD6FF),
      border: Border.all(color: const Color(0x26BFD6FF)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (PlatformFamily.of(name) case final family?) ...[
          PlatformGlyph(family, size: 11, color: AppColors.lunaDim),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            name,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w500,
              color: AppColors.lunaDim,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Every platform's launch day, earliest first.
Future<void> showReleasesSheet(BuildContext context, GameResult details) =>
    showGlassSheet<void>(
      context,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l.releasesTitle,
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              details.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(color: AppColors.lunaDim),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l.releasesBody,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final (i, r) in details.releases.indexed) ...[
              if (i > 0) Container(height: 1, color: const Color(0x14BFD6FF)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.platform,
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      r.date != null
                          ? formatLongDate(r.date!)
                          : (r.label ?? context.l.releaseUnknown),
                      style: AppFonts.ui(
                        size: AppFontSize.body,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
