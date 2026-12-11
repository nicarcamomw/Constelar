import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../glow.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/racha.dart';
import '../../state/seron_providers.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../../../l10n/l10n.dart';
import '../pressable.dart';

/// The streak, as an ember in a pill of glass: lit when today already
/// counts, dim while it still waits for today. Hidden until the first one.
class RachaChip extends ConsumerWidget {
  const RachaChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The ember takes the ambiente's light: Seron in Tsuki, sun in Sunny.
    final ember = AmbientPalette.of(context).accent;
    final r = ref.watch(rachaProvider);
    if (r.length == 0 && r.best == 0) return const SizedBox.shrink();
    final lit = r.today;
    final c = lit ? ember : AppColors.lunaFaint;
    return Semantics(
      button: true,
      label: context.l.streakActive(r.length),
      child: Pressable(
        radius: AppRadius.pill,
        onTap: () => showRachaSheet(context),
        child: AnimatedContainer(
          duration: AppMotion.normal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.withValues(alpha: lit ? 0.26 : 0.10),
                c.withValues(alpha: 0.04),
              ],
            ),
            border: Border.all(color: c.withValues(alpha: lit ? 0.6 : 0.3)),
            boxShadow: lit
                ? [
                    BoxShadow(
                      color: ember.withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlowIcon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: c,
                glow: lit ? ember : null,
                blur: 10,
              ),
              const SizedBox(width: 4),
              Text(
                '${r.length}',
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w700,
                  color: lit ? AppColors.luna : AppColors.lunaDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showRachaSheet(BuildContext context) =>
    showGlassSheet(context, still: true, builder: (_) => const _RachaSheet());

class _RachaSheet extends ConsumerWidget {
  const _RachaSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ember = AmbientPalette.of(context).accent;
    final r = ref.watch(rachaProvider);
    final next = r.nextMilestone;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  ember.withValues(alpha: r.today ? 0.45 : 0.15),
                  ember.withValues(alpha: 0),
                ],
              ),
            ),
            child: GlowIcon(
              Icons.local_fire_department_rounded,
              size: 52,
              color: r.today ? ember : AppColors.lunaFaint,
              glow: r.today ? ember : null,
              blur: 24,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.l.rachaDaysInARow(r.length),
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            r.today
                ? context.l.rachaTodayCounts
                : r.length == 0
                ? context.l.rachaRelight
                : context.l.rachaUntilMidnight,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              color: r.today ? ember : AppColors.lunaDim,
              weight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            context.l.rachaLore,
            textAlign: TextAlign.center,
            style: AppFonts.ui(color: AppColors.lunaFaint, height: 1.5),
          ),
          const SizedBox(height: AppSpacing.xl),
          GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Column(
              children: [
                for (final MapEntry(key: days, value: seron)
                    in Racha.milestones.entries)
                  _Milestone(
                    days: days,
                    seron: seron,
                    reached: r.length >= days,
                    next: days == next,
                    current: r.length,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            context.l.rachaBest(r.best),
            style: AppFonts.label(color: AppColors.lunaDim),
          ),
        ],
      ),
    );
  }
}

class _Milestone extends StatelessWidget {
  const _Milestone({
    required this.days,
    required this.seron,
    required this.reached,
    required this.next,
    required this.current,
  });
  final int days, seron, current;
  final bool reached, next;

  @override
  Widget build(BuildContext context) {
    final ember = AmbientPalette.of(context).accent;
    final c = reached ? ember : (next ? AppColors.luna : AppColors.lunaFaint);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                reached
                    ? Icons.local_fire_department_rounded
                    : Icons.circle_outlined,
                size: 18,
                color: c,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  context.l.rachaMilestoneDays(days),
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: next ? FontWeight.w700 : FontWeight.w500,
                    color: c,
                  ),
                ),
              ),
              Text(
                '+${formatSeron(seron)}',
                style: AppFonts.ui(
                  color: reached ? ember : AppColors.seron,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (next) ...[
            const SizedBox(height: AppSpacing.sm),
            GlowProgress(value: current / days, color: ember, height: 4),
          ],
        ],
      ),
    );
  }
}
