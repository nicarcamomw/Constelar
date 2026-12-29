import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass_controls.dart';
import '../search/search_header.dart';
import 'shelves.dart';

/// Biblioteca's top: the very same as Buscar's and Explorar's (the world's
/// body, the word, the strokes with their diamond), in the same place, so
/// going from one tab to the other only the word changes. What's the
/// library's own sits in its corners: the Bóvedas, and how it's laid out.
class LibraryTop extends StatelessWidget {
  const LibraryTop({
    super.key,
    required this.look,
    required this.focus,
    this.shelves,
    this.onLayout,
  });

  final SearchHeaderLook look;

  /// The field under it, whose typing lights the diamond.
  final FocusNode focus;

  /// By shelves or all together; null, there's nothing to lay out yet.
  final bool? shelves;
  final VoidCallback? onLayout;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Stack(
      children: [
        SearchHeader(title: l.navLibrary, focus: focus, look: look),
        PositionedDirectional(
          top: 0,
          start: 0,
          child: GlassIconButton(
            icon: Icons.inventory_2_outlined,
            tooltip: l.bovedasTitle,
            // A square, as the one across from it.
            size: ViewSquare.size,
            radius: ViewSquare.radius,
            onTap: () => context.push('/bovedas'),
          ),
        ),
        if (shelves case final shelves?)
          PositionedDirectional(
            top: 0,
            end: 0,
            child: ViewSquare(
              shelves: shelves,
              color: look.light,
              label: shelves ? l.movieViewShelves : l.movieViewGrid,
              onTap: onLayout ?? () {},
            ),
          ),
      ],
    );
  }

  /// Where it goes, from the top of the page: as Buscar's.
  static EdgeInsets padding(double top) => EdgeInsets.fromLTRB(
    AppSpacing.page,
    top + AppSpacing.lg,
    AppSpacing.page,
    0,
  );
}
