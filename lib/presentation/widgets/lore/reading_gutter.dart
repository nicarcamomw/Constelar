import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';

/// The room at each side of a page: the usual on a phone and, on a wider
/// screen, enough for its column to be no wider than [column] (a line of
/// eighty letters is easily lost on the way back).
double readingGutter(BuildContext context, {double column = 680}) =>
    math.max(AppSpacing.page, (MediaQuery.sizeOf(context).width - column) / 2);
