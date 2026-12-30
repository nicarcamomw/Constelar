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
import '../../state/my_streamers_providers.dart';
import '../../state/steam_providers.dart';
import '../../state/import_providers.dart';
import '../../state/week_providers.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/import/import_card.dart';
import '../../widgets/import/steam_card.dart';
import '../../widgets/import/respaldo_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/sky_mood.dart';
import '../sunny/movies/my_streamers.dart' show MyStreamersPicker;
import '../home/home_layout_sheet.dart' show showHomeLayoutSheet;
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
      SectionLabel(l.settingsGeneral),
      const _Group([_LanguageRow(), _HomeRow()]),
      gap,
      SectionLabel(l.avisosSection),
      const _Group([_AvisosRow(), _WeekNoticeRow()]),
      gap,
      SectionLabel(l.motionSection),
      const _MotionCard(),
      gap,
      SectionLabel(l.settingsBrowse),
      const _Group([
        _SpoilersRow(),
        _ConsolesRow(),
        _HideOwnedRow(),
        _LogosRow(),
        _MyStreamersRow(),
      ]),
      gap,
      SectionLabel(l.settingsData),
      const _DataCard(),
      gap,
      const _Group([_AboutRow()]),
    ];
    return TabTopPage(
      title: l.settingsTitle,
      // What's below is made ahead, a stretch per quiet frame once the page
      // is in, not on the frames of the scroll.
      child: AheadOfScroll(
        reach: 3000,
        step: 300,
        // Under the launch screen (WarmUnderCover) all of it, so what's
        // below is quick to make later too. Asked without depending on it.
        whole: !TickerMode.getValuesNotifier(context).value.enabled,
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

/// Settings that go together, one under another in a card.
class _Group extends StatelessWidget {
  const _Group(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          // From under the words, not the icons.
          if (i > 0)
            const Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.lg + 34 + AppSpacing.md,
              ),
              child: Divider(height: 1, color: Color(0x1AFFFFFF)),
            ),
          row,
        ],
      ],
    ),
  );
}

/// One setting: its mark, what it is, what it does, and what's at its end
/// (a switch, an arrow). [below], what it opens or is chosen from.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.body,
    this.lit = true,
    this.color,
    this.mark,
    this.trailing,
    this.onTap,
    this.below,
  });

  final IconData icon;
  final String title;
  final String? body;

  /// Whether its mark wears the color of the world, or is off.
  final bool lit;
  final Color? color;

  /// Instead of [icon].
  final Widget? mark;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = lit
        ? color ?? AmbientPalette.of(context).accent
        : AppColors.lunaFaint;
    final row = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        below == null ? AppSpacing.md : AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: c.withValues(alpha: 0.14),
            ),
            child: mark ?? Icon(icon, size: 19, color: c),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppFonts.ui(weight: FontWeight.w600)),
                if (body case final body?) ...[
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing case final trailing?) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing,
          ],
        ],
      ),
    );
    final head = onTap == null
        ? row
        : Pressable(radius: AppRadius.chip, onTap: onTap, child: row);
    if (below == null) return head;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: below,
        ),
      ],
    );
  }
}

/// A setting that's on or off.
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
  Widget build(BuildContext context) => MergeSemantics(
    child: _Row(
      icon: icon,
      title: title,
      body: body,
      lit: value,
      onTap: () => onChanged(!value),
      trailing: Switch(
        value: value,
        activeThumbColor: AmbientPalette.of(context).accent,
        onChanged: onChanged,
      ),
    ),
  );
}

