import 'package:flutter/widgets.dart';

/// The app's own icons, drawn by tool/app_icons.py: the worlds' marks, as its
/// notices carry them.
abstract final class ConstelarIcons {
  static const _family = 'ConstelarIcons';

  /// Tsuki's: the moon and two stars.
  static const moon = IconData(0xE900, fontFamily: _family);

  /// Sunny's: the sun and the stars that go round it.
  static const sun = IconData(0xE901, fontFamily: _family);
}
