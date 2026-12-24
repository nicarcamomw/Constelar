import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';
import '../rating_icons.dart';

/// A genre of a sky, as its chip shows it.
typedef SkyGenre = ({String genre, String name, Color color, int count});

/// The genres of a sky in a row, to look at one of them: the chosen one
/// comes into view by itself (it may have been tapped up in the sky).
class SkyGenreRow extends StatefulWidget {
  const SkyGenreRow({
    super.key,
    required this.genres,
    required this.chosen,
    required this.onChosen,
  });

  final List<SkyGenre> genres;
  final String? chosen;

  /// With null when the one chosen is tapped again.
  final ValueChanged<String?> onChosen;

  @override
  State<SkyGenreRow> createState() => _SkyGenreRowState();
}

class _SkyGenreRowState extends State<SkyGenreRow> {
  final _keys = <String, GlobalKey>{};

  @override
  void didUpdateWidget(SkyGenreRow old) {
    super.didUpdateWidget(old);
    final chosen = widget.chosen;
    if (chosen == null || chosen == old.chosen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _keys[chosen]?.currentContext;
      if (!mounted || chip == null) return;
      Scrollable.ensureVisible(
        chip,
        alignment: 0.5,
        duration: AppMotion.normal,
        curve: AppMotion.move,
      );
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
    child: Row(
      children: [
        for (final (i, g) in widget.genres.indexed)
          Padding(
            key: _keys.putIfAbsent(g.genre, GlobalKey.new),
            padding: EdgeInsets.only(left: i == 0 ? 0 : AppSpacing.sm),
            child: GlassChip(
              label: g.name,
              count: g.count,
              color: g.color,
              selected: g.genre == widget.chosen,
              onTap: () =>
                  widget.onChosen(g.genre == widget.chosen ? null : g.genre),
            ),
          ),
      ],
    ),
  );
}

/// The genre looked at, in short: how many lights, the time in them, the
/// notes given, and the way to all of it in the library.
class SkyGenreCard extends StatelessWidget {
  const SkyGenreCard({
    super.key,
    required this.name,
    required this.color,
    required this.lights,
    required this.hours,
    required this.rating,
    required this.onClose,
    this.onLibrary,
  });

  final String name;
  final Color color;

  /// "12 brasas", "4 estrellas".
  final String lights;
  final double hours;

  /// The average of the ones rated, or null with none.
  final double? rating;
  final VoidCallback onClose;
  final VoidCallback? onLibrary;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final quiet = AppFonts.ui(color: AppColors.lunaDim);
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: AppSpacing.md,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(lights, style: quiet),
                    if (hours > 0) Text(formatHours(hours), style: quiet),
                    if (rating case final r?)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded, size: 15, color: color),
                          const SizedBox(width: 2),
                          Text(decimalText(context, r), style: quiet),
                        ],
                      ),
                  ],
                ),
                if (onLibrary != null)
                  Pressable(
                    radius: AppRadius.pill,
                    onTap: onLibrary!,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.sm,
                        bottom: AppSpacing.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              l.skySeeInLibrary,
                              style: AppFonts.ui(
                                weight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: color,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: AppColors.lunaDim),
            tooltip: l.close,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// The average of [notes], or null with none.
double? averageOf(Iterable<double?> notes) {
  var sum = 0.0, n = 0;
  for (final r in notes) {
    if (r == null) continue;
    sum += r;
    n++;
  }
  return n == 0 ? null : sum / n;
}
