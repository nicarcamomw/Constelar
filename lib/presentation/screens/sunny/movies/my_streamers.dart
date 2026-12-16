import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_filters.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../state/my_streamers_providers.dart';
import '../../../widgets/glass/glass_controls.dart' show showGlassSheet;
import '../../../widgets/loading_block.dart';
import '../../../widgets/net_image.dart';
import '../../../widgets/search/refine.dart';
import 'movie_visuals.dart' show SunButton;

/// The services in the phone's country, to mark the ones the Controller
/// has: a touch keeps one, another lets it go.
class MyStreamersPicker extends ConsumerWidget {
  const MyStreamersPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final country = ref.watch(movieStreamersProvider);
    final mine = ref.watch(myStreamersProvider);
    // Kept ones first, even before the country's list comes (or if it
    // no longer names them).
    final list = [
      ...mine,
      for (final s in country.value ?? const <Streamer>[])
        if (!mine.contains(s)) s,
    ];
    return RefineChoices(
      children: [
        for (final s in list)
          RefineChip(
            label: s.name,
            leading: StreamerLogo(streamer: s),
            accent: SunnyColors.sol,
            selected: mine.contains(s),
            onTap: () => toggleMyStreamer(ref, s),
          ),
        if (country.isLoading)
          const SizedBox(
            height: 44,
            width: 120,
            child: LoadingBlock(radius: AppRadius.pill),
          )
        else if (country.hasError || (country.value?.isEmpty ?? true))
          RefineChip(
            label: l.streamersFailed,
            icon: Icons.refresh_rounded,
            accent: SunnyColors.sol,
            selected: false,
            onTap: () => ref.invalidate(movieStreamersProvider),
          ),
      ],
    );
  }
}

/// The picker in a sheet, from a title's "where to watch".
Future<void> showMyStreamersSheet(BuildContext context) => showGlassSheet(
  context,
  builder: (context) {
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.myStreamersTitle,
            style: AppFonts.ui(
              size: AppFontSize.title,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l.myStreamersBody,
            style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.lg),
          const MyStreamersPicker(),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: SunButton(
              label: l.done,
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  },
);

/// A service's logo, small and rounded (its first letter while it has
/// none).
class StreamerLogo extends StatelessWidget {
  const StreamerLogo({super.key, required this.streamer, this.size = 22});
  final Streamer streamer;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = MovieResult.image(streamer.logo, 'w92');
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.27),
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? ColoredBox(
                color: SunnyColors.arrebol,
                child: Center(
                  child: Text(
                    streamer.name.characters.first,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            : NetImage(
                url: url,
                decodeWidth: (size * 3.3).round(),
                error: const ColoredBox(color: SunnyColors.arrebol),
              ),
      ),
    );
  }
}
