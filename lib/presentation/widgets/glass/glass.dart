import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';

/// Paints a sheet of glass: a translucent fill, a glint in the corner where
/// the ambiente's light hits it (Tsuki's blue, Sunny's gold), and a rim of
/// light that fades around the edge. Shared by [GlassCard] (painted glass)
/// and [GlassPanel] (real glass).
class _GlassPainter extends CustomPainter {
  const _GlassPainter({
    required this.radius,
    required this.tint,
    required this.glow,
    required this.palette,
  });

  final double radius;
  final AmbientPalette palette;

  /// An accent mixed into the fill and rim (e.g. Seron on a highlighted card).
  final Color? tint;

  /// 0..1: how much the accent glows.
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // Fill.
    final p = palette;
    final top = tint == null
        ? p.glassFillTop
        : Color.lerp(p.glassFillTop, tint!.withValues(alpha: 0.22), glow)!;
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          top,
          p.glassFillBottom,
        ]),
    );

    // Glint: a soft radial light in the top-left corner.
    canvas.save();
    canvas.clipRRect(rrect);
    final glintRadius = size.shortestSide * 0.9 + 40;
    canvas.drawCircle(
      rect.topLeft + Offset(size.width * 0.12, 0),
      glintRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          rect.topLeft + Offset(size.width * 0.12, 0),
          glintRadius,
          [
            tint?.withValues(alpha: 0.18 * glow + 0.08) ?? p.glint,
            const Color(0x00000000),
          ],
        ),
    );
    canvas.restore();

    // Rim: bright at the top-left, almost gone at the bottom-right.
    final rimTop = tint == null
        ? p.rimBright
        : Color.lerp(p.rimBright, tint, glow * 0.8)!;
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          [rimTop, p.rimFaint, p.rimFaint, rimTop.withValues(alpha: 0.18)],
          const [0, 0.45, 0.8, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.radius != radius ||
      old.tint != tint ||
      old.glow != glow ||
      old.palette != palette;
}

/// Painted glass: looks like glass, costs almost nothing. For anything that
/// scrolls or repeats (library rows, cards in a list).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.radius = AppRadius.card,
    this.tint,
    this.glow = 0,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double glow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget body = CustomPaint(
      painter: _GlassPainter(
        radius: radius,
        tint: tint,
        glow: glow,
        palette: AmbientPalette.of(context),
      ),
      child: Padding(padding: padding, child: child),
    );
    if (tint != null && glow > 0) {
      body = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: tint!.withValues(alpha: 0.18 * glow),
              blurRadius: 32,
              spreadRadius: -6,
            ),
          ],
        ),
        child: body,
      );
    }
    if (onTap == null) return body;
    return _Pressable(radius: radius, onTap: onTap!, child: body);
  }
}

/// Real glass: blurs whatever is behind it. Only for the few surfaces that
/// float over moving content (the nav bar, sheets, dialogs). Inside a
/// [BackdropGroup], every panel shares one capture of the background.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.radius = AppRadius.sheet,
    this.blur = AppGlass.blur,
    this.tint,
    this.glow = 0,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color? tint;
  final double glow;

  @override
  Widget build(BuildContext context) {
    final filter = ui.ImageFilter.blur(
      sigmaX: blur,
      sigmaY: blur,
      tileMode: TileMode.mirror,
    );
    final content = CustomPaint(
      painter: _GlassPainter(
        radius: radius,
        tint: tint,
        glow: glow,
        palette: AmbientPalette.of(context),
      ),
      child: Padding(padding: padding, child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 40,
            offset: Offset(0, 16),
            spreadRadius: -8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropGroup.of(context) != null
            ? BackdropFilter.grouped(filter: filter, child: content)
            : BackdropFilter(filter: filter, child: content),
      ),
    );
  }
}

/// Shrinks a touch and brightens while pressed: glass that answers.
class _Pressable extends StatefulWidget {
  const _Pressable({
    required this.child,
    required this.onTap,
    required this.radius,
  });

  final Widget child;
  final VoidCallback onTap;
  final double radius;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.975 : 1,
        duration: AppMotion.micro,
        curve: AppMotion.move,
        child: AnimatedOpacity(
          opacity: _down ? 0.85 : 1,
          duration: AppMotion.micro,
          child: widget.child,
        ),
      ),
    );
  }
}

/// A glowing Seron button: the primary action of a screen.
class SeronButton extends StatelessWidget {
  const SeronButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      radius: AppRadius.pill,
      onTap: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          gradient: const LinearGradient(
            colors: [AppColors.seron, AppColors.seronDeep],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.seron.withValues(alpha: 0.45),
              blurRadius: 24,
              spreadRadius: -4,
            ),
          ],
          border: Border.all(color: const Color(0x66FFFFFF), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: AppColors.vacio),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.vacio,
                    fontWeight: FontWeight.w700,
                    fontSize: AppFontSize.bodyLg,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thin progress bar of light, with a bright head.
class GlowProgress extends StatelessWidget {
  const GlowProgress({
    super.key,
    required this.value,
    this.color = AppColors.seron,
    this.height = 6,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth * value.clamp(0, 1);
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0x1AE4ECFF),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: w),
                duration: AppMotion.slow,
                curve: AppMotion.enter,
                builder: (context, width, _) => Container(
                  width: width,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    gradient: LinearGradient(
                      colors: [color.withValues(alpha: 0.35), color],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.6),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
