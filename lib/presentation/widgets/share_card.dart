import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../data/remote/cover_cache.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../l10n/l10n.dart';
import '../screens/sunny/movies/movie_visuals.dart' show SunButton;
import 'cover_tone.dart';
import 'glass/glass_controls.dart';
import 'rating_icons.dart';
import 'share_image.dart';

/// What a card says of a game or a film.
class ShareCardData {
  const ShareCardData({
    required this.id,
    required this.ambiente,
    required this.title,
    required this.status,
    required this.statusIcon,
    required this.statusColor,
    this.cover,
    this.line = '',
    this.rating,
    this.review,
  });

  final String id;

  /// Which sky it's from: a game's note is in moons, a film's in suns.
  final Ambiente ambiente;
  final String title;
  final String? cover;

  /// Under the title: its year, who made it.
  final String line;
  final String status;
  final IconData statusIcon;
  final Color statusColor;
  final double? rating;
  final String? review;

  bool get sunny => ambiente == Ambiente.sunny;
  Color get ground => sunny ? SunnyColors.ocaso : AppColors.vacio;
  Color get own => sunny ? SunnyColors.sol : AppColors.seron;
}

/// The card, as it'll be shared, and the button that shares it.
Future<void> showShareCard(BuildContext context, ShareCardData data) =>
    showGlassSheet<void>(context, builder: (_) => _ShareSheet(data: data));

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.data});
  final ShareCardData data;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  var _withReview = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final d = widget.data;
    final reviewed = (d.review ?? '').trim().isNotEmpty;
    return CoverTone(
      url: d.cover,
      ground: d.ground,
      child: ShareSheet(
        name: d.id.replaceAll(RegExp('[^A-Za-z0-9]+'), '-'),
        text: l.shareCardText(d.title),
        color: d.own,
        choice: reviewed
            ? Toned(
                d.own,
                builder: (context, tone) => GlassChip(
                  label: l.shareWithReview,
                  icon: Icons.format_quote_rounded,
                  color: tone,
                  selected: _withReview,
                  onTap: () => setState(() => _withReview = !_withReview),
                ),
              )
            : null,
        card: ShareCard(data: d, review: _withReview),
      ),
    );
  }
}

/// A [card] 9 by 16 as it'll be shared, and the button that shares it.
class ShareSheet extends StatefulWidget {
  const ShareSheet({
    super.key,
    required this.card,
    required this.name,
    required this.text,
    required this.color,
    this.choice,
  });

  final Widget card;

  /// The picture's file, and the words that go with it.
  final String name;
  final String text;
  final Color color;

  /// Beside the button: what the card can be without.
  final Widget? choice;

  @override
  State<ShareSheet> createState() => _SheetState();
}

class _SheetState extends State<ShareSheet> {
  final _card = GlobalKey();
  var _sharing = false;

