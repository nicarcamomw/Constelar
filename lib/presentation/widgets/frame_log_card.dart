import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/frame_log.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../perf/lab.dart';
import 'glass/glass.dart';
import 'pressable.dart';

/// Perfil's door to the measuring build's log ([FrameLog]): how much it
/// holds, to share it and to start it over. Only in that build, which
/// never reaches anyone else: its words aren't translated.
class FrameLogCard extends StatelessWidget {
  const FrameLogCard({super.key});

  Future<void> _share() async {
    final file = await FrameLog.file();
    if (file == null) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/tab-separated-values')],
        subject: 'Medición de Constelar',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: FrameLog.frames,
            builder: (context, n, _) => Text(
              'Midiendo cada cuadro: $n en esta sesión. Cierra y abre la '
              'app para medir otra apertura; todo queda en el mismo archivo. '
              'El laboratorio va al Inicio y lo mide entero y sin cada '
              'parte, en Tsuki y Sunny: no toques la pantalla hasta que '
              'vuelva aquí.',
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
              ),
            ),
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: Lab.running,
          builder: (context, running, _) => _Row(
            icon: Icons.science_outlined,
            title: running
                ? 'Laboratorio midiendo…'
                : 'Laboratorio (unos ${Lab.length.inSeconds} s)',
            onTap: running
                ? () {}
                : () => Lab.run(ProviderScope.containerOf(context)),
          ),
        ),
        ValueListenableBuilder<String?>(
          valueListenable: Lab.result,
          builder: (context, result, _) => result == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Text(
                    result.replaceAll('\t', '  '),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ),
        ),
        _Row(
          icon: Icons.ios_share_rounded,
          title: 'Compartir medición',
          onTap: _share,
        ),
        _Row(
          icon: Icons.delete_outline_rounded,
          title: 'Empezar de cero',
          onTap: FrameLog.clear,
        ),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: AppRadius.chip,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.lunaDim),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(title, style: AppFonts.ui(weight: FontWeight.w600)),
          ),
        ],
      ),
    ),
  );
}
