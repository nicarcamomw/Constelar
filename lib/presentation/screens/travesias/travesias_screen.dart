import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../widgets/arrive.dart';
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
    // What closes first, first: on the 30th, the month before the week.
    final roads = [
      for (final list in [live.season, live.week, live.month])
        if (list.isNotEmpty) list,
    ]..sort((a, b) => a.first.end.compareTo(b.first.end));
    final here = [for (final list in roads) ...list];
    var i = 0;
    Widget enter(Widget w) => Settling(index: i++, child: w);

    Widget section(String label, List<Travesia> list) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        enter(
          SectionLabel(
            label,
            // All of them crossed: said so, with when the next ones open.
            trailing: list.every((t) => t.isDone)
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
                            '${context.l.timeLeft(list.first.end, now)}',
                            style: AppFonts.label(color: AppColors.terminado),
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    context.l.timeLeft(list.first.end, now),
                    style: AppFonts.label(color: palette.secondary),
                  ),
          ),
        ),
        enter(
          TravesiaPath(
            travesias: list,
            steps: [
              for (final t in list) ref.watch(travesiaProgressProvider(t.id)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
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
              if (nothing || here.isEmpty)
                enter(
                  Text(
                    sunny
                        ? context.l.travesiasIntroSunny
                        : context.l.travesiasIntro,
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
                  ),
                )
              else
                enter(_ToWin(here, sunny: sunny)),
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
              for (final list in roads)
                section(switch (list.first.span) {
                  TravesiaSpan.semana => context.l.thisWeek,
                  TravesiaSpan.mes => context.l.thisMonth,
                  TravesiaSpan.temporada => festivityName(
                    context.l,
                    list.first.festivity!,
                  ),
                }, list),
              if (past.isNotEmpty) ...[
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

/// What the roads open now still hold, and how many are crossed; with all
/// of them crossed, what they gave.
class _ToWin extends StatelessWidget {
  const _ToWin(this.travesias, {required this.sunny});
  final List<Travesia> travesias;
  final bool sunny;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    final done = travesias.where((t) => t.isDone).length;
    final all = done == travesias.length;
    final amount = travesias
        .where((t) => all || !t.isDone)
        .fold(0, (sum, t) => sum + t.reward);
    final c = all ? AppColors.terminado : accent;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (all ? l.travesiasAllDone : l.travesiasToWin).toUpperCase(),
            style: AppFonts.label(),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '+${formatSeron(amount)}',
                  style: AppFonts.display(size: AppFontSize.hero, color: c),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  sunny ? 'Solen' : 'Seron',
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                    color: c,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              // One mark for each, lit once crossed.
              for (final t in [
                ...travesias.where((t) => t.isDone),
                ...travesias.where((t) => !t.isDone),
              ])
                Container(
                  width: 14,
                  height: 4,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: t.isDone
                        ? AppColors.terminado
                        : const Color(0x2EBFD6FF),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  l.travesiasDoneOf(done, travesias.length),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
