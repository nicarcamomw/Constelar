import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';

/// Under a world's name: the day it came out (tap for every platform's day)
/// and the platforms it's on, the Controller's own lit: a tap on one makes
/// it theirs (again: none). From IGDB; nothing while unknown or offline.
class ReleaseInfo extends ConsumerWidget {
  const ReleaseInfo({
    super.key,
    required this.igdbId,
    this.known,
    this.mine,
    this.onPick,
  });
  final int igdbId;

  /// What Buscar already knew of it: shown until IGDB's answer comes.
  final GameResult? known;

  /// The world's platform, as kept (IGDB's name, or Constelar's own for
  /// one picked from its list).
  final String? mine;

  /// A platform tapped: the new one, or null to have none.
  final ValueChanged<String?>? onPick;

  /// Whether [name] is the Controller's: by its name, or as the one of
  /// these that Constelar's name ([mine], "Switch") stands for.
  static bool isMine(String name, String? mine, List<String> all) {
    if (mine == null) return false;
    if (all.contains(mine)) return name == mine;
    final same = [
      for (final p in all)
        if (catalogPlatform(p) == mine) p,
    ];
    return same.length == 1 && same.single == name;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(gameDetailsProvider(igdbId)).value ?? known;
    if (details == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final date = details.releaseDate;
    final dateText = date != null
        ? (!date.isAfter(now)
              ? formatRelease(context.l, date, details.precision)
              : details.precision.vague
              ? vagueDate(context.l, date, details.precision, now: now)
              : context.l.releaseUpcoming(formatLongDate(date)))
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
            children: [
              for (final p in platforms)
                _PlatformTag(
                  p,
                  mine: isMine(p, mine, platforms),
                  onTap: onPick == null
                      ? null
                      : () => onPick!(isMine(p, mine, platforms) ? null : p),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PlatformTag extends StatelessWidget {
  const _PlatformTag(this.name, {required this.mine, this.onTap});
  final String name;

  /// The Controller's own: lit.
  final bool mine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = mine
        ? CoverTone.of(context, AppColors.seron)
        : AppColors.lunaDim;
    final tag = AnimatedContainer(
      duration: AppMotion.normal,
      curve: AppMotion.enter,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: mine
            ? CoverTone.of(context, AppColors.seron).withValues(alpha: 0.16)
            : const Color(0x0FBFD6FF),
        border: Border.all(
          color: mine
              ? CoverTone.of(context, AppColors.seron).withValues(alpha: 0.7)
              : const Color(0x26BFD6FF),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (PlatformFamily.of(name) case final family?) ...[
            PlatformGlyph(family, size: 11, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: AnimatedDefaultTextStyle(
              duration: AppMotion.normal,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: mine ? FontWeight.w600 : FontWeight.w500,
                color: mine ? AppColors.luna : AppColors.lunaDim,
              ),
              child: Text(name),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return tag;
    return Semantics(
      button: true,
      selected: mine,
      label: context.l.myPlatform(name),
      excludeSemantics: true,
      child: Pressable(radius: AppRadius.pill, onTap: onTap, child: tag),
    );
  }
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
                          ? formatRelease(context.l, r.date!, r.precision)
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
