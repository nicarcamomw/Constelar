import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../cover_glow.dart';
import '../glow_decoration.dart';
import '../pressable.dart';
import '../still.dart';
import 'glass_shader.dart';
import 'glass_snapshot.dart';
import '../../perf/lab.dart';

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
    required this.pixelRatio,
    this.frosted = false,
    this.dim = 0,
  });

  final double radius;
  final AmbientPalette palette;

  /// 0..1: how much of what's behind it the glass takes away.
  final double dim;

  /// The screen's pixels to each logical one: how fine its edge is drawn.
  final double pixelRatio;

  /// Glass that blurs nothing: a dense veil of the ambiente's night (or
  /// dusk) stands in for what a blur would have smudged, so what scrolls
  /// behind shows only as a faint shadow.
  final bool frosted;

  /// An accent mixed into the fill and rim (e.g. Seron on a highlighted card).
  final Color? tint;

  /// 0..1: how much the accent glows.
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final p = palette;
    // Its colors, the same for the GPU program and for plain gradients.
    final veilTop = frosted
        ? Color.lerp(p.deep, p.raised, 0.3)!.withValues(alpha: 0.965)
        : p.deep.withValues(alpha: dim);
    final veilBottom = frosted
        ? p.background.withValues(alpha: 0.98)
        : p.deep.withValues(alpha: dim);
    final top = tint == null
        ? p.glassFillTop
        : Color.lerp(p.glassFillTop, tint!.withValues(alpha: 0.22), glow)!;
    final glint = tint?.withValues(alpha: 0.18 * glow + 0.08) ?? p.glint;
    final rimTop = tint == null
        ? p.rimBright
        : Color.lerp(p.rimBright, tint, glow * 0.8)!;
    final rimEnd = rimTop.withValues(alpha: 0.18);

    final drawn = GlassShader.paint(
      canvas,
      size,
      radius: radius,
      pixelRatio: pixelRatio,
      veilTop: veilTop,
      veilBottom: veilBottom,
      fillTop: top,
      fillBottom: p.glassFillBottom,
      glint: glint,
      rimTop: rimTop,
      rimFaint: p.rimFaint,
      rimEnd: rimEnd,
    );
    if (drawn) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    if (frosted || dim > 0) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
            veilTop,
            veilBottom,
          ]),
      );
    }

    // Fill.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          top,
          p.glassFillBottom,
        ]),
    );

    // Glint: a soft radial light in the top-left corner, filling the glass
    // itself (no clip: one less layer for every card on every frame).
    final glintRadius = size.shortestSide * 0.9 + 40;
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.radial(
          rect.topLeft + Offset(size.width * 0.12, 0),
          glintRadius,
          [glint, const Color(0x00000000)],
        ),
    );

    // Rim: bright at the top-left, almost gone at the bottom-right.
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          [rimTop, p.rimFaint, p.rimFaint, rimEnd],
          const [0, 0.45, 0.8, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.radius != radius ||
      old.tint != tint ||
      old.glow != glow ||
      old.palette != palette ||
      old.pixelRatio != pixelRatio ||
      old.frosted != frosted ||
      old.dim != dim;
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
    this.reading = false,
    this.onTap,
  });

  /// How much of the sky behind is dimmed: a star shining at full through a
  /// card sat among its words like a stray dot, or an accent.
  static const _dim = 0.55, _dimReading = 0.86;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double glow;

  /// For pages of text (a chapter): the stars barely show under it.
  final bool reading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Held as a picture while nothing in it changes: the sky moving
    // behind it doesn't make it be drawn all over again on every frame.
    Widget body = Still(
      child: CustomPaint(
        painter: _GlassPainter(
          radius: radius,
          tint: tint,
          glow: glow,
          palette: AmbientPalette.of(context),
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
          dim: reading ? _dimReading : _dim,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
    if (tint != null && glow > 0) {
      body = DecoratedBox(
        decoration: GlowDecoration(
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
    // The measuring build's lab: the same card with no glass drawn.
    if (Lab.enabled) {
      final bare = Padding(padding: padding, child: child);
      final glass = body;
      body = ValueListenableBuilder<Set<LabPart>>(
        valueListenable: Lab.off,
        builder: (context, off, _) =>
            off.contains(LabPart.glass) ? bare : glass,
      );
    }
    if (onTap == null) return body;
    return Pressable(radius: radius, onTap: onTap!, child: body);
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
    this.frosted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color? tint;
  final double glow;

  /// Looks like glass but blurs nothing behind it: for what stays over
  /// moving content (the nav bar over every scroll), where a live blur
  /// would be worked out again on every frame.
  final bool frosted;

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
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        frosted: frosted,
      ),
      child: Padding(padding: padding, child: child),
    );
    // Its shadow too is painted once and only drawn: it rides over every
    // scroll, and a 40 px blur redone on each frame adds up.
    Widget shadowed(Widget glass) => CoverGlow(
      color: const Color(0x66000000),
      radius: radius,
      blur: 40,
      spread: -8,
      offset: const Offset(0, 16),
      child: glass,
    );
    // Always on screen over a moving sky (the nav bar): held as a picture
    // while it rests, as the cards are.
    if (frosted) return shadowed(Still(child: content));
    // Over a photograph of the screen, blurred once as the sheet or dialog
    // opened: the same glass, but nothing blurred on each frame.
    if (GlassSnapshot.maybeOf(context) case final snapshot?) {
      return shadowed(
        SnapshotGlass(
          snapshot: snapshot,
          radius: radius,
          veil: ModalRoute.of(context)?.animation,
          child: content,
        ),
      );
    }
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

  /// Null: it can't be pressed yet, and it's dim.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: AnimatedOpacity(
        duration: AppMotion.fast,
        opacity: onPressed == null ? 0.4 : 1,
        child: Pressable(
          radius: AppRadius.pill,
          onTap: onPressed,
          child: DecoratedBox(
            decoration: GlowDecoration(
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
    this.color,
    this.height = 6,
    this.ramp,
  });

  final double value;
  final Color? color;
  final double height;

  /// Colors laid along the whole track, start to end: the fill shows as
  /// much of them as it covers, so it warms as it grows.
  final List<Color>? ramp;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AmbientPalette.of(context).accent;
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
                builder: (context, width, fill) => SizedBox(
                  width: width,
                  height: double.infinity,
                  child: fill ?? _fill(color, width, c.maxWidth),
                ),
                // In one color only its length is new as it grows; a ramp's
                // light changes with it.
                child: ramp == null ? _fill(color, w, c.maxWidth) : null,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _fill(Color color, double width, double full) {
    final ramp = this.ramp;
    // The ramp spans the track: its end sits past the fill's.
    final gradient = ramp == null
        ? LinearGradient(colors: [color.withValues(alpha: 0.35), color])
        : LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment(width > 0 ? -1 + 2 * full / width : 1, 0),
            colors: ramp,
          );
    final tip = ramp == null
        ? color
        : _along(ramp, full > 0 ? width / full : 0);
    return DecoratedBox(
      decoration: GlowDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        gradient: gradient,
        boxShadow: [
          BoxShadow(color: tip.withValues(alpha: 0.6), blurRadius: 10),
        ],
      ),
    );
  }

  /// The ramp's color at [t] (0 to 1), evenly spaced.
  static Color _along(List<Color> ramp, double t) {
    if (ramp.length == 1) return ramp.first;
    final x = t.clamp(0.0, 1.0) * (ramp.length - 1);
    final k = x.floor().clamp(0, ramp.length - 2);
    return Color.lerp(ramp[k], ramp[k + 1], x - k)!;
  }
}

/// A bar with what it says at its end: the words take up to [most] of the
/// room, however big the letters are, and the bar the rest.
class LabeledProgress extends StatelessWidget {
  const LabeledProgress({
    super.key,
    required this.bar,
    required this.label,
    required this.style,
    this.gap = AppSpacing.md,
    this.most = 0.6,
  });

  final Widget bar;
  final String label;
  final TextStyle style;
  final double gap;
  final double most;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) => Row(
      children: [
        Expanded(child: bar),
        SizedBox(width: gap),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: room.maxWidth * most),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    ),
  );
}
