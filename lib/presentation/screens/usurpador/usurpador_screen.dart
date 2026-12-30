import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/lore/cronica_sunny.dart';
import '../../../domain/lore/duelos.dart';
import '../../../domain/lore/hermandades.dart';
import '../../../domain/lore/lazos.dart';
import '../../../domain/usurpadores/naturaleza.dart';
import '../../../domain/usurpadores/casa.dart';
import '../../../domain/usurpadores/requirement.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/lore/lore_text.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../cronica/duelo_screen.dart';
import '../cronica/hermandad_screen.dart';
import '../cronica/lazo_screen.dart';
import '../cronica/lazos_screen.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/lore/reading_gutter.dart';

const _numerals = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X'];

/// A Usurpador, full screen: the figure standing in its light, and below,
/// rising over it as you scroll, its story.
class UsurpadorScreen extends ConsumerStatefulWidget {
  const UsurpadorScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<UsurpadorScreen> createState() => _UsurpadorScreenState();
}

class _UsurpadorScreenState extends ConsumerState<UsurpadorScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = UsurpadorCatalog.byId(widget.id);
    final earned = ref.watch(earnedByIdProvider)[widget.id];
    final progress = ref.watch(controllerProgressProvider);
    if (u == null) return const GonePage();
    final unlocked = earned != null;
    final c = u.rarity.color;
    final stageHeight = MediaQuery.sizeOf(context).height * 0.66;
    final figureHeight = (stageHeight - MediaQuery.paddingOf(context).top - 40)
        .clamp(240.0, 720.0);

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 23),
          // The rarity's aura behind the figure.
          Positioned(
            top: -MediaQuery.sizeOf(context).width * 0.3,
            left: -MediaQuery.sizeOf(context).width * 0.4,
            right: -MediaQuery.sizeOf(context).width * 0.4,
            height: stageHeight * 1.2,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      c.withValues(alpha: unlocked ? 0.30 : 0.10),
                      c.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The figure stays behind and fades as the story rises over it:
          // moved and faded while painting, never laid out again, and not
          // painted at all once gone.
          Positioned(
            top: MediaQuery.paddingOf(context).top + 24,
            left: 0,
            right: 0,
            height: stageHeight,
            child: AnimatedBuilder(
              animation: _scroll,
              builder: (context, child) {
                final o = _scroll.hasClients ? _scroll.offset : 0.0;
                final fade = (1 - o / (stageHeight * 0.9)).clamp(0.0, 1.0);
                return Transform.translate(
                  offset: Offset(0, -o * 0.35),
                  child: Opacity(opacity: fade, child: child),
                );
              },
              child: RepaintBoundary(
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned(
                      bottom: 20,
                      child: PedestalLight(
                        color: c,
                        width: figureHeight * 0.75,
                        strength: unlocked ? 1 : 0.4,
                      ),
                    ),
                    Positioned(
                      bottom: 40,
                      child: Floating(
                        child: UsurpadorFigure(
                          usurpador: u,
                          unlocked: unlocked,
                          height: figureHeight,
                          heroTag: 'usurpador-${u.id}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ListView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              readingGutter(context),
              stageHeight,
              readingGutter(context),
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              _Title(usurpador: u, earnedAt: earned?.earnedAt)
                  .animate()
                  .fadeIn(delay: 200.ms, duration: AppMotion.slow)
                  .slideY(
                    begin: 0.15,
                    curve: AppMotion.enter,
                    duration: AppMotion.slow,
                  ),
              const SizedBox(height: AppSpacing.lg),
              if (unlocked) ...[
                _WearPortrait(usurpador: u),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (unlocked && u.story.isEmpty)
                GlassCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    context.l.storyComing,
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      color: AppColors.lunaDim,
                      height: 1.5,
                    ),
                  ),
                )
              else if (unlocked) ...[
                for (final (i, ch) in loreOf(context, ref).story(u).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _Chapter(
                      number: _numerals[i % _numerals.length],
                      chapter: ch,
                      color: c,
                    ),
                  ),
                if (Lazos.of(u.id).isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SectionLabel(
                    context.l.lazosTitle,
                    trailing: SeeAll(
                      label: context.l.lazosMap,
                      color: c,
                      tall: true,
                      onTap: () => context.push('/lazos'),
                    ),
                  ),
                  for (final z in Lazos.of(u.id)) LazoTile(lazo: z),
                ],
                if (Duelos.of(u.id).isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SectionLabel(context.l.duelosTitle),
                  for (final d in Duelos.of(u.id)) DueloTile(duelo: d),
                ],
                if (Hermandades.of(u.id).isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SectionLabel(context.l.hermandadesTitle),
                  for (final h in Hermandades.of(u.id))
                    HermandadTile(hermandad: h),
                ],
              ] else
                _Locked(usurpador: u, progress: progress),
            ],
          ),
          const TopScrim(),
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: context.l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wear this Usurpador's face as the Controller's avatar.
class _WearPortrait extends ConsumerWidget {
  const _WearPortrait({required this.usurpador});
  final Usurpador usurpador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wearing = ref.watch(avatarUsurpadorProvider)?.id == usurpador.id;
    final c = usurpador.rarity.color;
    return GlassCard(
      tint: wearing ? c : null,
      glow: wearing ? 0.4 : 0,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: wearing
          ? null
          : () => ref.read(avatarActionsProvider).wear(usurpador.id),
      child: Row(
        children: [
          UsurpadorAvatar(usurpador: usurpador, size: 40),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              wearing ? context.l.avatarWearing : context.l.avatarUse,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                weight: FontWeight.w600,
              ),
            ),
          ),
          Icon(
            wearing
                ? Icons.check_circle_rounded
                : Icons.face_retouching_natural_rounded,
            color: wearing ? c : AppColors.lunaDim,
          ),
        ],
      ),
    );
  }
}

