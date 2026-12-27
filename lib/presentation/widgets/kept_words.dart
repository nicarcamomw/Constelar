import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';
import '../state/words_left.dart';

/// The words of a sheet, kept if it's closed without saving them: a sheet
/// goes with a pull, a touch outside or the back gesture, and a long review
/// went with it. Opened again (while the app is), they're there.
class WordsController extends TextEditingController {
  /// [of] says whose words they are; [saved], how they were last saved.
  WordsController(this.of, {String? saved})
    : _saved = saved ?? '',
      super(text: wordsLeft[of] ?? saved) {
    restored = ValueNotifier(wordsLeft.containsKey(of));
  }

  final String of;
  final String _saved;
  var _done = false;

  /// They're words that were left unsaved, not the saved ones.
  late final ValueNotifier<bool> restored;

  /// Saved, or given up with the sheet's own button: nothing to keep.
  void done() {
    _done = true;
    wordsLeft.remove(of);
  }

  /// Back to how they were saved.
  void discard() {
    wordsLeft.remove(of);
    restored.value = false;
    value = TextEditingValue(
      text: _saved,
      selection: TextSelection.collapsed(offset: _saved.length),
    );
  }

  @override
  void dispose() {
    if (!_done) {
      // An emptied field isn't something written: what was saved shows.
      text.trim().isEmpty || text == _saved
          ? wordsLeft.remove(of)
          : wordsLeft[of] = text;
    }
    restored.dispose();
    super.dispose();
  }
}

/// Over a field whose words were left unsaved: says so, with a way to let
/// them go. Nothing otherwise.
class KeptWordsLine extends StatelessWidget {
  const KeptWordsLine(this.words, {super.key});

  final List<WordsController> words;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([for (final w in words) w.restored]),
    builder: (context, _) => AnimatedSize(
      duration: AppMotion.normal,
      curve: AppMotion.move,
      alignment: Alignment.topCenter,
      child: !words.any((w) => w.restored.value)
          ? const SizedBox(width: double.infinity)
          : Row(
              children: [
                const Icon(
                  Icons.edit_note_rounded,
                  size: 18,
                  color: AppColors.lunaDim,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    context.l.wordsUnsaved,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    for (final w in words) {
                      if (w.restored.value) w.discard();
                    }
                  },
                  child: Text(
                    context.l.wordsDiscard,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      weight: FontWeight.w600,
                      color: AppColors.luna,
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}
