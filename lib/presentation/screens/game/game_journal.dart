import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_event.dart';
import '../../../domain/logic/status_spans.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/kept_words.dart';
import '../../widgets/pressable.dart';
import '../../widgets/rating_card.dart';
import '../../widgets/rating_icons.dart';
import 'game_timeline.dart';
import 'session_sheet.dart';

/// The Controller's reviews of a world, newest first, and a way to write one.
class ReviewsCard extends ConsumerWidget {
  const ReviewsCard({super.key, required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(gameEventsProvider(game.id));
    final events = async.value ?? const [];
    final reviews = events.where((e) => e.isReview).toList().reversed.toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l.reviewsTitle.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              if (reviews.isNotEmpty)
                Text(
                  '${reviews.length}',
                  style: AppFonts.label(color: AppColors.lunaFaint),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (!async.hasValue)
            const TextSkeleton(lines: 2)
          else if (reviews.isEmpty)
            Text(
              context.l.reviewsEmpty,
              style: AppFonts.ui(color: AppColors.lunaFaint, height: 1.4),
            )
          else
            for (final (i, r) in reviews.indexed) ...[
              if (i > 0)
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  color: const Color(0x14BFD6FF),
                ),
              _Review(game: game, review: r),
            ],
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            button: true,
            child: Pressable(
              radius: 8,
              onTap: () => showReviewSheet(context, ref, game),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: WriteReview(
                  label: context.l.writeReview,
                  color: CoverTone.of(context, AppColors.seron),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Review extends ConsumerWidget {
  const _Review({required this.game, required this.review});
  final Game game;
  final GameEvent review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = review.status;
    return Pressable(
      radius: AppRadius.chip,
      onTap: () => showReviewSheet(context, ref, game, editing: review),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (status != null) ...[
                Icon(status.icon, size: 14, color: status.color),
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: Text(
                  status == null
                      ? formatDate(review.at)
                      : context.l.reviewWhile(
                          formatDate(review.at),
                          context.l.status(status),
                        ),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ),
              if (review.rating != null) RatingStars(rating: review.rating),
            ],
          ),
          if ((review.text ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              review.text!,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: AppColors.luna.withValues(alpha: 0.85),
                height: 1.5,
              ),
            ),
          ] else if (review.rating != null) ...[
            // No words: only the score given at that moment.
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l.reviewOnlyRating(ratingText(context, review.rating!)),
              style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

/// Writes a new review, or edits (or deletes) [editing].
Future<void> showReviewSheet(
  BuildContext context,
  WidgetRef ref,
  Game game, {
  GameEvent? editing,
}) async {
  final actions = ref.read(libraryActionsProvider);
  final result = await showGlassSheet<_ReviewResult>(
    context,
    builder: (_) => _ReviewSheet(game: game, editing: editing),
  );
  if (result == null) return;
  // Left with no words and no stars, there's no review: gone too (with the
  // same way back), not kept as it was as if nothing had been done.
  final empty = result.text.isEmpty && result.rating == null;
  if (editing != null && (result.delete || empty)) {
    await actions.deleteReview(editing);
    if (context.mounted) {
      showGlassSnack(
        context,
        context.l.reviewDeleted,
        icon: Icons.delete_outline_rounded,
        action: context.l.undo,
        onAction: () => actions.restoreReview(editing),
      );
    }
  } else if (!empty) {
    if (editing == null) {
      await actions.reviewNow(
        game.id,
        text: result.text,
        rating: result.rating,
      );
    } else {
      await actions.editReview(
        editing,
        text: result.text,
        rating: result.rating,
      );
    }
  }
}

typedef _ReviewResult = ({bool delete, String text, double? rating});

/// The sheet owns its text field, so it lives exactly as long as the sheet.
class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.game, this.editing});
  final Game game;
  final GameEvent? editing;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late final _text = WordsController.of(
    context,
    'review:${widget.game.id}:${widget.editing?.id}',
    saved: widget.editing?.text,
  );
  // A new one starts from the note the world already has.
  late final double? _was = widget.editing == null
      ? widget.game.rating
      : widget.editing!.rating;

  /// The stars, kept like the words if it's closed without saving: written
  /// as a number, or [_none] for the ones taken away.
  late final _stars = WordsController.of(
    context,
    'stars:${widget.game.id}:${widget.editing?.id}',
    saved: _was?.toString(),
  )..addListener(_starred);

  static const _none = '-';

  double? get _rating => double.tryParse(_stars.text);

  void _starred() => setState(() {});

  @override
  void dispose() {
    _text.dispose();
    _stars.dispose();
    super.dispose();
  }

  void _close({bool delete = false}) {
    final rating = _rating;
    _text.done();
    _stars.done();
    Navigator.pop<_ReviewResult>(context, (
      delete: delete,
      text: _text.text.trim(),
      rating: rating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editing == null ? context.l.writeReview : context.l.editReview,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.game.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: RatingStars(
              rating: _rating,
              size: 32,
              onChanged: (r) {
                HapticFeedback.lightImpact();
                _stars.text = r?.toString() ?? (_was == null ? '' : _none);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KeptWordsLine([_text, _stars]),
          GlassTextField(
            controller: _text,
            autofocus: editing == null,
            hint: context.l.reviewHint,
            maxLines: null,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              if (editing != null)
                TextButton(
                  onPressed: () => _close(delete: true),
                  child: Text(
                    context.l.reviewDelete,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                ),
              const Spacer(),
              SeronButton(label: context.l.save, onPressed: _close),
            ],
          ),
        ],
      ),
    );
  }
}

/// Every time the world changed status, and when it was reviewed.
class HistoryCard extends ConsumerStatefulWidget {
  const HistoryCard({super.key, required this.game});
  final Game game;

  @override
  ConsumerState<HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends ConsumerState<HistoryCard> {
  static const _collapsed = 5;
  var _all = false;

  /// Told now, by the clock at the tap: the page may have been open since
  /// before the session, or since yesterday.
  void _session({GameEvent? editing}) => showSessionSheet(
    context,
    ref.read(libraryActionsProvider),
    widget.game,
    now: ref.read(clockProvider)(),
    editing: editing,
  );

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final events = ref.watch(gameEventsProvider(game.id)).value ?? const [];
    // Worlds added before the journal existed: their arrival, from the library.
    final told = [
      if (!events.any((e) => e.kind == GameEventKind.added))
        GameEvent(gameId: game.id, kind: GameEventKind.added, at: game.addedAt),
      ...events,
      // And the day it became a star, when nothing in it says so.
      if (game.finishedAt case final at?
          when game.status.isStar &&
              !events.any((e) => e.status?.isStar ?? false))
        GameEvent(
          gameId: game.id,
          kind: GameEventKind.status,
          status: game.status,
          at: at,
        ),
    ];
    // Each in its moment: that star may have come before a later review or
    // session. As written when two share it.
    final order = told.indexed.toList()
      ..sort((a, b) {
        final c = b.$2.at.compareTo(a.$2.at);
        return c != 0 ? c : b.$1.compareTo(a.$1);
      });
    final lines = [for (final (_, e) in order) e];
    final shown = _all ? lines : lines.take(_collapsed).toList();
    final now = ref.watch(clockProvider)();
    // Once the journal is read: drawn from part of it, it would be wrong.
    final loaded = ref.watch(gameEventsProvider(game.id)).hasValue;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l.historyTitle.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              if (game.status != GameStatus.pendiente)
                IconButton(
                  tooltip: context.l.sessionLog,
                  onPressed: _session,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_calendar_rounded),
                  iconSize: 20,
                  color: AppColors.lunaDim,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Its life on one line, then each step of it.
          if (loaded) ...[
            StatusTimeline(spans: statusSpans(game, events, now), now: now),
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              color: const Color(0x1ABFD6FF),
            ),
          ],
          for (final (i, e) in shown.indexed)
            _HistoryLine(
              event: e,
              last: i == shown.length - 1,
              onTap: e.kind == GameEventKind.session
                  ? () => _session(editing: e)
                  : null,
            ),
          if (lines.length > _collapsed)
            TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(
                _all
                    ? context.l.historyShowLess
                    : context.l.historyShowAll(lines.length),
                style: AppFonts.ui(
                  color: CoverTone.of(context, AppColors.seron),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryLine extends StatelessWidget {
  const _HistoryLine({required this.event, required this.last, this.onTap});
  final GameEvent event;
  final bool last;

  /// A session's: rewritten by a tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = event.status;
    final (IconData icon, Color color, String text) = switch (event.kind) {
      GameEventKind.added => (
        Icons.add_circle_outline_rounded,
        s?.color ?? AppColors.seron,
        s == null
            ? context.l.historyArrived
            : context.l.historyAdded(context.l.status(s)),
      ),
      GameEventKind.status => (
        s?.icon ?? Icons.swap_horiz_rounded,
        s?.color ?? AppColors.lunaDim,
        context.l.historyStatus(s == null ? '?' : context.l.status(s)),
      ),
      GameEventKind.review => (
        Icons.rate_review_rounded,
        AppColors.completo,
        context.l.historyReview,
      ),
      GameEventKind.session => (
        Icons.power_settings_new_rounded,
        AppColors.seron,
        context.l.historySession(formatHours(event.hours ?? 0)),
      ),
    };
    final note = event.note;
    final line = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A small timeline: a dot per line, joined by a thread.
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.15),
                    border: Border.all(color: color.withValues(alpha: 0.6)),
                  ),
                  child: Icon(icon, size: 12, color: color),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 1, color: const Color(0x26BFD6FF)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: AppFonts.ui(weight: FontWeight.w500)),
                  Text(
                    formatDate(event.at),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                  if (note != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      note,
                      style: AppFonts.ui(
                        color: AppColors.luna.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return line;
    return Semantics(
      button: true,
      hint: context.l.sessionEdit,
      child: Pressable(radius: AppRadius.chip, onTap: onTap, child: line),
    );
  }
}
