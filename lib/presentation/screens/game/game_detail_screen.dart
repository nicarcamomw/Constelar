import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/catalog.dart';
import '../../../domain/entities/game.dart';
import '../../state/library_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../library/status_sheet.dart';
import 'game_journal.dart';
import 'game_release.dart';
import '../../../l10n/l10n.dart';

/// One world, up close: its status, hours, progress, rating and notes.
class GameDetailScreen extends ConsumerWidget {
  const GameDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameProvider(id)).value;
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 11),
          if (game != null) ...[
            // The cover itself, blurred into the sky behind it.
            if (game.coverUrl != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 460,
                child: IgnorePointer(
                  child: ShaderMask(
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Colors.transparent],
                    ).createShader(r),
                    blendMode: BlendMode.dstIn,
                    child: Opacity(
                      opacity: 0.45,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: 40,
                          sigmaY: 40,
                          tileMode: TileMode.decal,
                        ),
                        child: CachedNetworkImage(
                          imageUrl: game.coverUrl!,
                          fit: BoxFit.cover,
                          memCacheWidth: 200,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // The world's own light, spilling from behind the cover.
            Positioned(
              top: -120,
              left: -80,
              right: -80,
              height: 520,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        gameHue(game).withValues(alpha: 0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _Body(game: game),
          ],
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            right: AppSpacing.page,
            child: Row(
              children: [
                GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: context.l.back,
                  onTap: () => Navigator.maybePop(context),
                ),
                const Spacer(),
                if (game != null)
                  GlassIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: context.l.removeFromLibrary,
                    color: AppColors.lunaDim,
                    onTap: () => _delete(context, ref, game),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Game game) async {
    final ok = await showGlassConfirm(
      context,
      title: context.l.removeTitle(game.title),
      message: context.l.removeBody,
      confirm: context.l.remove,
      confirmColor: const Color(0xFFFF8A9A),
    );
    if (!ok || !context.mounted) return;
    final actions = ref.read(libraryActionsProvider);
    await actions.delete(game);
    if (!context.mounted) return;
    Navigator.pop(context);
    showGlassSnack(
      context,
      context.l.removedSnack(game.title),
      action: context.l.undo,
      onAction: () => actions.restore(game),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(libraryActionsProvider);
    final top = MediaQuery.paddingOf(context).top;
    var i = 0;
    Widget enter(Widget w) => w
        .animate(delay: (60 * i++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.05, duration: AppMotion.slow, curve: AppMotion.enter);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        top + 72,
        AppSpacing.page,
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
      ),
      children: [
        Center(
          child: GameCover(game: game, width: 132, heroTag: 'cover-${game.id}'),
        ),
        const SizedBox(height: AppSpacing.xl),
        enter(_Title(game: game)),
        const SizedBox(height: AppSpacing.xl),
        enter(_StatusCard(game: game)),
        const SizedBox(height: AppSpacing.md),
        enter(_PlayCard(game: game)),
        const SizedBox(height: AppSpacing.md),
        enter(_InfoCard(game: game)),
        const SizedBox(height: AppSpacing.md),
        enter(
          GlassCard(
            onTap: () => context.push('/madriguera', extra: game),
            child: Row(
              children: [
                const Icon(Icons.hub_rounded, color: AppColors.astral),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    context.l.similarGames,
                    style: AppFonts.ui(
                      size: AppFontSize.title,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.lunaFaint,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        enter(ReviewsCard(game: game)),
        const SizedBox(height: AppSpacing.md),
        enter(
          _NotesCard(
            game: game,
            onSave: (notes) => actions.update(
              game.copyWith(notes: notes.trim().isEmpty ? null : notes),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        enter(HistoryCard(game: game)),
        const SizedBox(height: AppSpacing.lg),
        enter(_Dates(game: game)),
      ],
    );
  }
}

class _Title extends ConsumerWidget {
  const _Title({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _rename(context, ref),
          child: Text(
            game.title,
            textAlign: TextAlign.center,
            style: AppFonts.display(size: AppFontSize.headline + 2),
          ),
        ),
        if (game.igdbId != null) ...[
          const SizedBox(height: AppSpacing.xs),
          ReleaseInfo(igdbId: game.igdbId!),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l.statusLore(game.status),
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            color: game.status.color,
            weight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: game.title);
    final name = await showGlassSheet<String>(
      context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l.rename,
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GlassTextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: SeronButton(
                label: context.l.save,
                onPressed: () => Navigator.pop(context, controller.text),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (name != null && name.trim().isNotEmpty && name.trim() != game.title) {
      await ref
          .read(libraryActionsProvider)
          .update(game.copyWith(title: name.trim()));
    }
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      tint: game.status.color,
      glow: 0.45,
      onTap: () => showStatusSheet(context, ref, game),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm + 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: game.status.color.withValues(alpha: 0.15),
              border: Border.all(
                color: game.status.color.withValues(alpha: 0.5),
              ),
            ),
            child: Icon(game.status.icon, size: 20, color: game.status.color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.fieldStatus.toUpperCase(),
                  style: AppFonts.label(),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.status(game.status),
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(context.l.change, style: AppFonts.ui(color: AppColors.lunaDim)),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Hours, progress and rating: the numbers of a playthrough.
class _PlayCard extends ConsumerStatefulWidget {
  const _PlayCard({required this.game});
  final Game game;

  @override
  ConsumerState<_PlayCard> createState() => _PlayCardState();
}

class _PlayCardState extends ConsumerState<_PlayCard> {
  /// The progress while dragging; saved when the finger lifts.
  double? _dragging;

  void _setHours(double h) {
    HapticFeedback.selectionClick();
    final game = widget.game;
    ref
        .read(libraryActionsProvider)
        .update(game.copyWith(hours: h.clamp(0, 99999).toDouble()));
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final actions = ref.read(libraryActionsProvider);
    final progress = _dragging ?? game.progress.toDouble();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l.hoursLabel.toUpperCase(),
                      style: AppFonts.label(),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    GestureDetector(
                      onTap: () => _editHours(context),
                      child: Text(
                        formatHours(game.hours),
                        style: AppFonts.display(size: AppFontSize.display),
                      ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.remove_rounded,
                size: 40,
                onTap: () => _setHours(game.hours - 1),
              ),
              const SizedBox(width: AppSpacing.sm),
              GlassIconButton(
                icon: Icons.add_rounded,
                size: 40,
                color: AppColors.seron,
                onTap: () => _setHours(game.hours + 1),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l.progressLabel.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              Text(
                '${progress.round()} %',
                style: AppFonts.ui(
                  color: AppColors.seron,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: AppColors.seron,
              inactiveTrackColor: const Color(0x1AE4ECFF),
              thumbColor: AppColors.luna,
              overlayColor: AppColors.seron.withValues(alpha: 0.15),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 8,
                elevation: 4,
              ),
              trackShape: const RoundedRectSliderTrackShape(),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            child: Slider(
              value: progress,
              max: 100,
              divisions: 20,
              onChanged: (v) {
                if (v.round() != progress.round()) {
                  HapticFeedback.selectionClick();
                }
                setState(() => _dragging = v);
              },
              onChangeEnd: (v) {
                actions.update(game.copyWith(progress: v.round()));
                setState(() => _dragging = null);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l.yourRating.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              RatingStars(
                rating: game.rating,
                size: 26,
                onChanged: (r) {
                  HapticFeedback.lightImpact();
                  actions.update(game.copyWith(rating: r));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editHours(BuildContext context) async {
    // Always in hours ("0.75", never "45 min"), so saving it back doesn't
    // turn minutes into hours.
    final h0 = widget.game.hours;
    final controller = TextEditingController(
      text: h0 == h0.roundToDouble()
          ? '${h0.round()}'
          : '${double.parse(h0.toStringAsFixed(2))}',
    );
    final value = await showGlassSheet<String>(
      context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l.hoursPlayed,
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GlassTextField(
              controller: controller,
              autofocus: true,
              icon: Icons.schedule_rounded,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: SeronButton(
                label: context.l.save,
                onPressed: () => Navigator.pop(context, controller.text),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    final h = double.tryParse(value?.replaceAll(',', '.') ?? '');
    if (h != null) _setHours(h);
  }
}

class _InfoCard extends ConsumerWidget {
  const _InfoCard({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(libraryActionsProvider);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EditRow(
            label: context.l.fieldPlatform.toUpperCase(),
            onEdit: () async {
              final picked = await _pick(
                context,
                context.l.fieldPlatform,
                Catalog.platforms,
                {?game.platform},
                context.l.platform,
                multi: false,
              );
              if (picked != null) {
                actions.update(game.copyWith(platform: picked.firstOrNull));
              }
            },
            child: Text(
              game.platform == null
                  ? context.l.notChosen
                  : context.l.platform(game.platform!),
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: game.platform == null
                    ? AppColors.lunaFaint
                    : AppColors.luna,
              ),
            ),
          ),
          const Divider(height: AppSpacing.xl, color: Color(0x1ABFD6FF)),
          _EditRow(
            label: context.l.genresConstellations.toUpperCase(),
            onEdit: () async {
              final picked = await _pick(
                context,
                context.l.fieldGenres,
                Catalog.genres,
                game.genres.toSet(),
                context.l.genre,
                multi: true,
              );
              if (picked != null) {
                actions.update(
                  game.copyWith(
                    genres: [
                      for (final g in Catalog.genres)
                        if (picked.contains(g)) g,
                    ],
                  ),
                );
              }
            },
            child: game.genres.isEmpty
                ? Text(
                    context.l.notChosen,
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      color: AppColors.lunaFaint,
                    ),
                  )
                : Wrap(
                    spacing: AppSpacing.xs + 2,
                    runSpacing: AppSpacing.xs + 2,
                    children: [
                      for (final g in game.genres)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            color: AppColors.astral.withValues(alpha: 0.12),
                            border: Border.all(
                              color: AppColors.astral.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            context.l.genre(g),
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.luna,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EditRow extends StatelessWidget {
  const _EditRow({
    required this.label,
    required this.child,
    required this.onEdit,
  });
  final String label;
  final Widget child;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onEdit,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppFonts.label()),
                const SizedBox(height: AppSpacing.sm),
                child,
              ],
            ),
          ),
          const Icon(Icons.edit_rounded, size: 16, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Picks one ([multi] false) or several options in a glass sheet. Returns
/// null if dismissed.
Future<Set<String>?> _pick(
  BuildContext context,
  String title,
  List<String> options,
  Set<String> initial,
  String Function(String) display, {
  required bool multi,
}) {
  return showGlassSheet<Set<String>>(
    context,
    builder: (context) {
      final chosen = {...initial};
      return StatefulBuilder(
        builder: (context, setState) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AppFonts.ui(
                  size: AppFontSize.titleLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final o in options)
                    GlassChip(
                      label: display(o),
                      color: multi ? AppColors.astral : AppColors.seron,
                      selected: chosen.contains(o),
                      onTap: () {
                        if (!multi) {
                          Navigator.pop(
                            context,
                            chosen.contains(o) ? <String>{} : {o},
                          );
                          return;
                        }
                        setState(
                          () => chosen.contains(o)
                              ? chosen.remove(o)
                              : chosen.add(o),
                        );
                      },
                    ),
                ],
              ),
              if (multi) ...[
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: SeronButton(
                    label: context.l.done,
                    onPressed: () => Navigator.pop(context, chosen),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _NotesCard extends StatefulWidget {
  const _NotesCard({required this.game, required this.onSave});
  final Game game;
  final ValueChanged<String> onSave;

  @override
  State<_NotesCard> createState() => _NotesCardState();
}

class _NotesCardState extends State<_NotesCard> {
  late final _controller = TextEditingController(text: widget.game.notes ?? '');
  Timer? _debounce;

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 700),
      () => widget.onSave(v),
    );
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      widget.onSave(_controller.text);
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l.notesLabel.toUpperCase(), style: AppFonts.label()),
          const SizedBox(height: AppSpacing.sm),
          GlassTextField(
            controller: _controller,
            hint: context.l.notesHint,
            maxLines: null,
            onChanged: _changed,
          ),
        ],
      ),
    );
  }
}

class _Dates extends StatelessWidget {
  const _Dates({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final lines = [
      context.l.arrivedOn(formatDate(game.addedAt)),
      if (game.finishedAt != null)
        context.l.starSince(formatDate(game.finishedAt!)),
    ];
    return Column(
      children: [
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              l,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ),
      ],
    );
  }
}
