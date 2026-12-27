import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/live_watch.dart';
import '../glow.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/estrenos.dart';
import '../../../l10n/l10n.dart';
import '../../screens/calendar/calendar_screen.dart' show upcomingWhen;
import '../../state/estrenos_providers.dart';
import '../../state/library_providers.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';

/// At the top of Biblioteca: "Recién salido", what the Controller was
/// waiting for and just came out, and the door to what's still to come,
/// with the next one. Nothing when there's nothing.
class EstrenosSection extends ConsumerWidget {
  const EstrenosSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watchLive(libraryEstrenosProvider);
    final next = ref.watchLive(upcomingProvider).firstOrNull;
    if (list.isEmpty && next == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (list.isNotEmpty) SectionLabel(context.l.estrenosTitle),
          for (final (i, e) in list.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _EstrenoRow(estreno: e),
          ],
          if (next != null) ...[
            if (list.isNotEmpty) const SizedBox(height: AppSpacing.sm),
            _UpcomingRow(next: next, now: ref.read(clockProvider)()),
          ],
        ],
      ),
    );
  }
}

/// The door to the calendar: the soonest of what's to come.
class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.next, required this.now});
  final Upcoming next;
  final DateTime now;

  @override
  Widget build(BuildContext context) => _NewsRow(
    icon: Icons.event_rounded,
    title: context.l.calendarTitle,
    detail: '${next.title} · ${upcomingWhen(context.l, next, now)}',
    glow: 0,
    onTap: () => context.push('/calendario'),
  );
}

class _EstrenoRow extends StatelessWidget {
  const _EstrenoRow({required this.estreno});

  final Estreno estreno;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final e = estreno;
    final day = formatDay(e.date);
    final game = e.kind == EstrenoKind.game;
    final detail = game
        ? l.estrenoGameOut(day)
        : (e.season != null && e.episode != null
              ? l.estrenoEpisode(e.season!, e.episode!, day)
              : l.estrenoEpisodeDate(day));
    return _NewsRow(
      icon: game ? Icons.rocket_launch_rounded : Icons.live_tv_rounded,
      title: e.title,
      detail: detail,
      glow: 0.25,
      onTap: () => context.push(
        game ? '/juego/${e.id}' : '/pelicula/${Uri.encodeComponent(e.id)}',
      ),
    );
  }
}

/// One line of news: an icon, what, and when.
class _NewsRow extends StatelessWidget {
  const _NewsRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.glow,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final double glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    return Semantics(
      button: true,
      label: '$title. $detail',
      excludeSemantics: true,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        tint: accent,
        glow: glow,
        onTap: onTap,
        child: Row(
          children: [
            GlowIcon(icon, size: 22, color: accent, glow: accent),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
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
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      ),
    );
  }
}