/// Their class, their power and their lineage, side by side; one under the
/// other when the letters don't leave room.
class _What extends StatelessWidget {
  const _What({required this.id, required this.what});
  final String id;
  final Naturaleza what;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget one(String label, String said) => MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppFonts.label(color: AppColors.lunaFaint),
          ),
          const SizedBox(height: 2),
          Text(
            said,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.body,
              weight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
    final all = [
      one(l.claseLabel, l.claseOf(id)),
      one(
        l.poderLabel,
        // One under the other: a dot between them could end up alone.
        what.poderes.map((p) => l.poderName(p.name)).join('\n'),
      ),
      one(l.linajeLabel, l.linajeName(what.linaje.name)),
    ];
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        children: [
          for (final (i, w) in all.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            w,
          ],
        ],
      );
    }
    // A table: each column as wide as its longest word at least, so
    // "Tecnomancia" isn't cut in two on a narrow phone.
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
      children: [
        TableRow(
          children: [
            for (final w in all)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: w,
              ),
          ],
        ),
      ],
    );
  }
}

class _Title extends ConsumerWidget {
  const _Title({required this.usurpador, required this.earnedAt});
  final Usurpador usurpador;
  final DateTime? earnedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = usurpador;
    final lore = loreOf(context, ref);
    final unlocked = earnedAt != null;
    final c = u.rarity.color;
    return GlassPanel(
      // Frosted: it sits over what keeps moving, and a live blur would be
      // worked out again on every frame.
      frosted: true,
      tint: unlocked ? c : null,
      glow: 0.5,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          RarityBadge(u.rarity, long: true),
          const SizedBox(height: AppSpacing.md),
          if (unlocked) ...[
            Text(
              u.kanji,
              style: AppFonts.kanji(size: AppFontSize.headline, color: c),
            ),
            const SizedBox(height: AppSpacing.xs),
            // One line, smaller if it has to be: Japanese would break a long
            // name anywhere and leave its last letter alone.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                lore.name(u),
                style: AppFonts.display(size: AppFontSize.hero - 6),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              lore.epithet(u),
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: c,
                weight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            CasaTag(u.casa),
            if (Naturaleza.of[u.id] case final what?) ...[
              const SizedBox(height: AppSpacing.lg),
              _What(id: u.id, what: what),
            ],
          ] else ...[
            Text(
              context.l.unknownUsurpador,
              textAlign: TextAlign.center,
              style: AppFonts.display(size: AppFontSize.headline),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Container(height: 1, color: const Color(0x1ABFD6FF)),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                unlocked
                    ? Icons.emoji_events_rounded
                    : Icons.lock_outline_rounded,
                size: 16,
                color: unlocked ? c : AppColors.lunaFaint,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  unlocked
                      ? context.l.trophyEarnedOn(formatDay(earnedAt!))
                      : context.l.trophyToReveal,
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chapter extends ConsumerWidget {
  const _Chapter({
    required this.number,
    required this.chapter,
    required this.color,
  });
  final String number;
  final StoryChapter chapter;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The closing chapter waits for the Crónica to tell its part first; the
    // one about a house in Sunny, for the white wall.
    final onWall = chapter.afterSunny != null;
    final from = switch (chapter) {
      StoryChapter(:final after?) => Cronica.chapters[after - 1],
      StoryChapter(:final afterSunny?) => CronicaSunny.chapters[afterSunny - 1],
      _ => null,
    };
    if (from != null) {
      final standing = ref.watch(
        onWall ? solenStandingProvider : seronStandingProvider,
      );
      if (!from.openAt(standing.level)) {
        return _SealedChapter(
          number: number,
          from: from,
          onWall: onWall,
          color: color,
        );
      }
    }
    return GlassCard(
      reading: true,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                number,
                style: AppFonts.display(
                  size: AppFontSize.titleLg,
                  color: color,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  chapter.title.toUpperCase(),
                  style: AppFonts.label(color: AppColors.lunaDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, p) in chapter.paragraphs.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.md),
              child: LoreText(p, height: 1.6),
            ),
          if (from != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push(
                  '${onWall ? '/pared' : '/cronica'}/${from.index}',
                ),
                icon: Icon(
                  onWall ? Icons.wb_sunny_rounded : Icons.auto_stories_rounded,
                  size: 16,
                  color: AppColors.lunaDim,
                ),
                label: Text(
                  onWall
                      ? context.l.storyFromPared(from.index + 1)
                      : context.l.storyFromCronica(from.index + 1),
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A chapter while its half of the Crónica hasn't got there: what it waits
/// for, without its title, which would already say too much.
class _SealedChapter extends StatelessWidget {
  const _SealedChapter({
    required this.number,
    required this.from,
    required this.onWall,
    required this.color,
  });
  final String number;
  final CronicaChapter from;

  /// [from] is on Sunny's white wall, not in Sora's vitrales.
  final bool onWall;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => context.push(onWall ? '/pared' : '/cronica'),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        children: [
          Text(
            number,
            style: AppFonts.display(
              size: AppFontSize.titleLg,
              color: color.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              onWall
                  ? context.l.storySealedPared(from.index + 1, from.level)
                  : context.l.storySealed(from.index + 1, from.level),
              style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: AppColors.lunaFaint,
          ),
        ],
      ),
    );
  }
}

class _Locked extends ConsumerWidget {
  const _Locked({required this.usurpador, required this.progress});
  final Usurpador usurpador;
  final ControllerProgress? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = usurpador;
    final p = progress;
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Text(
            '«${loreOf(context, ref).hint(u)}»',
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              color: AppColors.lunaDim,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              context.l.toRevealIt.toUpperCase(),
              style: AppFonts.label(),
            ),
          ),
          for (final r in u.requirements) ...[
            const SizedBox(height: AppSpacing.lg),
            _RequirementRow(requirement: r, progress: p),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(
            u.story.isEmpty
                ? context.l.storyComing
                : context.l.chaptersWaiting(u.story.length),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.requirement, required this.progress});
  final Requirement requirement;
  final ControllerProgress? progress;

  @override
  Widget build(BuildContext context) {
    final r = requirement;
    final p = progress;
    final current = p == null ? 0 : r.current(p);
    final done = p != null && r.isMet(p);
    final shown = current > r.target ? r.target : current;
    final unit = r.kind.isEnergy ? formatSeron : (int n) => '$n';
    final light = done
        ? AppColors.terminado
        : (r.kind.isSunny ? SunnyColors.sol : AppColors.seron);
    return Column(
      children: [
        Row(
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: done ? AppColors.terminado : AppColors.lunaFaint,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                context.l.requirement(r),
                style: AppFonts.ui(
                  color: done ? AppColors.luna : AppColors.lunaDim,
                ),
              ),
            ),
            Text(
              '${unit(shown)} / ${unit(r.target)}',
              style: AppFonts.ui(color: light, weight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GlowProgress(value: p == null ? 0 : r.progress(p), color: light),
      ],
    );
  }
}
