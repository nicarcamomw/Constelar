import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import '../pressable.dart';

/// What an import couldn't find: how many, what to do ([hint]) and their
/// names, a few until asked for all. Nothing when all were found.
class ImportMissing extends StatefulWidget {
  const ImportMissing({
    super.key,
    required this.names,
    required this.hint,
    required this.color,
  });
  final List<String> names;
  final String hint;
  final Color color;

  @override
  State<ImportMissing> createState() => _ImportMissingState();
}

class _ImportMissingState extends State<ImportMissing> {
  var _open = false;

  /// The missing shown before "show all".
  static const _few = 6;

  @override
  Widget build(BuildContext context) {
    final names = widget.names;
    if (names.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.md),
        Text(
          '${context.l.importMissing(names.length)} · ${widget.hint}',
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final name in _open ? names : names.take(_few))
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 14,
                  color: AppColors.lunaFaint,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (names.length > _few)
          Pressable(
            radius: 8,
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Icon(
                _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: widget.color,
              ),
            ),
          ),
      ],
    );
  }
}
