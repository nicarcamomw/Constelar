import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/cloud/auth_service.dart';
import '../../state/cloud_providers.dart';
import '../../state/sky_providers.dart' show prefsRepositoryProvider;
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../../l10n/l10n.dart';

const _seenKey = 'welcome_seen';

/// The first time the app opens with the cloud there and nobody signed in:
/// a welcome that offers Google's sign-in, or going on without an account.
/// Shown once; Perfil → Cuenta signs in any time after.
Future<void> maybeShowWelcome(BuildContext context, WidgetRef ref) async {
  if (!ref.read(authServiceProvider).available) return;
  final prefs = ref.read(prefsRepositoryProvider);
  if (await prefs.watch(_seenKey).first == 'yes') return;
  // Who's signed in is only known once Firebase answers.
  final CloudUser? user;
  try {
    user = await ref.read(cloudUserProvider.future);
  } catch (_) {
    return;
  }
  if (user != null) {
    await prefs.set(_seenKey, 'yes');
    return;
  }
  if (!context.mounted) return;
  await prefs.set(_seenKey, 'yes');
  if (!context.mounted) return;
  await showGlassSheet<void>(context, builder: (_) => const WelcomeSheet());
}

class WelcomeSheet extends ConsumerStatefulWidget {
  const WelcomeSheet({super.key});

  @override
  ConsumerState<WelcomeSheet> createState() => _WelcomeSheetState();
}

class _WelcomeSheetState extends ConsumerState<WelcomeSheet> {
  bool _signingIn = false;

  /// Why the last try failed, small under the button.
  String? _failure;

  Future<void> _signIn() async {
    if (_signingIn) return;
    setState(() {
      _signingIn = true;
      _failure = null;
    });
    try {
      final user = await ref.read(syncControllerProvider.notifier).signIn();
      if (!mounted) return;
      if (user != null) {
        Navigator.pop(context);
        showGlassSnack(
          context,
          context.l.welcomeSignedIn(user.name ?? user.email ?? ''),
        );
        return;
      }
    } catch (e) {
      if (mounted) setState(() => _failure = signInErrorDetail(e));
    }
    if (mounted) setState(() => _signingIn = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget point(IconData icon, Color color, String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
            ),
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: Icon(
            Icons.auto_awesome_rounded,
            size: 40,
            color: AppColors.seron,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l.welcomeTitle,
          textAlign: TextAlign.center,
          style: AppFonts.display(size: AppFontSize.headline),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.welcomeBody,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
        ),
        const SizedBox(height: AppSpacing.xl),
        point(
          Icons.cloud_done_rounded,
          AppColors.terminado,
          l.welcomePointCloud,
        ),
        point(Icons.phonelink_rounded, AppColors.astral, l.welcomePointPhones),
        point(
          Icons.lock_outline_rounded,
          AppColors.completo,
          l.welcomePointPrivate,
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: AnimatedOpacity(
            opacity: _signingIn ? 0.55 : 1,
            duration: AppMotion.fast,
            child: SeronButton(
              label: _signingIn ? l.signingIn : l.signInGoogle,
              icon: _signingIn
                  ? Icons.hourglass_top_rounded
                  : Icons.login_rounded,
              onPressed: _signIn,
            ),
          ),
        ),
        if (_failure != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.signInFailed,
            textAlign: TextAlign.center,
            style: AppFonts.ui(color: AppColors.brasa),
          ),
          Text(
            _failure!,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton(
            onPressed: _signingIn ? null : () => Navigator.pop(context),
            child: Text(
              l.welcomeSkip,
              style: AppFonts.ui(
                color: AppColors.lunaDim,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Text(
          l.welcomeLater,
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaFaint,
          ),
        ),
      ],
    );
  }
}
