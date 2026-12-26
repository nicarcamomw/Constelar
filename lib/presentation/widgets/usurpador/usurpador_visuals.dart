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
import '../glow_decoration.dart';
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
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c
        ..stop()
        ..value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Its drift on a layer of its own: what's around it (the light it
    // stands on) isn't drawn again on every frame with it.
    return RepaintBoundary(child: _drift());
  }

  Widget _drift() {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, math.sin(t) * widget.amplitude),
          child: child,
        );
      },
      // Drawn once, then only moved: the art isn't painted again on
      // every frame of its drift.
      child: RepaintBoundary(child: widget.child),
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
      decoration: GlowDecoration(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        // On a night of its own: over lit glass its letters sank.
        color: Color.alphaBlend(
          c.withValues(alpha: 0.16),
          AppColors.vacio.withValues(alpha: 0.6),
        ),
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

/// A round portrait (the face), for avatars.
class UsurpadorAvatar extends StatelessWidget {
  const UsurpadorAvatar({super.key, required this.usurpador, this.size = 44});
  final Usurpador usurpador;
  final double size;

  /// The face as an avatar [size] wide draws it on a [dpr] screen, decoded
  /// at the pixels it fills (never more): the same picture [warm] decodes
  /// ahead.
  static ImageProvider imageFor(Usurpador u, double size, double dpr) =>
      ResizeImage.resizeIfNeeded(
        (size * dpr).round(),
        null,
        AssetImage(u.avatar),
      );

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
      decoration: GlowDecoration(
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
      // The head, cut square and centred ahead (tool/usurpador_avatars.py),
      // fills the circle; with no cut face, the top of the full body.
      child: Image(
        image: imageFor(
          usurpador,
          size,
          MediaQuery.devicePixelRatioOf(context),
        ),
        width: size,
        height: size,
        fit: BoxFit.cover,
        alignment: usurpador.hasPortrait
            ? Alignment.center
            : const Alignment(0, -0.7),
        filterQuality: FilterQuality.medium,
        // Another face chosen: the last one stays until the new one is in,
        // never a blank circle between them.
        gaplessPlayback: true,
      ),
    );
  }
}
