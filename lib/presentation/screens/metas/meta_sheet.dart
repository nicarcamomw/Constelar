import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/stats/metas.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart' show clockProvider;
import '../../state/metas_providers.dart';
import '../../widgets/boveda/boveda_pieces.dart' show BovedaButton;
import '../../widgets/glass/glass_controls.dart';
import 'meta_line.dart';

/// Sets [year]'s goal of [kind], or changes it.
Future<void> showMetaSheet(BuildContext context, int year, MetaKind kind) =>
    showGlassSheet<void>(
      context,
      builder: (_) => SingleChildScrollView(
        child: _MetaSheet(year: year, kind: kind),
      ),
    );

class _MetaSheet extends ConsumerStatefulWidget {
  const _MetaSheet({required this.year, required this.kind});
  final int year;
  final MetaKind kind;

  @override
  ConsumerState<_MetaSheet> createState() => _MetaSheetState();
}

class _MetaSheetState extends ConsumerState<_MetaSheet> {
  late final _was = ref.read(metasProvider).find(widget.year, widget.kind);
  late int _n = _was?.target ?? widget.kind.usual[1];

  void _to(int n) {
    final next = n.clamp(1, Meta.most);
    if (next == _n) return;
    HapticFeedback.selectionClick();
    setState(() => _n = next);
  }

  /// The next multiple of the kind's step, up or down: 365 h goes to 370.
  void _move(int way) {
    final s = widget.kind.step;
    _to(way > 0 ? (_n ~/ s + 1) * s : ((_n + s - 1) ~/ s - 1) * s);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (kind, year) = (widget.kind, widget.year);
    final now = ref.watch(clockProvider)();
    final value = ref.watch(metaValueProvider((year: year, kind: kind))) ?? 0;
    // The year before, to aim by.
    final before = ref.watch(metaValueProvider((year: year - 1, kind: kind)));
    final meta = Meta(year, kind, _n);
    // Not begun: its rhythm as from its first day.
    final start = DateTime(year);
    final pace = MetaPace.of(meta, value, now.isBefore(start) ? start : now);
    final actions = ref.read(metasActionsProvider);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.metasOf('$year').toUpperCase(), style: AppFonts.label()),
          const SizedBox(height: AppSpacing.xs),
          Text(
            kind.name(l),
            textAlign: TextAlign.center,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              GlassIconButton(
                icon: Icons.remove_rounded,
                tooltip: l.metaLess,
                onTap: () => _move(-1),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      kind.amount(_n),
                      style: AppFonts.display(size: AppFontSize.hero)
                          .copyWith(color: kind.color),
                    ),
                  ),
                ),
              ),
              GlassIconButton(
                icon: Icons.add_rounded,
                tooltip: l.metaMore,
                onTap: () => _move(1),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            pace.done ? l.metaDone : metaRateText(l, kind, pace),
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final n in kind.usual)
                GlassChip(
                  label: kind.amount(n),
                  selected: n == _n,
                  color: kind.color,
                  onTap: () => _to(n),
                ),
            ],
          ),
          if (before != null && before > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l.metaThatYear('${year - 1}', kind.amount(before)),
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          BovedaButton(
            ambiente: kind.ambiente,
            label: _was == null ? l.metaSet : l.save,
            onPressed: () {
              actions.set(year, kind, _n);
              Navigator.pop(context);
            },
          ),
          if (_was != null)
            TextButton(
              onPressed: () {
                actions.remove(year, kind);
                Navigator.pop(context);
              },
              child: Text(
                l.metaRemove,
                style: AppFonts.ui(color: const Color(0xFFFF8A9A)),
              ),
            ),
        ],
      ),
    );
  }
}
