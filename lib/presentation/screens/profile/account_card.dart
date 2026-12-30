import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../data/cloud/auth_service.dart';
import '../../state/cloud_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/glass/glass_snapshot.dart';
import '../../widgets/google_button.dart';
import '../../widgets/settled_fade.dart';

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

  /// The account is being deleted.
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    // Not when only built ahead, out of sight (WarmUnderCover).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && TickerMode.valuesOf(context).enabled) {
        ref.read(syncControllerProvider.notifier).warmUp();
      }
    });
  }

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
      } catch (e) {
        if (context.mounted) {
          showGlassSnack(
            context,
            '${l.signInFailed} (${signInErrorDetail(e)})',
            icon: Icons.error_outline_rounded,
            trouble: true,
          );
        }
      } finally {
        if (mounted) setState(() => _signingIn = false);
      }
    }

    Future<void> deleteAccount() async {
      final clearPhone = await showDeleteAccountDialog(context);
      if (clearPhone == null || !mounted) return;
      setState(() => _deleting = true);
      try {
        final done = await controller.deleteAccount(clearPhone: clearPhone);
        if (done && context.mounted) {
          showGlassSnack(
            context,
            l.accountDeleted,
            icon: Icons.check_circle_outline_rounded,
          );
        }
      } on WrongAccountException {
        if (context.mounted) {
          showGlassSnack(
            context,
            l.accountDeleteMismatch,
            icon: Icons.error_outline_rounded,
            trouble: true,
          );
        }
      } catch (_) {
        if (context.mounted) {
          showGlassSnack(
            context,
            l.accountDeleteFailed,
            icon: Icons.cloud_off_rounded,
            trouble: true,
          );
        }
      } finally {
        if (mounted) setState(() => _deleting = false);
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
                  child: GoogleButton(
                    label: _signingIn ? l.signingIn : l.signInGoogle,
                    busy: _signingIn,
                    onPressed: signIn,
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
        if (user != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _deleting ? null : deleteAccount,
              icon: Icon(
                _deleting
                    ? Icons.hourglass_top_rounded
                    : Icons.delete_forever_rounded,
                size: 18,
                color: AppColors.brasa,
              ),
              label: Text(
                _deleting ? l.accountDeleting : l.accountDelete,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.brasa,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Delete your account?": what goes, whether this phone's copy goes too,
/// and a last word. Null if they backed out; otherwise whether to clear the
/// phone.
Future<bool?> showDeleteAccountDialog(BuildContext context) {
  final l = context.l;
  var clearPhone = false;
  const dim = Color(0x9904060D);
  final behind = GlassSnapshot.capture(blur: AppGlass.blur);
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: l.close,
    barrierColor: dim,
    transitionDuration: AppMotion.normal,
    pageBuilder: (context, _, _) => GlassSnapshot.scope(
      photo: behind,
      dim: dim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Material(
            type: MaterialType.transparency,
            child: GlassPanel(
              padding: const EdgeInsets.all(AppSpacing.xl),
              // With large letters on a short screen, it scrolls.
              child: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.delete_forever_rounded,
                            color: AppColors.brasa,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              l.accountDeleteTitle,
                              style: AppFonts.ui(
                                size: AppFontSize.titleLg,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l.accountDeleteBody,
                        style: AppFonts.ui(
                          color: AppColors.lunaDim,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      CheckboxListTile(
                        value: clearPhone,
                        onChanged: (v) =>
                            setState(() => clearPhone = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.brasa,
                        title: Text(
                          l.accountDeleteClearPhone,
                          style: AppFonts.ui(weight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          clearPhone
                              ? l.accountDeleteClearPhoneOn
                              : l.accountDeleteClearPhoneOff,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              l.cancel,
                              style: AppFonts.ui(
                                color: AppColors.lunaDim,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          TextButton(
                            onPressed: () => Navigator.pop(context, clearPhone),
                            child: Text(
                              l.accountDeleteConfirm,
                              style: AppFonts.ui(
                                color: AppColors.brasa,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, anim, _, child) => SettledFade(
      opacity: CurvedAnimation(parent: anim, curve: AppMotion.enter),
      child: child,
    ),
  );
}
