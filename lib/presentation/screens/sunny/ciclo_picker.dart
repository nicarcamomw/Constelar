import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/sunny/ciclo.dart';
import '../../../l10n/l10n.dart';
import '../../state/ciclo_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/celestial.dart';
import '../../widgets/sky/sunny_sun.dart';
import '../../widgets/pressable.dart';

/// How each Ciclo looks and is called.
extension CicloLook on CicloSolar {
  SunnyLook get look => switch (this) {
    CicloSolar.fotosfera => SunnyLook.visible,
    CicloSolar.cromosfera => SunnyLook.plasma,
    CicloSolar.corona => SunnyLook.dorado,
  };

  /// Its own color, for its chip.
  Color get color => switch (this) {
    CicloSolar.fotosfera => SunnyColors.corazon,
    CicloSolar.cromosfera => const Color(0xFFFF5A36),
    CicloSolar.corona => SunnyColors.sol,
  };

  String title(AppLocalizations l) => switch (this) {
    CicloSolar.fotosfera => l.cicloFotosfera,
    CicloSolar.cromosfera => l.cicloCromosfera,
    CicloSolar.corona => l.cicloCorona,
  };

  String body(AppLocalizations l) => switch (this) {
    CicloSolar.fotosfera => l.cicloFotosferaBody,
    CicloSolar.cromosfera => l.cicloCromosferaBody,
    CicloSolar.corona => l.cicloCoronaBody,
  };
}

/// The three Ciclos of Sunny, the one shown and how far the next one is.
class CicloPicker extends ConsumerWidget {
  const CicloPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final standing = ref.watch(solenStandingProvider);
    final shown = ref.watch(cicloSolarProvider);
    final next = CicloSolar.nextAfter(standing.level);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final c in CicloSolar.values) ...[
              if (c != CicloSolar.values.first)
                const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _CicloChip(
                  ciclo: c,
                  open: c.isOpenAt(standing.level),
                  selected: c == shown,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (c.isOpenAt(standing.level)) {
                      ref.read(cicloActionsProvider).choose(c);
                    } else {
                      showCicloPeek(context, c);
                    }
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AnimatedSwitcher(
          duration: AppMotion.fast,
          child: Text(
            shown.body(l),
            key: ValueKey(shown),
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.body,
              color: AppColors.lunaDim,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (next == null)
          Text(
            l.cicloAllOpen,
            textAlign: TextAlign.center,
            style: AppFonts.label(color: SunnyColors.sol),
          )
        else
          _NextCiclo(next: next, standing: standing),
      ],
    );
  }
}

class _CicloChip extends StatelessWidget {
  const _CicloChip({
    required this.ciclo,
    required this.open,
    required this.selected,
    required this.onTap,
  });

  final CicloSolar ciclo;
  final bool open;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final color = ciclo.color;
    return Semantics(
      button: true,
      selected: selected,
      label: '${l.cicloLabel(ciclo.numeral)}, ${ciclo.title(l)}',
      hint: open ? null : l.cicloOpensAt(ciclo.level),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.card,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.move,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.chip + 6),
            color: selected
                ? color.withValues(alpha: 0.18)
                : const Color(0x0DFFFFFF),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.75)
                  : open
                  ? const Color(0x33FFFFFF)
                  : const Color(0x14FFFFFF),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.28),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.cicloLabel(ciclo.numeral).toUpperCase(),
                style: AppFonts.label(
                  color: open ? color : AppColors.lunaFaint,
                ),
              ),
              const SizedBox(height: 2),
              // Whole, shrinking a little before it would be cut.
              if (open)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    ciclo.title(l),
                    maxLines: 1,
                    style: AppFonts.ui(
                      size: AppFontSize.body,
                      weight: FontWeight.w600,
                      color: selected ? AppColors.luna : AppColors.lunaDim,
                    ),
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: AppColors.lunaFaint,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      l.cicloLevel(ciclo.level),
                      style: AppFonts.ui(
                        size: AppFontSize.body,
                        color: AppColors.lunaFaint,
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

/// How far the next Ciclo is: a line and a bar.
class _NextCiclo extends StatelessWidget {
  const _NextCiclo({required this.next, required this.standing});

  final CicloSolar next;
  final SeronStanding standing;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final previous = CicloSolar.values[next.index - 1];
    final from = SeronStanding.levelStart(previous.level);
    final to = SeronStanding.levelStart(next.level);
    final value = ((standing.seron - from) / (to - from)).clamp(0.0, 1.0);
    return Column(
      children: [
        Text(
          l.cicloNext(
            next.numeral,
            next.level,
            formatSeron(to - standing.seron),
          ),
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaFaint,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GlowProgress(value: value, color: next.color, height: 4),
      ],
    );
  }
}

/// A Ciclo just opened: celebrated once, with a way to see it. One slim
/// row: its little sun, what it is, "Verlo", and a cross for later.
class CicloNuevoBanner extends ConsumerWidget {
  const CicloNuevoBanner({super.key, required this.ciclo});

  final CicloSolar ciclo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final actions = ref.read(cicloActionsProvider);
    const ink = Color(0xFF1A0D05);
    return GlassCard(
      tint: ciclo.color,
      glow: 0.6,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          // A glyph in its color, not another live sun: one burning star
          // on Inicio is enough for the phone.
          Icon(Icons.wb_sunny_rounded, size: 22, color: ciclo.color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.cicloNewTitle.toUpperCase(),
                  maxLines: 2,
                  style: AppFonts.label(color: ciclo.color),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l.cicloLabel(ciclo.numeral)} · ${ciclo.title(l)}',
                  maxLines: 2,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ciclo.color.withValues(alpha: 0.9),
              foregroundColor: ink,
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              actions.choose(ciclo);
              actions.celebrated(ciclo);
            },
            child: Text(
              l.cicloNewSee,
              style: AppFonts.ui(weight: FontWeight.w600, color: ink),
            ),
          ),
          IconButton(
            tooltip: l.cicloNewLater,
            visualDensity: VisualDensity.compact,
            onPressed: () => actions.celebrated(ciclo),
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ),
    );
  }
}

/// A locked Ciclo, seen from afar: its sun, veiled, and the level it opens at.
Future<void> showCicloPeek(BuildContext context, CicloSolar ciclo) =>
    showGlassSheet(context, builder: (_) => CicloPeek(ciclo: ciclo));

class CicloPeek extends StatelessWidget {
  const CicloPeek({super.key, required this.ciclo});

  final CicloSolar ciclo;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.cicloLabel(ciclo.numeral).toUpperCase(),
            style: AppFonts.label(color: ciclo.color),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            ciclo.title(l),
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.md),
          // Veiled: dimmer and a little cold, as it isn't yours yet.
          Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0.55,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
                    0.6, 0.3, 0.1, 0, 0, //
                    0.2, 0.6, 0.1, 0, 0, //
                    0.2, 0.3, 0.5, 0, 0, //
                    0, 0, 0, 1, 0,
                  ]),
                  child: SunnySun(size: 130, flow: 0.3, look: ciclo.look),
                ),
              ),
              Icon(
                Icons.lock_outline_rounded,
                size: 28,
                color: AppColors.luna.withValues(alpha: 0.85),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            ciclo.body(l),
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.bodyLg,
              color: AppColors.lunaDim,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l.cicloPeek,
            textAlign: TextAlign.center,
            style: AppFonts.ui(color: AppColors.lunaFaint, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.cicloOpensAt(ciclo.level),
            style: AppFonts.label(color: ciclo.color),
          ),
        ],
      ),
    );
  }
}
