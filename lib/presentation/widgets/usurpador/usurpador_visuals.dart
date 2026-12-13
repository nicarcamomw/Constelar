import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../l10n/l10n.dart';
import '../sky/baked_paint.dart';

extension RarityColor on Rarity {
  Color get color => switch (this) {
    Rarity.r => const Color(0xFF9FB4E8),
    Rarity.sr => AppColors.seron,
    Rarity.ssr => AppColors.astral,
    Rarity.ul => AppColors.completo,
    Rarity.dios => const Color(0xFFFFF4D6),
  };
}

/// The color a locked trophy's art is cut out in: night blue. Drawn
/// straight into the image (no layer of its own, as a color filter on the
/// widget would need).
const _silhouette = Color(0xF20A1226);

/// A Usurpador standing: full-body art, or its silhouette while locked.
class UsurpadorFigure extends StatelessWidget {
  const UsurpadorFigure({
    super.key,
    required this.usurpador,
    required this.unlocked,
    required this.height,
    this.heroTag,
  });

  final Usurpador usurpador;
  final bool unlocked;
  final double height;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final width = height * 0.75;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget art = Image.asset(
      usurpador.art,
      width: width,
      height: height,
      fit: BoxFit.contain,
      cacheHeight: (height * dpr).round().clamp(1, 1000),
      filterQuality: FilterQuality.medium,
      color: unlocked ? null : _silhouette,
      colorBlendMode: unlocked ? null : BlendMode.srcIn,
    );
    if (!unlocked) {
      art = Stack(
        alignment: Alignment.center,
        children: [
          art,
          Text(
            '?',
            style: AppFonts.display(
              size: height * 0.14,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      );
    }
    final figure = SizedBox(width: width, height: height, child: art);
    return heroTag == null ? figure : Hero(tag: heroTag!, child: figure);
  }
}

/// The light a trophy stands on: an ellipse glowing in its rarity's color,
/// with a soft column rising from it.
class PedestalLight extends StatelessWidget {
  const PedestalLight({
    super.key,
    required this.color,
    required this.width,
    this.strength = 1,
    this.shared = true,
  });

  final Color color;
  final double width;
  final double strength;

  /// Shares its picture with every pedestal of the same light and size.
  /// Off for one whose light is animating: each step would be kept.
  final bool shared;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: width * 0.9,
        // Still glows: drawn once into a picture.
        // Shared by every pedestal of the same light and size: a row of
        // trophies bakes it once, not once each.
        child: BakedPaint(
          painter: _PedestalPainter(color, strength),
          bleed: 24,
          cacheKey: shared
              ? ('pedestal', color, strength, width.round())
              : null,
        ),
      ),
    );
  }
}

class _PedestalPainter extends CustomPainter {
  _PedestalPainter(this.color, this.strength);
  final Color color;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2, size.height - size.width * 0.08);
    // The column of light.
    final column = Rect.fromLTRB(
      size.width * 0.18,
      0,
      size.width * 0.82,
      base.dy,
    );
    canvas.drawRect(
      column,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            color.withValues(alpha: 0.22 * strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(column)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    // The glowing floor.
    final floor = Rect.fromCenter(
      center: base,
      width: size.width * 0.9,
      height: size.width * 0.16,
    );
    canvas.drawOval(
      floor,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.55 * strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(floor),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: base,
        width: size.width * 0.5,
        height: size.width * 0.06,
      ),
      Paint()
        ..color = Color.lerp(
          color,
          Colors.white,
          0.5,
        )!.withValues(alpha: 0.5 * strength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  @override
  bool shouldRepaint(_PedestalPainter old) =>
      old.color != color || old.strength != strength;
}

/// Drifts its child slowly up and down, as if floating in the void.
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.amplitude = 6});
  final Widget child;
  final double amplitude;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, math.sin(t) * widget.amplitude),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// The rarity, as a small glowing tag.
class RarityBadge extends StatelessWidget {
  const RarityBadge(this.rarity, {super.key, this.long = false});
  final Rarity rarity;
  final bool long;

