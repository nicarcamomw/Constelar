import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/boveda.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/pop_if_shown.dart';
import '../../state/boveda_providers.dart';
import '../../widgets/arrive.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sliver_by_width.dart';
import '../../widgets/library/priority_sheet.dart';
import 'boveda_cover_sheet.dart';
import 'boveda_picker.dart';
import 'boveda_sheet.dart';
import '../../widgets/pressable.dart';

/// One Bóveda, open: its worlds, still, to look at.
class BovedaScreen extends ConsumerWidget {
  const BovedaScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boveda = ref.watch(bovedaProvider(id));
    final items = ref.watch(bovedaItemsProvider(id));
    final ambiente = boveda?.ambiente ?? AmbientScope.of(context);
    final palette = AmbientPalette.forAmbiente(ambiente);
    final l = context.l;

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 67),
          if (boveda != null)
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: BovedaHeader(
                    face: bovedaFaces(boveda, items).firstOrNull,
                    label: l.bovedasTitle,
                    name: boveda.name,
                    note: boveda.note,
                    accent: palette.accent,
                    below: [
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  bovedaCount(l, ambiente, items.length),
                                  style: AppFonts.ui(color: AppColors.lunaDim),
                                ),
                                _Visibility(boveda: boveda),
                                if (boveda.note == null && items.isNotEmpty)
                                  _AddNote(
                                    onTap: () => _words(
                                      context,
                                      ref,
                                      boveda,
                                      onNote: true,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          // Empty, its card has the button.
                          if (items.isNotEmpty)
                            GlassChip(
                              icon: Icons.add_rounded,
                              label: l.add,
                              selected: true,
                              color: palette.accent,
                              onTap: () => showBovedaPicker(context, boveda),
                            ),
                        ],
                      ),
                      if (items.isEmpty) ...[
                        const SizedBox(height: AppSpacing.xl),
                        GlassCard(
                          child: Column(
                            children: [
                              Text(
                                boveda.isSunny
                                    ? l.bovedaEmptySunny
                                    : l.bovedaEmpty,
                                textAlign: TextAlign.center,
                                style: AppFonts.ui(
                                  color: AppColors.lunaDim,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              BovedaButton(
                                ambiente: ambiente,
                                label: l.add,
                                icon: Icons.add_rounded,
                                onPressed: () =>
                                    showBovedaPicker(context, boveda),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
                  ),
                  sliver: SliverByWidth(
                    builder: (context, width) => SliverGrid.builder(
                      itemCount: items.length,
                      gridDelegate: bovedaGrid(
                        context,
                        width,
                        aspect: bovedaAspect(ambiente),
                      ),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        return Settling(
                          index: i,
                          child: BovedaCell(
                            item: item,
                            onTap: () => context.push(item.route),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          if (boveda == null && ref.watch(bovedasProvider).hasValue)
            const GoneNote(),
          const TopScrim(firm: true),
          ScreenTopBar(
            title: boveda?.name ?? '',
            onceScrolled: true,
            actions: [
              if (boveda != null)
                GlassIconButton(
                  icon: Icons.more_horiz_rounded,
                  tooltip: l.moreOptions,
                  onTap: () => _options(context, ref, boveda),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _options(
    BuildContext context,
    WidgetRef ref,
    Boveda boveda,
  ) async {
    final l = context.l;
    final accent = AmbientPalette.forAmbiente(boveda.ambiente).accent;
    final items = ref.read(bovedaItemsProvider(boveda.id));
    Widget option(
      _Option option,
      IconData icon,
      String label, {
      String? hint,
      Color? color,
    }) => Builder(
      builder: (context) => ListTile(
        leading: Icon(icon, color: color ?? accent),
        title: Text(label, style: AppFonts.ui()),
        subtitle: hint == null
            ? null
            : Text(
                hint,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
        onTap: () => Navigator.pop(context, option),
      ),
    );
    final picked = await showGlassSheet<_Option>(
      context,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            option(_Option.words, Icons.edit_rounded, l.bovedaWords),
            // With one there's nothing to choose from, nor to put in order.
            if (items.length > 1) ...[
              option(
                _Option.cover,
                Icons.wallpaper_rounded,
                l.bovedaCoverChoose,
              ),
              option(_Option.order, Icons.swap_vert_rounded, l.bovedaOrder),
            ],
            boveda.isPublic
                ? option(
                    _Option.open,
                    Icons.lock_outline_rounded,
                    l.bovedaMakePrivate,
                    hint: l.bovedaPrivateHint,
                  )
                : option(
                    _Option.open,
                    Icons.public_rounded,
                    l.bovedaMakePublic,
                    hint: l.bovedaPublicHint,
                  ),
            option(
              _Option.delete,
              Icons.delete_outline_rounded,
              l.bovedaDelete,
              color: const Color(0xFFFF8A9A),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || picked == null) return;
    final actions = ref.read(bovedaActionsProvider);
    switch (picked) {
      case _Option.words:
        await _words(context, ref, boveda);
      case _Option.cover:
        await showBovedaCoverSheet(context, boveda);
      case _Option.order:
        await showPrioritySheet<BovedaItem>(
          context,
          title: l.bovedaOrder,
          hint: l.bovedaOrderHint,
          items: items,
          idOf: (i) => i.id,
          rowOf: (i) => PriorityRow(
            title: i.title,
            picture: BovedaCover(item: i, width: 40, named: false),
          ),
          accent: accent,
          lifted: AmbientPalette.forAmbiente(boveda.ambiente).raised,
          onOrder: (ids) => actions.setOrder(boveda, ids),
        );
      case _Option.open:
        await actions.setPublic(boveda, !boveda.isPublic);
      case _Option.delete:
        final ok = await showGlassConfirm(
          context,
          title: l.bovedaDeleteTitle(boveda.name),
          message: boveda.isSunny
              ? l.bovedaDeleteBodySunny
              : l.bovedaDeleteBody,
          confirm: l.remove,
          confirmColor: const Color(0xFFFF8A9A),
        );
        if (!ok || !context.mounted) return;
        var kept = false;
        showGlassSnack(
          context,
          l.bovedaDeleted(boveda.name),
          icon: Icons.delete_outline_rounded,
          action: l.undo,
          onAction: () {
            kept = true;
            actions.restore(boveda);
          },
        );
        // Out of sight first: taken out under it, the page said it was gone
        // while it slid away.
        final gone = ModalRoute.of(context)?.completed;
        popIfShown(context);
        await gone;
        if (!kept) await actions.delete(boveda);
    }
  }
}

/// What the menu of a Bóveda offers.
enum _Option { words, cover, order, open, delete }

Future<void> _words(
  BuildContext context,
  WidgetRef ref,
  Boveda boveda, {
  bool onNote = false,
}) async {
  final words = await showBovedaWordsSheet(
    context,
    ambiente: boveda.ambiente,
    of: boveda,
    onNote: onNote,
  );
  if (words == null) return;
  await ref
      .read(bovedaActionsProvider)
      .describe(boveda, words.name, words.note);
}

/// Public or private, at a glance; a tap switches it.
class _Visibility extends ConsumerWidget {
  const _Visibility({required this.boveda});
  final Boveda boveda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final open = boveda.isPublic;
    final color = open
        ? AmbientPalette.forAmbiente(boveda.ambiente).accent
        : AppColors.lunaDim;
    return Tooltip(
      message: open ? l.bovedaPublicHint : l.bovedaPrivateHint,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: () => ref.read(bovedaActionsProvider).setPublic(boveda, !open),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                open ? Icons.public_rounded : Icons.lock_outline_rounded,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                open ? l.bovedaPublic : l.bovedaPrivate,
                style: AppFonts.ui(size: AppFontSize.caption, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A quiet way to say what it's about, while nothing is said.
class _AddNote extends StatelessWidget {
  const _AddNote({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      radius: AppRadius.pill,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.notes_rounded,
              size: 15,
              color: AppColors.lunaFaint,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                context.l.bovedaNoteAdd,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
