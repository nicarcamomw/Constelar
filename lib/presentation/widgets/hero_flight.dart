import 'package:flutter/widgets.dart';

/// A cover or poster flying between a list and its ficha flies as the
/// list's own copy, scaled: that picture is already decoded and on screen,
/// while the ficha's sharper one may still be loading (a flight drawn
/// from it would carry an empty frame halfway, then pop in). It lands as
/// the ficha's, the same shape at the same size.
Widget flyFromBelow(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromContext,
  BuildContext toContext,
) {
  final below = direction == HeroFlightDirection.push
      ? fromContext.widget
      : toContext.widget;
  return FittedBox(fit: BoxFit.fill, child: (below as Hero).child);
}
