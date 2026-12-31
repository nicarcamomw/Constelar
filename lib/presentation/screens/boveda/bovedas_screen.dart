import 'dart:async' show unawaited;
import 'dart:math' as math;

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
import '../../widgets/sliver_by_width.dart';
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
    final shared = ref.watch(publicBovedasOpenProvider);
    final alone = phase == SyncPhase.signedOut || phase == SyncPhase.failed;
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
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  MediaQuery.paddingOf(context).top + 76,
                  AppSpacing.page,
                  shared ? AppSpacing.xl : 0,
                ),
                sliver: SliverToBoxAdapter(
                  child: shared ? const _PublicDoor() : null,
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
                ),
                sliver: bovedas.isEmpty
                    ? SliverToBoxAdapter(
                        child: _First(ambiente: ambiente, onCreate: create),
                      )
                    : SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(
                            child: SectionLabel(l.bovedasOpen),
                          ),
                          // One said to be public that nobody can see yet.
                          if (shared && alone && bovedas.any((b) => b.isPublic))
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.xs,
                                  0,
                                  AppSpacing.xs,
                                  AppSpacing.md,
                                ),
                                child: Text(
                                  l.bovedaNeedsAccount,
                                  style: AppFonts.ui(
                                    color: AppColors.lunaDim,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          _Shelf(bovedas: bovedas),
                        ],
                      ),
              ),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(
            title: l.bovedasTitle,
            actions: [
              GlassIconButton(
                icon: Icons.add_rounded,
                tooltip: l.bovedaNew,
                onTap: create,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The way to everyone's.
class _PublicDoor extends StatelessWidget {
  const _PublicDoor();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    return GlassCard(
      tint: accent,
      glow: 0.4,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: () => context.push('/bovedas/publicas'),
      child: Row(
        children: [
          Icon(Icons.public_rounded, color: accent),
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
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// None yet: what one is, who sees it, and the way to the first.
class _First extends ConsumerWidget {
  const _First({required this.ambiente, required this.onCreate});
  final Ambiente ambiente;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          BovedasEmpty(
            icon: Icons.inventory_2_outlined,
            text: switch (ambiente) {
              Ambiente.tsuki => l.bovedasIntro,
              Ambiente.sunny => l.bovedasIntroSunny,
            },
            hint: ref.watch(publicBovedasOpenProvider)
                ? l.bovedasPublicNote
                : l.bovedaPrivateHint,
          ),
          const SizedBox(height: AppSpacing.lg),
          BovedaButton(
            ambiente: ambiente,
            label: l.bovedaNew,
            icon: Icons.add_rounded,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

/// The Controller's Bóvedas side by side, each row as tall as its words
/// need and made as it comes near.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.bovedas});
  final List<Boveda> bovedas;

  static const _gap = AppSpacing.md;

  @override
  Widget build(BuildContext context) => SliverByWidth(
    builder: (context, width) {
      final letters = MediaQuery.textScalerOf(context).scale(1);
      final least = (width > 600 ? 170.0 : 130.0) * letters.clamp(1.0, 3.0);
      final cols = math.max(1, (width + _gap) ~/ (least + _gap));
      final tile = (width - (cols - 1) * _gap) / cols;
      return SliverList.builder(
        itemCount: (bovedas.length / cols).ceil(),
        itemBuilder: (context, row) {
          final from = row * cols;
          Widget at(int i) => Settling(
            index: i,
            child: BovedaTile(boveda: bovedas[i], width: tile),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: cols == 1
                ? at(from)
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var k = 0; k < cols; k++) ...[
                          if (k > 0) const SizedBox(width: _gap),
                          SizedBox(
                            width: tile,
                            child: from + k < bovedas.length
                                ? at(from + k)
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
          );
        },
      );
    },
  );
}

/// A Bóveda on the shelf: its face and two more of what it keeps, its name,
/// how much there is and who sees it.
class BovedaTile extends ConsumerWidget {
  const BovedaTile({super.key, required this.boveda, required this.width});
  final Boveda boveda;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final items = ref.watch(bovedaItemsProvider(boveda.id));
    final accent = AmbientPalette.forAmbiente(boveda.ambiente).accent;
    final open = boveda.isPublic;
    // Alone in its row (large letters, a narrow phone): the covers at one
    // side, not across the whole of it.
    final wide = width > 240;
    final covers = _Covers(
      items: bovedaFaces(boveda, items).take(3).toList(),
      ambiente: boveda.ambiente,
      width: wide ? 120 : width - AppSpacing.md * 2,
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          boveda.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            weight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                bovedaCount(l, boveda.ambiente, items.length),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaDim,
                ),
              ),
            ),
            // Who sees it, at a glance: the open ones in color.
            if (ref.watch(publicBovedasOpenProvider))
              Tooltip(
                message: open ? l.bovedaPublic : l.bovedaPrivate,
                child: Icon(
                  open ? Icons.public_rounded : Icons.lock_outline_rounded,
                  size: 16,
                  color: open ? accent : AppColors.lunaFaint,
                ),
              ),
          ],
        ),
      ],
    );
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push('/boveda/${boveda.id}'),
      child: wide
          ? Row(
              children: [
                covers,
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: words),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                covers,
                const SizedBox(height: AppSpacing.sm + 2),
                words,
              ],
            ),
    );
  }
}

/// The face large and two more beside it, each at its own shape; a quiet
/// frame where there's none yet.
class _Covers extends StatelessWidget {
  const _Covers({
    required this.items,
    required this.ambiente,
    required this.width,
  });
  final List<BovedaItem> items;
  final Ambiente ambiente;
  final double width;

  static const _gap = 5.0;

  @override
  Widget build(BuildContext context) {
    final aspect = bovedaAspect(ambiente);
    // The two beside it, one over the other, as tall as the face.
    final face = (width - _gap + _gap * aspect / 2) / 1.5;
    final small = width - _gap - face;
    Widget at(int i, double w) => i < items.length
        ? BovedaCover(item: items[i], width: w, named: false)
        : _NoCover(width: w, aspect: aspect, door: i == 0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        at(0, face),
        const SizedBox(width: _gap),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            at(1, small),
            const SizedBox(height: _gap),
            at(2, small),
          ],
        ),
      ],
    );
  }
}

class _NoCover extends StatelessWidget {
  const _NoCover({
    required this.width,
    required this.aspect,
    required this.door,
  });
  final double width, aspect;

  /// Nothing in it at all: an empty room's door.
  final bool door;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: width / aspect,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(width * 0.1),
      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      color: Colors.white.withValues(alpha: 0.03),
    ),
    child: door
        ? const Icon(Icons.inventory_2_outlined, color: AppColors.lunaFaint)
        : null,
  );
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