/// A setting with more in it than fits a line: closed until touched, and
/// open by itself while [busy] (something is coming in).
class _Fold extends StatefulWidget {
  const _Fold({
    required this.icon,
    required this.title,
    required this.body,
    required this.child,
    this.color,
    this.mark,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Color? color;
  final Widget? mark;
  final bool busy;
  final Widget child;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  bool _open = false;

  @override
  void didUpdateWidget(_Fold old) {
    super.didUpdateWidget(old);
    // Once it's done it stays, saying how it went.
    if (old.busy && !widget.busy) _open = true;
  }

  @override
  Widget build(BuildContext context) {
    final open = _open || widget.busy;
    return Semantics(
      expanded: open,
      child: AnimatedSize(
        duration: AppMotion.normal,
        curve: AppMotion.enter,
        alignment: Alignment.topCenter,
        child: _Row(
          icon: widget.icon,
          title: widget.title,
          body: widget.body,
          color: widget.color,
          mark: widget.mark,
          onTap: () => setState(() => _open = !open),
          trailing: AnimatedRotation(
            turns: open ? 0.5 : 0,
            duration: AppMotion.normal,
            curve: AppMotion.enter,
            child: const Icon(
              Icons.expand_more_rounded,
              color: AppColors.lunaDim,
            ),
          ),
          below: open ? widget.child : null,
        ),
      ),
    );
  }
}

/// The language Constelar speaks: the phone's, or one chosen here.
class _LanguageRow extends ConsumerWidget {
  const _LanguageRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appLanguageProvider);
    return _Row(
      icon: Icons.translate_rounded,
      title: context.l.language,
      body: null,
      below: Wrap(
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
      ),
    );
  }
}

/// Which cards Inicio shows, and in what order.
class _HomeRow extends StatelessWidget {
  const _HomeRow();

  @override
  Widget build(BuildContext context) => _Row(
    icon: Icons.tune_rounded,
    title: context.l.homeLayoutTitle,
    body: context.l.homeLayoutBody,
    onTap: () =>
        showHomeLayoutSheet(context, AmbientPalette.of(context).ambiente),
    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
  );
}

/// Phone notices (releases, the streak): on or off.
class _AvisosRow extends ConsumerWidget {
  const _AvisosRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(avisosEnabledProvider);
    return _SwitchRow(
      icon: on
          ? Icons.notifications_active_rounded
          : Icons.notifications_off_rounded,
      title: context.l.avisosTitle,
      body: context.l.avisosBody,
      value: on,
      onChanged: (v) => _setAvisos(context, ref, v),
    );
  }
}

/// The Sunday notice that Tu semana is ready: off unless turned on here.
class _WeekNoticeRow extends ConsumerWidget {
  const _WeekNoticeRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _SwitchRow(
    icon: Icons.date_range_rounded,
    title: context.l.weekNoticeTitle,
    body: context.l.weekNoticeBody,
    value: ref.watch(weekNoticeProvider),
    onChanged: (v) async {
      await setWeekNotice(ref, v);
      // Asking for the permission too, as the notices' own switch does:
      // that one may be on with the phone having said no.
      if (!v || !context.mounted) return;
      await _setAvisos(context, ref, true);
    },
  );
}

/// Whether Constelar moves, and whether it joins in the festivities: on
/// unless turned off here.
class _MotionCard extends ConsumerWidget {
  const _MotionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(animationsOnProvider);
    return _Group([
      _SwitchRow(
        icon: on ? Icons.animation_rounded : Icons.motion_photos_paused_rounded,
        title: l.animationsTitle,
        body: l.animationsBody,
        value: on,
        onChanged: (v) => setAnimationsOn(ref, v),
      ),
      // With everything still there's no sky to calm.
      if (on) const _SkyMoodRow(),
      _SwitchRow(
        icon: Icons.ac_unit_rounded,
        title: l.seasonTouches,
        body: l.seasonTouchesBody,
        value: ref.watch(seasonTouchesProvider),
        onChanged: (v) => setSeasonTouches(ref, v),
      ),
    ]);
  }
}

/// How alive the sky is: all of it, calmer, or still.
class _SkyMoodRow extends ConsumerWidget {
  const _SkyMoodRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final mood = ref.watch(skyMoodProvider);
    return _Row(
      icon: Icons.nights_stay_rounded,
      title: l.skyMoodTitle,
      body: switch (mood) {
        SkyMood.full => l.skyMoodFullBody,
        SkyMood.calm => l.skyMoodCalmBody,
        SkyMood.still => l.skyMoodStillBody,
      },
      below: Wrap(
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
    );
  }
}

