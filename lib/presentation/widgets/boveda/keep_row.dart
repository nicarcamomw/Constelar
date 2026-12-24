import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../screens/boveda/boveda_sheet.dart';
import '../../state/boveda_providers.dart';
import '../glass/glass.dart';

/// In a ficha: which Bóvedas keep it, and a way to keep it in one more.
class KeepRow extends ConsumerWidget {
  const KeepRow({
    super.key,
    required this.id,
    this.ambiente = Ambiente.tsuki,
    this.color,
  });

  /// The game's, or the movie's or series'.
  final String id;

  /// Whose Bóvedas: Tsuki's keep games, Sunny's movies and series.
  final Ambiente ambiente;

  /// Its light once kept; without one, the ambiente's second color.
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kept = ref.watch(
      bovedasInProvider(ambiente)
          .select((list) => list.where((b) => b.holds(id)).length),
    );
    final on = kept > 0;
    final color = this.color ?? AmbientPalette.forAmbiente(ambiente).secondary;
    return Semantics(
      button: true,
      child: GlassCard(
        radius: 16,
        padding: EdgeInsets.zero,
        tint: on ? color : null,
        glow: on ? 0.35 : 0,
        onTap: () {
          HapticFeedback.selectionClick();
          showBovedaSheet(context, id, ambiente: ambiente);
        },
        child: AnimatedContainer(
          duration: AppMotion.fast,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? color.withValues(alpha: 0.55) : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                on ? Icons.inventory_2_rounded : Icons.inventory_2_outlined,
                size: 19,
                color: on ? color : AppColors.lunaDim,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  on ? l.inBovedas(kept) : l.bovedaKeep,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    weight: FontWeight.w600,
                    color: on ? AppColors.luna : AppColors.lunaDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
