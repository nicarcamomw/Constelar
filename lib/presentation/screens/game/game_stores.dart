import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/pressable.dart';

/// The stores a platform buys from: PC and the Deck from the PC stores,
/// each console from its own, a phone from either phone store.
bool storeServes(StoreKind store, String? platform) {
  final p = platform?.toLowerCase();
  if (p == null) return false;
  return switch (store) {
    StoreKind.steam ||
    StoreKind.epic ||
    StoreKind.gog ||
    StoreKind.itch => p == 'pc' || p == 'steam deck',
    StoreKind.playstation => p.startsWith('playstation'),
    StoreKind.xbox => p.startsWith('xbox') || p == 'pc',
    StoreKind.nintendo => p.startsWith('switch'),
    StoreKind.apple || StoreKind.google => p == 'móvil',
  };
}

/// A store by its own name: names, not words, so never translated.
String storeName(StoreKind store) => switch (store) {
  StoreKind.steam => 'Steam',
  StoreKind.epic => 'Epic Games Store',
  StoreKind.gog => 'GOG',
  StoreKind.nintendo => 'Nintendo eShop',
  StoreKind.playstation => 'PlayStation Store',
  StoreKind.xbox => 'Microsoft Store',
  StoreKind.apple => 'App Store',
  StoreKind.google => 'Google Play',
  StoreKind.itch => 'itch.io',
};

/// What a store sells for, as an icon (no brand marks).
IconData _storeIcon(StoreKind store) => switch (store) {
  StoreKind.steam ||
  StoreKind.epic ||
  StoreKind.gog ||
  StoreKind.itch => Icons.desktop_windows_rounded,
  StoreKind.playstation || StoreKind.xbox => Icons.sports_esports_rounded,
  StoreKind.nintendo => Icons.videogame_asset_rounded,
  StoreKind.apple || StoreKind.google => Icons.smartphone_rounded,
};

/// Where to get the world: its page on each store IGDB links, the ones
/// for the Controller's platform first and lit. A tap opens the store.
class StoresCard extends StatelessWidget {
  const StoresCard({super.key, required this.stores, this.platform});

  final List<GameStore> stores;

  /// The Controller's platform for it, as in [Catalog.platforms].
  final String? platform;

  @override
  Widget build(BuildContext context) {
    if (stores.isEmpty) return const SizedBox.shrink();
    final l = context.l;
    final yours = [
      for (final s in stores)
        if (storeServes(s.store, platform)) s,
    ];
    final rest = [
      for (final s in stores)
        if (!yours.contains(s)) s,
    ];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.storefront_rounded,
                size: 15,
                color: CoverTone.of(context, AppColors.seron),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  l.storesTitle.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (yours.isNotEmpty) ...[
            Text(
              l.storesYours(l.platform(platform!)),
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
            const SizedBox(height: AppSpacing.xs + 2),
            _Pills(stores: yours, lit: true),
            if (rest.isNotEmpty) const SizedBox(height: AppSpacing.sm),
          ],
          if (rest.isNotEmpty) _Pills(stores: rest, lit: false),
        ],
      ),
    );
  }
}

class _Pills extends StatelessWidget {
  const _Pills({required this.stores, required this.lit});
  final List<GameStore> stores;
  final bool lit;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [for (final s in stores) _StorePill(store: s, lit: lit)],
  );
}

class _StorePill extends StatelessWidget {
  const _StorePill({required this.store, required this.lit});
  final GameStore store;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final color = lit
        ? CoverTone.of(context, AppColors.seron)
        : AppColors.lunaDim;
    final name = storeName(store.store);
    return Semantics(
      link: true,
      label: name,
      excludeSemantics: true,
      child: Pressable(
        radius: 12,
        onTap: () => launchUrl(store.url, mode: LaunchMode.externalApplication),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: lit ? color.withValues(alpha: 0.1) : const Color(0x0DBFD6FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: lit
                  ? color.withValues(alpha: 0.35)
                  : const Color(0x1ABFD6FF),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm + 2,
              AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_storeIcon(store.store), size: 16, color: color),
                const SizedBox(width: AppSpacing.xs + 2),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.body,
                      weight: FontWeight.w600,
                      color: lit ? AppColors.luna : AppColors.lunaDim,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.north_east_rounded, size: 14, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
