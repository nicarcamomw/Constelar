import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/ambiente/home_layout.dart';
import '../../../l10n/l10n.dart';
import '../../state/home_layout_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';

/// "Inicio a tu gusto": [ambiente]'s pieces, each dragged by its handle or
/// turned off. Every change shows on Inicio at once.
Future<void> showHomeLayoutSheet(BuildContext context, Ambiente ambiente) =>
    showGlassSheet<void>(context, builder: (_) => _HomeLayoutSheet(ambiente));

extension on HomeCard {
  IconData get icon => switch (this) {
    HomeCard.glance => Icons.dashboard_rounded,
    HomeCard.year => Icons.auto_awesome_rounded,
    HomeCard.week => Icons.calendar_view_week_rounded,
    HomeCard.memory => Icons.history_rounded,
    HomeCard.metas => Icons.flag_rounded,
    HomeCard.travesias => Icons.explore_rounded,
    HomeCard.now => Icons.play_circle_outline_rounded,
    HomeCard.sleeping => Icons.bedtime_rounded,
    HomeCard.liked => Icons.favorite_rounded,
  };

  String title(AppLocalizations l, Ambiente a) {
    final sunny = a == Ambiente.sunny;
    return switch (this) {
      HomeCard.glance => sunny ? l.homeCardCine : l.homeCardWorlds,
      HomeCard.year => l.yearTitle,
      HomeCard.week => l.weekTitle,
      HomeCard.memory => l.memoryTitle,
      HomeCard.metas => l.metasTitle,
      HomeCard.travesias => l.homeWeekTravesias,
      HomeCard.now => sunny ? l.homeAlsoWatching : l.homeAlsoPlaying,
      HomeCard.sleeping => l.homeUnharvested,
      HomeCard.liked => l.homeCardLiked,
    };
  }

  String detail(AppLocalizations l) => switch (this) {
    HomeCard.glance => l.homeCardGlanceBody,
    HomeCard.year => l.homeCardYearBody,
    HomeCard.week => l.homeCardWeekBody,
    HomeCard.memory => l.homeCardMemoryBody,
    HomeCard.metas => l.homeCardMetasBody,
    HomeCard.travesias => l.homeCardTravesiasBody,
    HomeCard.now => l.homeCardNowBody,
    HomeCard.sleeping => l.homeCardSleepingBody,
    HomeCard.liked => l.homeCardLikedBody,
  };
}

class _HomeLayoutSheet extends ConsumerStatefulWidget {
  const _HomeLayoutSheet(this.ambiente);
  final Ambiente ambiente;

  @override
  ConsumerState<_HomeLayoutSheet> createState() => _HomeLayoutSheetState();
}

class _HomeLayoutSheetState extends ConsumerState<_HomeLayoutSheet> {
  /// Its own, ahead of the phone's copy: a drop stays where it fell.
  late var _layout = ref.read(homeLayoutProvider(widget.ambiente));

  void _set(HomeLayout next) {
    setState(() => _layout = next);
    setHomeLayout(ref, next);
  }

  void _move(int from, int to) {
    if (from != to) _set(_layout.moved(from, to));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final palette = AmbientPalette.forAmbiente(widget.ambiente);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.homeLayoutTitle,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              // Room kept while there's nothing to put back: the title
              // doesn't jump on the first change.
              Visibility.maintain(
                visible: !_layout.isUsual,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _set(HomeLayout.usual(widget.ambiente));
                  },
                  child: Text(
                    l.homeLayoutReset,
                    style: AppFonts.ui(
                      weight: FontWeight.w600,
                      color: palette.accent,
                    ),
                  ),
                ),
              ),
            ],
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
            l.homeLayoutHint,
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
            itemCount: _layout.order.length,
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
                      color: Color.lerp(
                        Colors.transparent,
                        Color.lerp(palette.background, palette.accent, 0.12),
                        t,
                      ),
                    ),
                    child: child,
                  ),
                );
              },
              child: Material(type: MaterialType.transparency, child: child),
            ),
            itemBuilder: (context, i) {
              final card = _layout.order[i];
              return _Row(
                key: ValueKey(card),
                index: i,
                icon: card.icon,
                title: card.title(l, widget.ambiente),
                detail: card.detail(l),
                accent: palette.accent,
                on: !_layout.off.contains(card),
                onChanged: (on) {
                  HapticFeedback.selectionClick();
                  _set(_layout.withCard(card, on: on));
                },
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
    required this.icon,
    required this.title,
    required this.detail,
    required this.accent,
    required this.on,
    required this.onChanged,
  });

  final int index;
  final IconData icon;
  final String title, detail;
  final Color accent;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: MergeSemantics(
          child: Pressable(
            radius: AppRadius.chip,
            onTap: () => onChanged(!on),
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.sm,
                top: AppSpacing.xs,
                bottom: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: on ? accent : AppColors.lunaFaint,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppFonts.ui(
                            weight: FontWeight.w600,
                            color: on ? AppColors.luna : AppColors.lunaDim,
                          ),
                        ),
                        Text(
                          detail,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Switch(
                    value: on,
                    activeThumbColor: accent,
                    onChanged: onChanged,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ReorderableDragStartListener(
        index: index,
        child: Semantics(
          label: context.l.priorityHandle,
          child: const SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.drag_handle_rounded, color: AppColors.lunaDim),
          ),
        ),
      ),
    ],
  );
}

/// At the foot of Inicio: arranges it.
class HomeLayoutButton extends StatelessWidget {
  const HomeLayoutButton({super.key, required this.ambiente});
  final Ambiente ambiente;

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      onPressed: () {
        HapticFeedback.selectionClick();
        showHomeLayoutSheet(context, ambiente);
      },
      icon: const Icon(Icons.tune_rounded, size: 18, color: AppColors.lunaDim),
      label: Text(
        context.l.homeLayoutTitle,
        style: AppFonts.ui(color: AppColors.lunaDim),
      ),
    ),
  );
}

/// The same from Ajustes, for the world around.
class HomeLayoutTile extends StatelessWidget {
  const HomeLayoutTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final palette = AmbientPalette.of(context);
    return GlassCard(
      onTap: () => showHomeLayoutSheet(context, palette.ambiente),
      child: Row(
        children: [
          Icon(Icons.tune_rounded, color: palette.accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.homeLayoutTitle,
                  style: AppFonts.ui(weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  l.homeLayoutBody,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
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
}
