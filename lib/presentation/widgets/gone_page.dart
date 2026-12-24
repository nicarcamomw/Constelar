import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';
import 'glass/glass_controls.dart';

/// A page opened from a link to something that isn't there any more: says
/// so, with the way back, instead of an empty dark screen with no exit.
class GonePage extends StatelessWidget {
  const GonePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.vacio,
    body: Stack(
      children: [
        const GoneNote(),
        Positioned(
          top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
          left: AppSpacing.page,
          child: GlassIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: context.l.back,
            // Opened straight from a link there's nothing behind it.
            onTap: () => Navigator.canPop(context)
                ? Navigator.maybePop(context)
                : GoRouter.maybeOf(context)?.go('/inicio'),
          ),
        ),
      ],
    ),
  );
}

/// What [GonePage] says, for a page that finds out with its own bar
/// already up.
class GoneNote extends StatelessWidget {
  const GoneNote({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.blur_on_rounded,
            size: 40,
            color: AppColors.lunaFaint,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            context.l.pageGone,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.title,
              color: AppColors.lunaDim,
            ),
          ),
        ],
      ),
    ),
  );
}
