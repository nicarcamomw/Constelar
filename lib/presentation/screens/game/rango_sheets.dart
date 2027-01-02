import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/rango.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/kept_words.dart';
import '../../widgets/pressable.dart';
import '../../widgets/unfold.dart';
import 'camino_sheets.dart' show startCamino;
import 'rango_card.dart' show racesIn;

/// The page of all a world's ranks or seasons.
String rangoRoute(Game game) => '/juego/${game.id}/rango';

/// What was said in the sheet; `stops`, that it's rather told by chapters,
/// and `remove`, that the star goes.
typedef _Told = ({
  bool stops,
  bool remove,
  RangoKind kind,
  Marca? mark,
  int teams,
  Escala scale,
});

/// Writes down how it's going now: a change of rank, or the season. The
/// first time, as [kind] unless they choose the other.
Future<void> tellRango(
  BuildContext context,
  LibraryActions actions,
  Game game,
  RangoKind kind,
  DateTime Function() clock,
) async {
  final was = game.rango;
  final told = await showGlassSheet<_Told>(
    context,
    builder: (_) => _RangoSheet(
      game: game,
      kind: was?.kind ?? kind,
      rango: was,
      from: was?.here,
      clock: clock,
    ),
  );
  if (told == null || !context.mounted) return;
  if (told.stops) return startCamino(context, actions, game, clock: clock);
  final mark = told.mark!;
  unawaited(HapticFeedback.mediumImpact());
  final undo = await actions.tellRango(
    game.id,
    // On how it is now: another may have come from the cloud.
    (g) => switch (g.rango) {
      final r? => r.told(mark, teams: told.teams),
      null => Rango.start(
        told.kind,
        mark,
        scale: told.scale,
        teams: told.teams,
      ),
    },
  );
  if (undo == null || !context.mounted) return;
  final l = context.l;
  final now =
      (was ??
              Rango.start(
                told.kind,
                mark,
                scale: told.scale,
                teams: told.teams,
              ))
          .told(mark, teams: told.teams);
  showGlassSnack(
    context,
    l.rangoSaved(l.markName(now, now.here)),
    icon: Icons.auto_awesome_rounded,
    action: l.undo,
    onAction: () => unawaited(undo()),
  );
}

/// The mark at [index] written again, or taken out.
Future<void> editMarca(
  BuildContext context,
  LibraryActions actions,
  Game game,
  int index,
  DateTime Function() clock,
) async {
  final rango = game.rango!;
  final was = rango.marks[index];
  final told = await showGlassSheet<_Told>(
    context,
    builder: (_) => _RangoSheet(
      game: game,
      kind: rango.kind,
      rango: rango,
      from: was,
      index: index,
      clock: clock,
    ),
  );
  if (told == null) return;
  // Only if it's still the one seen.
  final undo = await actions.tellRango(game.id, (g) {
    final r = g.rango;
    if (r == null || index >= r.marks.length || r.marks[index] != was) return r;
    return told.remove
        ? r.without(index)
        : r.rewrite(index, told.mark!, teams: told.teams);
  });
  if (!told.remove || undo == null || !context.mounted) return;
  _gone(context, context.l.rangoRemoved, undo);
}

/// All of it taken out.
Future<void> clearRango(
  BuildContext context,
  LibraryActions actions,
  Game game,
) async {
  final undo = await actions.tellRango(game.id, (_) => null);
  if (undo == null || !context.mounted) return;
  _gone(context, context.l.rangoCleared, undo);
}

void _gone(BuildContext context, String said, Future<void> Function() undo) =>
    showGlassSnack(
      context,
      said,
      icon: Icons.delete_outline_rounded,
      action: context.l.undo,
      onAction: () => unawaited(undo()),
    );

/// What there is to practice, by itself.
Future<void> noteRango(
  BuildContext context,
  LibraryActions actions,
  Game game,
) async {
  final note = await showGlassSheet<String>(
    context,
    builder: (_) => _NoteSheet(game: game),
  );
  if (note == null) return;
  await actions.tellRango(game.id, (g) {
    final r = g.rango;
    return r?.rewrite(r.marks.length - 1, r.here.withNote(note));
  });
}

