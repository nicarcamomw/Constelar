import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/boveda.dart';
import '../../../domain/logic/library_query.dart' show normalize;
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass_controls.dart';

/// Fills a Bóveda from inside it: the whole library to tick, with a field
/// to find one by its name. Each tick is kept at once.
Future<void> showBovedaPicker(BuildContext context, Boveda boveda) =>
    showGlassSheet<void>(context, builder: (_) => _Picker(boveda: boveda));

class _Picker extends ConsumerStatefulWidget {
  const _Picker({required this.boveda});
  final Boveda boveda;

  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

class _PickerState extends ConsumerState<_Picker> {
  final _search = TextEditingController();
  var _wanted = '';

  /// What was inside when it opened: those go first, and stay there while
  /// they're ticked on and off (a row that jumped away under the finger
  /// would have the next tap land on another).
  late final Set<String> _first = {...widget.boveda.gameIds};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final ambiente = widget.boveda.ambiente;
    final accent = AmbientPalette.forAmbiente(ambiente).accent;
    final boveda = ref.watch(bovedaProvider(widget.boveda.id)) ?? widget.boveda;
    final held = boveda.gameIds.toSet();
    final library = ref.watch(bovedaLibraryProvider(ambiente));
    final found = [
      for (final i in library)
        if (_wanted.isEmpty || normalize(i.title).contains(_wanted)) i,
    ];
    final shown = [
      for (final i in found)
        if (_first.contains(i.id)) i,
      for (final i in found)
        if (!_first.contains(i.id)) i,
    ];
    final inside = library.where((i) => held.contains(i.id)).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      boveda.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      bovedaCount(l, ambiente, inside),
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: accent),
                child: Text(
                  l.done,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (library.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: GlassTextField(
              controller: _search,
              hint: switch (ambiente) {
                Ambiente.tsuki => l.librarySearchHint,
                Ambiente.sunny => l.movieSearchLibrary,
              },
              icon: Icons.search_rounded,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _wanted = normalize(v.trim())),
            ),
          ),
        Flexible(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        library.isEmpty ? l.bovedaPickEmpty : l.bovedaPickNone,
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(
                          color: AppColors.lunaDim,
                          height: 1.4,
                        ),
                      ),
                      if (library.isEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        BovedaButton(
                          ambiente: ambiente,
                          label: l.navSearch,
                          icon: Icons.travel_explore_rounded,
                          onPressed: () {
                            final router = GoRouter.of(context);
                            Navigator.pop(context);
                            router.go('/buscar');
                          },
                        ),
                      ],
                    ],
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final item = shown[i];
                    final on = held.contains(item.id);
                    return BovedaRow(
                      key: ValueKey(item.id),
                      item: item,
                      selected: on,
                      trailing: BovedaTick(on: on, color: accent),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(bovedaActionsProvider).toggle(boveda, item.id);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
