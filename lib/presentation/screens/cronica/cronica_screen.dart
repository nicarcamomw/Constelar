import '../../../domain/logic/seron.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/lore/lazos.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'lazo_screen.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/lore/lore_text.dart';
import '../../widgets/lore/seron_script.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../../widgets/pressable.dart';

/// The Crónica de Constelar: its tomes, lit as levels go up, and the Lazos
/// outside the main line.
class CronicaScreen extends ConsumerWidget {
  const CronicaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final level = standing.level;
    final open = Cronica.openAt(level);
    // The next one still dark, and how much Seron lights it: where the
    // reading goes on from.
    final next = Cronica.chapters.where((c) => !c.openAt(level)).firstOrNull;
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final spanishOnly = Localizations.localeOf(context).languageCode != 'es';
    var i = 0;
    // Only what the first screen shows: what's below is just there when it
    // scrolls in, with no wait of its own.
    Widget enter(Widget w) {
      final k = i++;
      if (k > 8) return w;
      return w
          .animate(delay: (50 * k).ms)
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
          .slideY(
            begin: 0.05,
            duration: AppMotion.slow,
            curve: AppMotion.enter,
          );
    }

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 83),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 72,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              enter(
                Text(
                  context.l.cronicaIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              enter(
                Text(
                  context.l.cronicaProgress(open, Cronica.chapters.length),
                  style: AppFonts.label(color: AppColors.astral),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              enter(
                GlowProgress(
                  value: open / Cronica.chapters.length,
                  color: AppColors.astral,
                ),
              ),
              if (next != null) ...[
                const SizedBox(height: AppSpacing.sm),
                enter(
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_stories_rounded,
                        size: 16,
                        color: AppColors.lunaFaint,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          context.l.cronicaNext(
                            next.index + 1,
                            next.level,
                            formatSeron(
                              math.max(
                                0,
                                SeronStanding.levelStart(next.level) -
                                    standing.seron,
                              ),
                            ),
                          ),
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaDim,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (spanishOnly) ...[
                const SizedBox(height: AppSpacing.md),
                enter(
                  Text(
                    context.l.cronicaSpanishOnly,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ),
              ],
              for (final tomo in Cronica.tomos) ...[
                const SizedBox(height: AppSpacing.xl),
                enter(_TomoCard(tomo: tomo, level: level)),
              ],
              const SizedBox(height: AppSpacing.xxl),
              enter(
                SectionLabel(
                  context.l.lazosTitle,
                  trailing: SeeAll(
                    label: context.l.lazosMap,
                    color: AppColors.astral,
                    tall: true,
                    onTap: () => context.push('/lazos'),
                  ),
                ),
              ),
              enter(
                Text(
                  context.l.lazosIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              enter(
                Text(
                  context.l.lazosProgress(
                    Lazos.all.where((z) => z.openWith(earned)).length,
                    Lazos.all.length,
                  ),
                  style: AppFonts.label(color: AppColors.astral),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final z in Lazos.all) LazoTile(lazo: z),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: context.l.cronicaTitle),
        ],
      ),
    );
  }
}

class _TomoCard extends ConsumerWidget {
  const _TomoCard({required this.tomo, required this.level});
  final Tomo tomo;
  final int level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lore = loreOf(context, ref);
    final chapters = Cronica.chapters
        .where((c) => identical(c.tomo, tomo))
        .toList();
    final anyOpen = chapters.any((c) => c.openAt(level));
    return GlassCard(
      tint: anyOpen ? AppColors.astral : null,
      glow: anyOpen ? 0.25 : 0,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l.tomoLabel(tomo.numeral).toUpperCase(),
            style: AppFonts.label(color: AppColors.astral),
          ),
          const SizedBox(height: 2),
          Text(
            lore.tomoTitle(tomo),
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          Text(
            lore.tomoSubtitle(tomo),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final c in chapters)
            _ChapterRow(chapter: c, open: c.openAt(level)),
        ],
      ),
    );
  }
}

class _ChapterRow extends ConsumerWidget {
  const _ChapterRow({required this.chapter, required this.open});
  final CronicaChapter chapter;
  final bool open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: open,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: open ? () => context.push('/cronica/${chapter.index}') : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: open
                      ? AppColors.astral.withValues(alpha: 0.18)
                      : const Color(0x0DBFD6FF),
                  border: Border.all(
                    color: open
                        ? AppColors.astral.withValues(alpha: 0.6)
                        : const Color(0x26BFD6FF),
                  ),
                ),
                child: Text(
                  '${chapter.index + 1}',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w700,
                    color: open ? AppColors.luna : AppColors.lunaFaint,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  open
                      ? loreOf(context, ref).chapter(chapter).title
                      : context.l.chapterLocked(chapter.level),
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: open ? FontWeight.w600 : FontWeight.w400,
                    color: open ? AppColors.luna : AppColors.lunaFaint,
                  ),
                ),
              ),
              Icon(
                open ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One chapter of the Crónica, to read.
class CronicaChapterScreen extends ConsumerWidget {
  const CronicaChapterScreen({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(seronStandingProvider).level;
    if (index < 0 || index >= Cronica.chapters.length) {
      return const GonePage();
    }
    final c = Cronica.chapters[index];
    final open = c.openAt(level);
    final said = loreOf(context, ref).chapter(c);
    // Whose own story goes on from here, of those already earned.
    final earned = ref.watch(earnedByIdProvider);
    final goesOn = [
      if (open)
        for (final u in UsurpadorCatalog.all)
          if (earned.containsKey(u.id) &&
              u.story.any((ch) => ch.after == index + 1))
            u,
    ];
    final hasPrev = index > 0;
    final hasNext =
        index + 1 < Cronica.chapters.length &&
        Cronica.chapters[index + 1].openAt(level);

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 89),
          ListView(
            key: ValueKey(index),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 76,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(
                '${context.l.tomoLabel(c.tomo.numeral)} · ${context.l.chapterLabel(index + 1)}'
                    .toUpperCase(),
                style: AppFonts.label(color: AppColors.astral),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                open ? said.title : '???',
                style: AppFonts.display(size: AppFontSize.display),
              ),
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                reading: true,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: open
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, p) in said.paragraphs.indexed)
                            Padding(
                              padding: EdgeInsets.only(
                                top: i == 0 ? 0 : AppSpacing.lg,
                              ),
                              child: p == Cronica.trueNameMark
                                  // The true name: drawn, never written.
                                  ? const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: AppSpacing.md,
                                      ),
                                      child: _TrueNameSeen(
                                        child: Center(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: SeronName(height: 44),
                                          ),
                                        ),
                                      ),
                                    )
                                  : LoreText(p),
                            ),
                        ],
                      )
                    : Text(
                        context.l.chapterLocked(c.level),
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
              ).animate(key: ValueKey(index)).fadeIn(duration: AppMotion.slow),
              const SizedBox(height: AppSpacing.xl),
              if (goesOn.isNotEmpty) ...[
                SectionLabel(context.l.cronicaGoesOn),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [for (final u in goesOn) _GoesOnWith(usurpador: u)],
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
              if (open && index + 1 == Cronica.chapters.length)
                Center(
                  child: SeronButton(
                    label: context.l.transcendTitle,
                    icon: Icons.auto_awesome_rounded,
                    onPressed: () => context.push('/trascender'),
                  ),
                )
              else if (open && !hasNext && index + 1 < Cronica.chapters.length)
                Text(
                  context.l.chapterLocked(Cronica.chapters[index + 1].level),
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(color: AppColors.lunaFaint),
                ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  if (hasPrev)
                    TextButton.icon(
                      onPressed: () =>
                          context.pushReplacement('/cronica/${index - 1}'),
                      icon: const Icon(
                        Icons.chevron_left_rounded,
                        color: AppColors.lunaDim,
                      ),
                      label: Text(
                        context.l.previousChapter,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
                    ),
                  const Spacer(),
                  if (hasNext)
                    SeronButton(
                      label: context.l.nextChapter,
                      icon: Icons.chevron_right_rounded,
                      onPressed: () =>
                          context.pushReplacement('/cronica/${index + 1}'),
                    ),
                ],
              ),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: open ? said.title : '???', onceScrolled: true),
        ],
      ),
    );
  }
}

