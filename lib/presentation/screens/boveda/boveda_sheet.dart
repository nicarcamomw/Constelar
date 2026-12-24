import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass_controls.dart';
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

/// Asks for a Bóveda's name (a new one, or [initial] to rename). Null if
/// dismissed or left empty.
Future<String?> showBovedaNameSheet(
  BuildContext context, {
  Ambiente ambiente = Ambiente.tsuki,
  String? initial,
}) async {
  final name = await showGlassSheet<String>(
    context,
    builder: (_) => _NameSheet(ambiente: ambiente, initial: initial),
  );
  final trimmed = name?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({required this.ambiente, this.initial});
  final Ambiente ambiente;
  final String? initial;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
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
            widget.initial == null ? l.bovedaNew : l.rename,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassTextField(
            controller: _name,
            autofocus: true,
            hint: l.bovedaNameHint,
            icon: Icons.inventory_2_outlined,
            textInputAction: TextInputAction.done,
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: BovedaButton(
              ambiente: widget.ambiente,
              label: widget.initial == null ? l.bovedaCreate : l.save,
              onPressed: () => Navigator.pop(context, _name.text),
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
                      AnimatedContainer(
                        duration: AppMotion.fast,
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: b.holds(widget.id)
                              ? accent
                              : Colors.transparent,
                          border: Border.all(
                            color: b.holds(widget.id)
                                ? accent
                                : AppColors.lunaFaint,
                          ),
                        ),
                        child: b.holds(widget.id)
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: AppColors.vacio,
                              )
                            : null,
                      ),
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
                        bovedaCount(l, widget.ambiente, b.gameIds.length),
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
