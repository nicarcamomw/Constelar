import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/game/camino_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/kept_words.dart';
import '../../widgets/pressable.dart';
import '../../widgets/unfold.dart';

/// The page of a world's whole way.
String caminoRoute(Game game) => '/juego/${game.id}/camino';

typedef _Stop = ({bool remove, String name, String note, int at, int? total});

/// Writes down where the Controller is for the first time: on one of the
/// game's own [ways], if they're known, or on one in their words.
Future<void> startCamino(
  BuildContext context,
  LibraryActions actions,
  Game game, {
  required DateTime Function() clock,
  List<GuideWay> ways = const [],
}) async {
  final l = context.l;
  if (ways.isNotEmpty) {
    final router = GoRouter.maybeOf(context);
    final said = await offerCamino(context, game, ways);
    if (said == null || !context.mounted) return;
    if (said.way case final way?) {
      HapticFeedback.mediumImpact();
      await actions.walk(
        game.id,
        (g) =>
            g.camino ??
            Camino.start(
              now: clock(),
              hours: g.hours,
              total: way.length,
              way: way.id,
              named: way.nameOf,
            ),
      );
      // Begun before today: its page, to say how far it got.
      if (game.hours >= 1 || game.progress > 0) {
        unawaited(router?.push(caminoRoute(game)));
      }
      return;
    }
  }
  final stop = await showGlassSheet<_Stop>(
    context,
    builder: (_) => _StopSheet(
      of: 'camino:${game.id}:start',
      title: l.caminoWhere,
      sub: game.title,
      numbers: true,
    ),
  );
  if (stop == null) return;
  HapticFeedback.mediumImpact();
  await actions.walk(
    game.id,
    (g) =>
        g.camino ??
        Camino.start(
          now: clock(),
          hours: g.hours,
          at: stop.at,
          total: stop.total,
          name: stop.name,
          note: stop.note,
        ),
  );
}

/// Which of the game's own ways to take; its `way` is null to write one's
/// own instead. Null if it was left without an answer.
Future<({GuideWay? way})?> offerCamino(
  BuildContext context,
  Game game,
  List<GuideWay> ways,
) => showGlassSheet<({GuideWay? way})>(
  context,
  builder: (_) => _OfferSheet(game: game, ways: ways),
);

/// The way already written down goes on as one of the game's own.
Future<void> followWay(
  BuildContext context,
  LibraryActions actions,
  Game game,
  List<GuideWay> ways,
) async {
  final way = (await offerCamino(context, game, ways))?.way;
  if (way == null) return;
  HapticFeedback.mediumImpact();
  await actions.walk(
    game.id,
    (g) => g.camino?.follow(way.id, total: way.length, named: way.nameOf),
  );
}

/// On to the next stop, or to the number [at], further on. On the game's own
/// [way] it's known where: one tap.
Future<void> arriveCamino(
  BuildContext context,
  LibraryActions actions,
  Game game, {
  required DateTime Function() clock,
  int? at,
  GuideWay? way,
}) async {
  final l = context.l;
  final camino = game.camino!;
  final to = at ?? camino.at + 1;
  if (way != null && to <= way.length) {
    final name = way.nameOf(to) ?? '';
    final undo = await _arrive(actions, game, clock, to, name, '', way: way);
    if (undo != null && context.mounted) _tellArrived(context, name, to, undo);
    return;
  }
  final stop = await showGlassSheet<_Stop>(
    context,
    builder: (_) => _StopSheet(
      of: 'camino:${game.id}:$to',
      title: l.caminoArrived,
      sub: '${game.title} · ${l.caminoStop(to)}',
    ),
  );
  if (stop == null) return;
  final undo = await _arrive(
    actions,
    game,
    clock,
    to,
    stop.name,
    stop.note,
    way: way,
  );
  if (undo == null || !context.mounted) return;
  _tellArrived(context, stop.name, to, undo);
}

Future<Future<void> Function()?> _arrive(
  LibraryActions actions,
  Game game,
  DateTime Function() clock,
  int to,
  String name,
  String note, {
  GuideWay? way,
}) {
  HapticFeedback.mediumImpact();
  return actions.walk(
    game.id,
    (g) => g.camino?.arrive(
      now: clock(),
      hours: g.hours,
      at: to,
      name: name,
      note: note,
      named: way?.nameOf,
    ),
  );
}

