import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart';
import '../../state/avisos_providers.dart';
import '../../state/cloud_providers.dart';
import '../../state/language_providers.dart';
import '../../state/motion_providers.dart';
import '../../state/movie_providers.dart';
import '../../state/season_providers.dart';
import '../../state/search_providers.dart'
    show searchConsolesProvider, setSearchConsoles;
import '../../state/spoiler_providers.dart';
import '../../state/week_providers.dart';
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/import/import_card.dart';
import '../../widgets/import/steam_card.dart';
import '../../widgets/import/respaldo_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/sky_mood.dart';
import '../sunny/movies/my_streamers.dart' show MyStreamersPicker;
import '../home/home_layout_sheet.dart' show HomeLayoutTile;
import 'account_card.dart';

/// Ajustes, from the gear on Perfil: the account, how Constelar behaves,
/// and what goes in and out of it.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    const gap = SizedBox(height: AppSpacing.xl);
    // No cloud (the web preview): no account to show, nor its room.
    final cloud = ref.watch(
      syncControllerProvider.select((s) => s.phase != SyncPhase.unavailable),
    );
    final parts = [
      if (cloud) ...[const AccountSection(), gap],
      SectionLabel(l.language),
      const _LanguagePicker(),
      gap,
      SectionLabel(l.navHome),
      const HomeLayoutTile(),
      gap,
      SectionLabel(l.avisosSection),
      const _AvisosCard(),
      const SizedBox(height: AppSpacing.sm),
      const _WeekNoticeCard(),
      gap,
      SectionLabel(l.spoilersSection),
      const _SpoilersCard(),
      gap,
      SectionLabel(l.motionSection),
      const _MotionCard(),
      gap,
      SectionLabel(l.searchSettingsTitle),
      const _SearchSettingsCard(),
      gap,
      SectionLabel(l.myStreamersTitle),
      const _MyStreamersCard(),
      gap,
      SectionLabel(l.importSection),
      const SteamCard(gap: AppSpacing.sm),
      const ImportCard(),
      gap,
      SectionLabel(l.respaldoSection),
      const RespaldoCard(),
      gap,
      const _AboutCard(),
      gap,
      // Tsuki and Sunny wear real NASA pictures: their credit goes with
      // them.
      Text(
        l.celestialCredits,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppColors.lunaFaint),
      ),
    ];
    return TabTopPage(
      title: l.settingsTitle,
      // What's below is made ahead, a stretch per quiet frame once the page
      // is in, not on the frames of the scroll.
      child: AheadOfScroll(
        reach: 3000,
        step: 300,
        builder: (context, ahead) => ListView(
          scrollCacheExtent: ahead,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            TabTopPage.topOf(context),
            AppSpacing.page,
            navBarClearance(context),
          ),
          children: parts,
        ),
      ),
    );
  }
}

/// The phone's notices on or off; asked for and refused, it's said.
Future<void> _setAvisos(BuildContext context, WidgetRef ref, bool on) async {
  final ok = await ref.read(avisosSchedulerProvider).setEnabled(on);
  if (!on || ok || !context.mounted) return;
  showGlassSnack(
    context,
    context.l.avisosDenied,
    icon: Icons.notifications_off_outlined,
    trouble: true,
  );
}

/// Phone notices (releases, the streak): on or off.
class _AvisosCard extends ConsumerWidget {
  const _AvisosCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(avisosEnabledProvider);
    final accent = AmbientPalette.of(context).accent;
    Future<void> toggle(bool next) => _setAvisos(context, ref, next);

    return MergeSemantics(
      child: GlassCard(
        onTap: () => toggle(!on),
        child: Row(
          children: [
            Icon(
              on
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_rounded,
              color: on ? accent : AppColors.lunaFaint,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.avisosTitle,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.avisosBody,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Switch(value: on, activeThumbColor: accent, onChanged: toggle),
          ],
        ),
      ),
    );
  }
}

/// The Sunday notice that Tu semana is ready: off unless turned on here.
class _WeekNoticeCard extends ConsumerWidget {
  const _WeekNoticeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: _SwitchRow(
        icon: Icons.date_range_rounded,
        title: l.weekNoticeTitle,
        body: l.weekNoticeBody,
        value: ref.watch(weekNoticeProvider),
        onChanged: (v) async {
          await setWeekNotice(ref, v);
          // Asking for the permission too, as the notices' own switch does:
          // that one may be on with the phone having said no.
          if (!v || !context.mounted) return;
          await _setAvisos(context, ref, true);
        },
      ),
    );
  }
}

