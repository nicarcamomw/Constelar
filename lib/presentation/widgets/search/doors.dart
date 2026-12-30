import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/search_doors_providers.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';
import 'refine.dart' show UnfoldingRow;

/// Somewhere to go into from Buscar with nothing typed: a genre, an era, a
/// console, a service.
class Door {
  const Door({
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
    this.mark,
  });

  final String label;

  /// Its light: the same it has in its world's sky.
  final Color color;

  /// None: its name says it all ("The 90s").
  final IconData? icon;

  /// In place of [icon], one that isn't in a font (a service's logo).
  final Widget? mark;
  final VoidCallback onTap;
}

/// The doors of a world, one kind under another, over the list below them.
class DoorSections extends StatelessWidget {
  const DoorSections({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final w in children) ...[w, const SizedBox(height: AppSpacing.xl)],
    ],
  );
}

/// If someone came to Buscar for [world]'s list ([showSearchListProvider])
/// and it's in sight ([there]): the page goes to where it begins ([list]).
void goToSearchList(
  WidgetRef ref,
  Ambiente world,
  GlobalKey list, {
  required bool there,
}) {
  if (ref.watch(showSearchListProvider) != world || !there) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final at = list.currentContext;
    if (at == null || !at.mounted) return;
    ref.read(showSearchListProvider.notifier).done();
    Scrollable.ensureVisible(at);
  });
}

/// Doors side by side under their name: the first few, and the rest behind
/// "See all".
class DoorGrid extends StatefulWidget {
  const DoorGrid({
    super.key,
    required this.title,
    required this.doors,
    required this.accent,
    this.first = 8,
  });

  final String title;
  final List<Door> doors;
  final Color accent;

  /// How many are seen before asking for the rest.
  final int first;

  @override
  State<DoorGrid> createState() => _DoorGridState();
}

class _DoorGridState extends State<DoorGrid> {
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final DoorGrid(:doors, :first, :accent) = widget;
    final more = doors.length > first;
    return LayoutBuilder(
      builder: (context, box) {
        // Two on a phone; one, with the largest letters on a narrow one.
        final least = MediaQuery.textScalerOf(context).scale(118) + 24;
        final cols = (box.maxWidth / least).floor().clamp(1, 4);
        // Whole lines only, before the rest.
        final shown = more ? (first ~/ cols) * cols : doors.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(
              widget.title,
              trailing: !more
                  ? null
                  : TextButton(
                      onPressed: () => setState(() => _all = !_all),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: accent,
                      ),
                      child: Text(
                        _all ? l.historyShowLess : l.movieShelfSeeAll,
                        style: AppFonts.label(color: accent),
                      ),
                    ),
            ),
            _lines(doors.take(shown).toList(), cols),
            UnfoldingRow(
              child: !_all || !more
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: _lines(doors.skip(shown).toList(), cols),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _lines(List<Door> doors, int cols) => Column(
    children: [
      for (var i = 0; i < doors.length; i += cols) ...[
        if (i > 0) const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var k = i; k < i + cols; k++) ...[
              if (k > i) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: k < doors.length
                    ? _DoorCard(doors[k], wide: true)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ],
    ],
  );
}

/// Doors in one line that slides, under their name.
class DoorRow extends StatelessWidget {
  const DoorRow({super.key, required this.title, required this.doors});

  final String title;
  final List<Door> doors;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel(title),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final (i, d) in doors.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              _DoorCard(d),
            ],
          ],
        ),
      ),
    ],
  );
}

class _DoorCard extends StatelessWidget {
  const _DoorCard(this.door, {this.wide = false});

  final Door door;

  /// As wide as it's given, its mark at the far end.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final Door(:label, :color, :icon, :mark, :onTap) = door;
    final palette = AmbientPalette.of(context);
    final sign = mark == null && icon == null
        ? null
        : SizedBox.square(
            dimension: wide ? 26 : 22,
            child: Center(
              child: mark ?? Icon(icon, size: wide ? 22 : 18, color: color),
            ),
          );
    final name = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppFonts.ui(size: AppFontSize.body, weight: FontWeight.w600),
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        radius: _round,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: wide ? 56 : 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_round),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.glassFillBottom, color.withValues(alpha: 0.26)],
            ),
            border: Border.all(color: color.withValues(alpha: 0.34)),
          ),
          child: Row(
            mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
            children: wide
                ? [
                    Expanded(child: name),
                    const SizedBox(width: AppSpacing.sm),
                    ?sign,
                  ]
                : [
                    if (sign != null) ...[
                      sign,
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    name,
                  ],
          ),
        ),
      ),
    );
  }

  static const _round = 16.0;
}