void _tellArrived(
  BuildContext context,
  String name,
  int at,
  Future<void> Function() undo, {
  String? detail,
}) {
  final l = context.l;
  showGlassSnack(
    context,
    l.caminoReached(name.trim().isEmpty ? l.caminoStop(at) : name.trim()),
    detail: detail,
    icon: Icons.auto_awesome_rounded,
    action: l.undo,
    onAction: () => unawaited(undo()),
  );
}

/// The stop at [index] written again, or taken out.
Future<void> editParada(
  BuildContext context,
  LibraryActions actions,
  Game game,
  int index,
) async {
  final l = context.l;
  final was = game.camino!.stops[index];
  final stop = await showGlassSheet<_Stop>(
    context,
    builder: (_) => _StopSheet(
      of: 'camino:${game.id}:${index + 1}',
      title: l.caminoStop(index + 1),
      sub: game.title,
      name: was.name,
      note: was.note,
      // Out of the middle of the game's own way, the rest would no longer
      // be their numbers.
      removable: game.camino!.way == null || index == game.camino!.at - 1,
    ),
  );
  if (stop == null) return;
  // Only if it's still the one seen: another may have come from the cloud.
  final undo = await actions.walk(game.id, (g) {
    final c = g.camino;
    if (c == null || index >= c.at || c.stops[index] != was) return c;
    return stop.remove
        ? c.without(index)
        : c.rewrite(index, name: stop.name, note: stop.note);
  });
  if (!stop.remove || undo == null || !context.mounted) return;
  showGlassSnack(
    context,
    l.caminoRemoved,
    icon: Icons.delete_outline_rounded,
    action: l.undo,
    onAction: () => unawaited(undo()),
  );
}

/// How many stops the world has in all, or that it isn't known.
Future<void> editCaminoTotal(
  BuildContext context,
  LibraryActions actions,
  Game game,
) async {
  final total = await showGlassSheet<(int?,)>(
    context,
    builder: (_) => _TotalSheet(total: game.camino!.total),
  );
  if (total == null) return;
  await actions.walk(game.id, (g) => g.camino?.withTotal(total.$1));
}

enum _After { stay, next, further, end }

typedef _Played = ({_After after, String name, String note});

/// After living [game] for [hours]: how far it got. False if it was left
/// without an answer, or nothing was told of it.
Future<bool> askCamino(
  BuildContext context,
  LibraryActions actions,
  Game game, {
  required double hours,
  required DateTime Function() clock,
  GuideWay? way,
}) async {
  final camino = game.camino!;
  final router = GoRouter.maybeOf(context);
  final said = await showGlassSheet<_Played>(
    context,
    builder: (_) => _PlayedSheet(
      game: game,
      hours: hours,
      next: way == null || camino.at >= way.length
          ? null
          : way.nameOf(camino.at + 1) ?? '',
    ),
  );
  if (said == null) return false;
  final to = camino.at + 1;
  final detail = context.mounted
      ? context.l.sessionAdded(formatHours(hours), game.title)
      : null;
  if (said.after == _After.next) {
    final undo = await _arrive(
      actions,
      game,
      clock,
      to,
      said.name,
      said.note,
      way: way,
    );
    if (undo == null || !context.mounted) return false;
    _tellArrived(context, said.name, to, undo, detail: detail);
    return true;
  }
  if (said.note.trim().isNotEmpty) {
    await actions.walk(game.id, (g) {
      final c = g.camino;
      return c?.rewrite(c.at - 1, name: c.here.name, note: said.note);
    });
  }
  switch (said.after) {
    case _After.end:
      HapticFeedback.mediumImpact();
      await actions.setStatusOf(game.id, GameStatus.terminado);
    case _After.further:
      unawaited(router?.push(caminoRoute(game)));
    case _:
  }
  return false;
}

/// A stop's name and note. With [numbers], which one it is and of how many.
class _StopSheet extends StatefulWidget {
  const _StopSheet({
    required this.of,
    required this.title,
    required this.sub,
    this.name,
    this.note,
    this.numbers = false,
    this.removable = false,
  });

  /// Whose words they are.
  final String of;
  final String title, sub;
  final String? name, note;
  final bool numbers, removable;

  @override
  State<_StopSheet> createState() => _StopSheetState();
}

