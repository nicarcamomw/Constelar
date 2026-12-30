import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/stats/metas.dart';
import '../../../domain/sunny/movie.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/metas_providers.dart';
import '../../state/movie_providers.dart' show moviesProvider;
import '../../widgets/glass/glass.dart';
import 'meta_line.dart';

/// What Inicio has of a world's goals: the year's own, and the year it asks
/// for at its turn (null: it doesn't, or it was swiped away).
final metasOnHomeProvider =
    Provider.family<({int year, List<Meta> goals, int? asks}), Ambiente>((
      ref,
      ambiente,
    ) {
      final today = ref.watch(todayProvider);
      final metas = ref.watch(metasProvider);
      final year = metas.yearAt(today, ambiente);
      final asked = Metas.askedAt(today);
      final answered = ref.watch(metasAskedProvider);
      // Before anything is kept, there are first steps to take.
      final kept = ambiente == Ambiente.sunny
          ? ref.watch(
              moviesProvider.select(
                (m) => (m.value ?? const <Movie>[]).isNotEmpty,
              ),
            )
          : ref.watch(
              gamesProvider.select(
                (g) => (g.value ?? const <Game>[]).isNotEmpty,
              ),
            );
      return (
        year: year,
        goals: metas.of(year, ambiente),
        asks:
            kept &&
                asked != null &&
                metas.of(asked, ambiente).isEmpty &&
                answered != asked &&
                answered != -1
            ? asked
            : null,
      );
    });

/// A world's goals for the year at a glance; opens them. On Inicio, nothing
/// without goals, but for the turn of the year: then it asks for them, until
/// it's swiped away. In the profile it's always there ([always]).
class MetasCard extends ConsumerWidget {
  const MetasCard({super.key, required this.ambiente, this.always = false});

  final Ambiente ambiente;
  final bool always;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final today = ref.watch(todayProvider);
    final (:year, :goals, :asks) = ref.watch(metasOnHomeProvider(ambiente));
    void open(int year) => context.push('/metas', extra: year);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (goals.isNotEmpty)
          Padding(
            padding: _around,
            child: GlassCard(
              onTap: () => open(year),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.metasOf('$year').toUpperCase(),
                          style: AppFonts.label(),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.lunaDim,
                      ),
                    ],
                  ),
                  for (final m in goals) ...[
                    const SizedBox(height: AppSpacing.md),
                    _Goal(meta: m, now: today),
                  ],
                ],
              ),
            ),
          )
        else if (always)
          Padding(
            padding: _around,
            child: _Ask(
              title: l.metasTitle,
              body: l.metasEmpty('$year'),
              onTap: () => open(year),
            ),
          ),
        if (asks != null && !always)
          Padding(
            padding: _around,
            child: MetasAsk(ambiente: ambiente, year: asks),
          ),
      ],
    );
  }

  /// Its own space, on the side its neighbours leave free.
  EdgeInsets get _around => EdgeInsets.only(
    top: always ? AppSpacing.md : 0,
    bottom: always ? 0 : AppSpacing.lg,
  );
}

/// The invitation to set [year]'s goals, until it's swiped away.
class MetasAsk extends ConsumerWidget {
  const MetasAsk({
    super.key,
    required this.ambiente,
    required this.year,
    this.tile = false,
  });

  final Ambiente ambiente;
  final int year;

  /// In half a line: the question alone.
  final bool tile;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Dismissible(
    key: ValueKey('metas-$year-${ambiente.name}'),
    onDismissed: (_) {
      HapticFeedback.lightImpact();
      dismissMetasAsk(ref, year);
    },
    child: _Ask(
      title: context.l.metasAsk('$year'),
      body: tile
          ? null
          : ambiente == Ambiente.sunny
          ? context.l.metasAskBodySunny
          : context.l.metasAskBody,
      tile: tile,
      onTap: () => context.push('/metas', extra: year),
    ),
  );
}

/// The way to [year]'s goals with none set yet, in half a line.
class MetasDoor extends StatelessWidget {
  const MetasDoor({super.key, required this.year});
  final int year;

  @override
  Widget build(BuildContext context) => _Ask(
    title: context.l.metasTitle,
    body: context.l.metasEmpty('$year'),
    tile: true,
    onTap: () => context.push('/metas', extra: year),
  );
}

/// The year's goals in half a line: each with its number and its bar.
class MetasTile extends ConsumerWidget {
  const MetasTile({super.key, required this.year, required this.goals});

  final int year;
  final List<Meta> goals;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassCard(
    onTap: () => context.push('/metas', extra: year),
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l.metasOf('$year').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.label(),
        ),
        for (final m in goals) ...[
          const SizedBox(height: AppSpacing.sm),
          Consumer(
            builder: (context, ref, _) => MetaShort(
              meta: m,
              value:
                  ref.watch(metaValueProvider((year: m.year, kind: m.kind))) ??
                  0,
            ),
          ),
        ],
      ],
    ),
  );
}

/// One goal, drawn again only when its own number moves.
class _Goal extends ConsumerWidget {
  const _Goal({required this.meta, required this.now});
  final Meta meta;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) => MetaLine(
    meta: meta,
    value:
        ref.watch(metaValueProvider((year: meta.year, kind: meta.kind))) ?? 0,
    now: now,
  );
}

class _Ask extends StatelessWidget {
  const _Ask({
    required this.title,
    required this.body,
    required this.onTap,
    this.tile = false,
  });
  final String title;

  /// Null: the title alone.
  final String? body;

  /// In half a line.
  final bool tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    padding: EdgeInsets.all(tile ? AppSpacing.md : AppSpacing.lg),
    child: Row(
      children: [
        Icon(Icons.flag_rounded, color: AmbientPalette.of(context).accent),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppFonts.display(
                  size: tile ? AppFontSize.bodyLg : AppFontSize.title,
                ),
              ),
              if (body case final body?) ...[
                const SizedBox(height: 2),
                Text(
                  body,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!tile)
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
      ],
    ),
  );
}
