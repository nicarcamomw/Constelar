import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../domain/logic/hallazgos.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/cover_tone.dart';

import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/starfield.dart';
import 'hallazgos_card.dart';

/// All there's to find in a world: its collectibles, counted one by one, and
/// its bosses and endings, under a veil until they're met.
class HallazgosScreen extends ConsumerWidget {
  const HallazgosScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kept = ref.watch(gameProvider(id));
    final game = kept.value;
    final igdbId = game?.igdbId;
    final asked = igdbId == null ? null : ref.watch(gameGuideProvider(igdbId));
    final guide = asked?.value;
    final standing = game == null || guide == null || guide.finds.isEmpty
        ? null
        : HallazgosStanding(game, guide);
    if (game == null && kept.hasValue ||
        game != null && standing == null && (asked == null || asked.hasValue)) {
      return const GonePage();
    }
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: CoverTone(
        url: game?.coverUrl,
        ground: AppColors.vacio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Starfield(seed: 11),
            if (standing != null) _All(standing: standing),
            const TopScrim(firm: true),
            ScreenTopBar(title: context.l.hallazgosTitle),
          ],
        ),
      ),
    );
  }
}

class _All extends ConsumerStatefulWidget {
  const _All({required this.standing});
  final HallazgosStanding standing;

  @override
  ConsumerState<_All> createState() => _AllState();
}

class _AllState extends ConsumerState<_All> {
  /// How many under a veil show before the rest is asked for.
  static const _near = 3;

  /// Those whose veil was lifted, and the kinds shown whole.
  final _seen = <String>{};
  final _whole = <HallazgoKind>{};

  // Finished, its bosses are no secret any more; its other endings still are.
  bool _veiled(Hallazgo f) {
    final s = widget.standing;
    return f.secret &&
        !s.got(f) &&
        !_seen.contains(f.id) &&
        (f.kind == HallazgoKind.finale || !s.game.status.isStar);
  }

  void _set(Hallazgo f, int count) {
    count == 0 ? HapticFeedback.selectionClick() : HapticFeedback.lightImpact();
    ref
        .read(libraryActionsProvider)
        .edit(
          widget.standing.game.id,
          (g) => g.withHallado(f.id, count.clamp(0, f.count)),
        );
  }

  /// One more or one less, on the world as it's saved now.
  void _step(Hallazgo f, int by) {
    HapticFeedback.lightImpact();
    ref
        .read(libraryActionsProvider)
        .edit(
          widget.standing.game.id,
          (g) => g.withHallado(
            f.id,
            ((g.hallados[f.id] ?? 0) + by).clamp(0, f.count),
          ),
        );
  }

  /// [of] as it's listed: with many still under their veil, the first ones
  /// and how many more.
  Iterable<Object> _shown(List<Hallazgo> of) sync* {
    final kind = of.first.kind;
    final veiled = of.where(_veiled).length;
    if (_whole.contains(kind) || veiled <= _near + 1) {
      yield* of;
      return;
    }
    var left = _near;
    for (final f in of) {
      if (!_veiled(f)) {
        yield f;
      } else if (left-- > 0) {
        yield f;
      }
    }
    yield (kind, veiled - _near);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = widget.standing;
    final color = CoverTone.of(context, AppColors.seron);
    final rows = <Object>[
      for (final kind in s.counts.keys) ...[kind, ..._shown(s.of(kind))],
    ];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            MediaQuery.paddingOf(context).top + 72,
            AppSpacing.page,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.game.title,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    color: AppColors.lunaDim,
                  ),
                ),
                if (s.guide.saves || s.guide.again) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (s.guide.saves) l.hallazgosSaves,
                      if (s.guide.again) l.hallazgosAgain,
                    ].join(' · '),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
          ),
          sliver: SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) => switch (rows[i]) {
              final HallazgoKind kind => _Head(
                kind: kind,
                count: s.counts[kind]!,
                color: color,
              ),
              (final HallazgoKind kind, final int more) => _More(
                more: more,
                color: color,
                onTap: () => setState(() => _whole.add(kind)),
              ),
              final Hallazgo f when f.count > 1 => _Counted(
                key: ValueKey(f.id),
                find: f,
                have: s.have(f),
                color: color,
                onStep: (by) => _step(f, by),
              ),
              final f as Hallazgo => _Found(
                key: ValueKey(f.id),
                find: f,
                veiled: _veiled(f),
                got: s.got(f),
                color: color,
                onReveal: () => setState(() => _seen.add(f.id)),
                onMark: (got) => _set(f, got ? 1 : 0),
              ),
            },
          ),
        ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.kind, required this.count, required this.color});
  final HallazgoKind kind;
  final (int, int) count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(hallazgoIcon(kind), size: 18, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l.hallazgo(kind).toUpperCase(),
                  style: AppFonts.label(color: color),
                ),
              ),
              Text(
                l.logrosOf(count.$1, count.$2),
                style: AppFonts.ui(
                  weight: FontWeight.w600,
                  color: AppColors.lunaDim,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          HallazgoBar(value: count.$1 / count.$2, color: color),
        ],
      ),
    );
  }
}

