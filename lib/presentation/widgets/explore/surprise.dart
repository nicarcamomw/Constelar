import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_visuals.dart' show SunButton;
import '../glass/glass_controls.dart';
import '../net_image.dart';
import '../pressable.dart';

/// "Sorpréndeme", under Explorar's name: a line of light with a shooting
/// star, and what it brings.
class SurpriseDoor extends StatelessWidget {
  const SurpriseDoor({super.key, required this.detail, required this.onTap});

  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    final accent = palette.accent;
    final title = context.l.surpriseTitle;
    return Semantics(
      button: true,
      label: '$title. $detail',
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.card,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
            gradient: LinearGradient(
              colors: [
                accent.withValues(alpha: 0.20),
                palette.secondary.withValues(alpha: 0.07),
              ],
            ),
          ),
          child: Row(
            children: [
              CustomPaint(
                size: const Size(30, 26),
                painter: _Glyph(accent, palette.secondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.ui(weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// A four-pointed star, the light it leaves behind it as it falls.
class _Glyph extends CustomPainter {
  const _Glyph(this.light, this.tail);
  final Color light, tail;

  @override
  void paint(Canvas canvas, Size size) {
    final head = Offset(size.width * 0.3, size.height * 0.68);
    for (final (from, wide) in [
      (Offset(size.width, 0), 2.2),
      (Offset(size.width * 0.72, 1), 1.4),
      (Offset(size.width, size.height * 0.34), 1.4),
    ]) {
      final r = Rect.fromPoints(head, from);
      canvas.drawLine(
        Offset.lerp(head, from, 0.24)!,
        from,
        Paint()
          ..strokeWidth = wide
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [light, tail.withValues(alpha: 0)],
          ).createShader(r),
      );
    }
    canvas.drawPath(_spark(head, 8.4), Paint()..color = light);
  }

  @override
  bool shouldRepaint(_Glyph old) => old.light != light || old.tail != tail;
}

/// A star of four points, [r] to each.
Path _spark(Offset c, double r) {
  final p = Path()..moveTo(c.dx, c.dy - r);
  for (var i = 1; i <= 4; i++) {
    final a = -math.pi / 2 + i * math.pi / 2;
    p.quadraticBezierTo(
      c.dx,
      c.dy,
      c.dx + math.cos(a) * r,
      c.dy + math.sin(a) * r,
    );
  }
  return p..close();
}

/// What the star brought, ready to be shown.
class SurpriseFind {
  const SurpriseFind({
    required this.title,
    required this.reason,
    required this.meta,
    required this.cover,
    required this.open,
    required this.keep,
    required this.kept,
    required this.aside,
    this.coverUrl,
    this.art,
    this.summary,
  });

  final String title;

  /// Why this one.
  final String reason;
  final List<Widget> meta;

  /// Its poster or cover, this wide.
  final Widget Function(double width) cover;

  /// Its picture, to have it before it's shown.
  final String? coverUrl;

  /// Its wide picture, faint behind it all.
  final String? art;
  final String? summary;
  final void Function(BuildContext) open;

  /// Into the library, waiting its turn; and whether it's there.
  final void Function(BuildContext) keep;
  final bool Function(WidgetRef) kept;

  /// It doesn't interest them: never again.
  final void Function(BuildContext) aside;
}

/// A star falls across the sky and, where it lands, a title: [next] says
/// which (none: nothing new was found).
Future<void> showSurprise(
  BuildContext context, {
  required Future<SurpriseFind?> Function() next,
  required String again,
  required String keep,
  required IconData keepIcon,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  PageRouteBuilder(
    opaque: false,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    pageBuilder: (_, _, _) => SurpriseScreen(
      next: next,
      again: again,
      keep: keep,
      keepIcon: keepIcon,
    ),
    transitionsBuilder: (_, t, _, child) =>
        FadeTransition(opacity: t, child: child),
  ),
);

class SurpriseScreen extends StatefulWidget {
  const SurpriseScreen({
    super.key,
    required this.next,
    required this.again,
    required this.keep,
    required this.keepIcon,
  });

  final Future<SurpriseFind?> Function() next;
  final String again, keep;
  final IconData keepIcon;

  @override
  State<SurpriseScreen> createState() => _SurpriseScreenState();
}

enum _Sky { falling, found, nothing, failed }

class _SurpriseScreenState extends State<SurpriseScreen>
    with TickerProviderStateMixin {
  /// The star's way down.
  late final _star = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  /// Landed and what it brings not here yet: it breathes meanwhile.
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  /// The light it bursts into, and what was in it.
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _card = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    reverseDuration: AppMotion.fast,
  );
  late final _sky = Listenable.merge([_star, _breath, _burst, _card]);
  late final _seen = CurvedAnimation(
    parent: _card,
    curve: const Interval(0, 0.5, curve: Curves.easeOut),
  );
  late final _grown = CurvedAnimation(
    parent: _card,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeIn,
  );
  late final _size = Tween(begin: 0.88, end: 1.0).animate(_grown);

  var _now = _Sky.falling;
  SurpriseFind? _find;

  /// The picture's wait: past it, it's shown and the picture fades in.
  static const _patience = Duration(milliseconds: 1200);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_began) return;
    _began = true;
    unawaited(_fall());
  }

  var _began = false;
  var _busy = false;

  Future<void> _fall() async {
    if (_busy) return;
    _busy = true;
    final still = MediaQuery.disableAnimationsOf(context);
    final asked = _ask();
    try {
      if (_card.value > 0) await _card.reverse().orCancel;
      if (!mounted) return;
      setState(() => _now = _Sky.falling);
      _burst.value = 0;
      if (still) {
        // No fall: the star, already there.
        _star.value = 1;
      } else {
        await _star.forward(from: 0).orCancel;
        if (!mounted) return;
        _let(_breath.repeat(reverse: true));
      }
      final (now, find) = await asked;
      if (!mounted) return;
      setState(() {
        _now = now;
        _find = find;
      });
      _breath
        ..stop()
        ..value = 0;
      if (still) {
        _card.value = 1;
      } else {
        if (now == _Sky.found) {
          unawaited(HapticFeedback.mediumImpact());
          _let(_burst.forward(from: 0));
        }
        _let(_card.forward(from: 0));
      }
    } on TickerCanceled {
      // Closed on the way.
    } finally {
      _busy = false;
    }
  }

  /// Left to run: closed halfway, nobody hears of it.
  static void _let(TickerFuture run) => run.orCancel.ignore();

  Future<(_Sky, SurpriseFind?)> _ask() async {
    try {
      final find = await widget.next();
      if (find == null) return (_Sky.nothing, null);
      if (find.coverUrl case final url? when mounted) {
        await precacheImage(
          NetImage.providerFor(url, null),
          context,
          onError: (_, _) {},
        ).timeout(_patience, onTimeout: () {});
      }
      return (_Sky.found, find);
    } on Object {
      return (_Sky.failed, null);
    }
  }

  @override
  void dispose() {
    _star.dispose();
    _seen.dispose();
    _grown.dispose();
    _breath.dispose();
    _burst.dispose();
    _card.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    final padding = MediaQuery.paddingOf(context);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Anywhere but on what came: closed.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.3),
                  radius: 1.1,
                  colors: [
                    Color.lerp(palette.raised, palette.background, 0.35)!,
                    palette.background,
                  ],
                ),
              ),
            ),
          ),
          if (_find?.art case final art? when _now == _Sky.found)
            _Behind(art, _card),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _Falling(this, palette)),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xxl * 2,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: _now == _Sky.falling
                      ? const SizedBox(height: 1)
                      : FadeTransition(
                          opacity: _seen,
                          child: ScaleTransition(
                            scale: _size,
                            child: switch (_find) {
                              final find? => _Found(
                                find: find,
                                again: widget.again,
                                keep: widget.keep,
                                keepIcon: widget.keepIcon,
                                onAgain: _fall,
                              ),
                              null => _Missed(
                                failed: _now == _Sky.failed,
                                onAgain: _fall,
                              ),
                            },
                          ),
                        ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: padding.top + AppSpacing.md,
            end: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.close_rounded,
              tooltip: context.l.close,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Its wide picture, faint, going into the dark under it.
class _Behind extends StatelessWidget {
  const _Behind(this.art, this.t);
  final String art;
  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: size.height * 0.55,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: t,
          // Into whatever is behind it, with no edge where it ends.
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.transparent],
              stops: [0.25, 1],
            ).createShader(r),
            child: NetImage(
              url: art,
              opacity: 0.4,
              decodeWidth: (size.width * MediaQuery.devicePixelRatioOf(context))
                  .round(),
            ),
          ),
        ),
      ),
    );
  }
}

