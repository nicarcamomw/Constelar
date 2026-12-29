import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/set_aside.dart';
import '../../../l10n/l10n.dart';
import '../../state/aside_providers.dart';
import '../../state/live_watch.dart';
import '../glass/glass_controls.dart';
import '../pressable.dart';
import '../unfold.dart';

/// The mark of what doesn't interest the Controller.
const asideIcon = Icons.visibility_off_rounded;

/// Puts [t] aside and says so, with the way back at hand.
void putAside(
  BuildContext context,
  WidgetRef ref,
  Ambiente world,
  AsideTitle t,
) {
  final actions = ref.read(asideActionsProvider);
  actions.add(world, t);
  final l = context.l;
  showGlassSnack(
    context,
    l.asideDone,
    detail: t.title,
    icon: asideIcon,
    action: l.undo,
    onAction: () => actions.remove(world, t),
  );
}

/// At Explorar's foot, once there's something put aside: how many, and the
/// way to bring them back.
class AsideLink extends ConsumerWidget {
  const AsideLink({super.key, required this.world, required this.cover});

  final Ambiente world;

  /// A title's poster or cover, this wide.
  final Widget Function(AsideTitle t, double width) cover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final n = ref.watchLive(
      asideProvider(world).select((a) => a.titles.length),
    );
    return Unfold(
      open: n > 0,
      child: n == 0
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: Center(
                child: Semantics(
                  button: true,
                  label: '${l.asideTitle}, $n',
                  excludeSemantics: true,
                  child: Pressable(
                    radius: AppRadius.pill,
                    onTap: () => showGlassSheet<void>(
                      context,
                      builder: (_) => _AsideSheet(world: world, cover: cover),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            asideIcon,
                            size: 16,
                            color: AppColors.lunaFaint,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              '${l.asideTitle} · $n',
                              style: AppFonts.ui(color: AppColors.lunaDim),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _AsideSheet extends ConsumerWidget {
  const _AsideSheet({required this.world, required this.cover});
  final Ambiente world;
  final Widget Function(AsideTitle t, double width) cover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final titles = ref.watch(asideProvider(world)).titles;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l.asideTitle,
                      style: AppFonts.ui(
                        size: AppFontSize.title,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    titles.isEmpty ? l.asideNone : l.asideBody,
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: titles.length,
            itemBuilder: (context, i) =>
                _Row(titles[i], world: world, cover: cover(titles[i], 36)),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        ],
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row(this.t, {required this.world, required this.cover});
  final AsideTitle t;
  final Ambiente world;
  final Widget cover;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    button: true,
    label: context.l.asideBring(t.title),
    excludeSemantics: true,
    child: Pressable(
      radius: AppRadius.chip,
      onTap: () {
        HapticFeedback.selectionClick();
        ref.read(asideActionsProvider).remove(world, t);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            cover,
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                t.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Icon(
              Icons.visibility_rounded,
              size: 20,
              color: AmbientPalette.of(context).accent,
            ),
          ],
        ),
      ),
    ),
  );
}
