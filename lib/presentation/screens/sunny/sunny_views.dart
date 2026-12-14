import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/logic/body_tone.dart';
import '../../widgets/sky/hour_tone.dart';
import '../../widgets/sky/eclipse_body.dart';
import '../../state/library_providers.dart'
    show clockProvider, hourTurnProvider;
import '../../widgets/glow.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/ciclo.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/ciclo_providers.dart';
import '../../state/movie_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/sky/home_body.dart';
import '../../widgets/sky/sunny_sun.dart';
import 'ciclo_picker.dart';
import 'la_mancha_sheet.dart';
import 'movies/movie_visuals.dart';
import 'movies/tonight_sheet.dart';
import '../../widgets/pressable.dart';

/// Sunny's body on Inicio: the sun in its Ciclo. A Ciclo that arrives
/// (not the first one shown) comes in with a flare.
class SunnyBody extends ConsumerStatefulWidget {
  const SunnyBody({super.key});

  @override
  ConsumerState<SunnyBody> createState() => _SunnyBodyState();
}

class _SunnyBodyState extends ConsumerState<SunnyBody> {
  CicloSolar? _shown;

  @override
  Widget build(BuildContext context) {
    final ciclo = ref.watch(cicloSolarProvider);
    final arriving = _shown != null && _shown != ciclo;
    _shown = ciclo;
    ref.watch(hourTurnProvider);
    final now = ref.read(clockProvider)();
    return HomeBody(
      light: SunnyColors.sol,
      // Where it is, it stays: only its tone follows the hour.
      child: HourTone(
        tone: BodyTone.sunAt(now),
        // The Moon over it on the day of a real eclipse of the Sun, or held.
        builder: (context, tone) => EclipseBody(
          solar: true,
          size: HomeBody.size,
          now: now,
          tone: tone,
          builder: (context, tone) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 700),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: SunnySun(
              key: ValueKey(ciclo),
              size: HomeBody.size,
              flow: 0.6,
              interactive: true,
              look: ciclo.look,
              flareOnArrival: arriving,
              onMancha: () => showLaManchaSheet(context),
              tone: tone,
            ),
          ),
        ),
      ),
    );
  }
}

/// Inicio in Sunny, under the sun ([SunnyBody]): Solen, the Ciclos, and
/// what's coming.
class SunnyHero extends ConsumerWidget {
  const SunnyHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nuevo = ref.watch(cicloNuevoProvider);
    return Column(
      children: [
        const _SolenLine(),
        const SizedBox(height: AppSpacing.md),
        if (nuevo != null) ...[
          CicloNuevoBanner(ciclo: nuevo),
          const SizedBox(height: AppSpacing.md),
        ],
        const CicloPicker(),
        const SizedBox(height: AppSpacing.lg),
        const _CineCard(),
      ],
    );
  }
}

/// Sunny's own level, in Solen: the light of what the Controller watches.
class _SolenLine extends ConsumerWidget {
  const _SolenLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = ref.watch(solenStandingProvider);
    return Semantics(
      label: l.solenLevelLine(s.level, formatSeron(s.seron)),
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            l.solenLevelLine(s.level, formatSeron(s.seron)),
            style: AppFonts.display(
              size: AppFontSize.title,
              color: SunnyColors.corazon,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l.solenTagline,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: SunnyColors.alba.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: GlowProgress(
              value: s.levelProgress,
              color: SunnyColors.sol,
              height: 4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.solenToNext(formatSeron(s.toNextLevel), s.level + 1),
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ),
    );
  }
}

/// Inicio's window onto Sunny's cinema: how much it shines, the latest
/// movies, and a way in.
class _CineCard extends ConsumerWidget {
  const _CineCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final loaded = ref.watch(moviesProvider).value;
    final movies = loaded ?? const <Movie>[];
    final stats = ref.watch(movieStatsProvider);
    final recent = [...movies]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final toSee = [
      for (final m in movies)
        if (m.status == MovieStatus.porVer) m,
    ];
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.6,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          Text(
            '${l.sunnyTitle} · ${l.sunnyEpithet}'.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppFonts.label(color: SunnyColors.sol),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Still coming from the phone: its shape, not "empty".
          if (loaded == null) ...[
            const LoadingBlock(width: 200, height: 26),
            const SizedBox(height: AppSpacing.md),
            const TextSkeleton(lines: 2),
          ] else if (movies.isEmpty) ...[
            GlowText(
              l.movieLibraryEmpty,
              textAlign: TextAlign.center,
              style: AppFonts.display(size: AppFontSize.headline),
              glow: SunnyColors.sol.withValues(alpha: 0.55),
              blur: 24,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l.sunnyWakingBody,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: AppColors.lunaDim,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SunButton(
              label: l.movieGoSearch,
              icon: Icons.travel_explore_rounded,
              onPressed: () => context.go('/buscar'),
            ),
          ] else ...[
            Text(
              '${stats.seen} ${l.movieStatSeen} · ${stats.toSee} ${l.movieStatToSee}',
              textAlign: TextAlign.center,
              style: AppFonts.display(size: AppFontSize.headline),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recent.length.clamp(0, 10),
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, i) {
                  final m = recent[i];
                  return Semantics(
                    button: true,
                    label: m.title,
                    excludeSemantics: true,
                    child: Pressable(
                      radius: AppRadius.chip,
                      onTap: () => context.push(
                        '/pelicula/${Uri.encodeComponent(m.id)}',
                      ),
                      child: MoviePoster(
                        url: MovieResult.image(m.poster, 'w185'),
                        title: m.title,
                        width: 80,
                      ),
                    ),
                  );
                },
              ),
            ),
            if (toSee.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              SunButton(
                label: l.movieTonight,
                icon: Icons.casino_rounded,
                onPressed: () => showTonightSheet(context, toSee),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => context.go('/biblioteca'),
              child: IconLabel(
                l.navLibrary,
                icon: Icons.arrow_forward_rounded,
                color: SunnyColors.sol,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
