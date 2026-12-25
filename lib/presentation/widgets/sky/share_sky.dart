import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sky/sky_map.dart';
import '../../../domain/sunny/sun_map.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass_controls.dart';
import '../share_card.dart';
import 'asobi_sky.dart';
import 'sun_orbits.dart';

/// A genre of a sky, as its card tells it.
typedef _Part = ({String name, Color color, int lit});

/// Tsuki's sky as a card to share: every star, and the constellations that
/// hold the most.
Future<void> showShareSky(BuildContext context, SkyMap map) {
  final l = context.l;
  final parts = <_Part>[
    for (final c in map.constellations)
      if (c.lit > 0)
        (name: l.genre(c.genre), color: constellationHue(c.genre), lit: c.lit),
  ];
  return _show(
    context,
    name: 'cielo-tsuki',
    color: AppColors.seron,
    card: ShareSkyCard(
      sunny: false,
      title: l.skyOfAsobi,
      lights: l.starsCount(map.lit),
      groups: l.constellationsCount(parts.length),
      parts: parts,
      sky: SkyThumbnail(map: map, baked: false),
    ),
  );
}

/// Sunny's sky as a card to share: every ember, and the fullest orbits.
Future<void> showShareSunSky(BuildContext context, SunMap map) {
  final l = context.l;
  final parts = <_Part>[
    for (final o in map.orbits)
      if (o.lit > 0)
        (name: orbitName(l, o.genre), color: orbitHue(o.genre), lit: o.lit),
  ];
  return _show(
    context,
    name: 'cielo-sunny',
    color: SunnyColors.sol,
    card: ShareSkyCard(
      sunny: true,
      title: l.sunSky,
      lights: l.sunEmbers(map.lit),
      groups: l.sunOrbits(parts.length),
      parts: parts,
      sky: SunSkyThumbnail(map: map, baked: false),
    ),
  );
}

Future<void> _show(
  BuildContext context, {
  required String name,
  required Color color,
  required Widget card,
}) => showGlassSheet<void>(
  context,
  builder: (context) => ShareSheet(
    name: name,
    text: context.l.shareSkyText,
    color: color,
    card: card,
  ),
);

/// The card itself, 9 by 16: what's shared is exactly this.
class ShareSkyCard extends StatelessWidget {
  const ShareSkyCard({
    super.key,
    required this.sunny,
    required this.title,
    required this.lights,
    required this.groups,
    required this.parts,
    required this.sky,
  });

  final bool sunny;
  final String title;
  final String lights;
  final String groups;
  final List<({String name, Color color, int lit})> parts;
  final Widget sky;

  /// How many of its genres it names.
  static const named = 4;

  @override
  Widget build(BuildContext context) {
    final own = sunny ? SunnyColors.sol : AppColors.seron;
    final ground = sunny ? SunnyColors.ocaso : AppColors.vacio;
    final top = [...parts]..sort((a, b) => b.lit.compareTo(a.lit));
    // Drawn to its own width, not to the phone's text size: it's a picture.
    return MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) {
          final k = box.maxWidth / 320;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(ground, own, 0.16)!, ground, ground],
                stops: const [0, 0.6, 1],
              ),
            ),
            child: CustomPaint(
              painter: ShareDust(own, k),
              child: Padding(
                padding: EdgeInsets.fromLTRB(20 * k, 58 * k, 20 * k, 40 * k),
                child: Column(
                  children: [
                    Text(
                      title.toUpperCase(),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: 10.5 * k,
                        weight: FontWeight.w700,
                        letterSpacing: 2 * k,
                        color: own,
                      ),
                    ),
                    SizedBox(height: 6 * k),
                    Text(
                      lights,
                      maxLines: 1,
                      style: AppFonts.display(
                        size: 30 * k,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      groups,
                      style: AppFonts.ui(
                        size: 12 * k,
                        color: AppColors.lunaDim,
                      ),
                    ),
                    SizedBox(height: 14 * k),
                    Expanded(child: sky),
                    SizedBox(height: 14 * k),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 14 * k,
                      runSpacing: 6 * k,
                      children: [
                        for (final p in top.take(named))
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, size: 7 * k, color: p.color),
                              SizedBox(width: 6 * k),
                              Flexible(
                                child: Text(
                                  '${p.name} · ${p.lit}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.ui(
                                    size: 11.5 * k,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    SizedBox(height: 22 * k),
                    ShareMark(
                      icon: sunny
                          ? Icons.wb_sunny_rounded
                          : Icons.dark_mode_rounded,
                      color: own,
                      k: k,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
