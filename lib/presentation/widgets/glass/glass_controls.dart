import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'top_notice.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import 'glass.dart';
import 'glass_snapshot.dart';
import '../glow_decoration.dart';
import '../../../l10n/l10n.dart';
import '../morph_label.dart';
import '../pressable.dart';
import '../../../core/theme/ambient_palette.dart';
import '../settled_fade.dart';

export 'top_notice.dart' show hideTopNotice;

/// A pill of glass that lights up in its [color] when selected.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.count,
    this.icon,
    this.legend = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  final int? count;
  final IconData? icon;

  /// A dot in its [color] even while not selected: the chip also says what
  /// that color means somewhere else on the page.
  final bool legend;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AmbientPalette.of(context).accent;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.move,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.sm,
          ),
          decoration: GlowDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? [
                      color.withValues(alpha: 0.30),
                      color.withValues(alpha: 0.10),
                    ]
                  : [
                      AmbientPalette.of(context).glassFillTop,
                      AmbientPalette.of(context).glassFillBottom,
                    ],
            ),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.7)
                  : AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.30),
                      blurRadius: 14,
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (legend) ...[
                Icon(Icons.circle, size: 8, color: color),
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? color : AppColors.lunaDim,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.body,
                    weight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? AppColors.luna : AppColors.lunaDim,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  '$count',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w600,
                    color: selected ? color : AppColors.lunaFaint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A round glass button for an icon (back, delete, sort).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color = AppColors.luna,
    this.size = 44,
    this.radius,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color color;
  final double size;

  /// Its corners: round unless given (a square beside other squares).
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final button = SizedBox.square(
      dimension: size,
      child: GlassCard(
        radius: radius ?? size / 2,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Center(
          child: Icon(icon, size: size * 0.45, color: color),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// A text field set in glass: faint fill, rim of light, Seron when focused.
class GlassTextField extends StatelessWidget {
  const GlassTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.icon,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.sentences,
    this.suffix,
    this.glow,
    this.maxLength,
    this.inputFormatters,
  });

  /// What can be written in it, when not everything can.
  final List<TextInputFormatter>? inputFormatters;

  /// No more letters than this go in; how many are left shows under it as
  /// it fills up.
  final int? maxLength;

  /// When set, a change of [hint] or [icon] turns over letter by letter,
  /// the new one landing lit in this color ([MorphLabel]).
  final Color? glow;

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final IconData? icon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final int? maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final embers = glow;
    final hintStyle = AppFonts.ui(
      size: AppFontSize.bodyLg,
      color: AppColors.lunaFaint,
    );
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.card - 4),
      borderSide: BorderSide(color: c),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      maxLines: maxLines,
      minLines: 1,
      maxLength: maxLength,
      buildCounter: maxLength == null
          ? null
          : (_, {required currentLength, required isFocused, maxLength}) =>
                currentLength < maxLength! * 0.8
                ? null
                : Text(
                    '$currentLength/$maxLength',
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorColor: AmbientPalette.of(context).accent,
      style: AppFonts.ui(size: AppFontSize.bodyLg),
      decoration: InputDecoration(
        hintText: glow == null ? hint : null,
        hint: embers != null && hint != null
            // Longer than the field (large text, a narrow phone): smaller,
            // never over the buttons beside it.
            ? FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: MorphLabel.text(
                  hint!,
                  style: hintStyle,
                  glow: embers,
                  // Passed along from the icon.
                  delay: 0.1,
                ),
              )
            : null,
        hintStyle: hintStyle,
        prefixIcon: icon == null
            ? null
            : embers != null
            ? Center(
                widthFactor: 1,
                child: MorphLabel.icon(
                  icon!,
                  iconSize: 20,
                  iconColor: AppColors.lunaFaint,
                  glow: embers,
                ),
              )
            : Icon(icon, size: 20, color: AppColors.lunaFaint),
        suffixIcon: suffix,
        filled: true,
        fillColor: AmbientPalette.of(context).rimBright.withValues(alpha: 0.16),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        enabledBorder: border(
          AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
        ),
        focusedBorder: border(
          AmbientPalette.of(context).accent.withValues(alpha: 0.7),
        ),
        border: border(
          AmbientPalette.of(context).rimBright.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

/// A section title inside a sheet or card.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing, this.flush = false});
  final String text;
  final Widget? trailing;

  /// Over what starts at the page's own edge (words, a row of covers), on
  /// one line with it; over a card, a little in, clear of its corner.
  final bool flush;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: flush ? 0 : AppSpacing.xs,
      bottom: AppSpacing.sm,
    ),
    child: Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: AppFonts.label())),
        ?trailing,
      ],
    ),
  );
}

