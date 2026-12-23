import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/starfield.dart';

/// The app's public pages (functions/src/index.ts, `cuenta`): the same ones
/// Google Play links to.
const accountPageUrl =
    'https://us-central1-constelar-mw.cloudfunctions.net/cuenta';
const privacyPolicyUrl = '$accountPageUrl/privacidad';

/// The installed version, with its build: "0.1.1 (277)". What a Controller
/// is asked for when something fails.
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// The policy, in the browser. It's written in Spanish and in English, which
/// every other language gets.
Future<void> openPrivacyPolicy(BuildContext context) {
  final spanish = Localizations.localeOf(context).languageCode == 'es';
  return openLink(context, spanish ? privacyPolicyUrl : '$privacyPolicyUrl#en');
}

/// Opens [url] outside the app, or says it couldn't.
Future<void> openLink(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    opened = false;
  }
  if (opened || !context.mounted) return;
  showGlassSnack(
    context,
    context.l.linkFailed,
    icon: Icons.link_off_rounded,
    trouble: true,
  );
}

/// Acerca de: what Constelar keeps of the Controller, whom it owes what it
/// shows, and which version this is.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final version = ref.watch(appVersionProvider).value;
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 88),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              padding.top + 76,
              AppSpacing.page,
              padding.bottom + AppSpacing.xxl,
            ),
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Constelar',
                  style: AppFonts.display(size: AppFontSize.display),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l.aboutTagline,
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
              if (version != null) ...[
                const SizedBox(height: AppSpacing.xs),
                SelectableText(
                  l.aboutVersion(version),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              SectionLabel(l.aboutPrivacy),
              _Door(
                icon: Icons.shield_outlined,
                title: l.privacyPolicy,
                body: l.privacyPolicyHint,
                outside: true,
                onTap: () => openPrivacyPolicy(context),
              ),
              const SizedBox(height: AppSpacing.md),
              _Door(
                icon: Icons.person_remove_outlined,
                title: l.aboutDelete,
                body: l.aboutDeleteHint,
                outside: true,
                onTap: () => openLink(context, accountPageUrl),
              ),
              const SizedBox(height: AppSpacing.xl),
              SectionLabel(l.aboutCredits),
              _Credit(
                title: l.creditGames,
                body: l.creditGamesBody,
                links: const [('IGDB', 'https://www.igdb.com')],
              ),
              const SizedBox(height: AppSpacing.md),
              _Credit(
                title: l.creditMovies,
                body: l.movieCredits,
                // TMDB asks for its mark where the app says it uses it.
                mark: Image.asset(
                  'assets/credits/tmdb.png',
                  height: 34,
                  semanticLabel: 'TMDB',
                ),
                links: const [
                  ('TMDB', 'https://www.themoviedb.org'),
                  ('IMDb', 'https://www.imdb.com'),
                  ('JustWatch', 'https://www.justwatch.com'),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _Credit(title: l.creditTrailers, body: l.creditTrailersBody),
              const SizedBox(height: AppSpacing.md),
              _Credit(
                title: l.creditSky,
                body: l.celestialCredits,
                links: const [
                  ('NASA SVS', 'https://svs.gsfc.nasa.gov'),
                  ('NASA SDO', 'https://sdo.gsfc.nasa.gov'),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _Door(
                icon: Icons.code_rounded,
                title: l.aboutLicenses,
                body: l.aboutLicensesHint,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Constelar',
                  applicationVersion: version,
                ),
              ),
            ],
          ),
          const TopScrim(),
          Positioned(
            top: padding.top + AppSpacing.md,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: l.back,
              onTap: () => context.pop(),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card that leads somewhere: another page, or [outside], the browser.
class _Door extends StatelessWidget {
  const _Door({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.outside = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;
  final bool outside;

  @override
  Widget build(BuildContext context) => Semantics(
    button: !outside,
    link: outside,
    child: GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AmbientPalette.of(context).accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _Words(title: title, body: body),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            outside ? Icons.north_east_rounded : Icons.chevron_right_rounded,
            size: outside ? 18 : 24,
            color: AppColors.lunaFaint,
          ),
        ],
      ),
    ),
  );
}

/// Whom something shown in the app is owed to.
class _Credit extends StatelessWidget {
  const _Credit({
    required this.title,
    required this.body,
    this.mark,
    this.links = const [],
  });

  final String title;
  final String body;
  final Widget? mark;
  final List<(String, String)> links;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mark case final mark?) ...[
          mark,
          const SizedBox(height: AppSpacing.md),
        ],
        _Words(title: title, body: body),
        if (links.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.lg,
            children: [
              for (final (name, url) in links)
                Semantics(
                  link: true,
                  child: Pressable(
                    radius: 8,
                    onTap: () => openLink(context, url),
                    // Room for a finger around a short word.
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        name,
                        style: AppFonts.ui(
                          weight: FontWeight.w600,
                          color: AmbientPalette.of(context).accent,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: AppFonts.ui(size: AppFontSize.bodyLg, weight: FontWeight.w600),
      ),
      const SizedBox(height: 2),
      Text(
        body,
        style: AppFonts.ui(
          size: AppFontSize.caption,
          color: AppColors.lunaDim,
          height: 1.45,
        ),
      ),
    ],
  );
}
