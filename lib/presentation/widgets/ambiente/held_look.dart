import 'package:flutter/cupertino.dart' show CupertinoTheme, CupertinoThemeData;
import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/ambiente/ambiente.dart';

/// Keeps a piece of the app looking as it did (theme, ambiente and the
/// selection colors every text reads) while [held], whatever the app's look
/// becomes meanwhile; follows it again when let go.
///
/// Held, a change of ambiente reaches nothing below: nothing there is built
/// again on the change's frame. (A plain [Theme] wouldn't do: it passes on
/// the app's iOS-style theme and selection colors, read by every text.)
class HeldLook extends StatefulWidget {
  const HeldLook({super.key, required this.held, required this.child});

  final bool held;
  final Widget child;

  @override
  State<HeldLook> createState() => _HeldLookState();
}

class _HeldLookState extends State<HeldLook> {
  ThemeData? _theme;
  CupertinoThemeData? _cupertino;
  DefaultSelectionStyle? _selection;
  Ambiente? _ambiente;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selection = DefaultSelectionStyle.of(context);
    final ambiente = AmbientScope.of(context);
    if (!widget.held || _theme == null) {
      if (!identical(theme, _theme)) {
        _cupertino = MaterialBasedCupertinoThemeData(materialTheme: theme);
      }
      _theme = theme;
      _selection = selection;
      _ambiente = ambiente;
    }
    final look = _selection!;
    // The same values as last time: nothing below hears of it.
    return CupertinoTheme(
      data: _cupertino!,
      child: DefaultSelectionStyle(
        selectionColor: look.selectionColor,
        cursorColor: look.cursorColor,
        mouseCursor: look.mouseCursor,
        child: Theme(
          data: _theme!,
          child: AmbientScope(ambiente: _ambiente!, child: widget.child),
        ),
      ),
    );
  }
}

/// A piece always in ambiente [ambiente]'s look, whichever the app is in:
/// a change of ambiente reaches nothing below. For what each world keeps
/// built of its own, shown or not.
class FixedLook extends StatelessWidget {
  const FixedLook({super.key, required this.ambiente, required this.child});

  final Ambiente ambiente;
  final Widget child;

  static final _cupertino = <Ambiente, CupertinoThemeData>{};

  @override
  Widget build(BuildContext context) {
    final theme = appThemeFor(ambiente);
    final accent = theme.colorScheme.primary;
    return CupertinoTheme(
      data: _cupertino[ambiente] ??= MaterialBasedCupertinoThemeData(
        materialTheme: theme,
      ),
      // As the app sets them from its theme.
      child: DefaultSelectionStyle(
        selectionColor:
            theme.textSelectionTheme.selectionColor ??
            accent.withValues(alpha: 0.4),
        cursorColor: theme.textSelectionTheme.cursorColor ?? accent,
        child: Theme(
          data: theme,
          child: AmbientScope(ambiente: ambiente, child: child),
        ),
      ),
    );
  }
}

/// The look the app is in here, for whoever decides when to let go of a
/// held one.
extension CurrentLook on BuildContext {
  /// The app's ambiente and theme here, read with a dependency.
  (Ambiente, ThemeData) get look => (AmbientScope.of(this), Theme.of(this));
}