/// "See all ›": on to the whole of something. The same everywhere, in the
/// color of the world it's in.
class SeeAll extends StatelessWidget {
  const SeeAll({
    super.key,
    required this.label,
    required this.color,
    this.onTap,
    this.tall = false,
  });

  final String label;
  final Color color;

  /// Null inside a card that is itself the way there.
  final VoidCallback? onTap;

  /// A whole finger's height, where the row it's in has room for it.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final link = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        0,
        AppSpacing.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppFonts.ui(weight: FontWeight.w600, color: color),
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: color),
        ],
      ),
    );
    if (onTap == null) return link;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: tall ? SizedBox(height: 44, child: link) : link,
      ),
    );
  }
}

/// The top of a screen over the tabs, held there as it scrolls: the way
/// back, its name beside it and what it can do ([actions]). Goes over a
/// [TopScrim], in a [Stack].
///
/// [onceScrolled]: the page opens with its name written large (a chapter,
/// a Bóveda), so here it only comes in once that one has gone by.
class ScreenTopBar extends StatelessWidget {
  const ScreenTopBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.onceScrolled = false,
  });

  final String title;
  final List<Widget> actions;
  final bool onceScrolled;

  /// How far the large name is from the top bar, about.
  static const _gone = 72.0;

  @override
  Widget build(BuildContext context) => Positioned(
    top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
    left: AppSpacing.page,
    right: AppSpacing.page,
    child: Row(
      children: [
        GlassIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: context.l.back,
          onTap: () => Navigator.maybePop(context),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: IgnorePointer(
            child: _ScrolledPast(
              onceScrolled ? _gone : null,
              // Not there at all until it shows: the page says it already.
              builder: (context, past) => AnimatedSwitcher(
                transitionBuilder: SettledFade.switching,
                duration: AppMotion.fast,
                layoutBuilder: (child, leaving) => Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [...leaving, ?child],
                ),
                child: !past
                    ? const SizedBox.shrink()
                    : Semantics(
                        // Another name (another shelf): one fades into the
                        // other.
                        key: ValueKey(title),
                        header: true,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // Large already: it grows only as far as it fits.
                          textScaler: MediaQuery.textScalerOf(context)
                              .clamp(maxScaleFactor: 1.15),
                          style: AppFonts.display(size: AppFontSize.headline),
                        ),
                      ),
              ),
            ),
          ),
        ),
        for (final a in actions) ...[const SizedBox(width: AppSpacing.sm), a],
      ],
    ),
  );
}

/// Whether the page has scrolled past [limit] (null: as if it always had),
/// heard from the nearest [ScrollNotificationObserver] (a [Scaffold] is
/// one). Built again only as it crosses it.
class _ScrolledPast extends StatefulWidget {
  const _ScrolledPast(this.limit, {required this.builder});
  final double? limit;
  final Widget Function(BuildContext context, bool past) builder;

  @override
  State<_ScrolledPast> createState() => _ScrolledPastState();
}

class _ScrolledPastState extends State<_ScrolledPast> {
  ScrollNotificationObserverState? _observer;
  var _past = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_scrolled);
    _observer = ScrollNotificationObserver.maybeOf(context)
      ?..addListener(_scrolled);
  }

  @override
  void dispose() {
    _observer?.removeListener(_scrolled);
    super.dispose();
  }

  void _scrolled(ScrollNotification n) {
    final limit = widget.limit;
    if (limit == null || n.depth != 0 || n.metrics.axis != Axis.vertical) {
      return;
    }
    final past = n.metrics.pixels > limit;
    if (past != _past && mounted) setState(() => _past = past);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _past || widget.limit == null);
}

/// A page inside a tab, over the sky they share: its [ScreenTopBar] held
/// over [child], which starts [topOf] down. At rest the sky is whole; the
/// shade that keeps the bar readable comes in once something is under it.
class TabTopPage extends StatelessWidget {
  const TabTopPage({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
  });

  final String title;
  final List<Widget> actions;
  final Widget child;

  /// Where what scrolls begins, under the bar.
  static double topOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 72;

