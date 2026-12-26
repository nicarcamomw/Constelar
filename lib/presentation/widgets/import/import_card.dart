import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/local/import_file.dart';
import '../../../l10n/l10n.dart';
import '../../state/import_providers.dart';
import '../glass/glass.dart';
import '../pressable.dart';

/// Where the films seen elsewhere come in: a Letterboxd export, chosen
/// from the phone, looked up film by film while the bar fills. Its result
/// stays (how many came, which weren't found) until another file.
class ImportCard extends ConsumerWidget {
  const ImportCard({super.key, this.pick = pickImportFile});

  /// Asks for the file (tests give the files themselves).
  final Future<Map<String, String>?> Function() pick;

  Future<void> _choose(WidgetRef ref) async {
    // Taken now: the card may be gone once a file is chosen.
    final import = ref.read(titlesImportProvider.notifier);
    Map<String, String>? csvs;
    try {
      csvs = await pick();
    } on Object {
      // Unreadable (cut short, or still in the cloud with no internet): as
      // one with nothing in it.
      csvs = const {};
    }
    if (csvs == null) return;
    await import.start(csvs);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final p = ref.watch(titlesImportProvider);
    final import = ref.read(titlesImportProvider.notifier);
    final Widget body = switch (p.phase) {
      ImportPhase.idle => _Idle(onChoose: () => _choose(ref)),
      ImportPhase.matching => _Running(progress: p, onStop: import.cancel),
      ImportPhase.done => _Done(
        progress: p,
        // What came last time stays until another file does.
        onAgain: () => _choose(ref),
      ),
      ImportPhase.failed => _Note(
        icon: Icons.description_outlined,
        text: l.importEmpty,
        action: l.importChoose,
        onAction: () => _choose(ref),
      ),
      ImportPhase.offline => _Note(
        icon: Icons.cloud_off_rounded,
        text: l.importOffline,
        action: l.importRetry,
        onAction: () => _choose(ref),
      ),
    };
    return GlassCard(
      tint: SunnyColors.sol,
      glow: p.running ? 0.6 : 0.3,
      child: AnimatedSize(
        duration: AppMotion.normal,
        curve: AppMotion.enter,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: AppMotion.normal,
          child: KeyedSubtree(key: ValueKey(p.phase), child: body),
        ),
      ),
    );
  }
}

/// A film reel in a warm halo: the card's mark.
class _Mark extends StatelessWidget {
  const _Mark({this.icon = Icons.movie_filter_rounded});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          SunnyColors.sol.withValues(alpha: 0.28),
          SunnyColors.solDeep.withValues(alpha: 0.06),
        ],
      ),
      border: Border.all(color: SunnyColors.sol.withValues(alpha: 0.35)),
    ),
    child: Icon(icon, size: 22, color: SunnyColors.sol),
  );
}

class _Idle extends StatelessWidget {
  const _Idle({required this.onChoose});
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _Mark(),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l.importTitle,
                style: AppFonts.ui(
                  size: AppFontSize.titleLg,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(l.importBody, style: AppFonts.ui(color: AppColors.lunaDim)),
        const SizedBox(height: AppSpacing.md),
        _How('Letterboxd', l.importHowLetterboxd),
        const SizedBox(height: AppSpacing.sm),
        _How('IMDb', l.importHowImdb),
        const SizedBox(height: AppSpacing.md),
        _SolButton(
          label: l.importChoose,
          icon: Icons.upload_file_rounded,
          onTap: onChoose,
        ),
      ],
    );
  }
}

/// How to get the file from [app].
class _How extends StatelessWidget {
  const _How(this.app, this.steps);
  final String app, steps;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      color: SunnyColors.sol.withValues(alpha: 0.07),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          app,
          style: AppFonts.ui(weight: FontWeight.w700, color: SunnyColors.sol),
        ),
        const SizedBox(height: 2),
        Text(
          steps,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

class _Running extends StatelessWidget {
  const _Running({required this.progress, required this.onStop});
  final ImportProgress progress;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _Mark(),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.importRunning,
                    style: AppFonts.ui(
                      size: AppFontSize.titleLg,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    // Not counted yet: the file is still being read.
                    p.total == 0
                        ? ''
                        : l.importProgress(p.looked, p.total, p.added),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
            Pressable(
              radius: AppRadius.pill,
              onTap: onStop,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  l.importStop,
                  style: AppFonts.label(color: SunnyColors.sol),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // Eased toward each new count, so the bar glides instead of
        // stepping film by film.
        TweenAnimationBuilder<double>(
          tween: Tween(end: p.fraction),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) =>
              GlowProgress(value: v, color: SunnyColors.sol, height: 5),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.importKeepUsing,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaFaint,
          ),
        ),
      ],
    );
  }
}

class _Done extends StatefulWidget {
  const _Done({required this.progress, required this.onAgain});
  final ImportProgress progress;
  final VoidCallback onAgain;

  @override
  State<_Done> createState() => _DoneState();
}

class _DoneState extends State<_Done> {
  var _open = false;

  /// The missing shown before "show all".
  static const _few = 6;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = widget.progress;
    final missing = p.missing;
    final shown = _open ? missing : missing.take(_few).toList();
    final caption = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaDim,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _Mark(icon: Icons.done_all_rounded),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.importDone(p.added),
                    style: AppFonts.ui(
                      size: AppFontSize.titleLg,
                      weight: FontWeight.w600,
                    ),
                  ),
                  if (p.updated > 0) ...[
                    const SizedBox(height: 2),
                    Text(l.importUpdated(p.updated), style: caption),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            '${l.importMissing(missing.length)} · ${l.importMissingHint}',
            style: caption,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final name in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 14,
                    color: AppColors.lunaFaint,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaFaint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (missing.length > _few)
            Pressable(
              radius: 8,
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Icon(
                  _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: SunnyColors.sol,
                ),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        _SolButton(
          label: l.importAgain,
          icon: Icons.upload_file_rounded,
          onTap: widget.onAgain,
          quiet: true,
        ),
      ],
    );
  }
}

/// A word for what went wrong, and what to do.
class _Note extends StatelessWidget {
  const _Note({
    required this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });
  final IconData icon;
  final String text, action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _Mark(icon: icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(text, style: AppFonts.ui(color: AppColors.lunaDim)),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      _SolButton(
        label: action,
        icon: Icons.upload_file_rounded,
        onTap: onAction,
      ),
    ],
  );
}

/// Sunny's pill: gold, or ([quiet]) only its outline.
class _SolButton extends StatelessWidget {
  const _SolButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.quiet = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final ink = quiet ? SunnyColors.sol : AppColors.vacio;
    return Pressable(
      radius: AppRadius.pill,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          gradient: quiet
              ? null
              : const LinearGradient(
                  colors: [SunnyColors.sol, SunnyColors.solDeep],
                ),
          border: Border.all(
            color: quiet
                ? SunnyColors.sol.withValues(alpha: 0.5)
                : const Color(0x55FFFFFF),
          ),
          boxShadow: quiet
              ? null
              : [
                  BoxShadow(
                    color: SunnyColors.sol.withValues(alpha: 0.35),
                    blurRadius: 20,
                    spreadRadius: -4,
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: ink),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    fontSize: AppFontSize.body,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
