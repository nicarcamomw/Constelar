import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game_filters.dart' show GameEra, GameSort;
import '../../../domain/logic/festivity.dart';
import '../../../domain/logic/search_intent.dart';
import '../../../l10n/l10n.dart';
import '../pressable.dart';
import '../season/festivity_glyph.dart';

/// What a search describes, in a few words: "Navidad · Terror · Antes de
/// 1990". Each world names its own genres, eras and orders, and [kind] and
/// [places] (the consoles, a service) if it has them.
String intentLabel(
  AppLocalizations l,
  SearchIntent i, {
  required String Function(String genre) genre,
  required String Function(GameEra era) era,
  required String Function(GameSort sort) sort,
  String? kind,
  Iterable<String> places = const [],
}) => [
  ?kind,
  if (i.festivity case final f?) festivityName(l, f),
  if (i.genre case final g?) genre(g),
  ...places,
  if (i.era case final e?) era(e),
  if (i.sort case final s?) sort(s),
].join(' · ');

/// Over Buscar's results, when the words describe something: what they were
/// understood as, a tap from searching them as a title
/// ([IntentLine.understood]); or, when they may well be a title, what else
/// they might mean, a tap away ([IntentLine.maybe]); or the other world,
/// when it's what has it ([IntentLine.elsewhere]).
class IntentLine extends StatelessWidget {
  const IntentLine.understood({
    super.key,
    required this.what,
    required String this.query,
    required this.accent,
    required this.onTap,
    this.festivity,
  }) : world = null;

  const IntentLine.maybe({
    super.key,
    required this.what,
    required this.accent,
    required this.onTap,
    this.festivity,
  }) : query = null,
       world = null;

  const IntentLine.elsewhere({
    super.key,
    required this.what,
    required Ambiente this.world,
    required this.accent,
    required this.onTap,
    this.festivity,
  }) : query = null;

  /// Where it is, when not in this one.
  final Ambiente? world;

  /// [intentLabel]'s.
  final String what;

  /// The words as typed.
  final String? query;
  final Color accent;
  final VoidCallback onTap;

  /// Its drawing leads the line.
  final Festivity? festivity;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final query = this.query;
    final line = switch ((query, world)) {
      (null, null) => l.searchMaybe(what),
      (null, final w?) => l.searchElsewhere(what, switch (w) {
        Ambiente.tsuki => 'Tsuki',
        Ambiente.sunny => 'Sunny',
      }),
      _ => l.searchUnderstood(what),
    };
    final at = line.indexOf(what);
    final plain = AppFonts.ui(size: AppFontSize.body, color: AppColors.lunaDim);
    final bold = AppFonts.ui(
      size: AppFontSize.body,
      weight: FontWeight.w700,
      color: accent,
    );
    final typed = query == null ? null : l.searchAsTyped(query);
    return Semantics(
      button: true,
      label: [line, ?typed].join('. '),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              if (festivity case final f?)
                FestivityGlyph(f, color: accent, size: 18)
              else
                Icon(
                  query == null
                      ? Icons.lightbulb_outline_rounded
                      : Icons.auto_awesome_rounded,
                  size: 18,
                  color: accent,
                ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      at < 0
                          ? TextSpan(text: line, style: plain)
                          : TextSpan(
                              style: plain,
                              children: [
                                TextSpan(text: line.substring(0, at)),
                                TextSpan(text: what, style: bold),
                                TextSpan(
                                  text: line.substring(at + what.length),
                                ),
                              ],
                            ),
                    ),
                    if (typed != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        typed,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                query == null
                    ? Icons.chevron_right_rounded
                    : Icons.manage_search_rounded,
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

/// On Buscar before a word is typed, while a festivity lasts: a way
/// straight to what goes with it.
class FestivityLine extends StatelessWidget {
  const FestivityLine({
    super.key,
    required this.festivity,
    required this.title,
    required this.accent,
    required this.onTap,
  });

  final Festivity festivity;
  final String title;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    excludeSemantics: true,
    child: Pressable(
      radius: AppRadius.card,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
          gradient: LinearGradient(
            colors: [
              accent.withValues(alpha: 0.20),
              accent.withValues(alpha: 0.05),
            ],
          ),
        ),
        child: Row(
          children: [
            FestivityGlyph(festivity, color: accent, size: 22),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(weight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: accent),
          ],
        ),
      ),
    ),
  );
}