  Widget _shade(BuildContext context) {
    final shade = SizedBox(
      height: topOf(context),
      child: Stack(
        children: [
          TopScrim(color: AmbientPalette.of(context).background, firm: true),
        ],
      ),
    );
    // Beside a rail the page doesn't start at the screen's edge: the shade
    // comes in softly there, not as a box with a side.
    return LayoutBuilder(
      builder: (context, c) => Align(
        alignment: Alignment.topCenter,
        child: c.maxWidth >= MediaQuery.sizeOf(context).width
            ? shade
            : ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  colors: [Color(0x00000000), Color(0xFF000000)],
                ).createShader(Rect.fromLTWH(0, 0, 72, rect.height)),
                child: shade,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ScrollNotificationObserver(
    // Its own: the tabs beside it scroll too, and aren't this page.
    child: Stack(
      fit: StackFit.expand,
      children: [
        child,
        _ScrolledPast(
          4,
          builder: (context, past) => AnimatedOpacity(
            opacity: past ? 1 : 0,
            duration: AppMotion.fast,
            child: _shade(context),
          ),
        ),
        ScreenTopBar(title: title, actions: actions),
      ],
    ),
  );
}

/// Opens a floating sheet of real glass over the screen. [still]: nothing done
/// in it changes the page under it, which then isn't drawn until it's gone.
/// [followKeyboard]: it rises over the keyboard (a sheet with a field);
/// off, it stays put while the keyboard comes or goes.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool still = false,
  bool followKeyboard = true,
}) {
  const dim = Color(0x8004060D);
  // What it floats over, photographed and blurred once, now.
  final behind = GlassSnapshot.capture(blur: 30, sharp: true);
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: dim,
    elevation: 0,
    builder: (context) => GlassSnapshot.scope(
      photo: behind,
      dim: dim,
      still: still,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.sm,
          MediaQuery.paddingOf(context).top + AppSpacing.xl,
          AppSpacing.sm,
          // Over the keyboard only for a sheet with a field: one without
          // isn't laid out again on each frame of the keyboard leaving.
          (followKeyboard ? MediaQuery.viewInsetsOf(context).bottom : 0) +
              MediaQuery.paddingOf(context).bottom +
              AppSpacing.sm,
        ),
        // Edge to edge (but for its margin), whatever it holds: a short
        // sheet doesn't shrink to its words.
        child: PullToClose(
          child: GlassPanel(
            padding: EdgeInsets.zero,
            blur: 30,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lunaFaint,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Flexible(
                  child: SizedBox(
                    width: double.infinity,
                    child: builder(context),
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

/// A sheet that closes when pulled down from anywhere in it, not only by
/// its handle: once what it holds is scrolled to its top, pulling further
/// lowers the whole sheet under the finger, and letting go far enough (or
/// with a flick) closes it; short of that it rises back into place.
///
/// Only the sheet's offset moves while it's pulled: what it holds is built
/// once and is never laid out again for it.
class PullToClose extends StatefulWidget {
  const PullToClose({super.key, required this.child});

  final Widget child;

  @override
  State<PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<PullToClose>
    with SingleTickerProviderStateMixin {
  /// How far down the sheet has been pulled, in pixels.
  late final _pull = AnimationController.unbounded(vsync: this);
  var _closing = false;

  /// How tall the sheet is, taken as it's pulled: a scroll can also end while
  /// the sheet is being laid out, when its size can't be asked for.
  double _height = 400;

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _settle({double velocity = 0}) {
    if (_closing || _pull.value == 0) return;
    if (_pull.value > math.min(140, _height * 0.25) ||
        (velocity > 700 && _pull.value > 12)) {
      _closing = true;
      Navigator.of(context).maybePop();
      return;
    }
    _pull.animateTo(0, duration: AppMotion.normal, curve: Curves.easeOutCubic);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || _closing) return false;
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0) {
      // Past the top: the sheet follows the finger down.
      _pull.stop();
      if (_pull.value == 0) _height = context.size?.height ?? _height;
      _pull.value = _pull.value - n.overscroll;
    } else if (n is ScrollUpdateNotification &&
        n.dragDetails != null &&
        _pull.value > 0 &&
        (n.scrollDelta ?? 0) > 0) {
      // Back up while lowered: the sheet rises with the finger.
      _pull.value = _pull.value - math.min(_pull.value, n.scrollDelta!);
    } else if (n is ScrollEndNotification) {
      _settle(velocity: n.dragDetails?.velocity.pixelsPerSecond.dy ?? 0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Every scroll inside clamps at its top and always answers the finger,
    // even when what it holds is short: the pull then comes as overscroll.
    final behavior = ScrollConfiguration.of(context).copyWith(
      overscroll: false,
      physics: const AlwaysScrollableScrollPhysics(
        parent: ClampingScrollPhysics(),
      ),
    );
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: AnimatedBuilder(
        animation: _pull,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, math.max(0, _pull.value)),
          child: child,
        ),
        child: ScrollConfiguration(behavior: behavior, child: widget.child),
      ),
    );
  }
}

/// A glass confirmation dialog. Returns true if confirmed.
Future<bool> showGlassConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  Color? confirmColor,
}) async =>
    await askGlass(
      context,
      title: title,
      message: message,
      confirm: confirm,
      confirmColor: confirmColor,
    ) ??
    false;

/// A question with two answers, [confirm] and [refuse]: true, false, or
/// null when it's left without answering (a tap outside, back).
Future<bool?> askGlass(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String? refuse,
  Color? confirmColor,
}) {
  final confirmTint = confirmColor ?? AmbientPalette.of(context).accent;
  const dim = Color(0x9904060D);
  final behind = GlassSnapshot.capture(blur: AppGlass.blur);
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l.close,
    barrierColor: dim,
    transitionDuration: AppMotion.normal,
    pageBuilder: (context, a, _) => GlassSnapshot.scope(
      photo: behind,
      dim: dim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Material(
            type: MaterialType.transparency,
            child: GlassPanel(
              padding: const EdgeInsets.all(AppSpacing.xl),
              // The words fade in; the glass itself only scales (a blur
              // under a fade shows cut edges).
              child: SettledFade(
                opacity: CurvedAnimation(parent: a, curve: AppMotion.enter),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      message,
                      style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(
                            refuse ?? context.l.cancel,
                            style: AppFonts.ui(
                              color: AppColors.lunaDim,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(
                            confirm,
                            style: AppFonts.ui(
                              color: confirmTint,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: AppMotion.enter);
      return ScaleTransition(
        scale: Tween(begin: 0.94, end: 1.0).animate(curved),
        child: child,
      );
    },
  );
}

/// A glass notice that drops in from the top, its [icon] at its start (in
/// a soft pink when it tells of a [trouble]). [replace] hides the one
/// showing; otherwise this one waits its turn. [news], told once, waits and
/// isn't lost to what comes in between. [about]: see [showTopNotice].
void showGlassSnack(
  BuildContext context,
  String message, {
  IconData? icon,
  bool trouble = false,
  String? detail,
  String? action,
  IconData? actionIcon,
  VoidCallback? onAction,
  bool replace = true,
  bool news = false,
  Color? accent,
  Color? background,
  String? about,
}) {
  final palette = AmbientPalette.of(context);
  final tint = accent ?? palette.accent;
  final ground = background ?? palette.raised;
  Widget content = Text(message, style: AppFonts.ui(size: AppFontSize.bodyLg));
  if (detail != null) {
    content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        content,
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
      ],
    );
  }
  if (icon != null) {
    final ink = trouble ? kTroubleInk : tint;
    content = Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ink.withValues(alpha: 0.14),
          ),
          child: Icon(icon, size: 18, color: ink),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(child: content),
      ],
    );
  }
  void act() {
    hideTopNotice();
    onAction?.call();
  }

  if (actionIcon != null) {
    // A go-to icon in place of a word button.
    content = Row(
      children: [
        Expanded(child: content),
        IconButton(
          tooltip: action,
          icon: Icon(actionIcon, color: tint),
          style: IconButton.styleFrom(
            backgroundColor: tint.withValues(alpha: 0.16),
          ),
          onPressed: act,
        ),
      ],
    );
  } else if (action != null) {
    content = Row(
      children: [
        Expanded(child: content),
        TextButton(
          onPressed: act,
          style: TextButton.styleFrom(foregroundColor: tint),
          child: Text(
            action,
            style: AppFonts.ui(
              size: AppFontSize.bodyLg,
              weight: FontWeight.w700,
              color: tint,
            ),
          ),
        ),
      ],
    );
  } else {
    content = Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: content,
    );
  }
  showTopNotice(
    _overlayOf(context),
    content: content,
    tint: tint,
    ground: ground,
    duration: Duration(seconds: action == null ? 3 : 5),
    replace: replace,
    news: news,
    about: about,
  );
}