  @override
  Widget build(BuildContext context) {
    final c = rarity.color;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        color: c.withValues(alpha: 0.16),
        border: Border.all(color: c.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: c.withValues(alpha: 0.3),
            blurRadius: 10,
            spreadRadius: -2,
          ),
        ],
      ),
      child: Text(
        long
            ? '${context.l.rarityCode(rarity)} · ${context.l.rarityName(rarity).toUpperCase()}'
            : context.l.rarityCode(rarity),
        style: AppFonts.ui(
          size: AppFontSize.micro,
          weight: FontWeight.w800,
          color: c,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

/// Where each face sits in its portrait (510×637): its centre (x, y, as a
/// part of the width and the height) and the side of the square around it,
/// as a part of the width. Set by eye, one by one: a single crop for all
/// cut some heads and showed others' chests.
const _faces = <String, ({double x, double y, double side})>{
  'akane': (x: 0.48, y: 0.33, side: 0.66),
  'amaya': (x: 0.56, y: 0.32, side: 0.66),
  'anselmo': (x: 0.52, y: 0.4, side: 0.7),
  'ares_x': (x: 0.56, y: 0.26, side: 0.6),
  'astraeus': (x: 0.5, y: 0.42, side: 0.6),
  'aurelia': (x: 0.5, y: 0.34, side: 0.66),
  'caelum': (x: 0.47, y: 0.32, side: 0.58),
  'celes': (x: 0.5, y: 0.47, side: 0.95),
  'gorgoroth': (x: 0.47, y: 0.3, side: 0.62),
  'ignis_umbra': (x: 0.55, y: 0.43, side: 0.68),
  'ignis_vrak': (x: 0.5, y: 0.48, side: 0.85),
  'ironclad': (x: 0.53, y: 0.42, side: 0.85),
  'jadkar': (x: 0.5, y: 0.57, side: 0.75),
  'kael': (x: 0.63, y: 0.42, side: 0.62),
  'kaelen': (x: 0.5, y: 0.42, side: 0.78),
  'kaida': (x: 0.5, y: 0.38, side: 0.75),
  'kargoth': (x: 0.5, y: 0.32, side: 0.66),
  'khora': (x: 0.5, y: 0.37, side: 0.7),
  'kitsune': (x: 0.53, y: 0.43, side: 0.68),
  'kurogane': (x: 0.53, y: 0.44, side: 0.7),
  'lilith': (x: 0.48, y: 0.24, side: 0.6),
  'lyra': (x: 0.5, y: 0.32, side: 0.68),
  'malakor': (x: 0.5, y: 0.55, side: 0.7),
  'midas': (x: 0.58, y: 0.45, side: 0.7),
  'nekros': (x: 0.5, y: 0.5, side: 0.62),
  'nerida': (x: 0.5, y: 0.45, side: 0.75),
  'pyros': (x: 0.48, y: 0.36, side: 0.68),
  'ragnar': (x: 0.3, y: 0.58, side: 0.62),
  'ren': (x: 0.5, y: 0.45, side: 0.8),
  'sora': (x: 0.5, y: 0.33, side: 0.66),
  'tatsu': (x: 0.6, y: 0.38, side: 0.66),
  'thanatos': (x: 0.33, y: 0.25, side: 0.5),
  'vaelor': (x: 0.53, y: 0.52, side: 0.6),
  'valkan': (x: 0.5, y: 0.56, side: 0.62),
  'valthor': (x: 0.53, y: 0.5, side: 0.62),
  'vanguard': (x: 0.4, y: 0.33, side: 0.66),
  'vectron': (x: 0.33, y: 0.35, side: 0.62),
  'vespera': (x: 0.5, y: 0.36, side: 0.64),
  'vulkan': (x: 0.52, y: 0.43, side: 0.7),
};

/// For a portrait not in [_faces]: the upper middle.
const _anyFace = (x: 0.5, y: 0.42, side: 0.8);

/// The portraits' shape: 510×637.
const _portraitAspect = 637 / 510;

/// A round portrait (the face), for avatars.
class UsurpadorAvatar extends StatelessWidget {
  const UsurpadorAvatar({super.key, required this.usurpador, this.size = 44});
  final Usurpador usurpador;
  final double size;

  /// The portrait as an avatar [size] wide draws it on a [dpr] screen:
  /// the same picture [warm] decodes ahead.
  static ImageProvider imageFor(Usurpador u, double size, double dpr) =>
      ResizeImage.resizeIfNeeded(
        (size / faceOf(u).side * dpr).round(),
        null,
        AssetImage(u.portrait),
      );

  /// Where [u]'s face is in its portrait.
  static ({double x, double y, double side}) faceOf(Usurpador u) =>
      u.hasPortrait ? _faces[u.id] ?? _anyFace : _anyFace;

  /// Decodes [u]'s portrait for a [size] avatar before it's shown (the
  /// header's, before the first frame), so it's drawn at once, not a frame
  /// or two late. Done when it's in memory, or failed.
  static Future<void> warm(Usurpador u, double size, double dpr) {
    final done = Completer<void>();
    final stream = imageFor(
      u,
      size,
      dpr,
    ).resolve(ImageConfiguration(bundle: rootBundle, devicePixelRatio: dpr));
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (_, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.complete();
      },
      onError: (_, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.complete();
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  Widget build(BuildContext context) {
    final c = usurpador.rarity.color;
    // The night behind the face is its ambiente's: Tsuki's blue, Sunny's
    // ember dusk (as the frame around it, and the empty avatar).
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: sunny
              ? const [SunnyColors.arrebol, SunnyColors.ocaso]
              : const [AppColors.nebulosa, AppColors.abismo],
        ),
        border: Border.all(color: c.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 16),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      // The portrait, sized so the square around the face fills the
      // circle, and moved so the face is in its middle (never past the
      // picture's edge).
      child: Builder(
        builder: (context) {
          final face = faceOf(usurpador);
          final w = size / face.side, h = w * _portraitAspect;
          final left = (size / 2 - face.x * w).clamp(size - w, 0.0);
          final top = (size / 2 - face.y * h).clamp(size - h, 0.0);
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: left,
                top: top,
                width: w,
                height: h,
                child: Image(
                  image: imageFor(
                    usurpador,
                    size,
                    MediaQuery.devicePixelRatioOf(context),
                  ),
                  fit: BoxFit.fill,
                  // Another face chosen: the last one stays until the new
                  // one is in, never a blank circle between them.
                  gaplessPlayback: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
