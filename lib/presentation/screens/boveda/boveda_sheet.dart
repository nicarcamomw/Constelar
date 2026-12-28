import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/boveda.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/kept_words.dart';
import '../../widgets/pressable.dart';

/// Keeps [id] (a game, or a title of Sunny's, as [ambiente] says) in one
/// Bóveda or several (or takes it out), and makes a new one on the spot.
Future<void> showBovedaSheet(
  BuildContext context,
  String id, {
  Ambiente ambiente = Ambiente.tsuki,
}) => showGlassSheet<void>(
  context,
  builder: (_) => _BovedaSheet(id: id, ambiente: ambiente),
);

/// What a Bóveda is called and what it's about (null: nothing written).
typedef BovedaWords = ({String name, String? note});

/// Asks for a Bóveda's name and what it's about (a new one's, or [of] one
/// to change). Null if dismissed or left with no name.
Future<BovedaWords?> showBovedaWordsSheet(
  BuildContext context, {
  Ambiente ambiente = Ambiente.tsuki,
  Boveda? of,
  bool onNote = false,
}) async {
  final words = await showGlassSheet<BovedaWords>(
    context,
    builder: (_) => _WordsSheet(ambiente: ambiente, of: of, onNote: onNote),
  );
  return words == null || words.name.trim().isEmpty ? null : words;
}

class _WordsSheet extends StatefulWidget {
  const _WordsSheet({required this.ambiente, this.of, required this.onNote});
  final Ambiente ambiente;
  final Boveda? of;

  /// Opens with the note's field ready, not the name's.
  final bool onNote;

  @override
  State<_WordsSheet> createState() => _WordsSheetState();
}

class _WordsSheetState extends State<_WordsSheet> {
  late final _of = 'boveda:${widget.of?.id ?? widget.ambiente.name}';
  late final _name = WordsController.of(
    context,
    '$_of:name',
    saved: widget.of?.name,
  );
  late final _note = WordsController.of(
    context,
    '$_of:note',
    saved: widget.of?.note,
  );

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  /// With no name there's nothing to save: it waits for one, instead of
  /// closing with the note lost.
  void _done() {
    if (_name.text.trim().isEmpty) return;
    _name.done();
    _note.done();
    final note = _note.text.trim();
    Navigator.pop<BovedaWords>(context, (
      name: _name.text,
      note: note.isEmpty ? null : note,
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
            widget.of == null ? l.bovedaNew : l.bovedaWords,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KeptWordsLine([_name, _note]),
          GlassTextField(
            controller: _name,
            autofocus: !widget.onNote,
            hint: l.bovedaNameHint,
            icon: Icons.inventory_2_outlined,
            maxLength: BovedaActions.maxName,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _done(),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassTextField(
            controller: _note,
            autofocus: widget.onNote,
            hint: l.bovedaNoteHint,
            icon: Icons.notes_rounded,
            maxLines: 5,
            maxLength: Boveda.maxNote,
            keyboardType: TextInputType.multiline,
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: ValueListenableBuilder(
              valueListenable: _name,
              builder: (context, name, _) => BovedaButton(
                ambiente: widget.ambiente,
                label: widget.of == null ? l.bovedaCreate : l.save,
                onPressed: name.text.trim().isEmpty ? null : _done,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BovedaSheet extends ConsumerStatefulWidget {
  const _BovedaSheet({required this.id, required this.ambiente});
  final String id;
  final Ambiente ambiente;

  @override
  ConsumerState<_BovedaSheet> createState() => _BovedaSheetState();
}

class _BovedaSheetState extends ConsumerState<_BovedaSheet> {
  final _name = TextEditingController();
  var _creating = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    HapticFeedback.lightImpact();
    // Before it's saved: a second quick tap finds nothing to create again.
    _name.clear();
    await ref
        .read(bovedaActionsProvider)
        .create(name, ambiente: widget.ambiente, holding: widget.id);
    if (mounted) setState(() => _creating = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final bovedas = ref.watch(bovedasInProvider(widget.ambiente));
    final accent = AmbientPalette.forAmbiente(widget.ambiente).accent;
    final actions = ref.read(bovedaActionsProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.addToBoveda,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(l.addToBovedaHint, style: AppFonts.ui(color: AppColors.lunaDim)),
          const SizedBox(height: AppSpacing.lg),
          for (final b in bovedas)
            Material(
              type: MaterialType.transparency,
              child: Pressable(
                radius: AppRadius.card - 6,
                onTap: () {
                  HapticFeedback.selectionClick();
                  actions.toggle(b, widget.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm + 2,
                  ),
                  child: Row(
                    children: [
                      BovedaTick(on: b.holds(widget.id), color: accent),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          b.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.bodyLg,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        // Those still in the library, as the Bóveda says.
                        bovedaCount(
                          l,
                          widget.ambiente,
                          ref.watch(bovedaItemsProvider(b.id)).length,
                        ),
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (bovedas.isNotEmpty) const SizedBox(height: AppSpacing.md),
          if (_creating || bovedas.isEmpty) ...[
            GlassTextField(
              controller: _name,
              autofocus: true,
              hint: l.bovedaNameHint,
              icon: Icons.inventory_2_outlined,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _create(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: BovedaButton(
                ambiente: widget.ambiente,
                label: l.bovedaCreate,
                icon: Icons.add_rounded,
                onPressed: _create,
              ),
            ),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _creating = true),
                icon: Icon(Icons.add_rounded, color: accent),
                label: Text(
                  l.bovedaNew,
                  style: AppFonts.ui(color: accent, weight: FontWeight.w600),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/bovedas');
              },
              child: Text(
                l.bovedasOpen,
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
