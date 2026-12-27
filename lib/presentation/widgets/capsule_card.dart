import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../domain/entities/capsule.dart';
import '../../l10n/l10n.dart';
import 'boveda/boveda_pieces.dart' show BovedaButton;
import 'glass/glass.dart';
import 'glass/glass_controls.dart';
import 'kept_words.dart';

/// The time capsule on a ficha: a way to write it while the title waits,
/// closed (its words out of sight) until it's finished, and open from then
/// on. [onChanged] keeps a new one, or null to let it go.
class CapsuleCard extends StatelessWidget {
  const CapsuleCard({
    super.key,
    required this.id,
    required this.capsule,
    required this.open,
    required this.title,
    required this.ambiente,
    required this.now,
    required this.onChanged,
    this.color,
  });

  final Capsule? capsule;

  /// The title is finished: the capsule can be read.
  final bool open;

  /// The title's, in the library.
  final String id;
  final String title;
  final Ambiente ambiente;
  final DateTime Function() now;
  final Future<void> Function(Capsule? capsule) onChanged;

  /// The accent; null: the world's own.
  final Color? color;

  Future<void> _write(BuildContext context) async {
    final text = await showGlassSheet<String>(
      context,
      builder: (_) => _WriteSheet(
        of: 'capsule:$id',
        title: title,
        text: capsule?.text,
        ambiente: ambiente,
      ),
    );
    if (text == null || text.trim() == (capsule?.text ?? '')) return;
    if (text.trim().isEmpty) {
      if (context.mounted) await _remove(context);
      return;
    }
    await onChanged(Capsule.seal(text, now()));
  }

  Future<void> _remove(BuildContext context) async {
    final was = capsule;
    await onChanged(null);
    if (!context.mounted) return;
    showGlassSnack(
      context,
      context.l.capsuleDeleted,
      icon: Icons.delete_outline_rounded,
      action: context.l.undo,
      onAction: () => onChanged(was),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent =
        color ??
        (ambiente == Ambiente.sunny ? SunnyColors.sol : AppColors.seron);
    final kept = capsule;
    if (open) {
      if (kept == null) return const SizedBox.shrink();
      return GlassCard(
        tint: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.capsuleOpened.toUpperCase(),
                    style: AppFonts.label(color: accent),
                  ),
                ),
                IconButton(
                  tooltip: l.capsuleDelete,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  color: AppColors.lunaFaint,
                  onPressed: () => _remove(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            _Words(kept),
          ],
        ),
      );
    }
    return GlassCard(
      onTap: () => _write(context),
      child: Row(
        children: [
          Icon(
            kept == null
                ? Icons.hourglass_empty_rounded
                : Icons.lock_clock_rounded,
            color: accent,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kept == null ? l.capsuleTitle : l.capsuleSealed,
                  style: AppFonts.ui(weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  kept == null
                      ? l.capsuleInvite
                      : l.capsuleSealedBody(formatDay(kept.at, now: now())),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            kept == null ? Icons.chevron_right_rounded : Icons.edit_rounded,
            size: kept == null ? null : 16,
            color: AppColors.lunaFaint,
          ),
        ],
      ),
    );
  }
}

/// What was written, and when.
class _Words extends StatelessWidget {
  const _Words(this.capsule);
  final Capsule capsule;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        capsule.text,
        style: AppFonts.ui(size: AppFontSize.bodyLg, height: 1.45),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        context.l.capsuleWritten(formatDate(capsule.at)),
        style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
      ),
    ],
  );
}

/// A capsule just opened, wherever the title was finished from.
Future<void> showOpenedCapsule(
  BuildContext context, {
  required String title,
  required Capsule capsule,
}) => showGlassSheet<void>(
  context,
  builder: (_) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppFonts.ui(
            size: AppFontSize.titleLg,
            weight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          context.l.capsuleOpened,
          style: AppFonts.ui(color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Words(capsule),
      ],
    ),
  ),
);

class _WriteSheet extends StatefulWidget {
  const _WriteSheet({
    required this.of,
    required this.title,
    required this.text,
    required this.ambiente,
  });

  /// Whose words they are.
  final String of;
  final String title;
  final String? text;
  final Ambiente ambiente;

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  late final _text = WordsController.of(context, widget.of, saved: widget.text);

  void _close(String text) {
    _text.done();
    Navigator.pop(context, text);
  }

  @override
  void dispose() {
    _text.dispose();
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
            l.capsuleTitle,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          const SizedBox(height: AppSpacing.lg),
          KeptWordsLine([_text]),
          GlassTextField(
            controller: _text,
            hint: l.capsuleHint,
            autofocus: true,
            maxLines: 6,
            maxLength: Capsule.maxText,
            keyboardType: TextInputType.multiline,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              if (widget.text != null)
                Flexible(
                  child: TextButton(
                    onPressed: () => _close(''),
                    child: Text(
                      l.capsuleDelete,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                ),
              const Spacer(),
              BovedaButton(
                ambiente: widget.ambiente,
                label: l.capsuleSeal,
                icon: Icons.lock_clock_rounded,
                onPressed: () => _close(_text.text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