class _Found extends ConsumerWidget {
  const _Found({
    required this.find,
    required this.again,
    required this.keep,
    required this.keepIcon,
    required this.onAgain,
  });

  final SurpriseFind find;
  final String again, keep;
  final IconData keepIcon;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    final kept = find.kept(ref);
    // A short screen (or a phone on its side): a smaller cover.
    final wide = (MediaQuery.sizeOf(context).height * 0.23).clamp(110.0, 190.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        find.cover(wide),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 14, color: accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                find.reason,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(
            find.title,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
        ),
        if (find.meta.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            runSpacing: 2,
            children: find.meta,
          ),
        ],
        if (find.summary case final summary? when summary.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            summary,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: SunButton(
            label: l.movieOpen,
            icon: Icons.arrow_forward_rounded,
            color: accent,
            onPressed: () => find.open(context),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: SunButton(
                label: keep,
                icon: kept ? Icons.check_rounded : keepIcon,
                color: accent,
                filled: false,
                onPressed: kept ? null : () => find.keep(context),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: SunButton(
                label: again,
                icon: Icons.refresh_rounded,
                color: accent,
                filled: false,
                onPressed: onAgain,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        // Its room stays when it's kept: nothing moves under the finger.
        Visibility(
          visible: !kept,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Semantics(
            button: true,
            child: Pressable(
              radius: AppRadius.pill,
              onTap: () {
                find.aside(context);
                onAgain();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Text(
                  l.asideAction,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Nothing came: nothing new, or no signal.
class _Missed extends StatelessWidget {
  const _Missed({required this.failed, required this.onAgain});
  final bool failed;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          failed ? Icons.cloud_off_rounded : Icons.nights_stay_rounded,
          size: 40,
          color: accent,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          failed ? l.surpriseFailed : l.surpriseNothing,
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.bodyLg, height: 1.5),
        ),
        const SizedBox(height: AppSpacing.xl),
        SunButton(
          label: l.retry,
          icon: Icons.refresh_rounded,
          color: accent,
          onPressed: onAgain,
        ),
      ],
    );
  }
}

/// The sky it falls through: a few still stars, the one that falls with its
/// trail, and the light it bursts into. One painter, its own layer.
class _Falling extends CustomPainter {
  _Falling(this.s, this.palette) : super(repaint: s._sky);
  final _SurpriseScreenState s;
  final AmbientPalette palette;

  static final _luck = math.Random(7);
  static final _stars = [
    for (var i = 0; i < 70; i++)
      (
        at: Offset(_luck.nextDouble(), _luck.nextDouble()),
        size: 0.5 + _luck.nextDouble() * 1.1,
        light: 0.15 + _luck.nextDouble() * 0.45,
      ),
  ];

  static const _trail = 26;

  /// Where on its way it is at [t]: in from the corner, along a curve.
  static Offset _way(Size size, double t) {
    final from = Offset(size.width * 1.12, -size.height * 0.06);
    final by = Offset(size.width * 0.62, size.height * 0.06);
    final to = _land(size);
    final u = 1 - t;
    return from * (u * u) + by * (2 * u * t) + to * (t * t);
  }

  static Offset _land(Size size) => Offset(size.width / 2, size.height * 0.34);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (final st in _stars) {
      p.color = AppColors.luna.withValues(alpha: st.light);
      canvas.drawCircle(
        Offset(st.at.dx * size.width, st.at.dy * size.height),
        st.size,
        p,
      );
    }
    final fall = s._star.value;
    // Gone into its light as what it brought comes out of it.
    final left = 1 - (s._card.value * 3).clamp(0.0, 1.0);
    if (fall > 0 && left > 0) _fall(canvas, size, fall, left);
    final burst = s._burst.value;
    if (burst > 0 && burst < 1) _open(canvas, _land(size), burst);
  }

  void _fall(Canvas canvas, Size size, double v, double left) {
    final t = Curves.easeInOutSine.transform(v);
    // Its trail catches up with it as it lands.
    final long = 0.34 * (1 - Curves.easeIn.transform(v));
    final line = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < _trail; i++) {
      final a = i / _trail, b = (i + 1) / _trail;
      final from = t - long * a, to = t - long * b;
      if (to < 0) break;
      final k = 1 - a;
      line
        ..strokeWidth = 0.6 + 4.4 * k * k
        ..color = Color.lerp(
          palette.secondary,
          palette.accent,
          k,
        )!.withValues(alpha: 0.85 * k * k);
      canvas.drawLine(_way(size, from), _way(size, to), line);
    }
    final at = _way(size, t);
    final breath = Curves.easeInOut.transform(s._breath.value);
    final r = 9 + 5 * breath;
    canvas
      ..drawCircle(
        at,
        r * 3.4,
        Paint()
          ..shader = RadialGradient(
            colors: [
              palette.accent.withValues(alpha: 0.5 * left),
              palette.accent.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: r * 3.4)),
      )
      ..drawPath(
        _spark(at, r * 1.5),
        Paint()..color = AppColors.luna.withValues(alpha: left),
      );
  }

  void _open(Canvas canvas, Offset at, double v) {
    final t = Curves.easeOutCubic.transform(v), gone = 1 - v;
    final r = 40 + 210 * t;
    canvas
      ..drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              palette.accent.withValues(alpha: 0.42 * gone),
              palette.accent.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: r)),
      )
      ..drawCircle(
        at,
        r * 0.86,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6 + 2 * gone
          ..color = palette.accent.withValues(alpha: 0.55 * gone * gone),
      );
    final spark = Paint();
    for (var i = 0; i < 14; i++) {
      final a = i * math.pi * 2 / 14 + (i.isEven ? 0 : 0.16);
      final d = (i.isEven ? 1.0 : 0.7) * r;
      spark.color = Color.lerp(
        palette.accent,
        i % 3 == 0 ? palette.secondary : AppColors.luna,
        0.5,
      )!.withValues(alpha: gone);
      canvas.drawPath(
        _spark(at + Offset(math.cos(a), math.sin(a)) * d, 1 + 6 * gone),
        spark,
      );
    }
  }

  @override
  bool shouldRepaint(_Falling old) => old.s != s || old.palette != palette;
}
