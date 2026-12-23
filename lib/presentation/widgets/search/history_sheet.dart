import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/search_history_providers.dart';
import '../game/game_visuals.dart' show decodeWidth;
import '../glass/glass_controls.dart';
import '../loading_block.dart';
import '../pressable.dart';
import '../net_image.dart';

/// Buscar's history, in a sheet: what was opened from it (posters, one tap
/// back to each) and the searches made (one tap searches again).
Future<void> showSearchHistory(
  BuildContext context, {
  required Ambiente ambiente,
  required Color accent,
  required List<String> queries,
  required ValueChanged<String> onQuery,
  required VoidCallback onForgetQueries,
  required ValueChanged<SeenTitle> onOpen,
}) => showGlassSheet<void>(
  context,
  builder: (_) => _HistorySheet(
    ambiente: ambiente,
    accent: accent,
    queries: queries,
    onQuery: onQuery,
    onForgetQueries: onForgetQueries,
    onOpen: onOpen,
  ),
);

class _HistorySheet extends ConsumerWidget {
  const _HistorySheet({
    required this.ambiente,
    required this.accent,
    required this.queries,
    required this.onQuery,
    required this.onForgetQueries,
    required this.onOpen,
  });

  final Ambiente ambiente;
  final Color accent;
  final List<String> queries;
  final ValueChanged<String> onQuery;
  final VoidCallback onForgetQueries;
  final ValueChanged<SeenTitle> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final seen = ref.watch(searchSeenProvider(ambiente)).value ?? const [];
    final empty = seen.isEmpty && queries.isEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l.searchHistoryTitle,
                  style: AppFonts.display(size: AppFontSize.headline),
                ),
              ),
              if (!empty)
                TextButton(
                  onPressed: () {
                    forgetSeen(ref, ambiente);
                    onForgetQueries();
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.lunaDim,
                    minimumSize: const Size(44, 44),
                  ),
                  child: Text(l.searchHistoryClear),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (empty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                l.searchHistoryEmpty,
                textAlign: TextAlign.center,
                style: AppFonts.ui(color: AppColors.lunaFaint),
              ),
            ),
          if (seen.isNotEmpty) ...[
            SectionLabel(l.searchHistoryOpened),
            SizedBox(
              // The poster, and two lines of its name at any text size.
              height: math.max(
                196,
                _SeenTile._w * 1.45 +
                    AppSpacing.xs +
                    MediaQuery.textScalerOf(context)
                            .scale(AppFontSize.caption) *
                        1.5 *
                        2,
              ),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: seen.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, i) => _SeenTile(
                  title: seen[i],
                  onTap: () {
                    final t = seen[i];
                    Navigator.pop(context);
                    onOpen(t);
                  },
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (queries.isNotEmpty) ...[
            SectionLabel(l.searchHistoryQueries),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final q in queries)
                  GlassChip(
                    label: q,
                    icon: Icons.search_rounded,
                    color: accent,
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      onQuery(q);
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One title opened before: its poster and its name.
class _SeenTile extends StatelessWidget {
  const _SeenTile({required this.title, required this.onTap});

  final SeenTitle title;
  final VoidCallback onTap;

  static const _w = 100.0;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final url = title.image;
    final art = SizedBox(
      width: _w,
      height: _w * 1.45,
      child: url == null
          ? const LoadingBlock(width: _w, height: _w * 1.45, radius: 12)
          : NetImage(
              url: url,
              decodeWidth: decodeWidth(_w, dpr),
              placeholder: const LoadingBlock(
                width: _w,
                height: _w * 1.45,
                radius: 12,
              ),
              error: const LoadingBlock(
                width: _w,
                height: _w * 1.45,
                radius: 12,
              ),
            ),
    );
    return Pressable(
      radius: 12,
      onTap: onTap,
      child: SizedBox(
        width: _w,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: art),
            const SizedBox(height: AppSpacing.xs),
            Text(
              title.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
