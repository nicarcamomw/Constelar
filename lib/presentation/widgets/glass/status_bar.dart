import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../pressable.dart';
import 'glide_light.dart';

/// One choice of a [StatusBar].
typedef StatusOption = ({IconData icon, String label, Color color});

/// A few states side by side in one glass bar, all the same width: the
/// chosen one lit in its own color, the light sliding over when another is
/// chosen. Its icon over its name, so three or four fit on one line.
class StatusBar extends StatefulWidget {
  const StatusBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onPick,
    this.onAgain,
    this.onMore,
    this.moreLabel,
  });

  final List<StatusOption> options;

  /// The chosen one's index; null for none yet.
  final int? selected;
  final ValueChanged<int> onPick;

  /// The chosen one tapped again: what more there is to it (a world's
  /// hours, progress and review). None: nothing happens.
  final VoidCallback? onAgain;

  /// The square beside it, with three dots: what else can be done with
  /// the title (taking it out of its state, for one). None: the bar has
  /// the whole width, the square folding away when it goes.
  final VoidCallback? onMore;

  /// What the square is called, for those who listen.
  final String? moreLabel;

  @override
  State<StatusBar> createState() => _StatusBarState();
}

class _StatusBarState extends State<StatusBar> {
  static const _height = 62.0;
  static const _radius = 20.0;
  static const _inset = 4.0;

  /// The one just touched, lit at once while what it changes is kept
  /// (the first touch on a title not kept yet stores it first).
  int? _pending;
  Timer? _forget;

  /// The square's last action: kept while it folds away.
  VoidCallback? _more;

  /// A new light each time one comes from none: it blooms where it is,
  /// not gliding in from the first place.
  var _lights = 0;

  @override
  void didUpdateWidget(StatusBar old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    // Lit from none with no touch here (kept from elsewhere): blooms too.
    if (old.selected == null && _pending == null) _lights++;
    _pending = null;
    _forget?.cancel();
  }

  @override
  void dispose() {
    _forget?.cancel();
    super.dispose();
  }

  void _pick(int i) {
    if (i == (_pending ?? widget.selected)) {
      widget.onAgain?.call();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      if ((_pending ?? widget.selected) == null) _lights++;
      _pending = i;
    });
    // Nothing came of it (it couldn't be kept): back to what is.
    _forget?.cancel();
    _forget = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _pending = null);
    });
    widget.onPick(i);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    final options = widget.options;
    final at = _pending ?? widget.selected;
    _more = widget.onMore ?? _more;
    final bar = Container(
      height: _height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.glassFillTop, palette.glassFillBottom],
        ),
        border: Border.all(color: palette.rimBright.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.all(_inset),
      // A place that comes (a title just kept can now be dropped) opens at
      // the end, the others making room, instead of all of them jumping.
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: options.length.toDouble()),
        duration: AppMotion.slow,
        curve: AppMotion.move,
        builder: (context, shown, _) => LayoutBuilder(
          builder: (context, box) {
            final cell = box.maxWidth / shown;
            return Stack(
              children: [
                // One light that glides to the chosen one as the nav bar's
                // does, stretching on the way; painted, nothing relaid out.
                // The first one fades in where it was touched.
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: at == null ? 0 : 1,
                    duration: AppMotion.normal,
                    curve: AppMotion.enter,
                    child: at == null
                        ? null
                        : RepaintBoundary(
                            child: GlideLight(
                              key: ValueKey(_lights),
                              index: at,
                              count: shown,
                              color: options[at].color,
                              radius: _radius - _inset,
                            ),
                          ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < options.length; i++)
                      if ((shown - i).clamp(0.0, 1.0) case final part
                          when part > 0)
                        SizedBox(
                          width: cell * part,
                          child: _opening(
                            part,
                            cell,
                            _Part(
                              option: options[i],
                              on: i == at,
                              onTap: () => _pick(i),
                            ),
                          ),
                        ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    return Row(
      children: [
        Expanded(child: bar),
        // It opens and folds at the end, the bar making room as it goes.
        TweenAnimationBuilder<double>(
          tween: Tween(end: widget.onMore == null ? 0 : 1),
          duration: AppMotion.slow,
          curve: AppMotion.move,
          child: _More(
            label: widget.moreLabel,
            onTap: () => _more?.call(),
            width: _moreWidth,
            height: _height,
            radius: _radius,
          ),
          builder: (context, v, child) {
            if (v <= 0) return const SizedBox.shrink();
            const whole = _gap + _moreWidth;
            return SizedBox(
              width: whole * v,
              height: _height,
              child: ClipRect(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerEnd,
                  minWidth: whole,
                  maxWidth: whole,
                  child: Opacity(
                    opacity: v,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: _gap),
                      child: child,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  static const _gap = AppSpacing.sm;

  /// Narrower than tall: the states keep the room for their names.
  static const _moreWidth = 50.0;

  /// A place still opening: drawn at its whole width, its sides hidden,
  /// fading in.
  static Widget _opening(double part, double cell, Widget child) => part >= 1
      ? child
      : ClipRect(
          child: OverflowBox(
            minWidth: cell,
            maxWidth: cell,
            child: Opacity(opacity: part, child: child),
          ),
        );
}

class _Part extends StatelessWidget {
  const _Part({required this.option, required this.on, required this.onTap});
  final StatusOption option;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    label: option.label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: on ? 1.08 : 1,
            duration: AppMotion.normal,
            curve: AppMotion.enter,
            child: Icon(
              option.icon,
              size: 20,
              color: on ? option.color : AppColors.lunaDim,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: AppMotion.fast,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: on ? FontWeight.w600 : FontWeight.w400,
              color: on ? AppColors.luna : AppColors.lunaDim,
            ),
            // A long name a little smaller, whole, rather than cut.
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(option.label, maxLines: 1),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The square with three dots beside the bar, in the same glass.
class _More extends StatelessWidget {
  const _More({
    required this.label,
    required this.onTap,
    required this.width,
    required this.height,
    required this.radius,
  });
  final String? label;
  final VoidCallback onTap;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label ?? '',
        excludeFromSemantics: true,
        child: Pressable(
          radius: radius,
          onTap: onTap,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [palette.glassFillTop, palette.glassFillBottom],
              ),
              border: Border.all(
                color: palette.rimBright.withValues(alpha: 0.25),
              ),
            ),
            child: const Icon(
              Icons.more_horiz_rounded,
              size: 24,
              color: AppColors.lunaDim,
            ),
          ),
        ),
      ),
    );
  }
}
