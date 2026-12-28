import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../state/library_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/kept_words.dart';
import '../../widgets/pressable.dart';

/// The status sheet: the statuses, whether the Controller has it
/// (bought), and the hours and progress. Everything saves as it's touched;
/// "Listo" closes it.
Future<void> showStatusSheet(BuildContext context, WidgetRef ref, Game game) {
  HapticFeedback.mediumImpact();
  return showGlassSheet(context, builder: (_) => _StatusSheet(initial: game));
}

class _StatusSheet extends ConsumerStatefulWidget {
  const _StatusSheet({required this.initial});
  final Game initial;

  @override
  ConsumerState<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends ConsumerState<_StatusSheet> {
  /// The progress while dragging; saved when the finger lifts.
  double? _dragging;

  // The optional review: written here, saved once when the sheet closes
  // (with "Listo" or a swipe), only if stars or words were given. Kept as
  // it's written, for when Android closes the app with the sheet open: the
  // next time, it's there.
  late final WordsController _words, _stars;
  late var _reviewOpen = _words.restored.value || _stars.restored.value;
  // Read now: the ref can't be used any more once the sheet is closing.
  late final LibraryActions _actions;

  @override
  void initState() {
    super.initState();
    _actions = ref.read(libraryActionsProvider);
    _words = WordsController.of(context, 'status:$_id');
    _stars = WordsController.of(context, 'status-stars:$_id')
      ..addListener(_starred);
  }

  void _starred() => setState(() {});

  double? get _rating => double.tryParse(_stars.text);

  @override
  void dispose() {
    final text = _words.text.trim();
    if (_rating != null || text.isNotEmpty) {
      _actions.reviewNow(_id, text: text, rating: _rating);
    }
    for (final c in [_words, _stars]) {
      c
        ..done()
        ..dispose();
    }
    super.dispose();
  }

  String get _id => widget.initial.id;

  void _editHours(double Function(double hours) change) {
    HapticFeedback.selectionClick();
    ref
        .read(libraryActionsProvider)
        .edit(
          _id,
          (g) => g.copyWith(hours: change(g.hours).clamp(0, 99999).toDouble()),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    // Live: each change shows here at once.
    final game =
        ref.watch(gameProvider(widget.initial.id)).value ?? widget.initial;
    final actions = ref.read(libraryActionsProvider);
    final progress = _dragging ?? game.progress.toDouble();
    // "Listo" stays under what scrolls: a short screen scrolls the rest,
    // never it out of reach.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            // Softly in and out at its edges, rather than cut, when it
            // scrolls.
            shaderCallback: (r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [
                Color(0x00FFFFFF),
                Color(0xFFFFFFFF),
                Color(0xFFFFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: [0, 12 / r.height, 1 - 20 / r.height, 1],
            ).createShader(r),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GameCover(game: game, width: 40),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          game.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.titleLg,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final s in kStatusOrder)
                    StatusOption(
                      status: s,
                      selected: s == game.status,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        actions.setStatusOf(_id, s);
                      },
                    ),
                  const _Rule(),
                  _OptionRow(
                    icon: Icons.shopping_bag_rounded,
                    color: AppColors.comprado,
                    title: l.ownedOn,
                    lore: l.ownedLore,
                    selected: game.owned,
                    toggle: true,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      actions.edit(_id, (g) => g.copyWith(owned: !g.owned));
                    },
                  ),
                  const _Rule(),
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.hoursLabel.toUpperCase(),
                                style: AppFonts.label(),
                              ),
                              const SizedBox(height: 2),
                              Semantics(
                                button: true,
                                child: Pressable(
                                  radius: 8,
                                  onTap: () => _askHours(context, game),
                                  child: Text(
                                    formatHours(game.hours),
                                    style: AppFonts.display(
                                      size: AppFontSize.titleLg * 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        GlassIconButton(
                          icon: Icons.remove_rounded,
                          size: 40,
                          tooltip: '-1 h',
                          onTap: () => _editHours((h) => h - 1),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        GlassIconButton(
                          icon: Icons.add_rounded,
                          size: 40,
                          tooltip: '+1 h',
                          color: AppColors.seron,
                          onTap: () => _editHours((h) => h + 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.progressLabel.toUpperCase(),
                            style: AppFonts.label(),
                          ),
                        ),
                        Text(
                          formatPercent(progress.round()),
                          style: AppFonts.ui(
                            color: AppColors.seron,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                    ),
                    child: Slider(
                      value: progress,
                      max: 100,
                      divisions: 20,
                      label: formatPercent(progress.round()),
                      onChanged: (v) {
                        if (v.round() != progress.round()) {
                          HapticFeedback.selectionClick();
                        }
                        setState(() => _dragging = v);
                      },
                      onChangeEnd: (v) {
                        actions.edit(
                          _id,
                          (g) => g.copyWith(progress: v.round()),
                        );
                        setState(() => _dragging = null);
                      },
                    ),
                  ),
                  const _Rule(),
                  _ReviewPart(
                    open: _reviewOpen,
                    stars: _rating,
                    kept: KeptWordsLine([_words, _stars]),
                    words: _words,
                    onOpen: () => setState(() => _reviewOpen = !_reviewOpen),
                    onStars: (r) {
                      HapticFeedback.lightImpact();
                      _stars.text = r?.toString() ?? '';
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Center(
            child: SeronButton(
              label: l.done,
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _askHours(BuildContext context, Game game) async {
    final h = await showGlassSheet<double>(
      context,
      builder: (_) =>
          SingleChildScrollView(child: _HoursSheet(hours: game.hours)),
    );
    if (h != null && mounted) _editHours((_) => h);
  }
}

/// The hours of a world, typed. The field is the sheet's own: it goes when
/// the sheet has left, not when its answer comes.
class _HoursSheet extends StatefulWidget {
  const _HoursSheet({required this.hours});
  final double hours;

  @override
  State<_HoursSheet> createState() => _HoursSheetState();
}

class _HoursSheetState extends State<_HoursSheet> {
  late final _hours = TextEditingController(text: _written(widget.hours));

  /// Always in hours ("0.75", never "45 min"), so saving it back doesn't
  /// turn minutes into hours.
  static String _written(double h) => h == h.roundToDouble()
      ? '${h.round()}'
      : '${double.parse(h.toStringAsFixed(2))}';

  /// What's written, in hours; null if it isn't a number.
  static double? _read(String v) {
    final h = double.tryParse(v.replaceAll(',', '.'));
    return h != null && h.isFinite ? h : null;
  }

  /// Nothing written says nothing: it waits for a number, instead of closing
  /// as if it had been saved.
  void _save() {
    final h = _read(_hours.text);
    if (h != null) Navigator.pop(context, h);
  }

  @override
  void dispose() {
    _hours.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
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
          controller: _hours,
          autofocus: true,
          icon: Icons.schedule_rounded,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          // A keyboard of the phone's own can still write anything.
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            LengthLimitingTextInputFormatter(8),
          ],
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: ValueListenableBuilder(
            valueListenable: _hours,
            builder: (context, hours, _) => SeronButton(
              label: context.l.save,
              onPressed: _read(hours.text) == null ? null : _save,
            ),
          ),
        ),
      ],
    ),
  );
}

/// "Añadir reseña (opcional)": opens to stars and a text field. Stars
/// alone leave only the rating; words make it a review.
class _ReviewPart extends StatelessWidget {
  const _ReviewPart({
    required this.open,
    required this.stars,
    required this.kept,
    required this.words,
    required this.onOpen,
    required this.onStars,
  });

  final bool open;
  final double? stars;

  /// Says when what's here was left from before.
  final Widget kept;
  final TextEditingController words;
  final VoidCallback onOpen;
  final ValueChanged<double?> onStars;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          type: MaterialType.transparency,
          child: Pressable(
            radius: AppRadius.card - 6,
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const Icon(
                    Icons.rate_review_rounded,
                    size: 20,
                    color: AppColors.completo,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.reviewAdd,
                          style: AppFonts.ui(
                            size: AppFontSize.bodyLg,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          l.reviewOptional,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: AppMotion.fast,
                    child: const Icon(
                      Icons.expand_more_rounded,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: AppMotion.normal,
          curve: AppMotion.enter,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: RatingStars(
                          rating: stars,
                          size: 32,
                          onChanged: onStars,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      kept,
                      GlassTextField(
                        controller: words,
                        hint: l.reviewHint,
                        maxLines: null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l.reviewStarsOnly,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Divider(height: 1, color: AppGlass.rimFaint),
  );
}

/// A row to pick a status: icon, name and what it means in Constelar.
class StatusOption extends StatelessWidget {
  const StatusOption({
    super.key,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final GameStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _OptionRow(
    icon: status.icon,
    color: status.color,
    title: context.l.status(status),
    lore: context.l.statusLore(status),
    selected: selected,
    onTap: onTap,
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.lore,
    required this.selected,
    required this.onTap,
    this.toggle = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String lore;
  final bool selected;
  final VoidCallback onTap;

  /// On or off by itself (not one choice among others).
  final bool toggle;

  @override
  Widget build(BuildContext context) {
    final c = color;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        button: true,
        selected: toggle ? null : selected,
        toggled: toggle ? selected : null,
        child: Material(
          type: MaterialType.transparency,
          child: Pressable(
            radius: AppRadius.card - 6,
            onTap: onTap,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card - 6),
                color: selected ? c.withValues(alpha: 0.14) : null,
                border: Border.all(
                  color: selected
                      ? c.withValues(alpha: 0.5)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: c),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppFonts.ui(
                            size: AppFontSize.bodyLg,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          lore,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected) Icon(Icons.check_rounded, size: 18, color: c),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
