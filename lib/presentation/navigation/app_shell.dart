import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../widgets/glass/glass.dart';
import '../widgets/ambiente/ambient_backdrop.dart';
import '../../l10n/l10n.dart';

/// The frame around every tab: one sky behind everything (so it never
/// restarts between tabs, and opens the other ambiente's sky when the
/// switch turns) and a floating glass nav bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _icons = [
    Icons.blur_on_rounded,
    Icons.grid_view_rounded,
    Icons.travel_explore_rounded,
    Icons.person_rounded,
  ];

  static List<String> _labels(AppLocalizations l) => [
    l.navHome,
    l.navLibrary,
    l.navSearch,
    l.navProfile,
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return BackdropGroup(
      child: Scaffold(
        backgroundColor: AmbientPalette.of(context).background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const AmbientBackdrop(),
            shell,
            Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              bottom: bottom + AppSpacing.md,
              child: _GlassNavBar(
                current: shell.currentIndex,
                onSelect: (i) =>
                    shell.goBranch(i, initialLocation: i == shell.currentIndex),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: AppRadius.pill,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          for (var i = 0; i < AppShell._icons.length; i++)
            Expanded(
              child: _NavItem(
                icon: AppShell._icons[i],
                label: AppShell._labels(context.l)[i],
                selected: i == current,
                onTap: () => onSelect(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.normal,
          curve: AppMotion.move,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      accent.withValues(alpha: 0.22),
                      accent.withValues(alpha: 0.06),
                    ],
                  )
                : null,
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.35)
                  : const Color(0x00000000),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: AppMotion.normal,
                curve: AppMotion.move,
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? accent : AppColors.lunaFaint,
                  shadows: selected
                      ? [Shadow(color: accent, blurRadius: 14)]
                      : null,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppFonts.ui(
                  size: AppFontSize.micro,
                  weight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.luna : AppColors.lunaFaint,
                ),
                // The bar has a fixed height: its labels grow a little
                // with the phone's text size, not without limit.
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Room at the bottom of a scrolling screen so the nav bar never covers it.
double navBarClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 100;
