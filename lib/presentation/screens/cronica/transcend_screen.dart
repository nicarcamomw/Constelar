import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/cronica.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';

/// Where requests to transcend go: a contact the build is given
/// (`--dart-define=TRANSCEND_CONTACT=...`). Empty means the app only copies
/// the request.
const transcendContact = String.fromEnvironment('TRANSCEND_CONTACT');

/// Nv. 100: the Controller can transcend and ask for a Usurpador of their own.
class TranscendScreen extends ConsumerWidget {
  const TranscendScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final standing = ref.watch(seronStandingProvider);
    final open = standing.level >= Cronica.finalLevel;
    final l = context.l;

    Future<void> request() async {
      final stars = ref.read(controllerProgressProvider)?.stars ?? 0;
      final now = ref.read(clockProvider)();
      final body = l.transcendRequestBody(
        '${standing.level}',
        formatSeron(standing.seron),
        '$stars',
        formatDate(now),
      );
      await Clipboard.setData(ClipboardData(text: body));
      if (context.mounted) showGlassSnack(context, l.transcendCopied);
    }

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 101),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              media.padding.top + 76,
              AppSpacing.page,
              media.padding.bottom + AppSpacing.xxl,
            ),
            children: [
              Text(
                l.transcendTitle.toUpperCase(),
                style: AppFonts.label(color: AppColors.astral),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Nv. ${Cronica.finalLevel}',
                style: AppFonts.display(size: AppFontSize.display),
              ),
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                tint: open ? AppColors.astral : null,
                glow: open ? 0.4 : 0,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  l.transcendIntro,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    color: AppColors.luna.withValues(alpha: 0.85),
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (open) ...[
                SeronButton(
                  label: l.transcendRequest,
                  icon: Icons.auto_awesome_rounded,
                  onPressed: request,
                ),
                if (transcendContact.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SelectableText(
                    l.transcendSendTo(transcendContact),
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: () =>
                      context.push('/cronica/${Cronica.chapters.length - 1}'),
                  child: Text(
                    l.transcendReadChapter,
                    style: AppFonts.ui(color: AppColors.astral),
                  ),
                ),
              ] else ...[
                Text(
                  l.transcendLocked(standing.level),
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
                const SizedBox(height: AppSpacing.md),
                GlowProgress(
                  value: (standing.level / Cronica.finalLevel).clamp(0.0, 1.0),
                  color: AppColors.astral,
                ),
              ],
            ],
          ),
          const TopScrim(),
          Positioned(
            top: media.padding.top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
}
