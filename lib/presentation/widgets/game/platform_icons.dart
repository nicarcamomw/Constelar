import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../domain/catalog/platform_family.dart';
import '../../../l10n/l10n.dart';

/// One console family's mark, in one color: the brands' own for
/// PlayStation, Xbox and Steam, a drawn Switch (no free mark exists), and
/// plain glyphs for PC, phones and retro.
class PlatformGlyph extends StatelessWidget {
  const PlatformGlyph(this.family, {super.key, this.size = 12, this.color});

  final PlatformFamily family;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.white;
    final icon = switch (family) {
      PlatformFamily.playstation => FontAwesomeIcons.playstation.data,
      PlatformFamily.xbox => FontAwesomeIcons.xbox.data,
      PlatformFamily.steamDeck => FontAwesomeIcons.steam.data,
      PlatformFamily.pc => Icons.desktop_windows_rounded,
      PlatformFamily.mobile => Icons.smartphone_rounded,
      PlatformFamily.retro => Icons.videogame_asset_rounded,
      PlatformFamily.nintendo => null,
    };
    if (icon != null) return Icon(icon, size: size, color: c);
    return CustomPaint(size: Size.square(size), painter: _SwitchPainter(c));
  }
}

/// A handheld with a controller on each side: the two ends filled, the
/// screen between them outlined.
class _SwitchPainter extends CustomPainter {
  const _SwitchPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final h = s * 0.62;
    final top = (size.height - h) / 2;
    final r = Radius.circular(h * 0.42);
    final fill = Paint()..color = color;
    canvas
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, top, s * 0.22, h),
          topLeft: r,
          bottomLeft: r,
        ),
        fill,
      )
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(s * 0.78, top, s * 0.22, h),
          topRight: r,
          bottomRight: r,
        ),
        fill,
      )
      ..drawRect(
        Rect.fromLTWH(s * 0.28, top + s * 0.05, s * 0.44, h - s * 0.1),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.09,
      );
  }

  @override
  bool shouldRepaint(_SwitchPainter old) => old.color != color;
}

/// The families a game is on, as a row of small marks: at most [max], then
/// "+2". Nothing when none is known.
class PlatformIcons extends StatelessWidget {
  const PlatformIcons({
    super.key,
    required this.families,
    this.max = 4,
    this.size = 11,
    this.color,
  });

  final List<PlatformFamily> families;
  final int max;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (families.isEmpty) return const SizedBox.shrink();
    final shown = families.length > max ? families.take(max - 1) : families;
    final rest = families.length - shown.length;
    final c = color ?? const Color(0x99FFFFFF);
    return Semantics(
      label: context.l.platformsA11y(families.map((f) => f.label).join(', ')),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: size * 0.45,
          children: [
            for (final f in shown) PlatformGlyph(f, size: size, color: c),
            if (rest > 0)
              Text(
                context.l.platformMore(rest),
                style: TextStyle(
                  fontSize: size * 0.95,
                  height: 1,
                  color: c,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
