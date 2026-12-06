import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../../state/cloud_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';

/// The account: sign in with Google so the library lives in the cloud too.
/// Hidden where there's no cloud (the web preview).
class AccountSection extends ConsumerStatefulWidget {
  const AccountSection({super.key});

  @override
  ConsumerState<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends ConsumerState<AccountSection> {
  /// Google's sign-in is open: a second tap would open another.
  bool _signingIn = false;

  @override
  Widget build(BuildContext context) {
    final sync = ref.watch(syncControllerProvider);
    if (sync.phase == SyncPhase.unavailable) return const SizedBox.shrink();
    final l = context.l;
    final controller = ref.read(syncControllerProvider.notifier);
    final user = sync.user;

    Future<void> signIn() async {
      if (_signingIn) return;
      setState(() => _signingIn = true);
      try {
        await controller.signIn();
      } catch (_) {
        if (context.mounted) showGlassSnack(context, l.signInFailed);
      } finally {
        if (mounted) setState(() => _signingIn = false);
      }
    }

    final (IconData icon, Color color, String status) = switch (sync.phase) {
      SyncPhase.syncing => (
        Icons.cloud_sync_rounded,
        AppColors.seron,
        l.syncing,
      ),
      SyncPhase.synced => (
        Icons.cloud_done_rounded,
        AppColors.terminado,
        l.synced,
      ),
      SyncPhase.failed => (
        Icons.cloud_off_rounded,
        AppColors.brasa,
        l.syncFailed,
      ),
      _ => (Icons.cloud_outlined, AppColors.lunaDim, l.accountPitch),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l.accountTitle),
        GlassCard(
          onTap: sync.phase == SyncPhase.failed ? controller.syncNow : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (user != null)
                          Text(
                            user.name ?? user.email ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(
                              size: AppFontSize.title,
                              weight: FontWeight.w600,
                            ),
                          ),
                        Text(
                          status,
                          style: AppFonts.ui(
                            size: user == null
                                ? AppFontSize.body
                                : AppFontSize.caption,
                            color: user == null ? AppColors.luna : color,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (user == null)
                Center(
                  child: AnimatedOpacity(
                    opacity: _signingIn ? 0.55 : 1,
                    duration: AppMotion.fast,
                    child: SeronButton(
                      label: _signingIn ? l.signingIn : l.signInGoogle,
                      icon: _signingIn
                          ? Icons.hourglass_top_rounded
                          : Icons.login_rounded,
                      onPressed: signIn,
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    if (sync.phase != SyncPhase.syncing)
                      TextButton(
                        onPressed: controller.syncNow,
                        child: Text(
                          l.syncNow,
                          style: AppFonts.ui(color: AppColors.seron),
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: controller.signOut,
                      child: Text(
                        l.signOut,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
