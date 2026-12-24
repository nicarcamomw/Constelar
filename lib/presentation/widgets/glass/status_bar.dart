import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../pressable.dart';
import 'glide_light.dart';

/// One choice of a [StatusBar].
typedef StatusOption = ({IconData icon, String label, Color color});

/// A few states side by side in one glass bar, all the same width (or each
/// as wide as its name asks, where the longest wouldn't fit): the
/// chosen one lit in its own color, the light sliding over when another is
/// chosen. Its icon over its name, so three or four fit on one line.
class StatusBar extends StatefulWidget {
  const StatusBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onPick,
    this.onAgain,
    this.onRemove,
    this.removeLabel,
  });

  final List<StatusOption> options;

  /// The chosen one's index; null for none yet.
  final int? selected;
  final ValueChanged<int> onPick;

  /// The chosen one tapped again: what more there is to it (a world's
  /// hours, progress and review). None: nothing happens.
  final VoidCallback? onAgain;

  /// Under the bar, "Quitar de Pendientes": the title out of the section
  /// it's in (with a way back). None (not kept yet): it folds away, the bar
  /// keeping the whole width either way.
  final VoidCallback? onRemove;

  /// What that line says, the section named.
  final String? removeLabel;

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

  /// The line's last action and words: kept while it folds away.
  VoidCallback? _remove;
  String? _removeLabel;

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

  /// One size for every name, each whole in its place (each one shrunk on
  /// its own read as a jumble of sizes), and how much of the bar each place
  /// takes. The same for all while the longest name fits; where it doesn't,
  /// the short ones give it their room, before the letters shrink.
  (Object, (double, List<double>))? _fit;

  (double, List<double>) _fitLabels(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    final key = (
      width.round(),
      scaler,
      Object.hashAll([for (final o in widget.options) o.label]),
    );
    if (_fit case (final k, final v) when k == key) return v;
    // Measured lit (the heavier weight): the lit one fits too.
    final style = AppFonts.ui(
      size: AppFontSize.caption,
      weight: FontWeight.w600,
    );
    final names = <double>[];
    for (final o in widget.options) {
      final p = TextPainter(
        text: TextSpan(text: o.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      names.add(p.width);
      p.dispose();
    }
    final n = names.length;
    final (double, List<double>) fit;
    if (names.reduce(math.max) <= width / n - 2 * _labelInset) {
      fit = (AppFontSize.caption, List.filled(n, 1 / n));
    } else {
      final all = names.reduce((a, b) => a + b);
      final by = math.min(1.0, (width - n * 2 * _labelInset) / all);
      // What the names leave, shared out evenly.
      final air = (width - all * by) / n;
      fit = (
        AppFontSize.caption * by,
        [for (final w in names) (w * by + air) / width],
      );
    }
    _fit = (key, fit);
    return fit;
  }

  static const _labelInset = 2.0;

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
    // None lit if what it is isn't among them (a movie that came from the
    // cloud as "Viendo", a series' own): its page broke whole.
    final at = switch (_pending ?? widget.selected) {
      final i? when i >= 0 && i < options.length => i,
      _ => null,
    };
    _remove = widget.onRemove ?? _remove;
    _removeLabel = widget.removeLabel ?? _removeLabel;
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
            final (label, parts) = _fitLabels(context, box.maxWidth);
            // How open each place is, and where each one starts.
            final open = [
              for (var i = 0; i < options.length; i++)
                (shown - i).clamp(0.0, 1.0),
            ];
            var taken = 0.0;
            for (var i = 0; i < options.length; i++) {
              taken += parts[i] * open[i];
            }
            final stops = [0.0];
            for (var i = 0; i < options.length; i++) {
              stops.add(stops.last + parts[i] * open[i] / taken);
            }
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
                              stops: stops,
                              color: options[at].color,
                              radius: _radius - _inset,
                            ),
                          ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < options.length; i++)
                      if (open[i] > 0)
                        SizedBox(
                          width: box.maxWidth * (stops[i + 1] - stops[i]),
                          child: _opening(
                            open[i],
                            box.maxWidth * parts[i] / taken,
                            _Part(
                              option: options[i],
                              on: i == at,
                              size: label,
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        // It opens and folds under the bar, what's below making room.
        TweenAnimationBuilder<double>(
          tween: Tween(end: widget.onRemove == null ? 0 : 1),
          duration: AppMotion.slow,
          curve: AppMotion.move,
          child: _Remove(
            label: _removeLabel ?? '',
            onTap: () => _remove?.call(),
          ),
          builder: (context, v, child) {
            if (v <= 0) return const SizedBox.shrink();
            return ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: v,
                child: Opacity(opacity: v, child: child),
              ),
            );
          },
        ),
      ],
    );
  }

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
  const _Part({
    required this.option,
    required this.on,
    required this.size,
    required this.onTap,
  });
  final StatusOption option;
  final bool on;

  /// Its name's size, the same for all.
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    label: option.label,
    excludeSemantics: true,
    // It sinks under the finger and lights in its own color from where it
    // was touched; the bar gives the click (only for a real change).
    child: Pressable(
      radius: _StatusBarState._radius - _StatusBarState._inset,
      color: option.color,
      haptic: false,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: on ? 1.12 : 1,
            duration: AppMotion.slow,
            curve: Curves.easeOutBack,
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: on ? option.color : AppColors.lunaDim),
              duration: AppMotion.normal,
              curve: AppMotion.enter,
              builder: (context, color, _) =>
                  Icon(option.icon, size: 20, color: color),
            ),
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: AppMotion.normal,
            curve: AppMotion.enter,
            style: AppFonts.ui(
              size: size,
              weight: on ? FontWeight.w600 : FontWeight.w500,
              color: on ? AppColors.luna : AppColors.lunaDim,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _StatusBarState._labelInset,
              ),
              child: Text(
                option.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Quitar de Pendientes", quiet under the bar: a line, not a button that
/// competes with the states. It sinks under the finger and lights from
/// where it's touched, as everything pressed does.
class _Remove extends StatelessWidget {
  const _Remove({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  static const color = Color(0xFFFF8A9A);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Center(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Pressable(
          radius: AppRadius.pill,
          color: color,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.remove_circle_outline_rounded,
                  size: 16,
                  color: color.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      weight: FontWeight.w600,
                      color: color.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