/// The ranks the game has, when they're others.
Future<void> editEscala(
  BuildContext context,
  LibraryActions actions,
  Game game,
) async {
  final scale = await showGlassSheet<Escala>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(context.l.rangoLadder, game.title),
          _EscalaFields(
            scale: game.rango!.scale,
            onDone: (s) => Navigator.pop(context, s),
          ),
        ],
      ),
    ),
  );
  if (scale == null) return;
  await actions.tellRango(game.id, (g) => g.rango?.withScale(scale));
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.sub);
  final String title, sub;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: AppFonts.display(size: AppFontSize.headline)),
      const SizedBox(height: 2),
      Text(
        sub,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppFonts.ui(color: AppColors.lunaDim),
      ),
      const SizedBox(height: AppSpacing.lg),
    ],
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      text,
      style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
    ),
  );
}

/// One to choose: a rank, or a level.
class _Pill extends StatelessWidget {
  const _Pill(
    this.label, {
    required this.on,
    required this.onTap,
    this.says,
    this.round = false,
  });
  final String label;
  final bool on;
  final VoidCallback onTap;

  /// What it is to a screen reader, if its label isn't enough.
  final String? says;

  /// A number: as wide as the others.
  final bool round;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    label: says ?? label,
    onTap: onTap,
    excludeSemantics: true,
    child: Pressable(
      radius: AppRadius.pill,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        constraints: BoxConstraints(minHeight: 48, minWidth: round ? 52 : 48),
        padding: EdgeInsets.symmetric(horizontal: round ? 8 : 16, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          color: on ? AppColors.seron : AppColors.luna.withValues(alpha: 0.06),
          border: Border.all(
            color: on
                ? AppColors.seron
                : AppColors.luna.withValues(alpha: 0.14),
          ),
        ),
        // As wide as its words, and in the middle of it.
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              weight: on ? FontWeight.w700 : FontWeight.w500,
              color: on ? AppColors.vacio : AppColors.luna,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A number to write, under what it is.
class _Number extends StatelessWidget {
  const _Number(this.label, this.controller, {this.hint, this.onChanged});
  final String label;
  final TextEditingController controller;
  final String? hint;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
          onChanged: onChanged == null ? null : (_) => onChanged!(),
        ),
      ),
    ],
  );
}

class _RangoSheet extends StatefulWidget {
  const _RangoSheet({
    required this.game,
    required this.kind,
    required this.rango,
    required this.from,
    required this.clock,
    this.index,
  });
  final Game game;
  final RangoKind kind;

  /// Null the first time.
  final Rango? rango;

  /// How it was, to start from.
  final Marca? from;

  /// The mark being written again; null for how it's going now.
  final int? index;
  final DateTime Function() clock;

  @override
  State<_RangoSheet> createState() => _RangoSheetState();
}

class _RangoSheetState extends State<_RangoSheet> {
  late var _kind = widget.kind;
  late var _scale =
      widget.rango?.scale ?? Escala.known[widget.game.igdbId] ?? Escala.common;
  late int? _tier = widget.from?.tier;
  late int? _level = widget.from?.level;
  late int _season = widget.from?.season ?? 1;

  /// The ranks themselves are being written.
  var _others = false;

  static String? _said(int? n) => n?.toString();
  late final _place = TextEditingController(text: _said(widget.from?.place));
  late final _teams = TextEditingController(
    text: _said(widget.rango?.teams ?? 20),
  );
  late final _won = TextEditingController(text: _said(widget.from?.won));
  late final _drawn = TextEditingController(text: _said(widget.from?.drawn));
  late final _lost = TextEditingController(text: _said(widget.from?.lost));
  final _first = TextEditingController();
  late final _note = WordsController.of(
    context,
    'rango:${widget.game.id}:${widget.index ?? 'now'}',
    saved: widget.from?.note,
  );

