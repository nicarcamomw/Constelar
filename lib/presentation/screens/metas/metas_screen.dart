import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/stats/metas.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/metas_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'meta_line.dart';
import 'meta_sheet.dart';

/// The goals of the world around, year by year: a touch on one sets it.
/// The years gone stay as they ended.
class MetasScreen extends ConsumerStatefulWidget {
  const MetasScreen({super.key, this.year});

  /// The year to open on; null: the one that matters now.
  final int? year;

  @override
  ConsumerState<MetasScreen> createState() => _MetasScreenState();
}

class _MetasScreenState extends ConsumerState<MetasScreen> {
  late int? _year = widget.year;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final palette = AmbientPalette.of(context);
    final ambiente = palette.ambiente;
    final today = ref.watch(todayProvider);
    final metas = ref.watch(metasProvider);
    final years = metas.yearsAt(today, ambiente);
    final year = years.contains(_year) ? _year! : metas.yearAt(today, ambiente);
    final gone = year < today.year;
    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 73),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 72,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(
                l.metasIntro,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (years.length > 1) ...[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final y in years)
                      GlassChip(
                        label: '$y',
                        selected: y == year,
                        onTap: () => setState(() => _year = y),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              for (final kind in MetaKind.of(ambiente))
                if (metas.find(year, kind) case final meta
                    when meta != null || !gone)
                  Padding(
                    key: ValueKey((year, kind)),
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _KindCard(
                      year: year,
                      kind: kind,
                      meta: meta,
                      now: today,
                      onTap: gone
                          ? null
                          : () => showMetaSheet(context, year, kind),
                    ),
                  ),
            ],
          ),
          TopScrim(color: palette.background, firm: true),
          ScreenTopBar(title: l.metasTitle),
        ],
      ),
    );
  }
}

class _KindCard extends ConsumerWidget {
  const _KindCard({
    required this.year,
    required this.kind,
    required this.meta,
    required this.now,
    required this.onTap,
  });

  final int year;
  final MetaKind kind;
  final Meta? meta;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final value = ref.watch(metaValueProvider((year: year, kind: kind))) ?? 0;
    return GlassCard(
      onTap: onTap,
      child: meta != null
          ? MetaLine(meta: meta!, value: value, now: now)
          : Row(
              children: [
                Icon(kind.icon, size: 18, color: kind.color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kind.name(l),
                        style: AppFonts.ui(weight: FontWeight.w600),
                      ),
                      Text(
                        value > 0
                            ? l.metaThatYear('$year', kind.amount(value))
                            : l.metaNone,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l.metaSet,
                  style: AppFonts.ui(
                    weight: FontWeight.w600,
                    color: AmbientPalette.of(context).accent,
                  ),
                ),
              ],
            ),
    );
  }
}
