import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass_controls.dart';

/// One row of the priority sheet: what it shows of an item.
class PriorityRow {
  const PriorityRow({required this.title, required this.picture, this.detail});

  final String title;

  /// Its cover, small (about 40 wide).
  final Widget picture;
  final String? detail;
}

/// A sheet to put what's under way in the Controller's own order: each row
/// dragged by its handle, the others making room as it goes. Every drop is
/// kept at once, through [onOrder] (ids, first to last).
Future<void> showPrioritySheet<T>(
  BuildContext context, {
  required List<T> items,
  required String Function(T item) idOf,
  required PriorityRow Function(T item) rowOf,
  required Color accent,
  required ValueChanged<List<String>> onOrder,
  Color lifted = const Color(0xF2141A2E),
  String? title,
  String? hint,
}) => showGlassSheet<void>(
  context,
  builder: (_) => _PrioritySheet<T>(
    items: items,
    idOf: idOf,
    rowOf: rowOf,
    accent: accent,
    onOrder: onOrder,
    lifted: lifted,
    title: title,
    hint: hint,
  ),
);

class _PrioritySheet<T> extends StatefulWidget {
  const _PrioritySheet({
    required this.items,
    required this.idOf,
    required this.rowOf,
    required this.accent,
    required this.onOrder,
    required this.lifted,
    this.title,
    this.hint,
  });

  /// Where it's not about priority.
  final String? title, hint;

  final List<T> items;
  final String Function(T item) idOf;
  final PriorityRow Function(T item) rowOf;
  final Color accent;
  final ValueChanged<List<String>> onOrder;

  /// Behind a row while it's held up.
  final Color lifted;

  @override
  State<_PrioritySheet<T>> createState() => _PrioritySheetState<T>();
}

class _PrioritySheetState<T> extends State<_PrioritySheet<T>> {
  late final List<T> _items = [...widget.items];

  void _move(int from, int to) {
    if (to == from) return;
    setState(() => _items.insert(to, _items.removeAt(from)));
    widget.onOrder([for (final i in _items) widget.idOf(i)]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xs,
          ),
          child: Text(
            widget.title ?? l.priorityTitle,
            style: AppFonts.ui(
              size: AppFontSize.title,
              weight: FontWeight.w700,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.md,
          ),
          child: Text(
            widget.hint ?? l.priorityHint,
            style: AppFonts.ui(color: AppColors.lunaDim, height: 1.35),
          ),
        ),
        Flexible(
          child: ReorderableListView.builder(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            itemCount: _items.length,
            onReorderStart: (_) => HapticFeedback.mediumImpact(),
            onReorderEnd: (_) => HapticFeedback.selectionClick(),
            onReorderItem: _move,
            proxyDecorator: (child, _, animation) => AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                final t = Curves.easeOut.transform(animation.value);
                return Transform.scale(
                  scale: lerpDouble(1, 1.03, t)!,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.card - 6),
                      color: Color.lerp(Colors.transparent, widget.lifted, t),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45 * t),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                );
              },
              child: Material(type: MaterialType.transparency, child: child),
            ),
            itemBuilder: (context, i) {
              final item = _items[i];
              return _Row(
                key: ValueKey(widget.idOf(item)),
                index: i,
                place: i + 1,
                row: widget.rowOf(item),
                accent: widget.accent,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.index,
    required this.place,
    required this.row,
    required this.accent,
  });

  final int index;
  final int place;
  final PriorityRow row;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final first = place == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$place',
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                weight: FontWeight.w700,
                color: first ? accent : AppColors.lunaFaint,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(width: 40, child: row.picture),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  row.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(weight: FontWeight.w600),
                ),
                if (row.detail != null)
                  Text(
                    row.detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
              ],
            ),
          ),
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: context.l.priorityHandle,
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.drag_handle_rounded,
                  color: AppColors.lunaDim,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The small "Ordenar" beside a status title: opens the priority sheet.
class PriorityButton extends StatelessWidget {
  const PriorityButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l.priorityTitle,
    visualDensity: VisualDensity.compact,
    onPressed: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    icon: const Icon(
      Icons.swap_vert_rounded,
      size: 20,
      color: AppColors.lunaDim,
    ),
  );
}