class _StopSheetState extends State<_StopSheet> {
  late final _name = WordsController.of(
    context,
    '${widget.of}:name',
    saved: widget.name,
  );
  late final _note = WordsController.of(
    context,
    '${widget.of}:note',
    saved: widget.note,
  );
  final _at = TextEditingController(text: '1');
  final _total = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _at.dispose();
    _total.dispose();
    super.dispose();
  }

  void _close({bool remove = false}) {
    _name.done();
    _note.done();
    Navigator.pop<_Stop>(context, (
      remove: remove,
      name: _name.text.trim(),
      note: _note.text.trim(),
      at: math.max(1, int.tryParse(_at.text) ?? 1),
      total: _count(_total),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: 2),
          Text(
            widget.sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.lg),
          KeptWordsLine([_name, _note]),
          GlassTextField(
            controller: _name,
            hint: l.caminoNameHint,
            maxLength: Camino.maxName,
            textInputAction: TextInputAction.next,
          ),
          if (widget.numbers) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: _Number(l.caminoNumber, _at)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _Number(l.caminoTotal, _total, hint: l.caminoUnknown),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          GlassTextField(
            controller: _note,
            hint: l.caminoNoteHint,
            maxLines: null,
            maxLength: Camino.maxNote,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              if (widget.removable)
                Flexible(
                  child: TextButton(
                    onPressed: () => _close(remove: true),
                    child: Text(
                      l.caminoRemove,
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

/// A number written in [field]; null with none, or zero.
int? _count(TextEditingController field) => switch (int.tryParse(field.text)) {
  final n? when n > 0 => n,
  _ => null,
};

/// A number to write, under what it is.
class _Number extends StatelessWidget {
  const _Number(this.label, this.controller, {this.hint, this.onSubmitted});
  final String label;
  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
      Semantics(
        label: label,
        child: GlassTextField(
          controller: controller,
          hint: hint,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          onSubmitted: onSubmitted,
        ),
      ),
    ],
  );
}

class _TotalSheet extends StatefulWidget {
  const _TotalSheet({required this.total});
  final int? total;

  @override
  State<_TotalSheet> createState() => _TotalSheetState();
}

class _TotalSheetState extends State<_TotalSheet> {
  late final _total = TextEditingController(text: widget.total?.toString());

  @override
  void dispose() {
    _total.dispose();
    super.dispose();
  }

  void _close() => Navigator.pop<(int?,)>(context, (_count(_total),));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Number(
          context.l.caminoTotal,
          _total,
          hint: context.l.caminoUnknown,
          onSubmitted: (_) => _close(),
        ),
        const SizedBox(height: AppSpacing.xl),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SeronButton(label: context.l.save, onPressed: _close),
        ),
      ],
    ),
  );
}

/// How far it got, with one tap: the same place, the next one, or further.
class _PlayedSheet extends StatefulWidget {
  const _PlayedSheet({required this.game, required this.hours, this.next});
  final Game game;
  final double hours;

  /// What the next stop is called ('' has only its number), on the game's
  /// own way: nothing to write then.
  final String? next;

  @override
  State<_PlayedSheet> createState() => _PlayedSheetState();
}

class _PlayedSheetState extends State<_PlayedSheet> {
  late final _name = WordsController.of(
    context,
    'camino:${widget.game.id}:${widget.game.camino!.at + 1}:name',
  );
  late final _note = WordsController.of(
    context,
    'camino:${widget.game.id}:played',
  );
  var _after = _After.stay;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _close() {
    _name.done();
    _note.done();
    Navigator.pop<_Played>(context, (
      after: _after,
      name: widget.next ?? _name.text.trim(),
      note: _note.text.trim(),
    ));
  }

