import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/world_session.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/session_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';
import '../../widgets/settled_fade.dart';
import 'camino_card.dart';
import 'camino_sheets.dart';
import 'rango_sheets.dart';
import 'session_sheet.dart';

/// Lighting the world while it's lived: the time counts on its own, with
/// the app closed too, and goes to its hours when it's put out.
class WorldSessionCard extends ConsumerWidget {
  const WorldSessionCard({super.key, required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(worldSessionProvider);
    final here = session != null && session.gameId == game.id;
    // Lit elsewhere: which world, if it's still kept.
    final other = session == null || here
        ? null
        : ref.watch(gameProvider(session.gameId)).value;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      onTap: here ? null : () => lightWorld(context, ref, game),
      child: AnimatedSwitcher(
        transitionBuilder: SettledFade.switching,
        duration: AppMotion.fast,
        switchInCurve: AppMotion.enter,
        switchOutCurve: AppMotion.exit,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.centerLeft,
          children: [...previous, ?current],
        ),
        child: here
            ? _Lit(
                key: const ValueKey('lit'),
                session: session,
                onEnd: () => putOutWorld(context, ref, game, session),
              )
            : _Unlit(
                key: const ValueKey('unlit'),
                elsewhere: other?.title,
                onLog: () => showSessionSheet(
                  context,
                  ref.read(libraryActionsProvider),
                  game,
                  now: ref.read(clockProvider)(),
                ),
              ),
      ),
    );
  }
}

/// Lights [game]. Another world lit is put out first, its time kept.
Future<void> lightWorld(BuildContext context, WidgetRef ref, Game game) async {
  HapticFeedback.lightImpact();
  final actions = ref.read(sessionActionsProvider);
  final lit = ref.read(worldSessionProvider);
  // Another world lit: its time is kept before this one starts.
  if (lit != null) {
    final title = ref.read(gameProvider(lit.gameId)).value?.title;
    final add = await _counts(context, actions.litFor(lit));
    // Left unanswered: that one stays lit, its time untouched.
    if (add == null) return;
    final added = await actions.end(lit, add: add);
    if (added > 0 && title != null && context.mounted) {
      showGlassSnack(
        context,
        context.l.sessionAdded(formatHours(added), title),
        icon: Icons.schedule_rounded,
      );
    }
  }
  await actions.start(game.id);
}

/// Whether [lit] goes to the world's hours. For very long, it was likely
/// left lit and forgotten: it's asked (null: left without an answer).
Future<bool?> _counts(BuildContext context, Duration lit) async {
  if (lit < longSession) return true;
  final l = context.l;
  return askGlass(
    context,
    title: l.sessionLongTitle(formatHours(sessionHours(lit))),
    message: l.sessionLongBody,
    confirm: l.sessionLongAdd,
    refuse: l.sessionLongDrop,
  );
}

/// Puts [game] out, its time to its hours.
Future<void> putOutWorld(
  BuildContext context,
  WidgetRef ref,
  Game game,
  WorldSession session,
) async {
  HapticFeedback.mediumImpact();
  final l = context.l;
  final actions = ref.read(sessionActionsProvider);
  final add = await _counts(context, actions.litFor(session));
  if (add == null || !context.mounted) return;
  // Read now: its notice's "Anotar" may be touched with this page gone.
  final library = ref.read(libraryActionsProvider);
  final clock = ref.read(clockProvider);
  final root = Navigator.of(context, rootNavigator: true);
  final way = guideOf(ref, game)?.way(game.camino?.way);
  final added = await actions.end(session, add: add);
  if (!context.mounted) return;
  // Its way written down: how far it got today. Told there, nothing more.
  if (added > 0 && game.camino != null) {
    final told = await askCamino(
      context,
      library,
      game,
      hours: added,
      clock: clock,
      way: way,
    );
    if (told || !context.mounted) return;
  }
  // With no end: whether its rank (or its place) is still the same. There,
  // its note is written too.
  if (added > 0 && game.rango != null) {
    final rango = game.rango!;
    showGlassSnack(
      context,
      l.sessionAdded(formatHours(added), game.title),
      detail: l.rangoStill(l.markName(rango, rango.here)),
      icon: Icons.schedule_rounded,
      action: l.rangoMoved,
      onAction: () async {
        // As it is now: another phone may have told it.
        final now = await library.current(game.id);
        if (now == null || !root.mounted) return;
        await tellRango(root.context, library, now, rango.kind, clock);
      },
    );
    return;
  }
  showGlassSnack(
    context,
    added > 0
        ? l.sessionAdded(formatHours(added), game.title)
        : add
        ? l.sessionTooShort
        : l.sessionLongDropped,
    icon: Icons.schedule_rounded,
    // Fresh in mind: a word about it, if there's one.
    action: added > 0 ? l.sessionNote : null,
    onAction: added > 0
        ? () async {
            final last = await library.lastSession(game.id);
            if (last == null || !root.mounted) return;
            await showSessionSheet(
              root.context,
              library,
              game,
              now: clock(),
              editing: last,
            );
          }
        : null,
  );
}

