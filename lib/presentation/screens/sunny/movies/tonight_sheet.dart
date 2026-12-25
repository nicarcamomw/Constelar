import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/logic/mood.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../widgets/glass/glass_controls.dart';
import 'movie_visuals.dart';

/// "What should I watch?": Sunny picks one of the movies waiting to be
/// seen, never the same twice in a row.
Future<void> showTonightSheet(BuildContext context, List<Movie> toSee) {
  HapticFeedback.mediumImpact();
  return showGlassSheet(
    context,
    builder: (_) => SingleChildScrollView(child: TonightSheet(toSee: toSee)),
  );
}

class TonightSheet extends StatefulWidget {
  const TonightSheet({super.key, required this.toSee, this.random});
  final List<Movie> toSee;

  /// For tests.
  final math.Random? random;

  @override
  State<TonightSheet> createState() => _TonightSheetState();
}

class _TonightSheetState extends State<TonightSheet> {
  late final _random = widget.random ?? math.Random();
  late final _moods = Mood.among(widget.toSee);
  Mood? _mood;
  var _spin = 0;

  /// The ones the mood lets in, shuffled: gone through whole before any
  /// comes back. The one on top is shown.
  late var _deck = [...widget.toSee]..shuffle(_random);
  var _at = 0;

  void _another() {
    if (_deck.length < 2) return;
    HapticFeedback.selectionClick();
    setState(() {
      _spin++;
      if (++_at < _deck.length) return;
      final last = _deck.last;
      _deck.shuffle(_random);
      // Never the same twice in a row.
      if (_deck.first.id == last.id) _deck.add(_deck.removeAt(0));
      _at = 0;
    });
  }

  /// Another mood, or back to any with the one chosen touched again.
  void _feel(Mood mood) {
    HapticFeedback.selectionClick();
    setState(() {
      _mood = _mood == mood ? null : mood;
      _deck = [
        for (final m in widget.toSee)
          if (_mood?.suits(m) ?? true) m,
      ]..shuffle(_random);
      _at = 0;
      _spin++;
    });
  }

  static String _name(AppLocalizations l, Mood mood) => switch (mood) {
    Mood.short => l.moodShort,
    Mood.light => l.moodLight,
    Mood.tears => l.moodTears,
    Mood.tense => l.moodTense,
    Mood.friends => l.moodFriends,
    Mood.elsewhere => l.moodElsewhere,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final m = _deck[_at];
    final meta = [
      if (m.year != null) '${m.year}',
      if (m.isSeries) l.movieSeriesBadge,
      if (m.runtime != null)
        m.isSeries
            ? l.movieEpisodeRuntime(m.runtime!)
            : formatRuntime(l, m.runtime!),
      if (m.directors.isNotEmpty) m.directors.first,
    ].join(' · ');
    final genres = [for (final g in m.genres.take(3)) movieGenreName(l, g)]
        .join(' · ');
    final still = MediaQuery.disableAnimationsOf(context);
    Widget poster = MoviePoster(
      key: ValueKey('$_spin:${m.id}'),
      url: MovieResult.image(m.poster, 'w342'),
      title: m.title,
      width: 150,
      glow: 0.45,
    );
    if (!still) {
      poster = poster
          .animate()
          .fadeIn(duration: AppMotion.normal)
          .scaleXY(begin: 0.9, curve: AppMotion.enter);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.movieTonightPick.toUpperCase(),
            style: AppFonts.label(color: SunnyColors.sol),
          ),
          const SizedBox(height: AppSpacing.lg),
          // With only one waiting, nothing to choose.
          if (widget.toSee.length > 1 && _moods.isNotEmpty) ...[
            Text(l.moodAsk, style: AppFonts.ui(color: AppColors.lunaDim)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final mood in _moods)
                  GlassChip(
                    label: _name(l, mood),
                    selected: mood == _mood,
                    color: SunnyColors.sol,
                    onTap: () => _feel(mood),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          poster,
          const SizedBox(height: AppSpacing.md),
          Text(
            m.title,
            textAlign: TextAlign.center,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          if (meta.isNotEmpty)
            Text(
              meta,
              textAlign: TextAlign.center,
              style: AppFonts.ui(color: AppColors.lunaDim),
            ),
          // Why it fits the mood, at a glance.
          if (genres.isNotEmpty)
            Text(
              genres,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              if (_deck.length > 1) ...[
                Expanded(
                  child: SunButton(
                    label: l.movieTonightAnother,
                    icon: Icons.casino_rounded,
                    color: SunnyColors.alba,
                    filled: false,
                    onPressed: _another,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: SunButton(
                  label: l.movieTonightGo,
                  icon: Icons.play_arrow_rounded,
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/pelicula/${Uri.encodeComponent(m.id)}');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
