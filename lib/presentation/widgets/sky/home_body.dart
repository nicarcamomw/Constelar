import 'package:flutter/material.dart';

import '../../navigation/launch_cover.dart';
import '../ambiente/arrival_flash.dart';

/// Where Tsuki or Sunny stands on Inicio, both the same size. Its light
/// reaches past the page's margins, to the edges of the screen, without
/// pushing anything: what comes after it stays close.
class HomeBody extends StatelessWidget {
  const HomeBody({
    required this.light,
    required this.child,
    this.sun = false,
    super.key,
  });

  /// The body's width, for the [child].
  static const size = 182.0;

  /// How tall it stands: the body and room for its light.
  static const height = size * 1.56;

  /// The color it lights up with as it arrives with the switch of world.
  final Color light;

  /// Sunny's, or else Tsuki's moon: what the eclipse of the launch screen
  /// turns into.
  final bool sun;

  /// A body of [size].
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: OverflowBox(
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: LaunchLanding(
        sun: sun,
        radius: size / 2,
        child: ArrivalFlash(color: light, radius: size / 2, child: child),
      ),
    ),
  );
}
