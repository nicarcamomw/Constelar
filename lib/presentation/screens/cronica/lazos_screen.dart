import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/duelos.dart';
import '../../../domain/lore/hermandades.dart';
import '../../../domain/lore/lazos.dart';
import '../../../domain/lore/mapa_lazos.dart';
import '../../../domain/usurpadores/casa.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/lore/lore_page.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import 'duelo_screen.dart';
import 'hermandad_screen.dart';
import 'lazo_screen.dart';

/// What the screen shows: the map, the duels or the brotherhoods.
enum LazosView { mapa, duelos, hermandades }

extension LazoColor on LazoKind {
  Color get color => switch (this) {
    LazoKind.amor => SunnyColors.alba,
    LazoKind.familia => AppColors.completo,
    LazoKind.rivalidad => AppColors.brasa,
    LazoKind.maestro => AppColors.seron,
    LazoKind.deuda => AppColors.terminado,
    LazoKind.pacto => AppColors.astral,
  };
}

/// Who is who to whom: the 39 as one constellation, each joined to the
/// others by its Lazos; and beside it, their duels and brotherhoods.
class LazosScreen extends ConsumerStatefulWidget {
  const LazosScreen({super.key, this.view = LazosView.mapa});
  final LazosView view;

  @override
  ConsumerState<LazosScreen> createState() => _LazosScreenState();
}

class _LazosScreenState extends ConsumerState<LazosScreen> {
  late var _view = widget.view;

  /// The kind of Lazo picked out on the map, or all of them.
  LazoKind? _kind;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final (intro, open, total, said) = switch (_view) {
      LazosView.mapa => (
        l.lazosMapIntro,
        Lazos.all.where((z) => z.openWith(earned)).length,
        Lazos.all.length,
        l.lazosProgress,
      ),
      LazosView.duelos => (
        l.duelosIntro,
        Duelos.all.where((d) => d.openWith(earned)).length,
        Duelos.all.length,
        l.duelosProgress,
      ),
      LazosView.hermandades => (
        l.hermandadesIntro,
        Hermandades.all.where((h) => h.openWith(earned)).length,
        Hermandades.all.length,
        l.hermandadesProgress,
      ),
    };

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 53),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 76,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final v in LazosView.values)
                    GlassChip(
                      label: switch (v) {
                        LazosView.mapa => l.lazosMapTab,
                        LazosView.duelos => l.duelosTitle,
                        LazosView.hermandades => l.hermandadesTitle,
                      },
                      icon: switch (v) {
                        LazosView.mapa => Icons.hub_outlined,
                        LazosView.duelos => Icons.flash_on_rounded,
                        LazosView.hermandades => Icons.groups_rounded,
                      },
                      selected: _view == v,
                      onTap: () => setState(() => _view = v),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                intro,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                said(open, total),
                style: AppFonts.label(color: AppColors.astral),
              ),
              if (Localizations.localeOf(context).languageCode != 'es') ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l.cronicaSpanishOnly,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              ...switch (_view) {
                LazosView.mapa => [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final k in LazoKind.values)
                        GlassChip(
                          label: l.lazoKind(k),
                          color: k.color,
                          legend: true,
                          count: Lazos.all.where((z) => z.kind == k).length,
                          selected: _kind == k,
                          onTap: () =>
                              setState(() => _kind = _kind == k ? null : k),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: _LazosMap(earned: earned, kind: _kind),
                    ),
                  ),
                ],
                LazosView.duelos => [
                  for (final d in Duelos.all) DueloTile(duelo: d),
                ],
                LazosView.hermandades => [
                  for (final h in Hermandades.all) HermandadTile(hermandad: h),
                ],
              },
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: l.lazosTitle),
        ],
      ),
    );
  }
}

/// The map: Sunny's own above, Tsuki's own below, and the lines between
/// them. A line is lit once both its ends are earned.
class _LazosMap extends ConsumerStatefulWidget {
  const _LazosMap({required this.earned, required this.kind});
  final Set<String> earned;
  final LazoKind? kind;

  @override
  ConsumerState<_LazosMap> createState() => _LazosMapState();
}

class _LazosMapState extends ConsumerState<_LazosMap> {
  /// The one being looked at: its lines stay lit, the rest step back.
  String? _picked;

  Future<void> _pick(Usurpador u) async {
    setState(() => _picked = u.id);
    await showGlassSheet<void>(
      context,
      builder: (_) => _TiesSheet(usurpador: u),
    );
    if (mounted) setState(() => _picked = null);
  }

  bool _lit(Lazo z) =>
      (_picked == null || z.involves(_picked!)) &&
      (widget.kind == null || z.kind == widget.kind);

  @override
  Widget build(BuildContext context) {
    final lore = loreOf(context, ref);
    final all = _picked == null && widget.kind == null;
    final standing = {
      ?_picked,
      for (final z in Lazos.all)
        if (_lit(z)) ...[z.a, z.b],
    };
    Widget side(String text, IconData icon, Color color) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(text.toUpperCase(), style: AppFonts.label(color: color)),
        ),
      ],
    );

    return Column(
      children: [
        side(context.l.lazosMapSunny, Icons.wb_sunny_rounded, SunnyColors.sol),
        LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final face = w * 0.118;
            // As wide as the space each one has: the name fits under it and
            // a finger finds it.
            final cell = w * 0.17;
            return SizedBox(
              width: w,
              height: w * MapaLazos.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _LinesPainter(
                          earned: widget.earned,
                          picked: _picked,
                          kind: widget.kind,
                        ),
                      ),
                    ),
                  ),
                  for (final u in UsurpadorCatalog.all)
                    if (MapaLazos.places[u.id] case (final x, final y))
                      Positioned(
                        left: x * w - cell / 2,
                        top: y * w - face / 2,
                        width: cell,
                        child: _Star(
                          usurpador: u,
                          name: widget.earned.contains(u.id)
                              ? lore.name(u)
                              : null,
                          size: face,
                          dim: !all && !standing.contains(u.id),
                          onTap: () => _pick(u),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
        side(context.l.lazosMapTsuki, Icons.nightlight_round, AppColors.seron),
      ],
    );
  }
}

