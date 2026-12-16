import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/remote/game_search_service.dart';
import '../../../l10n/l10n.dart';

/// What a failed search says, as the person can act on it: no internet, a
/// search that took too long, or one that answered wrong. Without internet
/// it tries again by itself when the app comes back to the front (after
/// turning the wifi on in the phone's settings, say).
class SearchTroubleNotice extends StatefulWidget {
  const SearchTroubleNotice({
    super.key,
    required this.error,
    required this.onRetry,
    required this.accent,
    required this.unreachable,
    required this.notConnectedBody,
  });

  final Object error;
  final VoidCallback onRetry;
  final Color accent;

  /// The title when the search answered wrong ("No pudimos llegar a ...").
  final String unreachable;

  /// What to do meanwhile, while the search isn't set up at all.
  final String notConnectedBody;

  @override
  State<SearchTroubleNotice> createState() => _SearchTroubleNoticeState();
}

class _SearchTroubleNoticeState extends State<SearchTroubleNotice>
    with WidgetsBindingObserver {
  SearchTrouble? get _trouble => switch (widget.error) {
    SearchFailed(:final trouble) => trouble,
    SearchNotConfigured() => null,
    _ => SearchTrouble.server,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _trouble == SearchTrouble.offline) {
      widget.onRetry();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final trouble = _trouble;
    final (icon, title, body) = switch (trouble) {
      null => (
        Icons.satellite_alt_rounded,
        l.searchNotConnected,
        widget.notConnectedBody,
      ),
      SearchTrouble.offline => (
        Icons.wifi_off_rounded,
        l.searchOffline,
        l.searchOfflineBody,
      ),
      SearchTrouble.slow => (
        Icons.hourglass_bottom_rounded,
        l.searchSlow,
        l.searchSlowBody,
      ),
      SearchTrouble.server => (
        Icons.cloud_off_rounded,
        widget.unreachable,
        l.searchServerBody,
      ),
    };
    return Column(
      children: [
        Icon(icon, size: 40, color: AppColors.lunaFaint),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          body,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaFaint),
        ),
        // The technical reason, for whoever builds the app.
        if (widget.error case SearchFailed(:final reason) when kDebugMode) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            reason.length > 80 ? '${reason.substring(0, 80)}…' : reason,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
        if (trouble != null) ...[
          const SizedBox(height: AppSpacing.lg),
          TextButton.icon(
            onPressed: widget.onRetry,
            icon: Icon(Icons.refresh_rounded, size: 18, color: widget.accent),
            label: Text(
              l.retry,
              style: AppFonts.ui(color: widget.accent, weight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}

/// Under the first page's placeholders: after a few seconds without an
/// answer, says why it's slow (the search wakes up after a while asleep).
class SearchWakingHint extends StatefulWidget {
  const SearchWakingHint({super.key});

  @override
  State<SearchWakingHint> createState() => _SearchWakingHintState();
}

class _SearchWakingHintState extends State<SearchWakingHint> {
  var _shown = false;
  late final Timer _wait;

  @override
  void initState() {
    super.initState();
    _wait = Timer(
      const Duration(seconds: 4),
      () => setState(() => _shown = true),
    );
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: _shown ? 1 : 0,
    duration: const Duration(milliseconds: 600),
    child: Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        context.l.searchWaking,
        style: AppFonts.ui(
          size: AppFontSize.caption,
          color: AppColors.lunaFaint,
        ),
      ),
    ),
  );
}