/// How many more there are under their veil: a tap shows them, still so.
class _More extends StatelessWidget {
  const _More({required this.more, required this.color, required this.onTap});
  final int more;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: 14,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.only(left: 34, top: 11, bottom: 11),
      child: Text(
        context.l.hallazgosMore(more),
        style: AppFonts.ui(weight: FontWeight.w600, color: color),
      ),
    ),
  );
}

/// A collectible there are several of: one more, or one less.
class _Counted extends StatelessWidget {
  const _Counted({
    super.key,
    required this.find,
    required this.have,
    required this.color,
    required this.onStep,
  });
  final Hallazgo find;
  final int have;
  final Color color;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final all = have == find.count;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: _Name(find: find, on: have > 0),
          ),
          IconButton(
            tooltip: l.hallazgosOneLess,
            onPressed: have == 0 ? null : () => onStep(-1),
            icon: const Icon(Icons.remove_rounded),
            color: AppColors.lunaDim,
            disabledColor: AppColors.lunaFaint.withValues(alpha: 0.3),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 62),
            child: Text(
              '$have/${find.count}',
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                weight: FontWeight.w700,
                color: all ? color : AppColors.luna,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          IconButton(
            tooltip: l.hallazgosOneMore,
            onPressed: all ? null : () => onStep(1),
            icon: Icon(all ? Icons.check_rounded : Icons.add_rounded),
            color: color,
            disabledColor: color,
          ),
        ],
      ),
    );
  }
}

/// A collectible, by what it is; a boss or an ending, by its own name.
class _Name extends StatelessWidget {
  const _Name({required this.find, required this.on});
  final Hallazgo find;
  final bool on;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        (find.secret ? null : find.told) ?? find.name,
        style: AppFonts.ui(
          size: AppFontSize.bodyLg,
          weight: FontWeight.w600,
          color: on ? AppColors.luna : AppColors.lunaDim,
        ),
      ),
      if (find.told != null)
        Text(
          find.secret ? find.told! : find.name,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaFaint,
          ),
        ),
    ],
  );
}

/// One there's only one of: met, or not yet.
class _Found extends StatelessWidget {
  const _Found({
    super.key,
    required this.find,
    required this.veiled,
    required this.got,
    required this.color,
    required this.onReveal,
    required this.onMark,
  });
  final Hallazgo find;
  final bool veiled, got;
  final Color color;
  final VoidCallback onReveal;
  final ValueChanged<bool> onMark;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Semantics(
      container: true,
      checked: veiled ? null : got,
      button: veiled,
      child: Pressable(
        radius: 14,
        onTap: veiled ? onReveal : () => onMark(!got),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Icon(
                  veiled
                      ? Icons.visibility_off_rounded
                      : got
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: veiled ? 17 : 22,
                  color: got ? color : AppColors.lunaFaint,
                ),
              ),
              Expanded(
                child: veiled
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            find.kind == HallazgoKind.jefe
                                ? l.hallazgosBossVeiled
                                : l.hallazgosEndVeiled,
                            style: AppFonts.ui(
                              size: AppFontSize.bodyLg,
                              weight: FontWeight.w600,
                              color: AppColors.lunaDim,
                            ),
                          ),
                          Text(
                            l.hallazgosVeiledBody,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaFaint,
                            ),
                          ),
                        ],
                      )
                    : _Name(find: find, on: got),
              ),
              if (got)
                Icon(Icons.check_rounded, size: 20, color: color)
              else if (!veiled)
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.lunaFaint, width: 1.3),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
