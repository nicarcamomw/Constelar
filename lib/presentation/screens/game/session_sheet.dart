import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_event.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/kept_words.dart';

/// Writes down a session of [game] ("2 h, yesterday", and a note if there's
/// something to say), or rewrites (or deletes) [editing]. Its hours go to
/// the world's.
///
/// [actions] come from outside: it also opens from a notice, whose page may
/// be gone by then.
Future<void> showSessionSheet(
  BuildContext context,
  LibraryActions actions,
  Game game, {
  required DateTime now,
  GameEvent? editing,
}) async {
  final result = await showGlassSheet<_SessionResult>(
    context,
    builder: (_) => _SessionSheet(game: game, now: now, editing: editing),
  );
  if (result == null) return;
  if (editing == null) {
    await actions.addSession(
      game.id,
      result.hours,
      result.at,
      note: result.note,
    );
    if (!context.mounted) return;
    showGlassSnack(
      context,
      context.l.sessionAdded(formatHours(result.hours), game.title),
      icon: Icons.schedule_rounded,
    );
  } else if (result.delete) {
    await actions.deleteSession(editing);
    if (!context.mounted) return;
    showGlassSnack(
      context,
      context.l.sessionDeleted(formatHours(editing.hours ?? 0)),
      icon: Icons.delete_outline_rounded,
      action: context.l.undo,
      onAction: () => actions.restoreSession(editing),
    );
  } else {
    await actions.editSession(editing, hours: result.hours, note: result.note);
  }
}

typedef _SessionResult = ({
  bool delete,
  double hours,
  DateTime at,
  String note,
});

/// The next half hour up from [h], or down: "1.3" goes to 1.5 or to 1.
double stepHours(double h, int by) =>
    ((by > 0 ? (h * 2).floor() + 1 : (h * 2).ceil() - 1) / 2).clamp(0.5, 24);

class _SessionSheet extends StatefulWidget {
  const _SessionSheet({required this.game, required this.now, this.editing});
  final Game game;
  final DateTime now;
  final GameEvent? editing;

  @override
  State<_SessionSheet> createState() => _SessionSheetState();
}

class _SessionSheetState extends State<_SessionSheet> {
  late final _note = WordsController.of(
    context,
    'session:${widget.game.id}:${widget.editing?.id}',
    saved: widget.editing?.note,
  );
  late double _hours = widget.editing?.hours ?? 1;

  /// How many days ago it was. A written one keeps its day.
  var _ago = 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// The day told, at this same time of it.
  DateTime get _at {
    final now = widget.now;
    if (widget.editing case final e?) return e.at;
    if (_ago == 0) return now;
    return DateTime(
      now.year,
      now.month,
      now.day - _ago,
      now.hour,
      now.minute,
      now.second,
      now.millisecond,
      now.microsecond,
    );
  }

  void _step(int by) {
    HapticFeedback.selectionClick();
    setState(() => _hours = stepHours(_hours, by));
  }

  void _day(int by) {
    HapticFeedback.selectionClick();
    setState(() => _ago += by);
  }

  void _close({bool delete = false}) {
    _note.done();
    Navigator.pop<_SessionResult>(context, (
      delete: delete,
      hours: _hours,
      at: _at,
      note: _note.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final editing = widget.editing;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editing == null ? l.sessionLog : l.sessionEdit,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            editing == null
                ? widget.game.title
                : '${widget.game.title} · ${formatDate(editing.at)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.xl),
          _Stepper(
            value: formatHours(_hours),
            big: true,
            less: l.sessionLess,
            more: l.sessionMore,
            lessIcon: Icons.remove_rounded,
            moreIcon: Icons.add_rounded,
            onLess: _hours > 0.5 ? () => _step(-1) : null,
            onMore: _hours < 24 ? () => _step(1) : null,
          ),
          if (editing == null) ...[
            const SizedBox(height: AppSpacing.md),
            _Stepper(
              value: switch (_ago) {
                0 => l.timelineToday,
                1 => l.dayYesterday,
                _ => formatDay(_at, now: widget.now),
              },
              less: l.dayBefore,
              more: l.dayAfter,
              lessIcon: Icons.chevron_left_rounded,
              moreIcon: Icons.chevron_right_rounded,
              onLess: _ago < 365 ? () => _day(1) : null,
              onMore: _ago > 0 ? () => _day(-1) : null,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          KeptWordsLine([_note]),
          GlassTextField(
            controller: _note,
            hint: l.sessionNoteHint,
            maxLines: null,
            maxLength: GameEvent.maxNote,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              if (editing != null)
                Flexible(
                  child: TextButton(
                    onPressed: () => _close(delete: true),
                    child: Text(
                      l.sessionDelete,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                ),
              const Spacer(),
              SeronButton(label: l.save, onPressed: _close),
            ],
          ),
        ],
      ),
    );
  }
}

/// A value between its two buttons, one step at a time.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.less,
    required this.more,
    required this.lessIcon,
    required this.moreIcon,
    required this.onLess,
    required this.onMore,
    this.big = false,
  });

  final String value, less, more;
  final IconData lessIcon, moreIcon;

  /// Null at the end of its way.
  final VoidCallback? onLess, onMore;
  final bool big;

  Widget _button(IconData icon, String tooltip, VoidCallback? onTap) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon),
        color: AppColors.luna,
        disabledColor: AppColors.lunaFaint.withValues(alpha: 0.35),
      );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _button(lessIcon, less, onLess),
      Expanded(
        child: Semantics(
          liveRegion: true,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: big
                ? AppFonts.display(
                    size: AppFontSize.headline,
                  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()])
                : AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w600,
                  ),
          ),
        ),
      ),
      _button(moreIcon, more, onMore),
    ],
  );
}
