import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../sky/starfield.dart';
import '../usurpador/usurpador_visuals.dart';
import 'lore_text.dart';
import 'reading_gutter.dart';

/// The chapter of the Crónica [story] still waits for at [level], or null
/// when it holds nothing back.
CronicaChapter? sealOf(StoryChapter story, int level) {
  final after = story.after;
  if (after == null) return null;
  final chapter = Cronica.chapters[after - 1];
  return chapter.openAt(level) ? null : chapter;
}

/// Between [a] and [b], what's missing to open what they share, without
/// naming a Usurpador the Controller hasn't met.
String missingOfTwo(
  AppLocalizations l,
  Usurpador? a,
  Usurpador? b,
  Set<String> earned,
) {
  final missing = [a, b].where((u) => u == null || !earned.contains(u.id));
  final one = missing.length == 1 ? missing.first : null;
  return one == null
      ? l.lazoLockedBoth
      : l.lazoLockedRarity(l.rarityCode(one.rarity));
}

/// One piece of the lore outside the Crónica (a Lazo, a duel, a
/// brotherhood), to read: what it is, its title, what goes above the words
/// and the words. With [locked], what it waits for instead of them.
class LorePage extends StatelessWidget {
  const LorePage({
    super.key,
    required this.kicker,
    required this.color,
    required this.title,
    required this.paragraphs,
    this.locked,
    this.titleKnown = false,
    this.header = const [],
    this.seed = 97,
  });

  final String kicker;
  final Color color;
  final String title;
  final List<String> paragraphs;
  final String? locked;

  /// Its title shows even while [locked].
  final bool titleKnown;
  final List<Widget> header;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final locked = this.locked;
    final said = locked == null || titleKnown ? title : '???';
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Starfield(seed: seed),
          ListView(
            padding: EdgeInsets.fromLTRB(
              readingGutter(context),
              MediaQuery.paddingOf(context).top + 76,
              readingGutter(context),
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(kicker.toUpperCase(), style: AppFonts.label(color: color)),
              const SizedBox(height: AppSpacing.xs),
              Text(said, style: AppFonts.display(size: AppFontSize.display)),
              ...header,
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                reading: true,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: locked != null
                    ? Text(
                        locked,
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, p) in paragraphs.indexed)
                            Padding(
                              padding: EdgeInsets.only(
                                top: i == 0 ? 0 : AppSpacing.lg,
                              ),
                              child: LoreText(p),
                            ),
                        ],
                      ),
              ).animate().fadeIn(duration: AppMotion.slow),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: said, onceScrolled: true),
        ],
      ),
    );
  }
}

/// A Usurpador's face, or a "?" in the color of its rarity while it hasn't
/// been earned.
class FaceOrUnknown extends StatelessWidget {
  const FaceOrUnknown({
    super.key,
    required this.usurpador,
    required this.known,
    required this.size,
  });

  final Usurpador usurpador;
  final bool known;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (known) return UsurpadorAvatar(usurpador: usurpador, size: size);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.abismo,
        border: Border.all(
          color: usurpador.rarity.color.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        '?',
        textScaler: TextScaler.noScaling,
        style: AppFonts.display(size: size * 0.4, color: AppColors.lunaFaint),
      ),
    );
  }
}
