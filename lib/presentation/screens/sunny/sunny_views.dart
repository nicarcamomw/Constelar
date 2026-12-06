import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart';
import '../../state/ambiente_providers.dart';
import '../../widgets/ambiente/ambiente_switch.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/sky/sunny_sun.dart';
import 'la_mancha_sheet.dart';

/// Inicio in Sunny: the sun, and what's coming.
class SunnyHero extends StatelessWidget {
  const SunnyHero({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      children: [
        SunnySun(
          size: 150,
          flow: 0.6,
          interactive: true,
          onMancha: () => showLaManchaSheet(context),
        ),
        Transform.translate(
          offset: const Offset(0, -28),
          child: GlassCard(
            tint: SunnyColors.sol,
            glow: 0.6,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              children: [
                Text(
                  '${l.sunnyTitle} · ${l.sunnyEpithet}'.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppFonts.label(color: SunnyColors.sol),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l.sunnyWakingTitle,
                  textAlign: TextAlign.center,
                  style: AppFonts.display(size: AppFontSize.headline).copyWith(
                    shadows: [
                      Shadow(
                        color: SunnyColors.sol.withValues(alpha: 0.55),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l.sunnyWakingBody,
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    color: AppColors.lunaDim,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A tab of Sunny that isn't built yet (Biblioteca, Buscar): the switch, a
/// small sun and a line about what's coming.
class SunnyWaking extends ConsumerWidget {
  const SunnyWaking.library({super.key}) : _search = false;
  const SunnyWaking.search({super.key}) : _search = true;

  final bool _search;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    var i = 0;
    Widget enter(Widget w) => w
        .animate(delay: (90 * i++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.06, curve: AppMotion.enter, duration: AppMotion.slow);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        top + AppSpacing.lg,
        AppSpacing.page,
        navBarClearance(context),
      ),
      children: [
        enter(const Center(child: AmbienteSwitch())),
        const SizedBox(height: AppSpacing.lg),
        enter(
          const Center(
            child: SunnySun(size: 110, flow: 0.4, interactive: true),
          ),
        ),
        enter(
          GlassCard(
            tint: SunnyColors.sol,
            glow: 0.35,
            child: Row(
              children: [
                Icon(
                  _search
                      ? Icons.travel_explore_rounded
                      : Icons.local_movies_rounded,
                  color: SunnyColors.sol,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.sunnyWakingTitle,
                        style: AppFonts.ui(
                          size: AppFontSize.title,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _search ? l.sunnySearchWaking : l.sunnyLibraryWaking,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        enter(
          Center(
            child: TextButton.icon(
              onPressed: () =>
                  ref.read(ambienteActionsProvider).switchTo(Ambiente.tsuki),
              icon: const Icon(Icons.nightlight_round, size: 18),
              label: Text(l.sunnyBackToTsuki),
              style: TextButton.styleFrom(foregroundColor: AppColors.lunaDim),
            ),
          ),
        ),
      ],
    );
  }
}