  Widget _choice(_After after, IconData icon, String title, String body) {
    final on = _after == after;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        container: true,
        inMutuallyExclusiveGroup: true,
        checked: on,
        child: Pressable(
          radius: 18,
          onTap: () => setState(() => _after = after),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: on
                  ? AppColors.seron.withValues(alpha: 0.16)
                  : AppColors.luna.withValues(alpha: 0.05),
              border: Border.all(
                color: on
                    ? AppColors.seron
                    : AppColors.luna.withValues(alpha: 0.12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: on ? AppColors.seron : AppColors.lunaFaint,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppFonts.ui(
                          size: AppFontSize.title,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        body,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ],
                  ),
                ),
                // Its place kept: the words don't move as it's chosen.
                Opacity(
                  opacity: on ? 1 : 0,
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: AppColors.seron,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final camino = widget.game.camino!;
    final ahead = (camino.total ?? 0) - camino.at;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${formatHours(widget.hours)} · ${widget.game.title}'.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.label(color: AppColors.seron),
          ),
          const SizedBox(height: 6),
          Text(
            l.caminoHowFar,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.lg),
          _choice(
            _After.stay,
            Icons.place_outlined,
            l.caminoStay(l.stopName(camino, camino.at - 1)),
            l.caminoStayBody,
          ),
          if (camino.atEnd)
            _choice(
              _After.end,
              Icons.star_rounded,
              l.caminoEnd,
              l.caminoEndBody,
            )
          else
            _choice(
              _After.next,
              Icons.auto_awesome_rounded,
              l.caminoNextStop,
              l.caminoNextBody,
            ),
          Unfold(
            open: _after == _After.next && widget.next == null,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassTextField(
                controller: _name,
                hint: l.caminoNameHint,
                maxLength: Camino.maxName,
              ),
            ),
          ),
          if (ahead > 1)
            _choice(
              _After.further,
              Icons.route_rounded,
              l.caminoFurther,
              l.caminoFurtherBody,
            ),
          const SizedBox(height: AppSpacing.xs),
          KeptWordsLine([_note]),
          GlassTextField(
            controller: _note,
            hint: l.caminoNoteHint,
            maxLines: null,
            maxLength: Camino.maxNote,
          ),
          const SizedBox(height: AppSpacing.lg),
          CaminoButton(
            label: l.save,
            icon: Icons.check_rounded,
            color: AppColors.seron,
            onTap: _close,
          ),
        ],
      ),
    );
  }
}

/// The game's own ways, to take one.
class _OfferSheet extends StatefulWidget {
  const _OfferSheet({required this.game, required this.ways});
  final Game game;
  final List<GuideWay> ways;

  @override
  State<_OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<_OfferSheet> {
  var _on = 0;

  Widget _way(BuildContext context, int i) {
    final l = context.l;
    final way = widget.ways[i];
    final on = i == _on;
    final color = on ? AppColors.seron : AppColors.astral;
    final first = way.nameOf(1);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        container: true,
        inMutuallyExclusiveGroup: widget.ways.length > 1 ? true : null,
        checked: widget.ways.length > 1 ? on : null,
        child: GlassCard(
          tint: on ? color : null,
          glow: on ? 0.5 : 0,
          onTap: widget.ways.length > 1 ? () => setState(() => _on = i) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      way.name ?? l.caminoStory,
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.ways.length > 1)
                    Icon(
                      on ? Icons.check_circle_rounded : Icons.circle_outlined,
                      size: 20,
                      color: on ? color : AppColors.lunaFaint,
                    ),
                ],
              ),
              Text(
                first == null
                    ? l.caminoStops(way.length)
                    : l.caminoStarts(way.length, way.toldOf(1) ?? first),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaDim,
                ),
              ),
              const SizedBox(height: 14),
              ExcludeSemantics(
                child: CaminoSky(
                  id: '${widget.game.id}${way.id}',
                  camino: Camino.start(
                    now: DateTime(2000),
                    hours: 0,
                    total: way.length,
                  ),
                  whole: false,
                  color: color,
                  height: 62,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.caminoOffer,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: 2),
          Text(
            l.caminoOfferBody(widget.game.title),
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < widget.ways.length; i++) _way(context, i),
          const SizedBox(height: AppSpacing.sm),
          CaminoButton(
            label: l.caminoOfferGo,
            icon: Icons.auto_awesome_rounded,
            color: AppColors.seron,
            onTap: () => Navigator.pop(context, (way: widget.ways[_on])),
          ),
          // With one already written there's nothing to write.
          if (widget.game.camino == null) ...[
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () =>
                  Navigator.pop<({GuideWay? way})>(context, (way: null)),
              child: Text(
                l.caminoOfferMine,
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A wide button of a way, in its world's [color]: filled, or only its rim.
class CaminoButton extends StatelessWidget {
  const CaminoButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.filled = true,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final ink = filled ? AppColors.vacio : color;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: AppSpacing.sm,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: filled ? color : color.withValues(alpha: 0.1),
            border: filled
                ? null
                : Border.all(color: color.withValues(alpha: 0.4)),
          ),
          // A little smaller if big letters don't fit: never cut.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: ink),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  label,
                  maxLines: 1,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
