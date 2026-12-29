import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';

/// A few finds in a line over Buscar's results, under their name.
class FoundRow extends StatelessWidget {
  const FoundRow({
    super.key,
    required this.title,
    required this.from,
    required this.children,
    this.trailing,
  });

  final String title;

  /// What names the finds: others, and the line starts from its first.
  final Object from;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel(title, trailing: trailing),
      SingleChildScrollView(
        key: ValueKey(from),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final (i, w) in children.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              w,
            ],
          ],
        ),
      ),
    ],
  );
}

/// One of them: its picture ([leading]), its name and a line about it, on
/// glass.
class FoundChip extends StatelessWidget {
  const FoundChip({
    super.key,
    required this.leading,
    required this.name,
    required this.line,
    required this.semantics,
    required this.onTap,
    this.hint,
    this.radius = AppRadius.pill,
    this.icon,
    this.color = AppColors.lunaDim,
  });

  final Widget leading;
  final String name;
  final String line;

  /// Before the line, and the color of both.
  final IconData? icon;
  final Color color;
  final double radius;
  final String semantics;
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    return Semantics(
      button: true,
      label: semantics,
      hint: hint,
      excludeSemantics: true,
      child: Pressable(
        radius: radius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsetsDirectional.fromSTEB(5, 5, 18, 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.glassFillTop, palette.glassFillBottom],
            ),
            border: Border.all(color: palette.rimBright.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.body,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon case final icon?) ...[
                          Icon(icon, size: 12, color: color),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(
                          child: Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