  @override
  void dispose() {
    for (final c in [_place, _teams, _won, _drawn, _lost, _first, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _starts => widget.rango == null;
  bool get _edits => widget.index != null;
  bool get _ready =>
      !_others &&
      (_kind == RangoKind.rango
          ? _tier != null
          : (int.tryParse(_place.text) ?? 0) > 0);

  void _pick(int tier) {
    HapticFeedback.selectionClick();
    setState(() {
      if (tier != _tier) {
        final of = _scale.levelsOf(tier);
        // One starts a rank at its lowest level.
        _level = of == 0 ? null : (_scale.down ? of : 1);
      }
      _tier = tier;
    });
  }

  void _nextSeason() {
    HapticFeedback.selectionClick();
    final was = widget.from!;
    setState(() {
      _season = _season == was.season ? was.season + 1 : was.season;
      if (_kind != RangoKind.temporada) return;
      // A new one starts with nothing won yet.
      final back = _season == was.season;
      _place.text = back ? '${was.place}' : '';
      _won.text = back ? _said(was.won) ?? '' : '';
      _drawn.text = back ? _said(was.drawn) ?? '' : '';
      _lost.text = back ? _said(was.lost) ?? '' : '';
    });
  }

  void _close({bool stops = false, bool remove = false}) {
    _note.done();
    int? number(TextEditingController c) => int.tryParse(c.text);
    final seasons = _kind == RangoKind.temporada;
    final races = racesIn(widget.game);
    final place = math.max(1, number(_place) ?? 1);
    Navigator.pop<_Told>(context, (
      stops: stops,
      remove: remove,
      kind: _kind,
      scale: _scale,
      teams: math.max(number(_teams) ?? 20, math.max(2, place)),
      mark: stops || remove
          ? null
          : Marca(
              at: _edits ? widget.from!.at : widget.clock(),
              season: _starts
                  ? math.max(1, number(_first) ?? 1)
                  : math.min(_season, Marca.maxSeason),
              tier: seasons ? 0 : _tier!,
              level: seasons ? null : _level,
              place: seasons ? place : 1,
              won: seasons ? number(_won) : null,
              drawn: seasons && !races ? number(_drawn) : null,
              lost: seasons && !races ? number(_lost) : null,
              note: _note.text,
            ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final seasons = _kind == RangoKind.temporada;
    Widget link(String label, VoidCallback onTap) => TextButton(
      onPressed: onTap,
      child: Text(label, style: AppFonts.ui(color: AppColors.lunaDim)),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(
            seasons ? l.rangoHow : l.rangoWhich,
            _starts
                ? widget.game.title
                : '${widget.game.title} · ${l.rangoSeason(_season)}',
          ),
          KeptWordsLine([_note]),
          if (seasons) ..._seasonFields(l) else ..._rankFields(l),
          if (!_others) ...[
            if (_starts) ...[
              const SizedBox(height: AppSpacing.md),
              _Number(l.rangoSeasonNumber, _first, hint: '1'),
            ],
            const SizedBox(height: AppSpacing.lg),
            GlassTextField(
              controller: _note,
              hint: seasons ? l.rangoMissing : l.rangoPractice,
              maxLines: null,
              maxLength: Camino.maxNote,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _edits
                        ? link(l.rangoRemove, () => _close(remove: true))
                        : _starts
                        ? null
                        : link(
                            _season == widget.from!.season
                                ? l.rangoNewSeason
                                : l.rangoSameSeason(widget.from!.season),
                            _nextSeason,
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SeronButton(label: l.save, onPressed: _ready ? _close : null),
              ],
            ),
            if (_starts) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  link(
                    seasons ? l.rangoByRank : l.rangoBySeasons,
                    () => setState(
                      () => _kind = seasons
                          ? RangoKind.rango
                          : RangoKind.temporada,
                    ),
                  ),
                  if (widget.game.camino == null)
                    link(l.rangoByStops, () => _close(stops: true)),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _rankFields(AppLocalizations l) {
    if (_others) {
      return [
        _EscalaFields(
          scale: _scale,
          onDone: (s) => setState(() {
            if (s != _scale) _tier = _level = null;
            _scale = s;
            _others = false;
          }),
        ),
      ];
    }
    final levels = _tier == null ? 0 : _scale.levelsOf(_tier!);
    final numbers = [
      for (var i = 1; i <= levels; i++)
        _Pill(
          '$i',
          round: true,
          says: '${l.rangoLevel} $i',
          on: _level == i,
          onTap: () {
            HapticFeedback.selectionClick();
            // Touched again: none told.
            setState(() => _level = _level == i ? null : i);
          },
        ),
    ];
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, name) in _scale.names.indexed)
            _Pill(l.tierName(name), on: i == _tier, onTap: () => _pick(i)),
        ],
      ),
      if (_starts)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _others = true),
            child: Text(
              l.rangoOthers,
              style: AppFonts.ui(color: AppColors.lunaDim),
            ),
          ),
        ),
      Unfold(
        open: levels > 0,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Caption(l.rangoLevel),
              if (levels > 5)
                Wrap(spacing: 8, runSpacing: 8, children: numbers)
              else
                Row(
                  mainAxisAlignment: levels == 5
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.start,
                  children: [
                    for (final (i, n) in numbers.indexed) ...[
                      if (i > 0 && levels < 5) const SizedBox(width: 10),
                      n,
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _seasonFields(AppLocalizations l) {
    Widget row(List<Widget> all) => Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, w) in all.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.md),
          Expanded(child: w),
        ],
      ],
    );
    return [
      row([
        _Number(l.rangoYourPlace, _place, onChanged: () => setState(() {})),
        _Number(l.rangoTeams, _teams),
      ]),
      const SizedBox(height: AppSpacing.md),
      if (racesIn(widget.game))
        _Number(l.rangoRaceWins, _won)
      else
        row([
          _Number(l.rangoWins, _won),
          _Number(l.rangoDraws, _drawn),
          _Number(l.rangoLosses, _lost),
        ]),
    ];
  }
}

/// The names of the ranks, and the levels in each.
class _EscalaFields extends StatefulWidget {
  const _EscalaFields({required this.scale, required this.onDone});
  final Escala scale;
  final ValueChanged<Escala> onDone;

  @override
  State<_EscalaFields> createState() => _EscalaFieldsState();
}

class _EscalaFieldsState extends State<_EscalaFields> {
  TextEditingController? _names;
  late var _levels = widget.scale.levels;
  late var _down = widget.scale.down;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _names ??= TextEditingController(
      text: widget.scale.names.map(context.l.tierName).join(', '),
    );
  }

  @override
  void dispose() {
    _names?.dispose();
    super.dispose();
  }

  Escala? get _told {
    final was = widget.scale;
    // Those left as they were stay the app's own, said in any language.
    final own = {for (final n in was.names) context.l.tierName(n): n};
    final names = [for (final n in Escala.read(_names!.text)) own[n] ?? n];
    if (names.isEmpty) return null;
    final same =
        names.length == was.names.length &&
        names.indexed.every((n) => was.names[n.$1] == n.$2);
    return Escala(
      names,
      levels: _levels,
      down: _down && _levels > 0,
      // The highest ones without levels are known only of the game's own.
      tops: same ? was.tops : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final told = _told;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Caption(l.rangoNames),
        GlassTextField(
          controller: _names,
          hint: l.rangoNamesHint,
          maxLines: null,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.xs),
        _Caption(l.rangoNamesHint),
        const SizedBox(height: AppSpacing.sm),
        _Caption(l.rangoLevels),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in {0, 2, 3, 4, 5, 10, _levels}.toList()..sort())
              _Pill(
                n == 0 ? l.rangoNone : '$n',
                round: n > 0,
                on: n == _levels,
                onTap: () => setState(() => _levels = n),
              ),
          ],
        ),
        Unfold(
          open: _levels > 0,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _Pill(
                l.rangoOneTop,
                on: _down,
                onTap: () => setState(() => _down = !_down),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Align(
          alignment: Alignment.centerRight,
          child: SeronButton(
            label: l.rangoOk,
            onPressed: told == null ? null : () => widget.onDone(told),
          ),
        ),
      ],
    );
  }
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.game});
  final Game game;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _note = WordsController.of(
    context,
    'rango:${widget.game.id}:note',
    saved: widget.game.rango!.here.note,
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final rango = widget.game.rango!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(
            l.rangoNote,
            '${widget.game.title} · ${l.markName(rango, rango.here)}',
          ),
          KeptWordsLine([_note]),
          GlassTextField(
            controller: _note,
            hint: rango.kind == RangoKind.temporada
                ? l.rangoMissing
                : l.rangoPractice,
            maxLines: null,
            maxLength: Camino.maxNote,
            autofocus: true,
          ),
          const SizedBox(height: AppSpacing.xl),
          Align(
            alignment: Alignment.centerRight,
            child: SeronButton(
              label: l.save,
              onPressed: () {
                _note.done();
                Navigator.pop(context, _note.text.trim());
              },
            ),
          ),
        ],
      ),
    );
  }
}