/// A Usurpador whose own story goes on from the chapter just read.
class _GoesOnWith extends ConsumerWidget {
  const _GoesOnWith({required this.usurpador});
  final Usurpador usurpador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = usurpador;
    return Semantics(
      button: true,
      child: GlassCard(
        tint: u.rarity.color,
        glow: 0.2,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        onTap: () => context.push('/usurpador/${u.id}'),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UsurpadorAvatar(usurpador: u, size: 32),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                loreOf(context, ref).name(u),
                style: AppFonts.ui(weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Marks the true name as known once it has been on screen: scrolled to,
/// not just built further down the page.
class _TrueNameSeen extends ConsumerStatefulWidget {
  const _TrueNameSeen({required this.child});
  final Widget child;

  @override
  ConsumerState<_TrueNameSeen> createState() => _TrueNameSeenState();
}

class _TrueNameSeenState extends ConsumerState<_TrueNameSeen> {
  ScrollPosition? _position;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_soon);
      _position = position?..addListener(_soon);
    }
    _soon();
  }

  // A scroll is heard before the list lays out again: look after the frame.
  bool _waiting = false;
  void _soon() {
    if (_waiting || _done) return;
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      _check();
    });
  }

  void _check() {
    if (_done || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;
    // Seen once most of it is up on the screen.
    if (top + box.size.height * 0.6 < screen && top + box.size.height > 0) {
      _done = true;
      _position?.removeListener(_soon);
      markTrueNameKnown(ref);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_soon);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
