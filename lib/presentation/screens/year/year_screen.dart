import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/stats/year_review.dart';
import '../../../domain/sunny/movie.dart';
import '../../../l10n/l10n.dart';
import '../../state/year_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/share_image.dart';
import '../sunny/movies/movie_visuals.dart';
import 'year_paint.dart';
import 'year_summary_card.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/settled_fade.dart';

/// What each page of the year tells.
enum _Chapter {
  intro,
  tsukiStars,
  tsukiHours,
  tsukiBest,
  sunnySeen,
  sunnyTime,
  sunnyBest,
  streak,
  gathered,
  sky,
}

extension on _Chapter {
  YearTint get tint => switch (this) {
    _Chapter.intro => YearTint.intro,
    _Chapter.tsukiStars ||
    _Chapter.tsukiHours ||
    _Chapter.tsukiBest => YearTint.tsuki,
    _Chapter.sunnySeen ||
    _Chapter.sunnyTime ||
    _Chapter.sunnyBest => YearTint.sunny,
    _Chapter.streak || _Chapter.gathered || _Chapter.sky => YearTint.both,
  };
}

/// The chapters [r] has something to tell in: an empty one is left out.
List<_Chapter> _chaptersOf(YearReview r) => [
  _Chapter.intro,
  if (r.stars.isNotEmpty) _Chapter.tsukiStars,
  if (r.hours >= 1) _Chapter.tsukiHours,
  if (r.bestWorld != null) _Chapter.tsukiBest,
  if (r.seen.isNotEmpty) _Chapter.sunnySeen,
  if (r.minutes >= 60) _Chapter.sunnyTime,
  if (r.bestWork != null || r.director != null) _Chapter.sunnyBest,
  if (r.activeDays.isNotEmpty) _Chapter.streak,
  if (r.seron > 0 || r.solen > 0) _Chapter.gathered,
  _Chapter.sky,
];

/// Tu año en Constelar: the year told in pages that slide, its sky flowing
/// from Tsuki's blue into Sunny's gold as they go, and at the end the
/// year's own constellation (every world finished and everything watched,
/// on its day), to keep or share.
///
/// A tap on the right goes on, on the left back; or a swipe. Each page
/// plays its entrance the first time it's reached, and then rests: nothing
/// moves on a page that's been read, and the sky behind is painted again
/// only while the pages move.
class YearScreen extends ConsumerStatefulWidget {
  const YearScreen({super.key});

