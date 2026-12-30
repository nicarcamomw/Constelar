import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/local/respaldo_file.dart';
import '../../../l10n/l10n.dart';
import '../../state/respaldo_providers.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';

/// The whole library in a file: saved where the Controller wants it, and
/// brought back on this phone or another. Bringing it back only adds and
/// updates (the newest copy of each thing wins); nothing is deleted.
class RespaldoCard extends ConsumerStatefulWidget {
  const RespaldoCard({
    super.key,
    this.share = shareRespaldo,
    this.pick = pickRespaldo,
    this.bare = false,
  });

  /// Hands the file over, and asks for one (tests give their own).
  final Future<void> Function(String text, DateTime at) share;
  final Future<String?> Function() pick;

  /// What's in it alone, its name already said by what it opens from.
  final bool bare;

  @override
  ConsumerState<RespaldoCard> createState() => _RespaldoCardState();
}

class _RespaldoCardState extends ConsumerState<RespaldoCard> {
  /// What runs now: saving or bringing back (one at a time).
  bool? _saving;

  Future<void> _save() async {
    final l = context.l;
    setState(() => _saving = true);
    try {
      final respaldo = ref.read(respaldoProvider);
      final text = await respaldo.write();
      await widget.share(text, respaldo.now());
    } on Object {
      if (mounted) {
        showGlassSnack(
          context,
          l.respaldoSaveFailed,
          icon: Icons.error_outline_rounded,
          trouble: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  Future<void> _bring() async {
    final l = context.l;
    final String? text;
    try {
      text = await widget.pick();
    } on Object {
      if (mounted) {
        showGlassSnack(
          context,
          l.respaldoNotOne,
          icon: Icons.insert_drive_file_outlined,
          trouble: true,
        );
      }
      return;
    }
    if (text == null || !mounted) return;
    final ok = await showGlassConfirm(
      context,
      title: l.respaldoBringTitle,
      message: l.respaldoBringBody,
      confirm: l.respaldoBring,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = false);
    try {
      final got = await ref.read(respaldoProvider).read(text);
      if (mounted) {
        showGlassSnack(
          context,
          l.respaldoBrought,
          icon: Icons.check_circle_outline_rounded,
          detail: l.respaldoBroughtDetail(got.worlds, got.titles),
        );
      }
    } on FormatException {
      if (mounted) {
        showGlassSnack(
          context,
          l.respaldoNotOne,
          icon: Icons.insert_drive_file_outlined,
          trouble: true,
        );
      }
    } on Object {
      if (mounted) {
        showGlassSnack(
          context,
          l.respaldoBringFailed,
          icon: Icons.error_outline_rounded,
          trouble: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    final busy = _saving != null;
    final inside = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.bare) ...[
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.28),
                      accent.withValues(alpha: 0.05),
                    ],
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 22,
                  color: accent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l.respaldoTitle,
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(l.respaldoBody, style: AppFonts.ui(color: AppColors.lunaDim)),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _Pill(
              label: l.respaldoSave,
              icon: Icons.save_alt_rounded,
              accent: accent,
              busy: _saving == true,
              onTap: busy ? null : _save,
            ),
            _Pill(
              label: l.respaldoBring,
              icon: Icons.settings_backup_restore_rounded,
              accent: accent,
              quiet: true,
              busy: _saving == false,
              onTap: busy ? null : _bring,
            ),
          ],
        ),
      ],
    );
    return widget.bare
        ? inside
        : GlassCard(tint: accent, glow: busy ? 0.5 : 0.25, child: inside);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.quiet = false,
    this.busy = false,
  });
  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
  final bool quiet;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final ink = quiet ? accent : AppColors.vacio;
    return AnimatedOpacity(
      duration: AppMotion.fast,
      opacity: onTap == null && !busy ? 0.5 : 1,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: quiet ? null : accent,
            border: Border.all(
              color: quiet
                  ? accent.withValues(alpha: 0.5)
                  : const Color(0x55FFFFFF),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ink,
                    ),
                  )
                else
                  Icon(icon, size: 18, color: ink),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  label,
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    fontSize: AppFontSize.body,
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
