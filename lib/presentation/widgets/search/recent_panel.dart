import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/live_watch.dart';
import '../../state/search_history_providers.dart';
import '../game/game_visuals.dart' show decodeWidth;
import '../glass/glass_controls.dart';
import '../net_image.dart';
import '../pressable.dart';
import 'refine.dart' show UnfoldingRow;

/// Under Buscar's field while it's touched with nothing in it: the last
/// searches and the last titles opened, one tap away. It folds as something
/// is typed or the field let go; let go by scrolling, it stays, so the page
/// doesn't move under the finger.
class RecentPanel extends ConsumerStatefulWidget {
  const RecentPanel({
    super.key,
    required this.ambiente,
    required this.accent,
    required this.focus,
    required this.empty,
    required this.queries,
    required this.onQuery,
    required this.onOpen,
    required this.onShown,
  });

  final Ambiente ambiente;
  final Color accent;
  final FocusNode focus;

  /// Nothing is typed in the field.
  final bool empty;
  final List<String> queries;
  final ValueChanged<String> onQuery;
  final ValueChanged<SeenTitle> onOpen;

  /// It's coming out: the page may be further down.
  final VoidCallback onShown;

  @override
  ConsumerState<RecentPanel> createState() => _RecentPanelState();
}

class _RecentPanelState extends ConsumerState<RecentPanel> {
  static const _queries = 6, _seen = 12;

  late var _open = widget.focus.hasFocus && widget.empty;

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_focused);
  }

  @override
  void didUpdateWidget(RecentPanel old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) {
      old.focus.removeListener(_focused);
      widget.focus.addListener(_focused);
    }
    if (old.empty == widget.empty) return;
    if (!widget.empty) {
      _open = false;
    } else if (widget.focus.hasFocus) {
      _open = true;
    }
  }

  @override
  void dispose() {
    widget.focus.removeListener(_focused);
    super.dispose();
  }

  void _focused() {
    if (!mounted) return;
    if (widget.focus.hasFocus) {
      if (!widget.empty) return;
      if (_any) widget.onShown();
      setState(() => _open = true);
    } else if (_open &&
        !(Scrollable.maybeOf(context)?.position.isScrollingNotifier.value ??
            false)) {
      setState(() => _open = false);
    }
  }

  bool get _any =>
      widget.queries.isNotEmpty ||
      (ref.read(searchSeenProvider(widget.ambiente)).value ?? const [])
          .isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final seen =
        ref.watchLive(searchSeenProvider(widget.ambiente)).value ??
        const <SeenTitle>[];
    final queries = widget.queries;
    final l = context.l;
    return UnfoldingRow(
      child: !_open || (seen.isEmpty && queries.isEmpty)
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (queries.isNotEmpty) ...[
                    SectionLabel(l.searchRecent),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final q in queries.take(_queries))
                          GlassChip(
                            label: q,
                            icon: Icons.history_rounded,
                            color: widget.accent,
                            selected: false,
                            onTap: () {
                              widget.focus.unfocus();
                              widget.onQuery(q);
                            },
                          ),
                      ],
                    ),
                  ],
                  if (seen.isNotEmpty) ...[
                    if (queries.isNotEmpty)
                      const SizedBox(height: AppSpacing.lg),
                    SectionLabel(l.searchHistoryOpened),
                    // Its own scroll isn't the page's: the keyboard stays.
                    NotificationListener<ScrollNotification>(
                      onNotification: (_) => true,
                      child: SizedBox(
                        height: _Seen.height,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          itemCount: seen.length.clamp(0, _seen),
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.sm),
                          itemBuilder: (context, i) => _Seen(
                            title: seen[i],
                            onTap: () {
                              widget.focus.unfocus();
                              widget.onOpen(seen[i]);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

/// One opened before, by its cover alone; its name is read out.
class _Seen extends StatelessWidget {
  const _Seen({required this.title, required this.onTap});

  final SeenTitle title;
  final VoidCallback onTap;

  static const width = 68.0, height = width * 1.45;

  @override
  Widget build(BuildContext context) {
    // Still: out for a moment, it needn't shimmer.
    const blank = ColoredBox(color: Color(0x14FFFFFF));
    final image = title.image;
    return Semantics(
      button: true,
      label: title.title,
      excludeSemantics: true,
      child: Pressable(
        radius: 10,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: width,
            height: height,
            child: image == null
                ? blank
                : NetImage(
                    url: image,
                    decodeWidth: decodeWidth(
                      width,
                      MediaQuery.devicePixelRatioOf(context),
                    ),
                    placeholder: blank,
                    error: blank,
                  ),
          ),
        ),
      ),
    );
  }
}
