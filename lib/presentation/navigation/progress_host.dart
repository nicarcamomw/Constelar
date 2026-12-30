import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/logic/seron.dart';
import '../../domain/lore/cronica.dart';
import '../../domain/lore/cronica_sunny.dart';
import '../../domain/progress/avatar_frame.dart';
import '../../domain/repositories/seron_repository.dart' show EarnedTrophy;
import '../../domain/ambiente/ambiente.dart';
import '../../domain/stats/metas.dart';
import '../screens/metas/meta_line.dart' show MetaLook;
import '../state/motion_providers.dart' show skyMoodKeeperProvider;
import '../state/metas_providers.dart';
import '../../domain/travesias/travesia.dart';
import '../../domain/usurpadores/usurpador.dart';
import '../../domain/usurpadores/usurpador_catalog.dart';
import '../state/app_shortcuts_providers.dart';
import '../state/home_widget_providers.dart';
import '../state/ambiente_providers.dart';
import '../state/cloud_providers.dart';
import '../state/estrenos_providers.dart';
import '../state/library_providers.dart';
import '../state/capsule_providers.dart';
import '../widgets/capsule_card.dart' show showOpenedCapsule;
import '../state/racha_relay_providers.dart';
import '../state/seron_providers.dart';
import '../state/sky_providers.dart';
import '../state/travesia_providers.dart';
import '../state/words_left.dart';
import '../widgets/glass/glass.dart';
import '../widgets/glass/glass_controls.dart';
import '../widgets/glass/top_notice.dart';
import '../widgets/sky/sky_palette.dart';
import '../widgets/usurpador/framed_avatar.dart';
import '../../l10n/l10n.dart';
import '../../domain/progress/level_rewards.dart';

