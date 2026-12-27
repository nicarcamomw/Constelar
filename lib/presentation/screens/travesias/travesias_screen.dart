import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/travesias/travesia.dart';
import '../../state/library_providers.dart';
import '../../state/travesia_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/boveda/boveda_pieces.dart' show BovedaButton;
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/travesia/travesia_card.dart';
import '../../../l10n/l10n.dart';

/// The Travesías of the world around: the festivity's, if there's one,
/// this week's and this month's, and the ones already crossed.
class TravesiasScreen extends ConsumerWidget {
  const TravesiasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final palette = AmbientPalette.of(context);
    final sunny = palette.ambiente == Ambiente.sunny;
    final live = ref.watch(liveTravesiasProvider(palette.ambiente));
    final all = [
      for (final t in ref.watch(travesiasProvider).value ?? const <Travesia>[])
        if (t.isSunny == sunny) t,
    ];
    // Planned once there's something kept: until then, how to begin.
    final nothing =
        ref.watch(travesiasProvider).hasValue &&
        live.season.isEmpty &&
        live.week.isEmpty &&
        live.month.isEmpty;
    final past = [
      for (final t in all)
        if (!t.isLive(now)) t,
    ];
    final earned = all
        .where((t) => t.isDone)
        .fold(0, (sum, t) => sum + t.reward);
    var i = 0;
    // Only what the first screen shows: what's below is just there when it
    // scrolls in, with no wait of its own.
    Widget enter(Widget w) {
      final k = i++;
      if (k > 8) return w;
      return w
          .animate(delay: (60 * k).ms)
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
          .slideY(
            begin: 0.05,
            duration: AppMotion.slow,
            curve: AppMotion.enter,
          );
    }

    Widget section(String label, List<Travesia> list, DateTime? end) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        enter(
          SectionLabel(
            label,
            // All of them crossed: said so, with when the next ones open.
            trailing: end == null
                ? null
                : list.every((t) => t.isDone)
                // With big letters, on two lines: never past the edge.
                ? ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: AppColors.terminado,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            '${context.l.travesiasAllDone} · '
                            '${context.l.timeLeft(end, now)}',
                            style: AppFonts.label(color: AppColors.terminado),
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    context.l.timeLeft(end, now),
                    style: AppFonts.label(color: palette.secondary),
                  ),
          ),
        ),
        for (final t in list) ...[
          enter(
            TravesiaCard(
              travesia: t,
              progress: ref.watch(travesiaProgressProvider(t.id)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 61),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 72,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              enter(
                Text(
                  sunny
                      ? context.l.travesiasIntroSunny
                      : context.l.travesiasIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (nothing)
                enter(
                  GlassCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.explore_rounded,
                          size: 34,
                          color: palette.accent,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          context.l.travesiasEmpty,
                          textAlign: TextAlign.center,
                          style: AppFonts.ui(
                            color: AppColors.lunaDim,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        BovedaButton(
                          ambiente: palette.ambiente,
                          label: context.l.navSearch,
                          icon: Icons.travel_explore_rounded,
                          onPressed: () => context.go('/buscar'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (live.season.firstOrNull case final t?) ...[
                section(
                  festivityName(context.l, t.festivity!),
                  live.season,
                  t.end,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (live.week.isNotEmpty)
                section(context.l.thisWeek, live.week, live.week.first.end),
              const SizedBox(height: AppSpacing.md),
              if (live.month.isNotEmpty)
                section(context.l.thisMonth, live.month, live.month.first.end),
              if (past.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                enter(
                  SectionLabel(
                    context.l.pastTravesias,
                    trailing: Text(
                      '+${formatSeron(earned)} ${sunny ? 'Solen' : 'Seron'}',
                      style: AppFonts.label(color: palette.accent),
                    ),
                  ),
                ),
                enter(
                  GlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      children: [
                        for (final (k, t) in past.take(12).indexed) ...[
                          if (k > 0)
                            Container(
                              height: 1,
                              color: const Color(0x12BFD6FF),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  t.isDone
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 18,
                                  color: t.isDone
                                      ? AppColors.terminado
                                      : AppColors.lunaFaint,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(
                                    context.l.travesiaDescription(t),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.ui(
                                      color: t.isDone
                                          ? AppColors.luna
                                          : AppColors.lunaFaint,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  t.isDone
                                      ? formatDay(t.completedAt!, now: now)
                                      : context.l.wentOut,
                                  style: AppFonts.ui(
                                    size: AppFontSize.caption,
                                    color: AppColors.lunaFaint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          TopScrim(color: palette.background, firm: true),
          ScreenTopBar(title: context.l.travesiasTitle),
        ],
      ),
    );
  }
}
