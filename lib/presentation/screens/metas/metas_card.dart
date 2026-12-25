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
    final metas = ref.watch(metasProvider);
    final year = metas.yearAt(today, ambiente);
    final goals = metas.of(year, ambiente);
    final asked = Metas.askedAt(today);
    final asks =
        !always &&
        asked != null &&
        metas.of(asked, ambiente).isEmpty &&
        ref.watch(metasAskedProvider) != asked &&
        ref.watch(metasAskedProvider) != -1 &&
        _kept(ref);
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
        if (asks)
          Padding(
            padding: _around,
            child: Dismissible(
              key: ValueKey('metas-$asked-${ambiente.name}'),
              onDismissed: (_) {
                HapticFeedback.lightImpact();
                dismissMetasAsk(ref, asked);
              },
              child: _Ask(
                title: l.metasAsk('$asked'),
                body: ambiente == Ambiente.sunny
                    ? l.metasAskBodySunny
                    : l.metasAskBody,
                onTap: () => open(asked),
              ),
            ),
          ),
      ],
    );
  }

  /// Its own space, on the side its neighbours leave free.
  EdgeInsets get _around => EdgeInsets.only(
    top: always ? AppSpacing.md : 0,
    bottom: always ? 0 : AppSpacing.lg,
  );

  /// Whether this world keeps anything yet: before that, there are first
  /// steps to take.
  bool _kept(WidgetRef ref) => ambiente == Ambiente.sunny
      ? ref.watch(
          moviesProvider.select((m) => (m.value ?? const <Movie>[]).isNotEmpty),
        )
      : ref.watch(
          gamesProvider.select((g) => (g.value ?? const <Game>[]).isNotEmpty),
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
  const _Ask({required this.title, required this.body, required this.onTap});
  final String title, body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    child: Row(
      children: [
        Icon(Icons.flag_rounded, color: AmbientPalette.of(context).accent),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppFonts.display(size: AppFontSize.title)),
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
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
      ],
    ),
  );
}
