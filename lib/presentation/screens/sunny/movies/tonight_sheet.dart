import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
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
  late int _index = _random.nextInt(widget.toSee.length);
  var _spin = 0;

  void _another() {
    if (widget.toSee.length < 2) return;
    HapticFeedback.selectionClick();
    var next = _index;
    while (next == _index) {
      next = _random.nextInt(widget.toSee.length);
    }
    setState(() {
      _index = next;
      _spin++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final m = widget.toSee[_index];
    final meta = [
      if (m.year != null) '${m.year}',
      if (m.isSeries) l.movieSeriesBadge,
      if (m.runtime != null)
        m.isSeries
            ? l.movieEpisodeRuntime(m.runtime!)
            : formatRuntime(l, m.runtime!),
      if (m.directors.isNotEmpty) m.directors.first,
    ].join(' · ');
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
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              if (widget.toSee.length > 1) ...[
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
