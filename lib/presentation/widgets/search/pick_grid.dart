import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../pressable.dart';
import 'refine.dart' show ChipKeep, RefineSection, UnfoldingRow;

/// One of the things to look for among Buscar's filters: a genre, an era, a
/// console, a service.
class Pick {
  const Pick({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.icon,
    this.mark,
  });

  final String label;

  /// Its light: a genre's is the one it has in its world's sky.
  final Color color;
  final bool selected;

  /// Must read the filters as it's tapped: its card is kept between builds.
  final VoidCallback onTap;

  /// None: its name says it all ("The 90s").
  final IconData? icon;

  /// In place of [icon], one that isn't in a font (a service's logo).
  final Widget? mark;
}

/// A section of the filters as cards side by side, each with its own light:
/// the first few, and the rest behind "See all". Each card is made once for
/// whether it's picked ([ChipKeep]): a tap redraws the ones it changes.
class PickGrid extends StatefulWidget {
  const PickGrid({
    super.key,
    required this.title,
    required this.icon,
    required this.picks,
    required this.accent,
    this.first = 8,
    this.end,
  });

  final String title;
  final IconData icon;
  final List<Pick> picks;
  final Color accent;

  /// How many are seen before asking for the rest.
  final int first;

  /// Under them (more on their way).
  final Widget? end;

  @override
  State<PickGrid> createState() => _PickGridState();
}

class _PickGridState extends State<PickGrid> {
  /// Whether all are seen; null until something says.
  bool? _all;
  final _cards = ChipKeep();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final PickGrid(:picks, :first, :accent, :end) = widget;
    final more = picks.length > first;
    return LayoutBuilder(
      builder: (context, box) {
        // Two on a phone; one, with the largest letters on a narrow one.
        final least = MediaQuery.textScalerOf(context).scale(118) + 24;
        // One alone takes the whole line.
        final cols = picks.length == 1
            ? 1
            : (box.maxWidth / least).floor().clamp(1, 4);
        // Whole lines only, before the rest.
        final shown = more ? (first ~/ cols) * cols : picks.length;
        // One picked is never behind "See all" as the filters open.
        if (_all == null && picks.skip(shown).any((p) => p.selected)) {
          _all = true;
        }
        final all = _all ?? false;
        return RefineSection(
          title: widget.title,
          icon: widget.icon,
          accent: accent,
          trailing: !more
              ? null
              : TextButton(
                  onPressed: () => setState(() => _all = !all),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: accent,
                  ),
                  child: Text(
                    all ? l.historyShowLess : l.movieShelfSeeAll,
                    style: AppFonts.label(color: accent),
                  ),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _lines(picks.take(shown).toList(), cols),
              UnfoldingRow(
                child: !all || !more
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: _lines(picks.skip(shown).toList(), cols),
                      ),
              ),
              if (end != null) ...[const SizedBox(height: AppSpacing.sm), end],
            ],
          ),
        );
      },
    );
  }

  Widget _lines(List<Pick> picks, int cols) => Column(
    children: [
      for (var i = 0; i < picks.length; i += cols) ...[
        if (i > 0) const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var k = i; k < i + cols; k++) ...[
              if (k > i) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: k < picks.length
                    ? _cards(
                        picks[k].label,
                        picks[k].selected,
                        AmbientPalette.of(context),
                        () => _PickCard(picks[k]),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ],
    ],
  );
}

class _PickCard extends StatelessWidget {
  const _PickCard(this.pick);

  final Pick pick;

  static const _round = 16.0;

  @override
  Widget build(BuildContext context) {
    final Pick(:label, :color, :icon, :mark, :selected, :onTap) = pick;
    final palette = AmbientPalette.of(context);
    final sign =
        mark ?? (icon == null ? null : Icon(icon, size: 22, color: color));
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        radius: _round,
        haptic: false,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.move,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_round),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? [
                      color.withValues(alpha: 0.24),
                      color.withValues(alpha: 0.5),
                    ]
                  : [palette.glassFillBottom, color.withValues(alpha: 0.26)],
            ),
            border: Border.all(
              color: color.withValues(alpha: selected ? 0.95 : 0.34),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.body,
                    weight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
              if (sign != null || selected) ...[
                const SizedBox(width: AppSpacing.sm),
                SizedBox.square(
                  dimension: 26,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      ?sign,
                      // Picked said without color too: a tick over its sign.
                      if (selected && sign == null)
                        Icon(Icons.check_rounded, size: 22, color: color)
                      else if (selected)
                        const Positioned(
                          right: -5,
                          bottom: -5,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.luna,
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: AppColors.vacio,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
