import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';

/// At a chapter's end, the same in the Crónica and in the Pared: the one
/// before on the left, and [next] on the right, a little smaller if there
/// isn't room for both, never cut.
class ChapterSteps extends StatelessWidget {
  const ChapterSteps({super.key, this.onBack, this.next});

  /// Null on the first.
  final VoidCallback? onBack;

  /// The way on; null while there's nothing after it.
  final Widget? next;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (onBack != null)
        TextButton.icon(
          onPressed: onBack,
          icon: const Icon(
            Icons.chevron_left_rounded,
            color: AppColors.lunaDim,
          ),
          label: Text(
            context.l.previousChapter,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
        ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FittedBox(fit: BoxFit.scaleDown, child: next),
        ),
      ),
    ],
  );
}
