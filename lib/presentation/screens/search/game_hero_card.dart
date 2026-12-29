import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/explore_providers.dart' show tsukiSceneProvider;
import '../../state/live_watch.dart';
import '../../state/search_history_providers.dart';
import '../../state/search_providers.dart' show libraryByIgdbProvider;
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/game/game_visuals.dart';
import 'result_sheet.dart';
import 'search_screen.dart' show ResultCover, holdGameResult;

/// Where a world stands in the library, in a card's corner.
class GameStatusDot extends StatelessWidget {
  const GameStatusDot(this.status, {super.key});
  final GameStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.vacio.withValues(alpha: 0.7),
      border: Border.all(color: status.color),
    ),
    child: Icon(status.icon, size: 12, color: status.color),
  );
}

/// A world on a wide card: Explorar's featured, Buscar's best find.
class GameHeroCard extends ConsumerWidget {
  const GameHeroCard(this.r, {super.key, this.onAside, this.onOpen});

  /// Where it can be put aside (Explorar): it was.
  final VoidCallback? onAside;

  /// Called as it's opened or kept (Buscar remembers the search then).
  final VoidCallback? onOpen;
  final GameResult r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watchLive(
      libraryByIgdbProvider.select((all) => all[r.id]),
    );
    final rating = r.rating;
    final art = r.screenshots.isNotEmpty
        ? GameResult.screenshotUrl(r.screenshots.first, size: 't_720p')
        : ref.watch(tsukiSceneProvider(r.id)).value;
    void open() {
      if (onOpen case final onOpen?) {
        rememberSeen(ref, Ambiente.tsuki, SeenTitle.game(r));
        onOpen();
      }
      showResultSheet(context, r);
    }

    return ExploreHeroCard(
      art: art,
      cover: ResultCover(result: r, width: 58),
      title: r.name,
      mark: owned == null ? null : GameStatusDot(owned.status),
      semantics: [
        r.name,
        if (r.year != null) '${r.year}',
        if (rating != null && rating > 0) formatPercent(rating),
        if (owned != null) l.status(owned.status),
      ].join(', '),
      meta: gameMeta(l, r),
      colors: const [AppColors.nebulosa, AppColors.vacio],
      onTap: open,
      onHold: (from, finger) => holdGameResult(
        context,
        ref,
        r,
        from: from,
        finger: finger,
        open: open,
        onKept: onOpen,
        onAside: onAside,
      ),
    );
  }
}

/// The day or the year, the rating and the consoles, under a card's name.
List<Widget> gameMeta(AppLocalizations l, GameResult r) {
  final families = PlatformFamily.ofAll(r.platforms);
  return [
    if (releaseLine(r.year, r.releaseDate, precision: r.precision)
        case final line?)
      ExploreMeta(line, icon: Icons.event_rounded),
    if (r.rating case final rating? when rating > 0)
      ExploreMeta(
        formatPercent(rating),
        icon: Icons.star_rounded,
        color: AppColors.seron,
      ),
    if (families.isNotEmpty)
      Text(
        families.map((f) => f.label).join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppFonts.ui(
          size: AppFontSize.caption,
          weight: FontWeight.w600,
          color: AppColors.lunaFaint,
        ),
      ),
  ];
}
