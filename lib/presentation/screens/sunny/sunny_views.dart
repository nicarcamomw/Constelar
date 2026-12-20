import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/logic/body_tone.dart';
import '../../widgets/sky/hour_tone.dart';
import '../../widgets/sky/eclipse_body.dart';
import '../../state/library_providers.dart'
    show clockProvider, hourTurnProvider;
import '../../widgets/glow.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/ciclo.dart';
import '../../../l10n/l10n.dart';
import '../../state/ciclo_providers.dart';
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

/// Inicio in Sunny, under the sun ([SunnyBody]): Solen, the Ciclos, and
/// what's coming.
class SunnyHero extends ConsumerWidget {
  const SunnyHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nuevo = ref.watch(cicloNuevoProvider);
    return Column(
      children: [
        const _SolenHero(),
        if (nuevo != null) ...[
          CicloNuevoBanner(ciclo: nuevo),
          const SizedBox(height: AppSpacing.md),
        ],
        const CicloPicker(),
        const SizedBox(height: AppSpacing.lg),
        const CineCard(),
        // Room before what follows (Tu año), as under Tsuki's card.
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

/// Sunny's light gathered, as Tsuki's Seron: its number, its motto in
/// hammered copper, and the way to the next level. The level itself lives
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
              Text(l.solenGathered, style: AppFonts.label()),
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
              const SizedBox(height: 2),
              MetallicText(l.solenTagline),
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
              GlowProgress(value: s.levelProgress, color: SunnyColors.sol),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line in warm metal: copper and orange with bright bands, as if light
/// ran across it. The gradient is the letters' own paint, so it costs no
/// layer and nothing moves.
class MetallicText extends StatelessWidget {
  const MetallicText(this.text, {super.key, this.size = AppFontSize.caption});

  final String text;
  final double size;

  static const _metal = [
    Color(0xFFB0602A), // copper
    Color(0xFFFFC27A), // bright band
    Color(0xFFE8843A), // orange
    Color(0xFFFFE0B0), // highlight
    Color(0xFFD9772F),
    Color(0xFFFFB866),
    Color(0xFFA9582A),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = c.maxWidth.isFinite ? c.maxWidth : 320.0;
      return SizedBox(
        width: width,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style:
              AppFonts.ui(
                size: size,
                weight: FontWeight.w600,
                letterSpacing: 0.3,
              ).copyWith(
                fontStyle: FontStyle.italic,
                foreground: Paint()
                  ..shader =
                      LinearGradient(
                        begin: const Alignment(-1, -0.6),
                        end: const Alignment(1, 0.6),
                        colors: _metal,
                      ).createShader(
                        Rect.fromLTWH(width * 0.08, 0, width * 0.84, size),
                      ),
                shadows: const [
                  Shadow(color: Color(0x66FF8A3D), blurRadius: 10),
                ],
              ),
        ),
      );
    },
  );
}
