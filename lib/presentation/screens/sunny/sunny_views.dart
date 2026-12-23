import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/logic/body_tone.dart';
import '../../widgets/sky/hour_tone.dart';
import '../../widgets/sky/eclipse_body.dart';
import '../../state/library_providers.dart'
    show clockProvider, hourTurnProvider;
import '../../widgets/glow.dart';
import '../../widgets/metallic_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/ciclo.dart';
import '../../../l10n/l10n.dart';
import '../../state/ciclo_providers.dart';
import '../../state/live_watch.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/sky/home_body.dart';
import '../../widgets/sky/sunny_sun.dart';
import 'cine_card.dart';
import 'ciclo_picker.dart';
import 'la_mancha_sheet.dart';

/// Sunny's body on Inicio: the sun in its Ciclo. A Ciclo that arrives
/// (not the first one shown) comes in with a flare.
class SunnyBody extends ConsumerStatefulWidget {
  const SunnyBody({super.key});

  @override
  ConsumerState<SunnyBody> createState() => _SunnyBodyState();
}

class _SunnyBodyState extends ConsumerState<SunnyBody> {
  CicloSolar? _shown;

  @override
  Widget build(BuildContext context) {
    final ciclo = ref.watch(cicloSolarProvider);
    final arriving = _shown != null && _shown != ciclo;
    _shown = ciclo;
    ref.watch(hourTurnProvider);
    final now = ref.read(clockProvider)();
    return HomeBody(
      light: SunnyColors.sol,
      // Where it is, it stays: only its tone follows the hour.
      child: HourTone(
        tone: BodyTone.sunAt(now),
        // The Moon over it on the day of a real eclipse of the Sun, or held.
        builder: (context, tone) => EclipseBody(
          solar: true,
          size: HomeBody.size,
          now: now,
          tone: tone,
          builder: (context, tone) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 700),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: SunnySun(
              key: ValueKey(ciclo),
              size: HomeBody.size,
              flow: 0.6,
              interactive: true,
              look: ciclo.look,
              flareOnArrival: arriving,
              onMancha: () => showLaManchaSheet(context),
              tone: tone,
            ),
          ),
        ),
      ),
    );
  }
}

/// Inicio in Sunny, under the sun ([SunnyBody]): Solen, a new Ciclo when
/// one opens, and what's coming. Which Ciclo burns is chosen in Perfil.
class SunnyHero extends ConsumerWidget {
  const SunnyHero({super.key, this.withCine = true});

  /// The cinema's card under it. On a wide screen it goes in the other
  /// column.
  final bool withCine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept up to date while Sunny waits out of sight (a paused watch would
    // bring the banner in on the switch's very frame).
    final nuevo = ref.watchLive(cicloNuevoProvider);
    return Column(
      children: [
        const _SolenHero(),
        if (nuevo != null) ...[
          CicloNuevoBanner(ciclo: nuevo),
          const SizedBox(height: AppSpacing.md),
        ],
        if (withCine) ...[
          const CineCard(),
          // Room before what follows (Tu año), as under Tsuki's card.
          const SizedBox(height: AppSpacing.xl),
        ],
      ],
    );
  }
}

/// Sunny's light gathered, as Tsuki's Seron: its name in hammered copper,
/// its number, and the way to the next level. The level itself lives
/// in the avatar's ring, up in the header.
class _SolenHero extends ConsumerWidget {
  const _SolenHero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = ref.watch(solenStandingProvider);
    return Semantics(
      label:
          '${l.solenLevelLine(s.level, formatSeron(s.seron))}. '
          '${l.solenToNext(formatSeron(s.toNextLevel), s.level + 1)}',
      excludeSemantics: true,
      // A node of its own: not read together with the card under it.
      container: true,
      // Tucked under the sun, as Seron's card under the moon.
      child: Transform.translate(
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
              MetallicText(
                l.solenGathered,
                size: AppFontSize.micro,
                label: true,
              ),
              const SizedBox(height: AppSpacing.xs),
              TweenAnimationBuilder<double>(
                tween: Tween(end: s.seron.toDouble()),
                duration: AppMotion.slow * 2,
                curve: AppMotion.enter,
                builder: (context, v, _) => GlowText(
                  formatSeron(v.round()),
                  style: AppFonts.display(
                    size: AppFontSize.hero,
                    weight: FontWeight.w600,
                    color: SunnyColors.corazon,
                  ),
                  glow: SunnyColors.sol.withValues(alpha: 0.6),
                  blur: 24,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.sm,
                  runSpacing: 2,
                  children: [
                    Text(
                      l.levelShort(s.level),
                      style: AppFonts.ui(
                        size: AppFontSize.bodyLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (!s.atTop)
                      Text(
                        l.solenToNext(formatSeron(s.toNextLevel), s.level + 1),
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Paler near the start, deeper orange the further it goes.
              GlowProgress(
                value: s.levelProgress,
                color: SunnyColors.sol,
                ramp: const [
                  SunnyColors.corazon,
                  SunnyColors.sol,
                  SunnyColors.solDeep,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
