import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/lore/cronica_sunny.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/lore/reading_gutter.dart';

/// Where requests to transcend go: a contact the build is given
/// (`--dart-define=TRANSCEND_CONTACT=...`). Empty means the app only copies
/// the request.
const transcendContact = String.fromEnvironment('TRANSCEND_CONTACT');

/// Where a new Usurpador will take power from.
enum TranscendSource { tsuki, sunny }

/// The last level in Tsuki and in Sunny: almost no one gets here. The Controller
/// transcends, chooses where their power will come from (stealing Seron in
/// Tsuki, or orbiting Sunny's fire from a tumulto) and asks for a Usurpador
/// of their own: a gift for the truly committed.
class TranscendScreen extends ConsumerStatefulWidget {
  const TranscendScreen({super.key});

  @override
  ConsumerState<TranscendScreen> createState() => _TranscendScreenState();
}

class _TranscendScreenState extends ConsumerState<TranscendScreen> {
  var _source = TranscendSource.tsuki;

  @override
  Widget build(BuildContext context) {
    final tsuki = ref.watch(seronStandingProvider);
    final sunny = ref.watch(solenStandingProvider);
    final open =
        tsuki.level >= Cronica.finalLevel && sunny.level >= Cronica.finalLevel;
    final l = context.l;

    Future<void> request() async {
      final stars = ref.read(controllerProgressProvider)?.stars ?? 0;
      final now = ref.read(clockProvider)();
      final body = l.transcendRequestBody(
        '${tsuki.level}',
        formatSeron(tsuki.seron),
        '$stars',
        '${sunny.level}',
        formatSeron(sunny.seron),
        _source == TranscendSource.tsuki
            ? l.transcendChooseTsuki
            : l.transcendChooseSunny,
        formatDate(now),
      );
      await Clipboard.setData(ClipboardData(text: body));
      if (context.mounted) {
        showGlassSnack(
          context,
          l.transcendCopied,
          icon: Icons.content_copy_rounded,
        );
      }
    }

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 101),
          ListView(
            padding: EdgeInsets.fromLTRB(
              readingGutter(context),
              MediaQuery.paddingOf(context).top + 76,
              readingGutter(context),
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(
                context.l.levelShort(Cronica.finalLevel),
                style: AppFonts.display(size: AppFontSize.display),
              ),
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                tint: open ? AppColors.astral : null,
                glow: open ? 0.4 : 0,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  l.transcendIntro,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    color: AppColors.luna.withValues(alpha: 0.85),
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _WorldBar(
                label: 'Tsuki',
                standing: tsuki,
                unit: 'Seron',
                color: AppColors.seron,
              ),
              const SizedBox(height: AppSpacing.md),
              _WorldBar(
                label: 'Sunny',
                standing: sunny,
                unit: l.solenName,
                color: SunnyColors.sol,
              ),
              const SizedBox(height: AppSpacing.xl),
              if (open) ...[
                SectionLabel(l.transcendChoose),
                const SizedBox(height: AppSpacing.sm),
                _SourceCard(
                  title: l.transcendChooseTsuki,
                  body: l.transcendChooseTsukiBody,
                  icon: Icons.nightlight_round,
                  color: AppColors.seron,
                  selected: _source == TranscendSource.tsuki,
                  onTap: () => setState(() => _source = TranscendSource.tsuki),
                ),
                const SizedBox(height: AppSpacing.md),
                _SourceCard(
                  title: l.transcendChooseSunny,
                  body: l.transcendChooseSunnyBody,
                  icon: Icons.wb_sunny_rounded,
                  color: SunnyColors.sol,
                  selected: _source == TranscendSource.sunny,
                  onTap: () => setState(() => _source = TranscendSource.sunny),
                ),
                const SizedBox(height: AppSpacing.xl),
                SeronButton(
                  label: l.transcendRequest,
                  icon: Icons.auto_awesome_rounded,
                  onPressed: request,
                ),
                if (transcendContact.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SelectableText(
                    l.transcendSendTo(transcendContact),
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  // Each world's Crónica ends talking to who got this far.
                  onPressed: () => context.push(
                    _source == TranscendSource.tsuki
                        ? '/cronica/${Cronica.chapters.length - 1}'
                        : '/pared/${CronicaSunny.chapters.length - 1}',
                  ),
                  child: Text(
                    _source == TranscendSource.tsuki
                        ? l.transcendReadChapter
                        : l.paredReadLast,
                    style: AppFonts.ui(
                      color: _source == TranscendSource.tsuki
                          ? AppColors.astral
                          : SunnyColors.sol,
                    ),
                  ),
                ),
              ] else
                Text(
                  l.transcendLocked(tsuki.level, sunny.level),
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: l.transcendTitle),
        ],
      ),
    );
  }
}

/// One world's road to the last level.
class _WorldBar extends StatelessWidget {
  const _WorldBar({
    required this.label,
    required this.standing,
    required this.unit,
    required this.color,
  });

  final String label;
  final SeronStanding standing;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final done = standing.level >= Cronica.finalLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(label.toUpperCase(), style: AppFonts.label(color: color)),
            const Spacer(),
            Text(
              '${context.l.levelShort(standing.level)} · '
              '${formatSeron(standing.seron)} $unit',
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: done ? color : AppColors.lunaDim,
                weight: done ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        GlowProgress(
          value: (standing.level / Cronica.finalLevel).clamp(0.0, 1.0),
          color: color,
          height: 5,
        ),
      ],
    );
  }
}

/// Tsuki or Sunny: where the new Usurpador's power comes from.
class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GlassCard(
        tint: selected ? color : null,
        glow: selected ? 0.35 : 0,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? color : AppColors.lunaFaint),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppFonts.ui(
                      size: AppFontSize.title,
                      weight: FontWeight.w600,
                      color: selected ? color : AppColors.luna,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? color : AppColors.lunaFaint,
            ),
          ],
        ),
      ),
    );
  }
}
