import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/boveda.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';

/// Which of what a Bóveda keeps is its face: the picture behind its name,
/// and the first of its covers wherever it's listed.
Future<void> showBovedaCoverSheet(BuildContext context, Boveda boveda) =>
    showGlassSheet<void>(context, builder: (_) => _CoverSheet(boveda: boveda));

class _CoverSheet extends ConsumerWidget {
  const _CoverSheet({required this.boveda});
  final Boveda boveda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final now = ref.watch(bovedaProvider(boveda.id)) ?? boveda;
    final items = ref.watch(bovedaItemsProvider(boveda.id));
    final accent = AmbientPalette.forAmbiente(boveda.ambiente).accent;
    final chosen = items.where((i) => i.id == now.coverId).firstOrNull?.id;

    void choose(String? id) {
      HapticFeedback.selectionClick();
      ref.read(bovedaActionsProvider).setCover(boveda, id);
      Navigator.pop(context);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.bovedaCoverChoose,
                style: AppFonts.ui(
                  size: AppFontSize.titleLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              GlassChip(
                label: l.bovedaCoverFirst,
                selected: chosen == null,
                color: accent,
                onTap: () => choose(null),
              ),
            ],
          ),
        ),
        Flexible(
          child: LayoutBuilder(
            builder: (context, box) => GridView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 104,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: bovedaAspect(boveda.ambiente),
              ),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                final on = item.id == chosen;
                return Semantics(
                  button: true,
                  selected: on,
                  label: item.title,
                  excludeSemantics: true,
                  child: Pressable(
                    radius: AppRadius.chip,
                    onTap: () => choose(item.id),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        LayoutBuilder(
                          builder: (context, c) =>
                              BovedaCover(item: item, width: c.maxWidth),
                        ),
                        if (on)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                              border: Border.all(color: accent, width: 3),
                            ),
                            child: Align(
                              alignment: Alignment.topRight,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: BovedaTick(on: true, color: accent),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
