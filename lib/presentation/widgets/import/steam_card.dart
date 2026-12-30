import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/steam_game.dart';
import '../../../l10n/l10n.dart';
import '../../state/steam_providers.dart';
import '../game/platform_icons.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';
import '../settled_fade.dart';
import 'import_missing.dart';

/// Where a Steam library comes in: its profile, then what it holds in
/// numbers, and which of it to bring. Not there at all while Steam can't be
/// asked; [gap] is the room under it when it is.
class SteamCard extends ConsumerStatefulWidget {
  const SteamCard({super.key, this.gap = 0, this.bare = false});
  final double gap;

  /// What's in it alone, its name already said by what it opens from.
  final bool bare;

  @override
  ConsumerState<SteamCard> createState() => _SteamCardState();
}

class _SteamCardState extends ConsumerState<SteamCard> {
  final _user = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Last time's profile, unless one is being written already.
    ref.listenManual(steamUserProvider, (_, next) {
      if (next.value case final user? when _user.text.isEmpty) {
        _user.text = user;
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _user.dispose();
    super.dispose();
  }

  void _read() {
    FocusScope.of(context).unfocus();
    ref.read(steamImportProvider.notifier).read(_user.text);
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(steamReadyProvider).value != true) {
      return const SizedBox.shrink();
    }
    final l = context.l;
    final s = ref.watch(steamImportProvider);
    final import = ref.read(steamImportProvider.notifier);
    final body = switch (s.phase) {
      SteamPhase.idle || SteamPhase.failed => _ask(l, s),
      SteamPhase.reading => _Working(l.steamReading),
      SteamPhase.saving => _Working(l.steamSaving),
      SteamPhase.found => _Found(
        found: s,
        onBring: (all) => import.bring(all: all),
        onOther: import.reset,
      ),
      SteamPhase.done => _Done(done: s, onAgain: import.reset),
    };
    // Asking again after a failure is the same card, its field with it.
    final face = s.phase == SteamPhase.failed ? SteamPhase.idle : s.phase;
    final inside = AnimatedSize(
      duration: AppMotion.normal,
      curve: AppMotion.enter,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        transitionBuilder: SettledFade.switching,
        duration: AppMotion.normal,
        child: KeyedSubtree(key: ValueKey(face), child: body),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: widget.gap),
      child: widget.bare
          ? inside
          : GlassCard(
              tint: AppColors.seron,
              glow: s.phase == SteamPhase.reading ? 0.6 : 0.3,
              child: inside,
            ),
    );
  }

  Widget _ask(AppLocalizations l, SteamImportState s) {
    final failed = s.phase == SteamPhase.failed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.bare) ...[
          _Head(title: l.steamTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(l.steamBody, style: AppFonts.ui(color: AppColors.lunaDim)),
          const SizedBox(height: AppSpacing.md),
        ],
        GlassTextField(
          controller: _user,
          hint: l.steamHint,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          textCapitalization: TextCapitalization.none,
          onSubmitted: (_) => _read(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: failed,
          child: Text(
            !failed
                ? l.steamPublic
                : switch (s.trouble) {
                    SteamTrouble.missing => l.steamMissing,
                    SteamTrouble.private => l.steamPrivate,
                    null => l.steamOffline,
                  },
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: failed ? AppColors.completo : AppColors.lunaFaint,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SeronButton(
          label: l.steamFind,
          icon: Icons.search_rounded,
          onPressed: _read,
        ),
      ],
    );
  }
}

/// Steam's mark in a blue halo, and what the card says now.
class _Head extends StatelessWidget {
  const _Head({required this.title, this.sub});
  final String title;
  final String? sub;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.seron.withValues(alpha: 0.14),
          border: Border.all(color: AppColors.seron.withValues(alpha: 0.35)),
        ),
        child: const PlatformGlyph(
          PlatformFamily.steamDeck,
          size: 22,
          color: AppColors.seron,
        ),
      ),
      const SizedBox(width: AppSpacing.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
            if (sub case final sub?) ...[
              const SizedBox(height: 2),
              Text(
                sub,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaDim,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _Working extends StatelessWidget {
  const _Working(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: _Head(title: text)),
      const SizedBox.square(
        dimension: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: AppColors.seron,
        ),
      ),
    ],
  );
}

/// What Steam holds, and which of it comes.
class _Found extends StatelessWidget {
  const _Found({
    required this.found,
    required this.onBring,
    required this.onOther,
  });
  final SteamImportState found;
  final ValueChanged<bool> onBring;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final f = found;
    final nothing = f.fresh == 0 && f.better == 0;
    // Only one way when all were played, or none was.
    final onlyAll = f.played == 0 || f.played == f.fresh;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Head(
          title: l.steamFound(f.games.length),
          sub: [
            if (nothing) l.steamNothingNew else l.steamFresh(f.fresh, f.played),
            if (f.better > 0) l.steamBetter(f.better),
          ].join(' · '),
        ),
        if (!nothing) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.steamStatusNote,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SeronButton(
            label: f.fresh == 0
                ? l.steamUpdate
                : onlyAll
                ? l.steamBringAll(f.fresh)
                : l.steamBringPlayed(f.played),
            icon: Icons.download_rounded,
            onPressed: () => onBring(onlyAll),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.md,
          children: [
            if (!nothing && !onlyAll)
              _Quiet(l.steamBringAll(f.fresh), () => onBring(true)),
            _Quiet(l.steamOther, onOther),
          ],
        ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.done, required this.onAgain});
  final SteamImportState done;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Head(
          title: l.steamDone(done.added),
          sub: done.updated > 0 ? l.importUpdated(done.updated) : null,
        ),
        ImportMissing(
          names: done.missing,
          hint: l.steamMissingHint,
          color: AppColors.seron,
        ),
        const SizedBox(height: AppSpacing.xs),
        _Quiet(l.steamAgain, onAgain),
      ],
    );
  }
}

/// The other way out, said without shouting.
class _Quiet extends StatelessWidget {
  const _Quiet(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      radius: AppRadius.pill,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Text(
          label,
          style: AppFonts.ui(weight: FontWeight.w600, color: AppColors.seron),
        ),
      ),
    ),
  );
}