/// One of them on the map. [name] is null while it hasn't been earned.
class _Star extends StatelessWidget {
  const _Star({
    required this.usurpador,
    required this.name,
    required this.size,
    required this.dim,
    required this.onTap,
  });

  final Usurpador usurpador;
  final String? name;
  final double size;
  final bool dim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: name ?? context.l.unknownUsurpador,
    excludeSemantics: true,
    onTap: onTap,
    child: AnimatedOpacity(
      opacity: dim ? 0.25 : 1,
      duration: AppMotion.fast,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: Column(
          children: [
            FaceOrUnknown(
              usurpador: usurpador,
              known: name != null,
              size: size,
            ),
            // Fixed to the map, as the faces are: it's read with them, and
            // the sheet says it again at the reader's own size.
            Text(
              name ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style:
                  AppFonts.ui(
                    size: math.max(8, size * 0.2),
                    color: AppColors.lunaDim,
                    // A line may leave from right under it.
                  ).copyWith(
                    shadows: const [
                      Shadow(color: AppColors.vacio, blurRadius: 3),
                      Shadow(color: AppColors.vacio, blurRadius: 3),
                    ],
                  ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter({
    required this.earned,
    required this.picked,
    required this.kind,
  });

  final Set<String> earned;
  final String? picked;
  final LazoKind? kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // Where the two houses meet.
    final y = MapaLazos.horizon * w;
    final horizon = Rect.fromLTWH(0, y, w, 1);
    canvas.drawRect(
      horizon,
      Paint()
        ..shader = LinearGradient(
          colors: [
            SunnyColors.sol.withValues(alpha: 0),
            SunnyColors.sol.withValues(alpha: 0.35),
            AppColors.seron.withValues(alpha: 0.35),
            AppColors.seron.withValues(alpha: 0),
          ],
        ).createShader(horizon),
    );
    for (final z in Lazos.all) {
      final a = MapaLazos.places[z.a], b = MapaLazos.places[z.b];
      if (a == null || b == null) continue;
      final p = Offset(a.$1 * w, a.$2 * w), q = Offset(b.$1 * w, b.$2 * w);
      final back =
          (picked != null && !z.involves(picked!)) ||
          (kind != null && z.kind != kind);
      final open = z.openWith(earned);
      final strength = back ? 0.06 : (open ? 0.9 : 0.32);
      if (open && !back) {
        canvas.drawLine(
          p,
          q,
          Paint()
            ..color = z.kind.color.withValues(alpha: 0.18)
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.drawLine(
        p,
        q,
        Paint()
          ..color = z.kind.color.withValues(alpha: strength)
          ..strokeWidth = open ? 2 : 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.picked != picked ||
      old.kind != kind ||
      old.earned.length != earned.length;
}

/// Everything that ties one of them to the rest.
class _TiesSheet extends ConsumerWidget {
  const _TiesSheet({required this.usurpador});
  final Usurpador usurpador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = usurpador;
    final l = context.l;
    final lore = loreOf(context, ref);
    final known = ref.watch(earnedByIdProvider).containsKey(u.id);
    final duels = Duelos.of(u.id);
    final brothers = Hermandades.of(u.id);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            FaceOrUnknown(usurpador: u, known: known, size: 56),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    known ? lore.name(u) : l.unknownUsurpador,
                    style: AppFonts.display(size: AppFontSize.headline),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [RarityBadge(u.rarity), CasaTag(u.casa)],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: SeeAll(
            label: l.lazosSeeOne,
            color: u.rarity.color,
            tall: true,
            onTap: () => context.push('/usurpador/${u.id}'),
          ),
        ),
        SectionLabel(l.lazosTitle),
        for (final z in Lazos.of(u.id)) LazoTile(lazo: z),
        if (duels.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SectionLabel(l.duelosTitle),
          for (final d in duels) DueloTile(duelo: d),
        ],
        if (brothers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SectionLabel(l.hermandadesTitle),
          for (final h in brothers) HermandadTile(hermandad: h),
        ],
      ],
    );
  }
}

/// Which of the two lights a Usurpador belongs to.
class CasaTag extends StatelessWidget {
  const CasaTag(this.casa, {super.key});
  final Casa casa;

  @override
  Widget build(BuildContext context) {
    final (icon, color, said) = switch (casa) {
      Casa.tsuki => (
        Icons.nightlight_round,
        AppColors.seron,
        context.l.casaTsuki,
      ),
      Casa.sunny => (
        Icons.wb_sunny_rounded,
        SunnyColors.sol,
        context.l.casaSunny,
      ),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            said,
            style: AppFonts.ui(size: AppFontSize.caption, color: color),
          ),
        ),
      ],
    );
  }
}
