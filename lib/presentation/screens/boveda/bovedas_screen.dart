import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/boveda.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../state/cloud_providers.dart';
import '../../widgets/arrive.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'boveda_sheet.dart';

/// Every Bóveda of the world around: rooms where time stands still, of
/// games in Tsuki, of movies and series in Sunny.
class BovedasScreen extends ConsumerWidget {
  const BovedasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AmbientPalette.of(context);
    final ambiente = palette.ambiente;
    final bovedas = ref.watch(bovedasInProvider(ambiente));
    final phase = ref.watch(syncControllerProvider).phase;
    final l = context.l;

    Future<void> create() async {
      final words = await showBovedaWordsSheet(context, ambiente: ambiente);
      if (words == null) return;
      final made = await ref
          .read(bovedaActionsProvider)
          .create(words.name, ambiente: ambiente, note: words.note);
      // Straight in, to fill it.
      if (context.mounted) unawaited(context.push('/boveda/${made.id}'));
    }

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 61),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 76,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(switch (ambiente) {
                Ambiente.tsuki => l.bovedasIntro,
                Ambiente.sunny => l.bovedasIntroSunny,
              }, style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5)),
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                tint: palette.accent,
                glow: 0.4,
                onTap: () => context.push('/bovedas/publicas'),
                child: Row(
                  children: [
                    Icon(Icons.public_rounded, color: palette.accent),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.bovedasExplore,
                            style: AppFonts.ui(
                              size: AppFontSize.title,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l.bovedasExploreHint,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.lunaFaint,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(l.bovedasOpen.toUpperCase(), style: AppFonts.label()),
              const SizedBox(height: AppSpacing.xs),
              _WithMenuIcon(
                phase == SyncPhase.signedOut || phase == SyncPhase.failed
                    ? '${l.bovedasPublicNote} ${l.bovedaNeedsAccount}'
                    : l.bovedasPublicNote,
              ),
              const SizedBox(height: AppSpacing.md),
              if (bovedas.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: BovedasEmpty(
                    icon: Icons.inventory_2_outlined,
                    text: l.bovedasEmpty,
                  ),
                ),
              for (final (i, b) in bovedas.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Settling(
                    index: i,
                    child: BovedaTile(boveda: b),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: BovedaButton(
                  ambiente: ambiente,
                  label: l.bovedaNew,
                  icon: Icons.add_rounded,
                  onPressed: create,
                ),
              ),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: l.bovedasTitle),
        ],
      ),
    );
  }
}

/// A Bóveda in a list: a few of its covers, its name and how many worlds.
class BovedaTile extends ConsumerWidget {
  const BovedaTile({super.key, required this.boveda});
  final Boveda boveda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(bovedaItemsProvider(boveda.id));
    final accent = AmbientPalette.forAmbiente(boveda.ambiente).accent;
    return GlassCard(
      onTap: () => context.push('/boveda/${boveda.id}'),
      child: Row(
        children: [
          _Covers(
            items: bovedaFaces(boveda, items).take(3).toList(),
            ambiente: boveda.ambiente,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  boveda.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                if (boveda.note case final note?)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(color: AppColors.lunaDim, height: 1.3),
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  bovedaCount(context.l, boveda.ambiente, items.length),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
            ),
          ),
          // Who sees it, at a glance: the open ones in color.
          Tooltip(
            message: boveda.isPublic
                ? context.l.bovedaPublic
                : context.l.bovedaPrivate,
            child: Icon(
              boveda.isPublic
                  ? Icons.public_rounded
                  : Icons.lock_outline_rounded,
              size: 18,
              color: boveda.isPublic ? accent : AppColors.lunaFaint,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Up to three covers fanned out, or an empty room's door.
class _Covers extends StatelessWidget {
  const _Covers({required this.items, required this.ambiente});
  final List<BovedaItem> items;
  final Ambiente ambiente;

  static const _w = 46.0;

  @override
  Widget build(BuildContext context) {
    final height = _w / bovedaAspect(ambiente);
    if (items.isEmpty) {
      final palette = AmbientPalette.forAmbiente(ambiente);
      return Container(
        width: _w,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(color: palette.rimBright),
          color: palette.accent.withValues(alpha: 0.06),
        ),
        child: const Icon(
          Icons.inventory_2_outlined,
          color: AppColors.lunaFaint,
        ),
      );
    }
    return SizedBox(
      width: _w + 12.0 * (items.length - 1),
      height: height,
      child: Stack(
        children: [
          for (final (i, item) in items.reversed.indexed)
            Positioned(
              left: (items.length - 1 - i) * 12.0,
              child: BovedaCover(item: item, width: _w, named: false),
            ),
        ],
      ),
    );
  }
}

/// The note with the menu's own icon where it names it, not a character
/// standing in for it.
class _WithMenuIcon extends StatelessWidget {
  const _WithMenuIcon(this.text, {this.align = TextAlign.start});
  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.ui(color: AppColors.lunaDim, height: 1.4);
    final parts = text.split('⋯');
    return Text.rich(
      textAlign: align,
      TextSpan(
        style: style,
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0)
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: AppColors.luna,
                ),
              ),
            TextSpan(text: part),
          ],
        ],
      ),
    );
  }
}

/// Nothing here yet: its icon over a line, quiet, centered.
class BovedasEmpty extends StatelessWidget {
  const BovedasEmpty({
    super.key,
    required this.icon,
    required this.text,
    this.hint,
  });
  final IconData icon;
  final String text;

  /// What to do about it, if there's something.
  final String? hint;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 32, color: AppColors.lunaFaint),
        const SizedBox(height: AppSpacing.sm),
        Text(
          text,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaDim),
        ),
        if (hint case final hint?) ...[
          const SizedBox(height: AppSpacing.xs),
          _WithMenuIcon(hint, align: TextAlign.center),
        ],
      ],
    ),
  );
}
