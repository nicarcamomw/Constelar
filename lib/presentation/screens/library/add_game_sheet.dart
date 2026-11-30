import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/catalog.dart';
import '../../../domain/entities/game.dart';
import '../../state/library_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../../l10n/l10n.dart';

Future<void> showAddGameSheet(BuildContext context) =>
    showGlassSheet(context, builder: (_) => const AddGameSheet());

/// Adds a game by hand. (Fase 2 puts an IGDB search in front of this.)
class AddGameSheet extends ConsumerStatefulWidget {
  const AddGameSheet({super.key});

  @override
  ConsumerState<AddGameSheet> createState() => _AddGameSheetState();
}

class _AddGameSheetState extends ConsumerState<AddGameSheet> {
  final _title = TextEditingController();
  final _hours = TextEditingController();
  GameStatus _status = GameStatus.jugando;
  String? _platform;
  final _genres = <String>{};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _hours.dispose();
    super.dispose();
  }

  bool get _canSave => _title.text.trim().isNotEmpty && !_saving;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final hours = double.tryParse(_hours.text.replaceAll(',', '.')) ?? 0;
    final game = await ref
        .read(libraryActionsProvider)
        .add(
          title: _title.text,
          status: _status,
          platform: _platform,
          genres: [
            for (final g in Catalog.genres)
              if (_genres.contains(g)) g,
          ],
          hours: _status == GameStatus.pendiente
              ? 0
              : hours.clamp(0, 99999).toDouble(),
        );
    if (!mounted) return;
    Navigator.pop(context);
    showGlassSnack(context, context.l.addedToLibrary(game.title));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l.newWorld,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l.newWorldHint,
            style: AppFonts.ui(color: AppColors.lunaFaint),
          ),
          const SizedBox(height: AppSpacing.xl),
          GlassTextField(
            controller: _title,
            hint: context.l.gameName,
            icon: Icons.sports_esports_rounded,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(context.l.fieldStatus),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final s in GameStatus.values)
                GlassChip(
                  label: context.l.status(s),
                  icon: s.icon,
                  color: s.color,
                  selected: _status == s,
                  onTap: () => setState(() => _status = s),
                ),
            ],
          ),
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            child: _status == GameStatus.pendiente
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionLabel(context.l.hoursPlayed),
                        GlassTextField(
                          controller: _hours,
                          hint: '0',
                          icon: Icons.schedule_rounded,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(context.l.fieldPlatform),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final p in Catalog.platforms)
                GlassChip(
                  label: context.l.platform(p),
                  selected: _platform == p,
                  onTap: () =>
                      setState(() => _platform = _platform == p ? null : p),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(
            context.l.fieldGenres,
            trailing: _genres.isEmpty
                ? null
                : Text(
                    '${_genres.length}',
                    style: AppFonts.label(color: AppColors.astral),
                  ),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final g in Catalog.genres)
                GlassChip(
                  label: context.l.genre(g),
                  color: AppColors.astral,
                  selected: _genres.contains(g),
                  onTap: () => setState(
                    () => _genres.contains(g)
                        ? _genres.remove(g)
                        : _genres.add(g),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Center(
            child: AnimatedOpacity(
              duration: AppMotion.fast,
              opacity: _canSave ? 1 : 0.4,
              child: IgnorePointer(
                ignoring: !_canSave,
                child: SeronButton(
                  label: context.l.lightThisWorld,
                  icon: Icons.auto_awesome_rounded,
                  onPressed: _save,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