class _Unlit extends StatelessWidget {
  const _Unlit({super.key, required this.onLog, this.elsewhere});

  /// Lived without lighting it: written down by hand.
  final VoidCallback onLog;

  /// The world lit instead, if one is.
  final String? elsewhere;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final start = Semantics(
      button: true,
      label: l.sessionStart,
      hint: elsewhere == null
          ? l.sessionStartHint
          : l.sessionElsewhere(elsewhere!),
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CoverTone.of(
                context,
                AppColors.seron,
              ).withValues(alpha: 0.12),
              border: Border.all(
                color: CoverTone.of(
                  context,
                  AppColors.seron,
                ).withValues(alpha: 0.4),
              ),
            ),
            child: Icon(
              Icons.power_settings_new_rounded,
              size: 22,
              color: CoverTone.of(context, AppColors.seron),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.sessionStart,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  elsewhere == null
                      ? l.sessionStartHint
                      : l.sessionElsewhere(elsewhere!),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Row(
      children: [
        Expanded(child: start),
        IconButton(
          tooltip: l.sessionLog,
          onPressed: onLog,
          icon: const Icon(Icons.edit_calendar_rounded),
          iconSize: 20,
          color: AppColors.lunaDim,
        ),
      ],
    );
  }
}

/// Lit: how long, counting, and the way to put it out.
class _Lit extends StatelessWidget {
  const _Lit({super.key, required this.session, required this.onEnd});
  final WorldSession session;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: CoverTone.of(context, AppColors.seron),
          ),
          child: const Icon(
            Icons.power_settings_new_rounded,
            size: 22,
            color: Color(0xFF04060D),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.sessionLit.toUpperCase(), style: AppFonts.label()),
              const SizedBox(height: 2),
              RepaintBoundary(child: SessionClock(since: session.since)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          container: true,
          button: true,
          label: l.sessionEnd,
          onTap: onEnd,
          excludeSemantics: true,
          child: Pressable(
            radius: 14,
            onTap: onEnd,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: CoverTone.of(
                  context,
                  AppColors.seron,
                ).withValues(alpha: 0.14),
                border: Border.all(
                  color: CoverTone.of(
                    context,
                    AppColors.seron,
                  ).withValues(alpha: 0.5),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                l.sessionEnd,
                style: AppFonts.ui(
                  weight: FontWeight.w700,
                  color: CoverTone.of(context, AppColors.seron),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The time lit, by the second. Only this text redraws as it counts.
class SessionClock extends ConsumerStatefulWidget {
  const SessionClock({super.key, required this.since, this.style});
  final DateTime since;
  final TextStyle? style;

  @override
  ConsumerState<SessionClock> createState() => _SessionClockState();
}

class _SessionClockState extends ConsumerState<SessionClock> {
  Timer? _tick;

  // It counts only while in sight: a page under another, or a tab away,
  // leaves it still (and right again the moment it's back).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!shown) {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final text = sessionClock(now.difference(widget.since));
    final style = (widget.style ?? AppFonts.display(size: AppFontSize.headline))
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    // Its box set from outside, the same each second (its digits are all
    // as wide): a tick repaints only the numbers, on their own layer, and
    // the card around them is neither laid out nor drawn again.
    final box = _boxFor(text, style, MediaQuery.textScalerOf(context));
    return SizedBox(
      width: box.width,
      height: box.height,
      child: RepaintBoundary(
        child: Text(text, style: style, maxLines: 1, softWrap: false),
      ),
    );
  }

  String? _measured;
  Size _box = Size.zero;

  /// How big the clock reads at its length: worked out again only when it
  /// grows a digit, not every second.
  Size _boxFor(String text, TextStyle style, TextScaler scaler) {
    final shape = text.replaceAll(RegExp('[0-9]'), '0');
    final key = '$shape|${style.hashCode}|${scaler.scale(10)}';
    if (key == _measured) return _box;
    final painter = TextPainter(
      text: TextSpan(text: shape, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    _measured = key;
    _box = Size(
      painter.width.ceilToDouble() + 1,
      painter.height.ceilToDouble(),
    );
    painter.dispose();
    return _box;
  }
}