/// Whether spoilers wait under a veil: on unless turned off here.
class _SpoilersRow extends ConsumerWidget {
  const _SpoilersRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(spoilerGuardProvider);
    return _SwitchRow(
      icon: on ? Icons.shield_rounded : Icons.shield_outlined,
      title: context.l.spoilersTitle,
      body: context.l.spoilersBody,
      value: on,
      onChanged: (v) => setSpoilerGuard(ref, v),
    );
  }
}

/// In Tsuki's Buscar, the consoles under the covers.
class _ConsolesRow extends ConsumerWidget {
  const _ConsolesRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _SwitchRow(
    icon: Icons.sports_esports_rounded,
    title: context.l.searchConsoles,
    body: context.l.searchConsolesBody,
    value: ref.watch(searchConsolesProvider),
    onChanged: (v) => setSearchConsoles(ref, v),
  );
}

/// In Sunny's Buscar, hiding what's already kept.
class _HideOwnedRow extends ConsumerWidget {
  const _HideOwnedRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hide = ref.watch(searchHideOwnedProvider);
    return _SwitchRow(
      icon: hide ? Icons.visibility_off_rounded : Icons.visibility_rounded,
      title: context.l.searchHideOwned,
      body: context.l.searchHideOwnedBody,
      value: hide,
      onChanged: (v) => setSearchHideOwned(ref, v),
    );
  }
}

/// In Sunny's Buscar, where each title streams.
class _LogosRow extends ConsumerWidget {
  const _LogosRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _SwitchRow(
    icon: Icons.live_tv_rounded,
    title: context.l.searchLogos,
    body: context.l.searchLogosBody,
    value: ref.watch(searchLogosProvider),
    onChanged: (v) => setSearchLogos(ref, v),
  );
}

/// The streaming services the Controller has: where to watch each title
/// says it, and Buscar can look in them alone.
class _MyStreamersRow extends ConsumerWidget {
  const _MyStreamersRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myStreamersProvider);
    return _Fold(
      icon: Icons.subscriptions_rounded,
      title: context.l.myStreamersTitle,
      // Which ones; before any, what for.
      body: mine.isEmpty
          ? context.l.myStreamersBody
          : mine.map((s) => s.name).join(', '),
      child: const MyStreamersPicker(),
    );
  }
}

/// What comes in (Steam's games, Letterboxd's and IMDb's titles) and what
/// goes out, each folded until it's wanted.
class _DataCard extends ConsumerWidget {
  const _DataCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final steam = ref.watch(steamReadyProvider).value == true;
    final steamPhase = ref.watch(steamImportProvider.select((s) => s.phase));
    final titles = ref.watch(titlesImportProvider.select((s) => s.running));
    return _Group([
      if (steam)
        _Fold(
          icon: Icons.videogame_asset_rounded,
          mark: const PlatformGlyph(
            PlatformFamily.steamDeck,
            size: 19,
            color: AppColors.seron,
          ),
          color: AppColors.seron,
          title: l.steamTitle,
          body: l.steamBody,
          busy: switch (steamPhase) {
            SteamPhase.reading || SteamPhase.saving || SteamPhase.found => true,
            _ => false,
          },
          child: const SteamCard(bare: true),
        ),
      _Fold(
        icon: Icons.movie_filter_rounded,
        color: SunnyColors.sol,
        title: l.importTitle,
        body: l.importBody,
        busy: titles,
        child: const ImportCard(bare: true),
      ),
      _Fold(
        icon: Icons.inventory_2_outlined,
        title: l.respaldoSection,
        body: l.respaldoTitle,
        child: const RespaldoCard(bare: true),
      ),
    ]);
  }
}

/// The door to Acerca de: privacy, credits (NASA's pictures of the moon and
/// the sun, among them) and version.
class _AboutRow extends StatelessWidget {
  const _AboutRow();

  @override
  Widget build(BuildContext context) => _Row(
    icon: Icons.info_outline_rounded,
    color: AppColors.lunaDim,
    title: context.l.aboutTitle,
    body: context.l.aboutCard,
    onTap: () => context.push('/acerca'),
    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
  );
}
