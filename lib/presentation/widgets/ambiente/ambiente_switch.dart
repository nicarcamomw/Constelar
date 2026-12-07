import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/ambiente_providers.dart';
import '../glass/glass.dart';

/// Tsuki (moon) | (sun) Sunny: a pill of glass with a thumb of light that slides to
/// the ambiente the app is in. The new sky opens from the half you touch.
class AmbienteSwitch extends ConsumerWidget {
  const AmbienteSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(ambienteProvider);
    final palette = AmbientPalette.of(context);
    final l = context.l;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: GlassCard(
        radius: AppRadius.pill,
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: SizedBox(
          height: 40,
          child: Stack(
            children: [
              AnimatedAlign(
                duration: AppMotion.slow,
                curve: Curves.easeOutBack,
                alignment: current == Ambiente.tsuki
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: AnimatedContainer(
                    duration: AppMotion.slow,
                    curve: AppMotion.move,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          palette.accent.withValues(alpha: 0.30),
                          palette.accent.withValues(alpha: 0.08),
                        ],
                      ),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: palette.accent.withValues(alpha: 0.25),
                          blurRadius: 18,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _Half(
                      ambiente: Ambiente.tsuki,
                      icon: Icons.nightlight_round,
                      label: l.ambienteTsuki,
                      hint: l.ambienteTsukiHint,
                      light: AppColors.seron,
                      selected: current == Ambiente.tsuki,
                    ),
                  ),
                  Expanded(
                    child: _Half(
                      ambiente: Ambiente.sunny,
                      icon: Icons.wb_sunny_rounded,
                      label: l.ambienteSunny,
                      hint: l.ambienteSunnyHint,
                      light: SunnyColors.sol,
                      selected: current == Ambiente.sunny,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Half extends ConsumerWidget {
  const _Half({
    required this.ambiente,
    required this.icon,
    required this.label,
    required this.hint,
    required this.light,
    required this.selected,
  });

  final Ambiente ambiente;
  final IconData icon;
  final String label;
  final String hint;

  /// Each half keeps its own light: the moon blue, the sun gold.
  final Color light;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $hint',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (selected) return;
          final box = context.findRenderObject() as RenderBox?;
          final from = box?.localToGlobal(box.size.center(Offset.zero));
          HapticFeedback.selectionClick();
          ref.read(ambienteActionsProvider).switchTo(ambiente, from: from);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.1 : 1,
              duration: AppMotion.normal,
              curve: AppMotion.move,
              child: Icon(
                icon,
                size: 18,
                color: selected ? light : AppColors.lunaFaint,
                shadows: selected
                    ? [Shadow(color: light, blurRadius: 12)]
                    : null,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.luna : AppColors.lunaFaint,
                  letterSpacing: 0.4,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