/// The app's own. From a notice's button all there is may be the navigator
/// itself (its page is gone), and its overlay is under it, not over it.
OverlayState _overlayOf(BuildContext context) {
  if (context case StatefulElement(state: NavigatorState(:final overlay?))) {
    return overlay;
  }
  return Overlay.of(context, rootOverlay: true);
}

/// What tells of something that went wrong: a soft pink, never alarm red.
const kTroubleInk = Color(0xFFFF8A9A);

/// The void fading in behind a floating header, so the title never sits on
/// top of what scrolls under it. Goes in the screen's Stack, before the header.
class TopScrim extends StatelessWidget {
  const TopScrim({
    super.key,
    this.extra = 64,
    this.color = AppColors.vacio,
    this.firm = false,
  });

  /// How far below the status bar it reaches.
  final double extra;

  /// The background it fades from (Sunny's dusk in Sunny).
  final Color color;

  /// Under a [ScreenTopBar]: it holds down to the name's foot before it
  /// lets go, so words going by don't show through it.
  final bool firm;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final extra = firm ? 72.0 : this.extra;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: top + extra,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.94),
                color.withValues(alpha: firm ? 0.9 : 0.7),
                color.withValues(alpha: 0),
              ],
              stops: [0, firm ? (top + 44) / (top + extra) : 0.6, 1],
            ),
          ),
        ),
      ),
    );
  }
}