/// How Buscar shows things: the consoles under Tsuki's covers, and in
/// Sunny, hiding what's already kept and where each title streams.
class _SearchSettingsCard extends ConsumerWidget {
  const _SearchSettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final hide = ref.watch(searchHideOwnedProvider);
    final logos = ref.watch(searchLogosProvider);
    final consoles = ref.watch(searchConsolesProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          _SwitchRow(
            icon: Icons.sports_esports_rounded,
            title: l.searchConsoles,
            body: l.searchConsolesBody,
            value: consoles,
            onChanged: (v) => setSearchConsoles(ref, v),
          ),
          const Divider(height: 1, color: Color(0x1AFFFFFF)),
          _SwitchRow(
            icon: hide
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            title: l.searchHideOwned,
            body: l.searchHideOwnedBody,
            value: hide,
            onChanged: (v) => setSearchHideOwned(ref, v),
          ),
          const Divider(height: 1, color: Color(0x1AFFFFFF)),
          _SwitchRow(
            icon: Icons.live_tv_rounded,
            title: l.searchLogos,
            body: l.searchLogosBody,
            value: logos,
            onChanged: (v) => setSearchLogos(ref, v),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    return MergeSemantics(
      child: Pressable(
        radius: AppRadius.chip,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, color: value ? accent : AppColors.lunaFaint),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.ui(weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Switch(
                value: value,
                activeThumbColor: accent,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whether Constelar moves, and whether it joins in the festivities: on
/// unless turned off here.
class _MotionCard extends ConsumerWidget {
  const _MotionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(animationsOnProvider);
    final season = ref.watch(seasonTouchesProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          _SwitchRow(
            icon: on
                ? Icons.animation_rounded
                : Icons.motion_photos_paused_rounded,
            title: l.animationsTitle,
            body: l.animationsBody,
            value: on,
            onChanged: (v) => setAnimationsOn(ref, v),
          ),
          // With everything still there's no sky to calm.
          if (on) ...[
            const Divider(height: 1, color: Color(0x1AFFFFFF)),
            const _SkyMoodRow(),
          ],
          const Divider(height: 1, color: Color(0x1AFFFFFF)),
          _SwitchRow(
            icon: Icons.ac_unit_rounded,
            title: l.seasonTouches,
            body: l.seasonTouchesBody,
            value: season,
            onChanged: (v) => setSeasonTouches(ref, v),
          ),
        ],
      ),
    );
  }
}

/// How alive the sky is: all of it, calmer, or still.
class _SkyMoodRow extends ConsumerWidget {
  const _SkyMoodRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final mood = ref.watch(skyMoodProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.nights_stay_rounded,
                color: AmbientPalette.of(context).accent,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.skyMoodTitle,
                      style: AppFonts.ui(weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      switch (mood) {
                        SkyMood.full => l.skyMoodFullBody,
                        SkyMood.calm => l.skyMoodCalmBody,
                        SkyMood.still => l.skyMoodStillBody,
                      },
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final m in SkyMood.values)
                GlassChip(
                  label: switch (m) {
                    SkyMood.full => l.skyMoodFull,
                    SkyMood.calm => l.skyMoodCalm,
                    SkyMood.still => l.skyMoodStill,
                  },
                  selected: m == mood,
                  onTap: () => setSkyMood(ref, m),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The streaming services the Controller has: where to watch each title
/// says it, and Buscar can look in them alone.
class _MyStreamersCard extends StatelessWidget {
  const _MyStreamersCard();

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l.myStreamersBody,
          style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.md),
        const MyStreamersPicker(),
      ],
    ),
  );
}

/// Whether spoilers wait under a veil: on unless turned off here.
class _SpoilersCard extends ConsumerWidget {
  const _SpoilersCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(spoilerGuardProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: _SwitchRow(
        icon: on ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        title: l.spoilersTitle,
        body: l.spoilersBody,
        value: on,
        onChanged: (v) => setSpoilerGuard(ref, v),
      ),
    );
  }
}

/// The language Constelar speaks: the phone's, or one chosen here.
class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appLanguageProvider);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final lang in AppLanguage.values)
          GlassChip(
            label: lang.label(context.l),
            selected: lang == current,
            onTap: () => ref.read(languageActionsProvider).choose(lang),
          ),
      ],
    );
  }
}

/// The door to Acerca de: privacy, credits and version.
class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: () => context.push('/acerca'),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.lunaDim),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l.aboutTitle,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.l.aboutCard,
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
  );
}
