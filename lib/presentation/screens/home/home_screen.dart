import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../navigation/app_shell.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/sky/tsuki_moon.dart';

/// Inicio: Tsuki drinking your Seron, what you're playing, your Travesía.
/// Figures are sample data until the library lands (Fase 1).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    var i = 0;
    Widget enter(Widget w) => w
        .animate(delay: (80 * i++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.06, curve: AppMotion.enter, duration: AppMotion.slow);

    return ListView(
      padding: EdgeInsets.fromLTRB(AppSpacing.page, top + AppSpacing.lg, AppSpacing.page, navBarClearance(context)),
      children: [
        enter(const _Header()),
        const SizedBox(height: AppSpacing.sm),
        enter(const _SeronHero()),
        const SizedBox(height: AppSpacing.lg),
        enter(const _SectionLabel('Jugando ahora')),
        const SizedBox(height: AppSpacing.sm),
        enter(const _NowPlaying()),
        const SizedBox(height: AppSpacing.lg),
        enter(const _SectionLabel('Travesía de la semana')),
        const SizedBox(height: AppSpacing.sm),
        enter(const _Travesia()),
        const SizedBox(height: AppSpacing.lg),
        enter(const _Stats()),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CONSTELAR', style: AppFonts.display(size: AppFontSize.titleLg, letterSpacing: 4)),
              const SizedBox(height: 2),
              Text('Buenas noches, Controlador', style: AppFonts.ui(color: AppColors.lunaDim)),
            ],
          ),
        ),
        // The equipped mask will sit here (Fase 3).
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [AppColors.nebulosa, AppColors.abismo]),
            border: Border.all(color: AppColors.seron.withValues(alpha: 0.5)),
            boxShadow: [BoxShadow(color: AppColors.seron.withValues(alpha: 0.25), blurRadius: 16)],
          ),
          alignment: Alignment.center,
          child: Text('面', style: AppFonts.kanji(size: 20, color: AppColors.luna)),
        ),
      ],
    );
  }
}

class _SeronHero extends StatelessWidget {
  const _SeronHero();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const TsukiMoon(size: 150, flow: 0.8),
        Transform.translate(
          offset: const Offset(0, -28),
          child: GlassCard(
            tint: AppColors.seron,
            glow: 0.6,
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xl),
            child: Column(
              children: [
                Text('SERON ACUMULADO', style: AppFonts.label()),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '12.480',
                      style: AppFonts.display(size: AppFontSize.hero, weight: FontWeight.w600).copyWith(
                        shadows: [Shadow(color: AppColors.seron.withValues(alpha: 0.6), blurRadius: 24)],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text('+640 esta semana', style: AppFonts.ui(color: AppColors.seron, weight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Text('Viajero', style: AppFonts.ui(size: AppFontSize.bodyLg, weight: FontWeight.w600)),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Nv. 7', style: AppFonts.ui(color: AppColors.lunaFaint)),
                    const Spacer(),
                    Text('1.520 para Cartógrafo', style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const GlowProgress(value: 0.68),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xs),
        child: Text(text.toUpperCase(), style: AppFonts.label()),
      );
}

/// A cover stand-in until IGDB covers arrive: a little nebula with initials.
class _CoverOrb extends StatelessWidget {
  const _CoverOrb({required this.initials, required this.color});
  final String initials;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 84,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.chip + 4),
        gradient: RadialGradient(
          center: const Alignment(-0.4, -0.6),
          radius: 1.2,
          colors: [color.withValues(alpha: 0.9), AppColors.nebulosa, AppColors.vacio],
        ),
        border: Border.all(color: const Color(0x33FFFFFF)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18, spreadRadius: -4)],
      ),
      alignment: Alignment.center,
      child: Text(initials, style: AppFonts.display(size: AppFontSize.titleLg)),
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () {},
      child: Row(
        children: [
          const _CoverOrb(initials: 'HK', color: AppColors.seron),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hollow Knight', style: AppFonts.ui(size: AppFontSize.titleLg, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('Metroidvania · 31 h', style: AppFonts.ui(color: AppColors.lunaDim)),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Expanded(child: GlowProgress(value: 0.62, height: 4)),
                    const SizedBox(width: AppSpacing.md),
                    Text('62 %', style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.seron, weight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Travesia extends StatelessWidget {
  const _Travesia();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.astral,
      glow: 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.astral.withValues(alpha: 0.15),
                  border: Border.all(color: AppColors.astral.withValues(alpha: 0.4)),
                ),
                child: const Icon(Icons.explore_rounded, size: 18, color: AppColors.astral),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text('Despierta un mundo dormido',
                    style: AppFonts.ui(size: AppFontSize.title, weight: FontWeight.w600)),
              ),
              Text('+300', style: AppFonts.ui(color: AppColors.seron, weight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Juega 3 horas un pendiente de tu biblioteca.', style: AppFonts.ui(color: AppColors.lunaDim)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Expanded(child: GlowProgress(value: 0.4, color: AppColors.astral, height: 4)),
              const SizedBox(width: AppSpacing.md),
              Text('1,2 / 3 h', style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Quedan 4 días', style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint)),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label, Color color) => Expanded(
          child: GlassCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.md),
            child: Column(
              children: [
                Text(value, style: AppFonts.display(size: AppFontSize.headline, color: color)),
                const SizedBox(height: AppSpacing.xs),
                Text(label, textAlign: TextAlign.center, style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        stat('24', 'Estrellas', AppColors.terminado),
        const SizedBox(width: AppSpacing.md),
        stat('5', '100 %', AppColors.completo),
        const SizedBox(width: AppSpacing.md),
        stat('17', 'Sin cosechar', AppColors.pendiente),
      ],
    );
  }
}