/// Sits above the router, so it's awake on every screen: keeps the Seron
/// ledger and the trophy case in step with the library, and opens the
/// "trofeo ganado" reveal as soon as a Usurpador is earned. Also hands the
/// sky the Controller wears to every screen.
class ProgressHost extends ConsumerStatefulWidget {
  const ProgressHost({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<ProgressHost> createState() => _ProgressHostState();
}

class _ProgressHostState extends ConsumerState<ProgressHost> {
  final _inner = GlobalKey();

  /// A place under the notices' layer and the ambiente, to tell them from.
  BuildContext get _here => _inner.currentContext ?? context;

  /// The trophy whose reveal is open; one at a time.
  String? _showing;

  /// A rank reached while a reveal is open: its frame is offered after it.
  Rank? _rankAfter;

  /// The level and rank last told to the Controller ("12:archivista"), so
  /// a rise is told once. Null until read; empty if never stored.
  static const _seenKey = 'seen_standing';
  (int, Rank)? _seen;
  bool _seenRead = false;

  /// Sunny's level last told, the same way.
  static const _seenSolenKey = 'seen_solen_level';
  int? _seenSolen;

  /// Notices of a level, by world: one still waiting its turn as another
  /// level comes is told as that one.
  static const _aboutTsuki = 'level-tsuki', _aboutSunny = 'level-sunny';

  /// The level before the one a waiting notice tells of, by its [about].
  final _risenFrom = <String, int>{};

  /// Where the level notice [about] counts from, having last seen [seen].
  int _from(String about, int seen) => _risenFrom[about] =
      topNoticeWaiting(about) ? _risenFrom[about] ?? seen : seen;
  bool _seenSolenRead = false;

  /// Midnight, while the app is open; asleep behind others its time stands
  /// still, so it looks again on coming back.
  Timer? _midnight;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onResume: () {
        _turnThePage();
        ref.read(syncControllerProvider.notifier).resumed();
      },
    );
    _waitForMidnight();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(ref.read(pendingRevealProvider)),
    );
    _readSeen();
    _readSeenSolen();
    // Another account took the phone, or it was emptied: what the last
    // Controller was told of isn't the next one's.
    _forgetting = [
      _whenGone(_seenKey, () => _seen = null),
      _whenGone(_seenSolenKey, () => _seenSolen = null),
    ];
  }

  late final List<StreamSubscription<String?>> _forgetting;

  /// Calls [forget] when what was kept under [key] is taken away.
  StreamSubscription<String?> _whenGone(String key, VoidCallback forget) {
    String? last;
    return ref.read(prefsRepositoryProvider).watch(key).listen((raw) {
      if (raw == null && last != null) forget();
      last = raw;
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _midnight?.cancel();
    for (final s in _forgetting) {
      s.cancel().ignore();
    }
    _life.dispose();
    super.dispose();
  }

  void _waitForMidnight() {
    _midnight?.cancel();
    final now = ref.read(clockProvider)();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      next.difference(now) + const Duration(seconds: 1),
      _turnThePage,
    );
  }

  /// A new day, if it is one: the streak and the Travesías are read again.
  /// The greeting is looked at too: its timer may have slept with the phone.
  /// And the launch days, if they're old: Android may keep the app asleep
  /// for days, and they were only asked for when it was opened anew.
  void _turnThePage() {
    ref.read(hourTurnProvider.notifier).check();
    ref.read(estrenosRefresherProvider).refreshIfStale().ignore();
    if (!DateUtils.isSameDay(
      ref.read(todayProvider),
      ref.read(clockProvider)(),
    )) {
      ref.invalidate(todayProvider);
    }
    _waitForMidnight();
  }

  Future<void> _readSeenSolen() async {
    try {
      final raw = await ref
          .read(prefsRepositoryProvider)
          .watch(_seenSolenKey)
          .first;
      _seenSolen = int.tryParse(raw ?? '');
    } catch (_) {
      // Without the memory, the next rise just isn't told.
    }
    _seenSolenRead = true;
    if (mounted) _riseSunny(ref.read(solenStandingProvider));
  }

  /// Levels that come with a library landing from the cloud were reached
  /// before, on another phone: remembered, not told again.
  bool get _arriving => ref.read(syncControllerProvider).arriving;

  /// Both worlds at the top: the Controller can transcend.
  bool _transcends(int tsuki, int sunny) =>
      tsuki >= Cronica.finalLevel && sunny >= Cronica.finalLevel;

  /// "Sunny subió al Nv. 12", once per level, with the chapter it lit on the
  /// white wall; at the very top, the way to transcend.
  void _riseSunny(SeronStanding s) {
    if (!_seenSolenRead ||
        !mounted ||
        !ref.read(solenEntriesProvider).hasValue) {
      return;
    }
    final seen = _seenSolen;
    if (seen != null && s.level <= seen) return;
    _seenSolen = s.level;
    ref.read(prefsRepositoryProvider).set(_seenSolenKey, '${s.level}');
    if (seen == null || s.level <= 1 || _arriving) return;
    final tsuki = ref.read(seronStandingProvider).level;
    final top = _transcends(tsuki, s.level);
    final l = context.l;
    final from = _from(_aboutSunny, seen);
    final star = LevelRewards.giftBetween(from, s.level) != null;
    // A movie can bring two levels at once: the last chapter either of them
    // lit, not only one lit exactly here.
    final lit = CronicaSunny.openAt(s.level);
    final chapter = lit > CronicaSunny.openAt(from) ? lit - 1 : null;
    showGlassSnack(
      _here,
      top ? l.transcendMaxReached : l.solenLevelUp(s.level),
      icon: top
          ? Icons.workspace_premium_rounded
          : chapter != null
          ? Icons.menu_book_rounded
          : star
          ? Icons.star_rounded
          : Icons.arrow_upward_rounded,
      detail: top
          ? null
          : chapter != null
          ? l.levelGiftPared
          : star
          ? l.levelGiftStar
          : null,
      action: top
          ? l.transcendTitle
          : chapter != null
          ? l.paredTitle
          : null,
      actionIcon: !top && chapter != null ? Icons.arrow_forward_rounded : null,
      onAction: () =>
          widget.router.push(top ? '/trascender' : '/pared/${chapter ?? 0}'),
      replace: false,
      about: _aboutSunny,
      accent: SunnyColors.sol,
      background: SunnyColors.penumbra,
    );
  }

  Future<void> _readSeen() async {
    try {
      final raw = await ref.read(prefsRepositoryProvider).watch(_seenKey).first;
      final parts = raw?.split(':');
      if (parts != null && parts.length == 2) {
        _seen = (
          int.tryParse(parts[0]) ?? 1,
          Rank.values.firstWhere(
            (r) => r.name == parts[1],
            orElse: () => Rank.controlador,
          ),
        );
      }
    } catch (_) {
      // Without the memory, the next rise just isn't told.
    }
    _seenRead = true;
    if (mounted) _rise(ref.read(seronStandingProvider));
  }

  /// "Subiste a Nv. 12", or for a new rank, its frame to wear. The first
  /// time ever, it only remembers where the Controller stands.
  void _rise(SeronStanding s) {
    if (!_seenRead || !mounted || !ref.read(seronEntriesProvider).hasValue) {
      return;
    }
    final seen = _seen;
    if (seen != null && s.level <= seen.$1 && s.rank.index <= seen.$2.index) {
      return;
    }
    _seen = (s.level, s.rank);
    ref
        .read(prefsRepositoryProvider)
        .set(_seenKey, '${s.level}:${s.rank.name}');
    if (seen == null || _arriving) return;
    if (s.rank.index > seen.$2.index) {
      if (_showing != null) {
        _rankAfter = s.rank;
      } else {
        _tellRank(s.rank);
      }
    } else {
      // After whatever is being told (a Travesía that paid for this level).
      // A world can bring several levels at once: the last chapter any of
      // them lit.
      final open = Cronica.openAt(s.level);
      final from = _from(_aboutTsuki, seen.$1);
      final lit = open > Cronica.openAt(from)
          ? Cronica.chapters[open - 1]
          : null;
      final gift = LevelRewards.giftBetween(from, s.level);
      final l = context.l;
      final transcends = _transcends(
        s.level,
        ref.read(solenStandingProvider).level,
      );
      showGlassSnack(
        _here,
        transcends ? context.l.transcendMaxReached : l.levelUp(s.level),
        icon: transcends
            ? Icons.workspace_premium_rounded
            : lit != null
            ? Icons.menu_book_rounded
            : gift != null
            ? Icons.star_rounded
            : Icons.arrow_upward_rounded,
        detail: transcends
            ? null
            : lit != null
            ? l.levelGiftChapter
            : gift != null
            ? l.levelGiftStar
            : null,
        // The Crónica a tap away: an arrow, not a long word button.
        action: transcends
            ? context.l.transcendTitle
            : lit != null
            ? context.l.cronicaTitle
            : null,
        actionIcon: !transcends && lit != null
            ? Icons.arrow_forward_rounded
            : null,
        onAction: () => widget.router.push(
          transcends ? '/trascender' : '/cronica/${lit?.index ?? 0}',
        ),
        replace: false,
        about: _aboutTsuki,
      );
    }
  }

  /// Pushes [path] and waits until its page is gone, however it went: its
  /// own "Después", or the app taken elsewhere under it (a phone notice, the
  /// home widget), which the router never tells the one who pushed.
  Future<void> _pushUntilGone(String path) async {
    final delegate = widget.router.routerDelegate;
    final gone = Completer<void>();
    var seen = false;
    void look() {
      final there = delegate.currentConfiguration.matches.any(
        (m) => m.matchedLocation == path,
      );
      seen |= there;
      if (seen && !there && !gone.isCompleted) gone.complete();
    }

    delegate.addListener(look);
    try {
      await Future.any([widget.router.push<void>(path), gone.future]);
    } finally {
      delegate.removeListener(look);
    }
  }

  void _tellRank(Rank rank) {
    final nav = widget.router.routerDelegate.navigatorKey.currentContext;
    if (nav == null) return;
    showGlassSheet<void>(
      nav,
      builder: (_) => SingleChildScrollView(child: _RankUpSheet(rank: rank)),
    );
  }

  /// Trophies already told of: one of them may still read as unseen for a
  /// moment, until the trophy case hears of it. One no longer in the case
  /// (the phone was emptied, or another account took it) is forgotten:
  /// earned again it's told again, instead of holding up all after it.
  final _told = <String>{};

  /// Shows [u]'s reveal, and only that one: however many came at once (a
  /// big library on its first day), leaving it leaves the others in the
  /// vitrina, not one more reveal after another.
  Future<void> _reveal(Usurpador? u) async {
    if (u == null || _showing != null || _told.contains(u.id) || !mounted) {
      return;
    }
    _showing = u.id;
    final trophies = ref.read(trophyRepositoryProvider);
    _told.add(u.id);
    trophies.markSeen(u.id, ref.read(clockProvider)()).ignore();
    // Its moment, alone: a level reached with it is told after.
    holdTopNotices();
    await _pushUntilGone('/trofeo/${u.id}');
    releaseTopNotices();
    if (!mounted) return;
    if (_rankAfter case final rank?) {
      _rankAfter = null;
      _tellRank(rank);
    }
    final at = ref.read(clockProvider)();
    final others = [
      for (final t
          in ref.read(earnedTrophiesProvider).value ?? const <EarnedTrophy>[])
        // One only a newer version knows waits for the update.
        if (t.seenAt == null &&
            !_told.contains(t.id) &&
            UsurpadorCatalog.byId(t.id) != null)
          t.id,
    ];
    _told.addAll(others);
    _showing = null;
    for (final id in others) {
      await trophies.markSeen(id, at);
    }
  }

  /// "Travesía cumplida", once per Travesía.
  void _notice(Travesia? t) {
    if (t == null || !mounted) return;
    ref
        .read(travesiaRepositoryProvider)
        .markSeen(t.id, ref.read(clockProvider)());
    showGlassSnack(
      _here,
      icon: Icons.flag_rounded,
      context.l.travesiaDone(t, formatSeron(t.reward)),
      // After what's being told: the episode or the status that completed it
      // is still offering its "Deshacer".
      news: true,
      // Paid in Solen: it says so in Sunny's colors, wherever it's told.
      accent: t.isSunny ? SunnyColors.sol : null,
      background: t.isSunny ? SunnyColors.penumbra : null,
    );
  }

  /// The goals told since the app opened: one may still read as untold for
  /// a moment. Once it's saved as told, or gone, it's forgotten: set anew,
  /// it's told anew.
  final _metasTold = <Meta>{};

  /// "Meta cumplida", once per goal.
  void _metaReached(Meta? m) {
    if (m == null || !mounted || !_metasTold.add(m)) return;
    ref.read(metasActionsProvider).told(m).ignore();
    final l = context.l;
    final sunny = m.kind.ambiente == Ambiente.sunny;
    showGlassSnack(
      _here,
      icon: Icons.flag_rounded,
      l.metaDoneNotice(m.kind.name(l), m.kind.amount(m.target)),
      news: true,
      accent: sunny ? SunnyColors.sol : null,
      background: sunny ? SunnyColors.penumbra : null,
    );
  }

  /// "Tu cápsula de Hades se abrió", as its title is finished, with its
  /// words a tap away.
  void _capsuleOpened(KeptCapsule c) {
    if (!mounted || _arriving) return;
    final l = context.l;
    showGlassSnack(
      _here,
      l.capsuleOpenedNotice(c.title),
      icon: Icons.hourglass_bottom_rounded,
      news: true,
      action: l.capsuleRead,
      onAction: () {
        final nav = widget.router.routerDelegate.navigatorKey.currentContext;
        if (nav == null) return;
        showOpenedCapsule(nav, title: c.title, capsule: c.capsule);
      },
      accent: c.sunny ? SunnyColors.sol : null,
      background: c.sunny ? SunnyColors.penumbra : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the cloud sync alive while the app runs.
    ref.listen(syncControllerProvider, (_, _) {});
    ref.watch(progressKeeperProvider);
    ref.watch(homeWidgetKeeperProvider);
    ref.watch(appShortcutsKeeperProvider);
    ref.watch(skyMoodKeeperProvider);
    ref.watch(rachaRelayKeeperProvider);
    ref.watch(travesiaKeeperProvider);
    // Read as the app opens: there by the time a sheet asks.
    ref.watch(wordsLeftProvider);
    ref.listen(earnedTrophiesProvider, (_, now) {
      final trophies = now.value;
      if (trophies == null) return;
      final there = {for (final t in trophies) t.id};
      _told.removeWhere((id) => !there.contains(id));
    });
    ref.listen(metasProvider, (_, now) {
      final there = now.all.toSet();
      _metasTold.removeWhere((m) => !there.contains(m));
    });
    ref.listen(pendingRevealProvider, (_, u) => _reveal(u));
    ref.listen(seronStandingProvider, (_, s) => _rise(s));
    ref.listen(solenStandingProvider, (_, s) => _riseSunny(s));
    ref.listen(metaDueProvider, (_, m) => _metaReached(m));
    ref.listen(
      capsulesProvider,
      (was, now) => justOpened(was, now).forEach(_capsuleOpened),
    );
    ref.listen(pendingTravesiaNoticeProvider, (prev, t) {
      if (t?.id != prev?.id) _notice(t);
    });
    return AmbientScope(
      ambiente: ref.watch(shownAmbienteProvider),
      child: SkyThemeScope(
        theme: ref.watch(skyThemeProvider),
        // The notices drop in over everything; told from here, they look
        // up from inside it (and in the ambiente's own colors).
        child: TopNoticeLayer(
          child: KeyedSubtree(key: _inner, child: widget.child),
        ),
      ),
    );
  }
}

/// A new rank: its name, and the frame it opened, ready to wear.
class _RankUpSheet extends ConsumerWidget {
  const _RankUpSheet({required this.rank});
  final Rank rank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frame = AvatarFrame.of(rank);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l.rankUpTitle,
            style: AppFonts.label(color: frame.color)
                .copyWith(letterSpacing: 4),
          ),
          const SizedBox(height: AppSpacing.lg),
          FramedAvatar(size: 84, frame: frame),
          const SizedBox(height: AppSpacing.lg),
          Text(
            context.l.rank(rank),
            style: AppFonts.display(size: AppFontSize.hero - 8),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.l.rankUpFrame(context.l.frame(frame)),
            textAlign: TextAlign.center,
            style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.xl),
          SeronButton(
            label: context.l.wearFrame,
            icon: Icons.auto_awesome_rounded,
            onPressed: () {
              ref.read(frameActionsProvider).wear(frame);
              Navigator.pop(context);
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.l.later,
              style: AppFonts.ui(color: AppColors.lunaDim),
            ),
          ),
        ],
      ),
    );
  }
}
