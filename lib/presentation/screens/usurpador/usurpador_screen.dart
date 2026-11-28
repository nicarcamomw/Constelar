import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../state/library_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../home/home_screen.dart' show formatSeron;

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
    final seron = ref.watch(seronStandingProvider).seron;
    final media = MediaQuery.of(context);
    if (u == null) return const Scaffold(backgroundColor: AppColors.vacio);
    final unlocked = u.unlockedAt(seron);
    final c = u.rarity.color;
    final stageHeight = media.size.height * 0.66;
    final figureHeight = (stageHeight - media.padding.top - 40).clamp(240.0, 720.0);

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 23),
          // The rarity's aura behind the figure.
          Positioned(
            top: -media.size.width * 0.3,
            left: -media.size.width * 0.4,
            right: -media.size.width * 0.4,
            height: stageHeight * 1.2,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [c.withValues(alpha: unlocked ? 0.30 : 0.10), c.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          // The figure stays behind and fades as the story rises over it.
          AnimatedBuilder(
            animation: _scroll,
            builder: (context, child) {
              final o = _scroll.hasClients ? _scroll.offset : 0.0;
              return Positioned(
                top: media.padding.top + 24 - o * 0.35,
                left: 0,
                right: 0,
                height: stageHeight,
                child: Opacity(opacity: (1 - o / (stageHeight * 0.9)).clamp(0.0, 1.0), child: child),
              );
            },
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(bottom: 20, child: PedestalLight(color: c, width: figureHeight * 0.75, strength: unlocked ? 1 : 0.4)),
                Positioned(
                  bottom: 40,
                  child: Floating(
                    child: UsurpadorFigure(usurpador: u, unlocked: unlocked, height: figureHeight, heroTag: 'usurpador-${u.id}'),
                  ),
                ),
              ],
            ),
          ),
          ListView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(AppSpacing.page, stageHeight, AppSpacing.page, media.padding.bottom + AppSpacing.xxl),
            children: [
              _Title(usurpador: u, unlocked: unlocked)
                  .animate()
                  .fadeIn(delay: 200.ms, duration: AppMotion.slow)
                  .slideY(begin: 0.15, curve: AppMotion.enter, duration: AppMotion.slow),
              const SizedBox(height: AppSpacing.lg),
              if (unlocked)
                for (final (i, ch) in u.story.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _Chapter(number: _numerals[i % _numerals.length], chapter: ch, color: c),
                  )
              else
                _Locked(usurpador: u, seron: seron),
            ],
          ),
          Positioned(
            top: media.padding.top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Volver', onTap: () => Navigator.maybePop(context)),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.usurpador, required this.unlocked});
  final Usurpador usurpador;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final u = usurpador;
    final c = u.rarity.color;
    return GlassPanel(
      tint: unlocked ? c : null,
      glow: 0.5,
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.lg),
      child: Column(
        children: [
          RarityBadge(u.rarity, long: true),
          const SizedBox(height: AppSpacing.md),
          if (unlocked) ...[
            Text(u.kanji, style: AppFonts.kanji(size: AppFontSize.headline, color: c)),
            const SizedBox(height: AppSpacing.xs),
            Text(u.name, style: AppFonts.display(size: AppFontSize.hero - 6)),
            const SizedBox(height: AppSpacing.xs),
            Text(u.epithet, textAlign: TextAlign.center, style: AppFonts.ui(size: AppFontSize.bodyLg, color: c, weight: FontWeight.w500)),
          ] else ...[
            Text('Usurpador desconocido', textAlign: TextAlign.center, style: AppFonts.display(size: AppFontSize.headline)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Container(height: 1, color: const Color(0x1ABFD6FF)),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(unlocked ? Icons.emoji_events_rounded : Icons.lock_outline_rounded, size: 16, color: unlocked ? c : AppColors.lunaFaint),
              const SizedBox(width: AppSpacing.sm),
              Text(
                unlocked ? 'Trofeo ganado con ${formatSeron(u.seron)} Seron' : 'Se revela con ${formatSeron(u.seron)} Seron',
                style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chapter extends StatelessWidget {
  const _Chapter({required this.number, required this.chapter, required this.color});
  final String number;
  final StoryChapter chapter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(number, style: AppFonts.display(size: AppFontSize.titleLg, color: color)),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(chapter.title.toUpperCase(), style: AppFonts.label(color: AppColors.lunaDim))),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, p) in chapter.paragraphs.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.md),
              child: Text(p, style: AppFonts.ui(size: AppFontSize.bodyLg + 1, color: AppColors.luna.withValues(alpha: 0.82), height: 1.6)),
            ),
        ],
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked({required this.usurpador, required this.seron});
  final Usurpador usurpador;
  final int seron;

  @override
  Widget build(BuildContext context) {
    final u = usurpador;
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Text('«${u.hint}»', textAlign: TextAlign.center, style: AppFonts.ui(size: AppFontSize.titleLg, color: AppColors.lunaDim, height: 1.4)),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(child: Text('TU SERON', style: AppFonts.label())),
              Text('${formatSeron(seron)} / ${formatSeron(u.seron)}', style: AppFonts.ui(color: AppColors.seron, weight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GlowProgress(value: seron / u.seron),
          const SizedBox(height: AppSpacing.xl),
          Text('${u.story.length} capítulos esperan ser leídos', style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint)),
        ],
      ),
    );
  }
}