  Future<void> _share() async {
    if (_sharing) return;
    HapticFeedback.mediumImpact();
    setState(() => _sharing = true);
    await shareAsImage(context, _card, name: widget.name, text: widget.text);
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The whole card in sight, however short the screen is.
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.62,
            ),
            child: AspectRatio(
              aspectRatio: 9 / 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                // Square inside: a story has its own corners.
                child: RepaintBoundary(key: _card, child: widget.card),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            ?widget.choice,
            Toned(
              widget.color,
              builder: (context, tone) => SunButton(
                label: context.l.yearShare,
                icon: Icons.ios_share_rounded,
                color: tone,
                onPressed: _sharing ? null : _share,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// The card itself, 9 by 16: what's shared is exactly this. Its words keep
/// to the middle, clear of what a story draws over its top and its foot.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.data, this.review = true});
  final ShareCardData data;
  final bool review;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final tone = CoverTone.of(context, d.own);
    final words = review ? (d.review ?? '').trim() : '';
    final note = d.sunny ? SunnyColors.sol : AppColors.completo;
    // Drawn to its own width, not to the phone's text size: it's a picture.
    return MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) {
          final k = box.maxWidth / 320;
          Widget art(double width) => CachedNetworkImage(
            imageUrl: d.cover!,
            cacheManager: coverCache,
            width: width,
            fit: BoxFit.cover,
            fadeInDuration: Duration.zero,
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          );
          return ColoredBox(
            color: d.ground,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (d.cover != null)
                  ClipRect(
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: 26 * k,
                        sigmaY: 26 * k,
                      ),
                      child: Transform.scale(
                        scale: 1.25,
                        child: Opacity(opacity: 0.75, child: art(box.maxWidth)),
                      ),
                    ),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        d.ground.withValues(alpha: 0.45),
                        d.ground.withValues(alpha: 0.62),
                        d.ground.withValues(alpha: 0.94),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
                CustomPaint(painter: ShareDust(tone, k)),
                Padding(
                  padding: EdgeInsets.fromLTRB(28 * k, 58 * k, 28 * k, 40 * k),
                  child: Column(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (d.cover != null)
                              // The words come first: the cover gives way.
                              Flexible(
                                child: AspectRatio(
                                  aspectRatio: d.sunny ? 2 / 3 : 264 / 374,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        12 * k,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: tone.withValues(alpha: 0.5),
                                          blurRadius: 34 * k,
                                          spreadRadius: -6 * k,
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        12 * k,
                                      ),
                                      child: art(double.infinity),
                                    ),
                                  ),
                                ),
                              ),
                            SizedBox(height: 18 * k),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  d.statusIcon,
                                  size: 12 * k,
                                  color: d.statusColor,
                                ),
                                SizedBox(width: 5 * k),
                                Flexible(
                                  child: Text(
                                    d.status.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.ui(
                                      size: 10 * k,
                                      weight: FontWeight.w700,
                                      letterSpacing: 1.6 * k,
                                      color: d.statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 6 * k),
                            Text(
                              d.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppFonts.display(
                                size: (d.title.length > 34 ? 19 : 24) * k,
                                weight: FontWeight.w700,
                              ).copyWith(height: 1.15),
                            ),
                            if (d.line.isNotEmpty) ...[
                              SizedBox(height: 4 * k),
                              Text(
                                d.line,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.ui(
                                  size: 11.5 * k,
                                  color: AppColors.lunaDim,
                                ),
                              ),
                            ],
                            if (d.rating case final r?) ...[
                              SizedBox(height: 12 * k),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < 5; i++)
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 1.5 * k,
                                      ),
                                      child: PartIcon(
                                        part: (r - i).clamp(0.0, 1.0),
                                        icon: d.sunny
                                            ? Icons.wb_sunny_rounded
                                            : Icons.bedtime_rounded,
                                        size: 21 * k,
                                        color: note,
                                        offColor: note.withValues(alpha: 0.22),
                                      ),
                                    ),
                                  SizedBox(width: 8 * k),
                                  Text(
                                    ratingText(context, r),
                                    style: AppFonts.display(
                                      size: 20 * k,
                                      weight: FontWeight.w700,
                                      color: note,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (words.isNotEmpty) ...[
                              SizedBox(height: 14 * k),
                              Text(
                                '“$words”',
                                maxLines: 7,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                // A few words, large; many, smaller.
                                style: AppFonts.ui(
                                  size:
                                      (words.length <= 90
                                          ? 15
                                          : words.length <= 200
                                          ? 13
                                          : 11.5) *
                                      k,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 20 * k),
                      ShareMark(
                        icon: d.sunny
                            ? Icons.wb_sunny_rounded
                            : Icons.dark_mode_rounded,
                        color: tone,
                        k: k,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A card's foot: where it's from.
class ShareMark extends StatelessWidget {
  const ShareMark({
    super.key,
    required this.icon,
    required this.color,
    required this.k,
  });

  final IconData icon;
  final Color color;

  /// The card's width over 320: what everything in it is measured by.
  final double k;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 11 * k, color: color),
      SizedBox(width: 7 * k),
      Text(
        'CONSTELAR',
        style: AppFonts.ui(
          size: 9.5 * k,
          weight: FontWeight.w700,
          letterSpacing: 4 * k,
          color: AppColors.lunaDim,
        ),
      ),
    ],
  );
}

/// A few stars, always the same, toward the edges: over what's behind a
/// card, under its words.
class ShareDust extends CustomPainter {
  const ShareDust(this.color, this.k);
  final Color color;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 60; i++) {
      final at = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final edge = ((at.dx / size.width - 0.5).abs() * 2).clamp(0.25, 1.0);
      paint.color = Color.lerp(
        AppColors.luna,
        color,
        random.nextDouble() * 0.6,
      )!.withValues(alpha: (0.2 + random.nextDouble() * 0.6) * edge);
      canvas.drawCircle(at, (0.4 + random.nextDouble() * 0.9) * k, paint);
    }
  }

  @override
  bool shouldRepaint(ShareDust old) => old.color != color || old.k != k;
}