  @override
  ConsumerState<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends ConsumerState<YearScreen> {
  final _pages = PageController();
  var _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int by, int count) {
    final to = (_at + by).clamp(0, count - 1);
    if (to == _at) return;
    HapticFeedback.selectionClick();
    _pages.animateToPage(
      to,
      duration: MediaQuery.disableAnimationsOf(context)
          ? const Duration(milliseconds: 1)
          : const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final review = ref.watch(yearReviewProvider);
    final chapters = review == null || review.isEmpty
        ? const [_Chapter.intro]
        : _chaptersOf(review);
    final tints = [for (final c in chapters) c.tint];
    final pad = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.vacio,
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: YearBackdrop(_pages, tints)),
            ),
            // A tap on the right goes on, on the left back; what a page
            // holds that answers a tap (sharing) takes it first.
            GestureDetector(
              // A screen reader turns the pages themselves.
              excludeFromSemantics: true,
              behavior: HitTestBehavior.translucent,
              onTapUp: (d) {
                final w = MediaQuery.sizeOf(context).width;
                _go(d.localPosition.dx < w * 0.3 ? -1 : 1, chapters.length);
              },
              child: PageView.builder(
                controller: _pages,
                itemCount: chapters.length,
                onPageChanged: (i) => setState(() => _at = i),
                itemBuilder: (context, i) => RepaintBoundary(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      pad.top + 56,
                      AppSpacing.xl,
                      pad.bottom + AppSpacing.xl,
                    ),
                    child: _ChapterView(
                      key: ValueKey(chapters[i]),
                      chapter: chapters[i],
                      review: review,
                      active: i == _at,
                    ),
                  ),
                ),
              ),
            ),
            // How far along, and the way out.
            Positioned(
              top: pad.top + AppSpacing.md,
              left: AppSpacing.lg,
              right: AppSpacing.sm,
              child: Row(
                children: [
                  Expanded(
                    child: RepaintBoundary(
                      child: SizedBox(
                        height: 3,
                        child: CustomPaint(
                          painter: YearProgress(_pages, chapters.length),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One page: plays its entrance the first time it's [active], then rests.
class _ChapterView extends StatefulWidget {
  const _ChapterView({
    super.key,
    required this.chapter,
    required this.review,
    required this.active,
  });

  final _Chapter chapter;
  final YearReview? review;
  final bool active;

  @override
  State<_ChapterView> createState() => _ChapterViewState();
}

class _ChapterViewState extends State<_ChapterView>
    with SingleTickerProviderStateMixin {
  late final _in = AnimationController(
    vsync: this,
    duration: switch (widget.chapter) {
      _Chapter.sky => const Duration(milliseconds: 3200),
      _Chapter.streak => const Duration(milliseconds: 2600),
      _ => const Duration(milliseconds: 1500),
    },
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _play();
  }

  @override
  void didUpdateWidget(_ChapterView old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _play();
  }

  void _play() {
    if (_in.value > 0) return;
    // After the page has settled: its first frame isn't the one it moved in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _in.value = 1;
      } else {
        _in.forward();
      }
    });
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.review;
    if (r == null || r.isEmpty) return _Intro(_in, review: r);
    return switch (widget.chapter) {
      _Chapter.intro => _Intro(_in, review: r),
      _Chapter.tsukiStars => _TsukiStars(_in, r),
      _Chapter.tsukiHours => _TsukiHours(_in, r),
      _Chapter.tsukiBest => _TsukiBest(_in, r.bestWorld!),
      _Chapter.sunnySeen => _SunnySeen(_in, r),
      _Chapter.sunnyTime => _SunnyTime(_in, r),
      _Chapter.sunnyBest => _SunnyBest(_in, r),
      _Chapter.streak => _Streak(_in, r),
      _Chapter.gathered => _Gathered(_in, r),
      _Chapter.sky => _Sky(_in, r),
    };
  }
}

// ── What every page is made of ──

/// [child] coming in between [from] and [to] of [t]: rising a little out
/// of nothing. Moved and faded by its layer, never built again.
class _Reveal extends StatelessWidget {
  const _Reveal(this.t, this.from, this.to, {required this.child});

  final Animation<double> t;
  final double from, to;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final a = t.drive(
      CurveTween(curve: Interval(from, to, curve: Curves.easeOutCubic)),
    );
    return SettledFade(
      opacity: a,
      child: SlideTransition(
        position: a.drive(
          Tween(begin: const Offset(0, 0.35), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}

/// A number counting up to [value] between [from] and [to] of [t]: only
/// its text is built again, frame by frame.
class _CountUp extends StatelessWidget {
  const _CountUp(
    this.t, {
    required this.value,
    required this.style,
    this.from = 0.05,
    this.to = 0.6,
  });

  final Animation<double> t;
  final num value;
  final TextStyle style;
  final double from, to;

  @override
  Widget build(BuildContext context) {
    final a = t.drive(
      CurveTween(curve: Interval(from, to, curve: Curves.easeOutExpo)),
    );
    final format = NumberFormat.decimalPattern(Intl.getCurrentLocale());
    return AnimatedBuilder(
      animation: a,
      builder: (context, _) => Text(
        format.format((value * a.value).round()),
        style: style,
        maxLines: 1,
      ),
    );
  }
}

TextStyle _huge(Color color, {double size = 112}) => AppFonts.display(
  size: size,
  weight: FontWeight.w700,
  color: color,
  shadows: [Shadow(color: color.withValues(alpha: 0.55), blurRadius: 36)],
);

TextStyle get _lead => AppFonts.ui(
  size: AppFontSize.headline,
  weight: FontWeight.w600,
  height: 1.25,
);

TextStyle get _quiet => AppFonts.ui(
  size: AppFontSize.bodyLg,
  color: AppColors.lunaDim,
  height: 1.4,
);

/// The page's kicker: which world it tells of.
class _Kicker extends StatelessWidget {
  const _Kicker(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 18,
        height: 2,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(1),
          boxShadow: [BoxShadow(color: color, blurRadius: 8)],
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Text(text.toUpperCase(), style: AppFonts.label(color: color)),
      ),
    ],
  );
}

/// A page laid out from its top: what it says, then what it shows.
class _Page extends StatelessWidget {
  const _Page({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _Fits(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
  );
}

/// [child] as wide as the page, and made smaller where it doesn't fit its
/// height: a phone on its side, or large letters.
class _Fits extends StatelessWidget {
  const _Fits({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: box.maxWidth, child: child),
      ),
    ),
  );
}

// ── The pages ──

class _Intro extends StatelessWidget {
  const _Intro(this.t, {required this.review});
  final Animation<double> t;
  final YearReview? review;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final year = review?.year ?? YearReview.yearAt(DateTime.now());
    // Still coming: neither "empty" nor "swipe" yet.
    final loading = review == null;
    final empty = !loading && review!.isEmpty;
    final now = DateTime.now();
    final inProgress = now.year == year && now.month < 12;
    // The year's digits arrive one by one, from wide apart to close.
    final digits = '$year'.split('');
    return _Fits(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Reveal(
            t,
            0,
            0.35,
            child: Text(
              l.yearTitle.toUpperCase(),
              style: AppFonts.label(color: AppColors.lunaDim),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: ShaderMask(
              shaderCallback: (b) => const LinearGradient(
                colors: [AppColors.seron, AppColors.astral, SunnyColors.sol],
              ).createShader(b),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < digits.length; i++)
                    AnimatedBuilder(
                      animation: t,
                      builder: (context, child) {
                        final a = Interval(
                          0.08 + i * 0.07,
                          0.55 + i * 0.07,
                          curve: Curves.easeOutCubic,
                        ).transform(t.value);
                        final spread = (1 - a) * (i - 1.5) * 26;
                        return Opacity(
                          opacity: a,
                          child: Transform.translate(
                            offset: Offset(spread, (1 - a) * 18),
                            // Drawn once, then only moved and faded.
                            child: RepaintBoundary(child: child),
                          ),
                        );
                      },
                      child: Text(
                        digits[i],
                        style: AppFonts.display(
                          size: 104,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (inProgress) ...[
            const SizedBox(height: AppSpacing.xs),
            _Reveal(
              t,
              0.4,
              0.75,
              child: Text(l.yearSoFar(year), style: _quiet),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          _Reveal(
            t,
            0.55,
            0.95,
            child: loading
                ? const SizedBox(height: 22)
                : empty
                ? Text(l.yearEmpty, style: _quiet, textAlign: TextAlign.center)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: Text(l.yearSwipe, style: _quiet)),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.lunaDim,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TsukiStars extends StatelessWidget {
  const _TsukiStars(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    // The last ones, fanned out like a hand of cards.
    final shown = r.stars.reversed.take(5).toList().reversed.toList();
    return _Page(
      children: [
        _Reveal(t, 0, 0.3, child: const _Kicker('Tsuki', AppColors.seron)),
        const SizedBox(height: AppSpacing.md),
        _CountUp(t, value: r.stars.length, style: _huge(AppColors.seron)),
        _Reveal(
          t,
          0.15,
          0.5,
          child: Text(l.yearTsukiStars(r.stars.length), style: _lead),
        ),
        const SizedBox(height: AppSpacing.xxl),
        SizedBox(
          height: 170,
          width: double.infinity,
          child: _Fan(
            t: t,
            children: [
              for (final g in shown)
                GameCover(game: g, width: 96, dimAbandoned: false),
            ],
          ),
        ),
      ],
    );
  }
}

/// Covers or posters fanned out from the middle, each dealt in turn.
class _Fan extends StatelessWidget {
  const _Fan({required this.t, required this.children});
  final Animation<double> t;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final n = children.length;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < n; i++)
            Builder(
              builder: (context) {
                final mid = (n - 1) / 2;
                final off = i - mid;
                // Room for the outer ones to lean out without leaving the page.
                final step = math.min(
                  52.0,
                  (box.maxWidth - 170) / math.max(1, n - 1),
                );
                final a = t.drive(
                  CurveTween(
                    curve: Interval(
                      0.3 + i * 0.08,
                      0.75 + i * 0.05,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                );
                return AnimatedBuilder(
                  animation: a,
                  builder: (context, child) => Opacity(
                    opacity: a.value.clamp(0.0, 1.0),
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.translationValues(
                        off * step * a.value,
                        (1 - a.value) * 60 + off.abs() * off.abs() * 3,
                        0,
                      )..rotateZ(off * 0.09 * a.value),
                      child: child,
                    ),
                  ),
                  child: RepaintBoundary(child: children[i]),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text, this.color);
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            text,
            style: AppFonts.ui(weight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

class _TsukiHours extends StatelessWidget {
  const _TsukiHours(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return _Page(
      children: [
        _Reveal(t, 0, 0.3, child: const _Kicker('Tsuki', AppColors.seron)),
        const SizedBox(height: AppSpacing.md),
        _CountUp(t, value: r.hours.round(), style: _huge(AppColors.seron)),
        _Reveal(t, 0.15, 0.5, child: Text(l.yearTsukiHours, style: _lead)),
        const SizedBox(height: AppSpacing.xxl),
        if (r.genre != null)
          _Reveal(
            t,
            0.4,
            0.75,
            child: _Chip(
              Icons.auto_awesome_rounded,
              l.yearGenre(l.genre(r.genre!)),
              AppColors.seron,
            ),
          ),
        if (r.platform != null) ...[
          const SizedBox(height: AppSpacing.md),
          _Reveal(
            t,
            0.5,
            0.85,
            child: _Chip(
              Icons.sports_esports_rounded,
              l.yearPlatform(r.platform!),
              AppColors.astral,
            ),
          ),
        ],
      ],
    );
  }
}

/// The best of the year, alone and lit: its picture, its name, its stars.
class _Best extends StatelessWidget {
  const _Best({
    required this.t,
    required this.kicker,
    required this.color,
    required this.title,
    required this.picture,
    required this.rating,
    this.above,
  });

  final Animation<double> t;
  final Widget kicker;
  final Color color;
  final String title;
  final Widget picture;
  final double? rating;
  final Widget? above;

  @override
  Widget build(BuildContext context) => _Fits(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _Reveal(t, 0, 0.3, child: kicker),
        ),
        if (above != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerLeft,
            child: _Reveal(t, 0.05, 0.4, child: above!),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        AnimatedBuilder(
          animation: t,
          builder: (context, child) {
            final a = const Interval(
              0.15,
              0.7,
              curve: Curves.easeOutBack,
            ).transform(t.value);
            return Opacity(
              opacity: a.clamp(0.0, 1.0),
              // Drawn once (shadow and all), then only scaled and faded.
              child: Transform.scale(
                scale: 0.8 + 0.2 * a,
                child: RepaintBoundary(child: child),
              ),
            );
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 60,
                  spreadRadius: -6,
                ),
              ],
            ),
            child: RepaintBoundary(child: picture),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _Reveal(
          t,
          0.45,
          0.8,
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
        ),
        if (rating != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _Reveal(t, 0.55, 0.9, child: RatingStars(rating: rating, size: 20)),
        ],
      ],
    ),
  );
}

class _TsukiBest extends StatelessWidget {
  const _TsukiBest(this.t, this.game);
  final Animation<double> t;
  final Game game;

  @override
  Widget build(BuildContext context) => _Best(
    t: t,
    kicker: _Kicker(context.l.yearBestWorld, AppColors.seron),
    color: AppColors.seron,
    title: game.title,
    rating: game.rating,
    picture: GameCover(game: game, width: 168, dimAbandoned: false, glow: true),
  );
}

class _SunnySeen extends StatelessWidget {
  const _SunnySeen(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final movies = r.moviesSeen > 0;
    final shown = r.seen.reversed.take(5).toList().reversed.toList();
    return _Page(
      children: [
        _Reveal(t, 0, 0.3, child: const _Kicker('Sunny', SunnyColors.sol)),
        const SizedBox(height: AppSpacing.md),
        _CountUp(
          t,
          value: movies ? r.moviesSeen : r.seriesFinished,
          style: _huge(SunnyColors.sol),
        ),
        _Reveal(
          t,
          0.15,
          0.5,
          child: Text(
            movies
                ? l.yearSunnySeen(r.moviesSeen)
                : l.yearSeriesOnly(r.seriesFinished),
            style: _lead,
          ),
        ),
        if (movies && r.seriesFinished > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          _Reveal(
            t,
            0.25,
            0.6,
            child: Text(l.yearSeriesFinished(r.seriesFinished), style: _quiet),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        SizedBox(
          height: 170,
          width: double.infinity,
          child: _Fan(
            t: t,
            children: [
              for (final m in shown)
                MoviePoster(url: m.posterUrl, title: m.title, width: 100),
            ],
          ),
        ),
      ],
    );
  }
}

class _SunnyTime extends StatelessWidget {
  const _SunnyTime(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final hours = r.minutes / 60;
    final days = (hours / 24).floor();
    final peak = r.peakMonth;
    final locale = Intl.getCurrentLocale();
    return _Page(
      children: [
        _Reveal(t, 0, 0.3, child: const _Kicker('Sunny', SunnyColors.sol)),
        const SizedBox(height: AppSpacing.md),
        _CountUp(t, value: hours.round(), style: _huge(SunnyColors.sol)),
        _Reveal(t, 0.15, 0.5, child: Text(l.yearScreenTime, style: _lead)),
        if (days >= 1) ...[
          const SizedBox(height: AppSpacing.xs),
          _Reveal(
            t,
            0.25,
            0.6,
            child: Text(l.yearScreenDays(days), style: _quiet),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        SizedBox(
          height: 130,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: MonthBars(
                t: t.drive(CurveTween(curve: const Interval(0.3, 1))),
                values: r.byMonth,
                color: SunnyColors.sol,
                locale: locale,
              ),
            ),
          ),
        ),
        if (peak != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _Reveal(
            t,
            0.7,
            1,
            child: _Chip(
              Icons.local_fire_department_rounded,
              l.yearPeakMonth(
                DateFormat.MMMM(locale).format(DateTime(r.year, peak + 1)),
              ),
              SunnyColors.sol,
            ),
          ),
        ],
      ],
    );
  }
}

class _SunnyBest extends StatelessWidget {
  const _SunnyBest(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final best = r.bestWork;
    final director = r.director;
    final line = director == null
        ? null
        : _Chip(
            Icons.movie_creation_outlined,
            l.yearDirector(director, r.directorWorks),
            SunnyColors.sol,
          );
    if (best == null) {
      return _Page(
        children: [
          _Reveal(t, 0, 0.3, child: const _Kicker('Sunny', SunnyColors.sol)),
          const SizedBox(height: AppSpacing.lg),
          _Reveal(t, 0.1, 0.5, child: line!),
        ],
      );
    }
    return _Best(
      t: t,
      kicker: _Kicker(l.yearBestWork, SunnyColors.sol),
      above: line,
      color: SunnyColors.sol,
      title: best.title,
      rating: best.rating,
      picture: _Poster(best),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster(this.m);
  final Movie m;

  @override
  Widget build(BuildContext context) =>
      MoviePoster(url: m.posterUrl, title: m.title, width: 168);
}

class _Streak extends StatelessWidget {
  const _Streak(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return LayoutBuilder(
      builder: (context, box) {
        final ring = math.min(box.maxWidth, box.maxHeight * 0.5);
        return _Fits(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: _Reveal(
                  t,
                  0,
                  0.2,
                  child: const _Kicker('Tsuki · Sunny', AppColors.astral),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox.square(
                dimension: ring,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: _RingPaint(t: t, r: r),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _CountUp(
                          t,
                          value: r.longestStreak,
                          from: 0.2,
                          to: 0.8,
                          style: _huge(AppColors.astral, size: 76),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _Reveal(
                t,
                0.5,
                0.8,
                child: Text(
                  l.yearStreak,
                  style: _lead,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _Reveal(
                t,
                0.6,
                0.9,
                child: Text(
                  l.yearActiveDays(r.activeDays.length),
                  style: _quiet,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Keeps one [YearRing] for the page: its pictures are made once.
class _RingPaint extends StatefulWidget {
  const _RingPaint({required this.t, required this.r});
  final Animation<double> t;
  final YearReview r;

  @override
  State<_RingPaint> createState() => _RingPaintState();
}

class _RingPaintState extends State<_RingPaint> {
  late final _painter = YearRing(
    t: widget.t.drive(CurveTween(curve: const Interval(0.05, 0.9))),
    active: widget.r.activeDays,
    length: widget.r.length,
    color: AppColors.astral,
  );

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _painter);
}

class _Gathered extends StatelessWidget {
  const _Gathered(this.t, this.r);
  final Animation<double> t;
  final YearReview r;

  @override
  Widget build(BuildContext context) => _Page(
    children: [
      _Reveal(
        t,
        0,
        0.3,
        child: _Kicker(context.l.yearGathered, AppColors.astral),
      ),
      const SizedBox(height: AppSpacing.xl),
      if (r.seron > 0) ...[
        _CountUp(t, value: r.seron, style: _huge(AppColors.seron, size: 64)),
        _Reveal(t, 0.2, 0.55, child: Text('Seron', style: _lead)),
        const SizedBox(height: AppSpacing.xl),
      ],
      if (r.solen > 0) ...[
        _CountUp(
          t,
          value: r.solen,
          from: 0.25,
          to: 0.85,
          style: _huge(SunnyColors.sol, size: 64),
        ),
        _Reveal(t, 0.45, 0.8, child: Text('Solen', style: _lead)),
      ],
    ],
  );
}

/// The last page: the year's sky, as a card to keep or share.
class _Sky extends StatefulWidget {
  const _Sky(this.t, this.r);
  final AnimationController t;
  final YearReview r;

  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> {
  final _card = GlobalKey();
  var _sharing = false;

  /// The year's summary instead of its sky.
  var _summary = false;

  late YearSky _painter = _skyOf(widget.r);

  YearSky _skyOf(YearReview r) => YearSky(
    t: widget.t.drive(CurveTween(curve: const Interval(0.1, 1))),
    stars: r.sky,
    length: r.length,
    locale: Intl.getCurrentLocale(),
  );

  @override
  void didUpdateWidget(_Sky old) {
    super.didUpdateWidget(old);
    // Something seen or finished while here: the sky shows it.
    if (old.r.sky.length != widget.r.sky.length ||
        old.r.year != widget.r.year) {
      _painter = _skyOf(widget.r);
    }
  }

  Future<void> _share() async {
    if (_sharing) return;
    final l = context.l;
    setState(() => _sharing = true);
    HapticFeedback.mediumImpact();
    // The whole sky, drawn: what's shared is the year finished.
    widget.t.value = 1;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      await shareAsImage(
        context,
        _card,
        name: _summary ? '${widget.r.year}-resumen' : '${widget.r.year}',
        text: l.yearShareText(widget.r.year),
      );
    }
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final r = widget.r;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 9 / 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                // Square inside: a story has its own corners.
                child: RepaintBoundary(
                  key: _card,
                  // Its letters follow the card, not the phone's text size.
                  child: MediaQuery.withNoTextScaling(
                    child: _summary
                        ? YearSummaryCard(r: r)
                        : _SkyCard(r: r, t: widget.t, painter: _painter),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (YearSummaryCard.tells(r)) ...[
          _Reveal(
            widget.t,
            0.6,
            0.9,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final (summary, label, icon) in [
                  (false, l.yearCardSky, Icons.auto_awesome_rounded),
                  (true, l.yearCardSummary, Icons.emoji_events_rounded),
                ])
                  GlassChip(
                    label: label,
                    icon: icon,
                    color: AppColors.astral,
                    selected: _summary == summary,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _summary = summary);
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _Reveal(
          widget.t,
          0.7,
          1,
          child: FilledButton.icon(
            onPressed: _sharing ? null : _share,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.luna,
              foregroundColor: AppColors.vacio,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: Text(
              l.yearShare,
              style: AppFonts.ui(
                weight: FontWeight.w700,
                color: AppColors.vacio,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The card itself: what's shared is exactly this.
class _SkyCard extends StatelessWidget {
  const _SkyCard({required this.r, required this.t, required this.painter});
  final YearReview r;
  final Animation<double> t;
  final YearSky painter;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final stars = r.stars.length;
    final seen = r.moviesSeen + r.seriesFinished;
    return LayoutBuilder(
      builder: (context, box) {
        // Laid out to its own width: the same on any screen, and shared.
        final k = box.maxWidth / 320;
        Widget stat(int n, String label, Color color) => Expanded(
          child: Column(
            children: [
              Text(
                NumberFormat.decimalPattern(Intl.getCurrentLocale()).format(n),
                style: AppFonts.display(
                  size: 24 * k,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppFonts.ui(size: 10 * k, color: AppColors.lunaDim),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
        return DecoratedBox(
          decoration: const BoxDecoration(gradient: yearCardGround),
          child: Padding(
            padding: EdgeInsets.fromLTRB(20 * k, 22 * k, 20 * k, 18 * k),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.yearSkyTitle(r.year).toUpperCase(),
                  style: AppFonts.ui(
                    size: 11 * k,
                    weight: FontWeight.w700,
                    letterSpacing: 2 * k,
                    color: AppColors.lunaDim,
                  ),
                ),
                const Spacer(),
                AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(child: CustomPaint(painter: painter)),
                      ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [AppColors.seron, SunnyColors.sol],
                        ).createShader(b),
                        child: Text(
                          '${r.year}',
                          style: AppFonts.display(
                            size: 40 * k,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  l.yearSkyLegend,
                  style: AppFonts.ui(
                    size: 10 * k,
                    color: AppColors.lunaFaint,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: 14 * k),
                Row(
                  children: [
                    stat(stars, l.yearStarsLabel, AppColors.seron),
                    stat(seen, l.yearSeenLabel, SunnyColors.sol),
                    stat(
                      r.activeDays.length,
                      l.yearDaysLabel,
                      AppColors.astral,
                    ),
                  ],
                ),
                SizedBox(height: 14 * k),
                Center(
                  child: Text(
                    'CONSTELAR',
                    style: AppFonts.ui(
                      size: 9 * k,
                      weight: FontWeight.w700,
                      letterSpacing: 4 * k,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
