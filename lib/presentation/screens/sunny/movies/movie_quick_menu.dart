import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/explore/aside_list.dart' show asideIcon;
import '../../../widgets/glass/glass.dart';
import '../../../widgets/glass/glass_snapshot.dart';
import 'movie_visuals.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/settled_fade.dart';

/// Held on a poster: where to keep it, right by the finger, without
/// opening its sheet. For a title already kept, where to move it.
Future<void> showMovieQuickMenu(
  BuildContext context,
  MovieResult result, {
  required Offset at,
  VoidCallback? onKept,
  VoidCallback? onAside,
}) {
  HapticFeedback.mediumImpact();
  final dim = Colors.black.withValues(alpha: 0.45);
  final behind = GlassSnapshot.capture(blur: AppGlass.blur);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: dim,
    transitionDuration: AppMotion.fast,
    pageBuilder: (_, a, _) => GlassSnapshot.scope(
      photo: behind,
      dim: dim,
      child: _QuickMenu(
        parent: context,
        result: result,
        at: at,
        onKept: onKept,
        onAside: onAside,
        reveal: CurvedAnimation(parent: a, curve: AppMotion.enter),
      ),
    ),
    // Only a scale: fading the whole panel would fade its blur too, and a
    // blur under a fade shows cut edges. The words fade in on the glass.
    transitionBuilder: (context, a, _, child) => ScaleTransition(
      scale: Tween(
        begin: 0.92,
        end: 1.0,
      ).animate(CurvedAnimation(parent: a, curve: AppMotion.enter)),
      alignment: Alignment.topCenter,
      child: child,
    ),
  );
}

class _QuickMenu extends ConsumerWidget {
  const _QuickMenu({
    required this.parent,
    required this.result,
    required this.at,
    required this.reveal,
    this.onKept,
    this.onAside,
  });

  /// The menu coming in: its words fade with it.
  final Animation<double> reveal;

  /// The screen it was opened from: what it opens next opens there.
  final BuildContext parent;
  final MovieResult result;
  final Offset at;
  final VoidCallback? onKept, onAside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watch(ownedMovieProvider)(result);
    final series = result.isSeries;
    final statuses = series ? MovieStatus.forSeries : MovieStatus.forMovies;
    final actions = ref.read(movieActionsProvider);
    final router = GoRouter.of(context);

    Future<void> keep(MovieStatus status) async {
      HapticFeedback.selectionClick();
      Navigator.pop(context);
      if (owned != null) {
        if (owned.status != status) await actions.setStatus(owned, status);
        return;
      }
      onKept?.call();
      final m = await actions.add(result, status);
      if (!parent.mounted) return;
      showSunnySnack(
        parent,
        l.movieKeptAs(m.title, status.label(l, series: series)),
        icon: status.icon,
        action: l.movieUndo,
        onAction: () => actions.delete(m),
      );
    }

    final items = <Widget>[
      for (final s in statuses)
        // A new title starts as to see, watching or seen; dropping it is
        // only for one already kept.
        if (owned != null || s != MovieStatus.abandonada)
          _Item(
            icon: s.icon,
            color: s.color,
            // A movie not yet kept: what was done ("La vi").
            label: owned == null && s == MovieStatus.vista && !series
                ? l.movieMarkSeen
                : s.label(l, series: series),
            selected: owned?.status == s,
            onTap: () => keep(s),
          ),
      const Divider(height: AppSpacing.md, color: Color(0x22FFFFFF)),
      if (owned != null && owned.status.isSeen)
        _Item(
          icon: Icons.event_repeat_rounded,
          color: SunnyColors.sol,
          label: l.movieWantAgain,
          selected: owned.again,
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
            actions.wantAgain(owned, !owned.again);
          },
        ),
      // Its full page, kept or not.
      _Item(
        icon: Icons.arrow_forward_rounded,
        color: AppColors.lunaDim,
        label: l.movieOpen,
        onTap: () {
          Navigator.pop(context);
          final id = owned?.id ?? Movie.idFor(result.id, series: series);
          router.push('/pelicula/${Uri.encodeComponent(id)}');
        },
      ),
      if (owned == null && onAside != null)
        _Item(
          icon: asideIcon,
          color: AppColors.lunaDim,
          label: l.asideAction,
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
            onAside!();
          },
        ),
    ];

    return SafeArea(
      child: CustomSingleChildLayout(
        delegate: _NearFinger(at - MediaQuery.paddingOf(context).topLeft),
        child: SizedBox(
          width: 248,
          child: GlassPanel(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: SettledFade(
              opacity: reveal,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xs,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(weight: FontWeight.w700),
                          ),
                          Text(
                            owned != null
                                ? '${l.movieInLibrary} · '
                                      '${owned.status.label(l, series: series)}'
                                : [
                                    if (series) l.movieSeriesBadge,
                                    if (result.year != null) '${result.year}',
                                  ].join(' · '),
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: owned?.status.color ?? AppColors.lunaFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...items,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Pressable(
      radius: 12,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md - 2,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                label,
                style: AppFonts.ui(
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected) Icon(Icons.check_rounded, size: 18, color: color),
          ],
        ),
      ),
    ),
  );
}

/// Puts the menu just under the finger, or above it when there's no room
/// below, always inside the screen.
class _NearFinger extends SingleChildLayoutDelegate {
  const _NearFinger(this.at);

  final Offset at;

  static const _margin = AppSpacing.page;
  static const _gap = 12.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => c.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = (at.dx - child.width / 2).clamp(
      _margin,
      (size.width - child.width - _margin).clamp(_margin, double.infinity),
    );
    final below = at.dy + _gap;
    final y = below + child.height <= size.height - _margin
        ? below
        : (at.dy - _gap - child.height).clamp(_margin, double.infinity);
    return Offset(x.toDouble(), y.toDouble());
  }

  @override
  bool shouldRelayout(_NearFinger old) => old.at != at;
}
