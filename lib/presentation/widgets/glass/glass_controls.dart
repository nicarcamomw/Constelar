import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import 'glass.dart';
import 'glass_snapshot.dart';
import '../../../l10n/l10n.dart';
import '../pressable.dart';
import '../../../core/theme/ambient_palette.dart';

/// A pill of glass that lights up in its [color] when selected.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.count,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  final int? count;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AmbientPalette.of(context).accent;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.move,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? [
                      color.withValues(alpha: 0.30),
                      color.withValues(alpha: 0.10),
                    ]
                  : [
                      AmbientPalette.of(context).glassFillTop,
                      AmbientPalette.of(context).glassFillBottom,
                    ],
            ),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.7)
                  : AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.30),
                      blurRadius: 14,
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? color : AppColors.lunaDim,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              Text(
                label,
                style: AppFonts.ui(
                  size: AppFontSize.body,
                  weight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.luna : AppColors.lunaDim,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  '$count',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w600,
                    color: selected ? color : AppColors.lunaFaint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A round glass button for an icon (back, delete, sort).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color = AppColors.luna,
    this.size = 44,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = SizedBox.square(
      dimension: size,
      child: GlassCard(
        radius: size / 2,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Center(
          child: Icon(icon, size: size * 0.45, color: color),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// A text field set in glass: faint fill, rim of light, Seron when focused.
class GlassTextField extends StatelessWidget {
  const GlassTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.icon,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.sentences,
    this.suffix,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final IconData? icon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final int? maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.card - 4),
      borderSide: BorderSide(color: c),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      maxLines: maxLines,
      minLines: 1,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorColor: AmbientPalette.of(context).accent,
      style: AppFonts.ui(size: AppFontSize.bodyLg),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppFonts.ui(
          size: AppFontSize.bodyLg,
          color: AppColors.lunaFaint,
        ),
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 20, color: AppColors.lunaFaint),
        suffixIcon: suffix,
        filled: true,
        fillColor: AmbientPalette.of(context).rimBright.withValues(alpha: 0.16),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        enabledBorder: border(
          AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
        ),
        focusedBorder: border(
          AmbientPalette.of(context).accent.withValues(alpha: 0.7),
        ),
        border: border(
          AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

/// A section title inside a sheet or card.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
    child: Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: AppFonts.label())),
        ?trailing,
      ],
    ),
  );
}

/// Opens a floating sheet of real glass over the screen. [still]: nothing done
/// in it changes the page under it, which then isn't drawn until it's gone.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool still = false,
}) {
  const dim = Color(0x8004060D);
  // What it floats over, photographed and blurred once, now.
  final behind = GlassSnapshot.capture(blur: 30, sharp: true);
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: dim,
    elevation: 0,
    builder: (context) => GlassSnapshot.scope(
      photo: behind,
      dim: dim,
      still: still,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.sm,
          MediaQuery.paddingOf(context).top + AppSpacing.xl,
          AppSpacing.sm,
          MediaQuery.viewInsetsOf(context).bottom +
              MediaQuery.paddingOf(context).bottom +
              AppSpacing.sm,
        ),
        // Edge to edge (but for its margin), whatever it holds: a short
        // sheet doesn't shrink to its words.
        child: GlassPanel(
          padding: EdgeInsets.zero,
          blur: 30,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.lunaFaint,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Flexible(
                child: SizedBox(
                  width: double.infinity,
                  child: builder(context),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A glass confirmation dialog. Returns true if confirmed.
Future<bool> showGlassConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  Color? confirmColor,
}) async {
  final confirmTint = confirmColor ?? AmbientPalette.of(context).accent;
  const dim = Color(0x9904060D);
  final behind = GlassSnapshot.capture(blur: AppGlass.blur);
  final ok = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l.close,
    barrierColor: dim,
    transitionDuration: AppMotion.normal,
    pageBuilder: (context, a, _) => GlassSnapshot.scope(
      photo: behind,
      dim: dim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Material(
            type: MaterialType.transparency,
            child: GlassPanel(
              padding: const EdgeInsets.all(AppSpacing.xl),
              // The words fade in; the glass itself only scales (a blur
              // under a fade shows cut edges).
              child: FadeTransition(
                opacity: CurvedAnimation(parent: a, curve: AppMotion.enter),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      message,
                      style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(
                            context.l.cancel,
                            style: AppFonts.ui(
                              color: AppColors.lunaDim,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(
                            confirm,
                            style: AppFonts.ui(
                              color: confirmTint,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: AppMotion.enter);
      return ScaleTransition(
        scale: Tween(begin: 0.94, end: 1.0).animate(curved),
        child: child,
      );
    },
  );
  return ok ?? false;
}

/// A floating glass snackbar that clears the nav bar. [replace] hides the
/// one showing; otherwise this one waits its turn.
void showGlassSnack(
  BuildContext context,
  String message, {
  String? detail,
  String? action,
  IconData? actionIcon,
  VoidCallback? onAction,
  bool replace = true,
  Color? accent,
  Color? background,
}) {
  final palette = AmbientPalette.of(context);
  final tint = accent ?? palette.accent;
  final ground = background ?? palette.raised;
  final messenger = ScaffoldMessenger.of(context);
  Widget content = Text(message, style: AppFonts.ui(size: AppFontSize.bodyLg));
  if (detail != null) {
    content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        content,
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
      ],
    );
  }
  // A go-to icon in place of a word button.
  if (actionIcon != null) {
    content = Row(
      children: [
        Expanded(child: content),
        IconButton(
          tooltip: action,
          icon: Icon(actionIcon, color: tint),
          style: IconButton.styleFrom(
            backgroundColor: tint.withValues(alpha: 0.16),
          ),
          onPressed: () {
            messenger.hideCurrentSnackBar();
            onAction?.call();
          },
        ),
      ],
    );
  }
  if (replace) messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      // Gone on its own after a while, even with a button (Flutter keeps
      // those up until tapped otherwise, over the nav bar).
      persist: false,
      duration: Duration(seconds: action == null ? 3 : 5),
      margin: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        MediaQuery.paddingOf(context).bottom + 92,
      ),
      backgroundColor: ground.withValues(alpha: 0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card - 4),
        side: BorderSide(color: tint.withValues(alpha: 0.35)),
      ),
      content: content,
      action: action == null || actionIcon != null
          ? null
          : SnackBarAction(
              label: action,
              textColor: tint,
              onPressed: onAction ?? () {},
            ),
    ),
  );
}

/// The void fading in behind a floating header, so the title never sits on
/// top of what scrolls under it. Goes in the screen's Stack, before the header.
class TopScrim extends StatelessWidget {
  const TopScrim({super.key, this.extra = 64, this.color = AppColors.vacio});

  /// How far below the status bar it reaches.
  final double extra;

  /// The background it fades from (Sunny's dusk in Sunny).
  final Color color;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: top + extra,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.94),
                color.withValues(alpha: 0.7),
                color.withValues(alpha: 0),
              ],
              stops: const [0, 0.6, 1],
            ),
          ),
        ),
      ),
    );
  }
}
