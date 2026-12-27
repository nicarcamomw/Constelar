import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/l10n.dart';
import '../state/words_left.dart';

/// The words of a sheet, kept if it's closed without saving them: a sheet
/// goes with a pull, a touch outside or the back gesture, and a long review
/// went with it. Kept too as they're written, for when Android closes the
/// app. Opened again, they're there.
class WordsController extends TextEditingController {
  /// [name] says whose words they are; [saved], how they were last saved.
  WordsController(this._left, this.name, {String? saved})
    : _saved = saved ?? '',
      _was = _left[name] ?? saved ?? '',
      restored = ValueNotifier(_left[name] != null),
      super(text: _left[name] ?? saved) {
    addListener(_changed);
  }

  /// With the app's own [WordsLeft].
  factory WordsController.of(
    BuildContext context,
    String name, {
    String? saved,
  }) => WordsController(
    ProviderScope.containerOf(context, listen: false).read(wordsLeftProvider),
    name,
    saved: saved,
  );

  /// Kept this long after the last letter.
  static const pause = Duration(milliseconds: 600);

  final WordsLeft _left;
  final String name;
  final String _saved;

  /// They're words that were left unsaved, not the saved ones.
  final ValueNotifier<bool> restored;

  String _was;
  Timer? _soon;
  var _done = false;

  void _changed() {
    // The cursor moving isn't writing.
    if (text == _was) return;
    _was = text;
    _soon?.cancel();
    _soon = Timer(pause, _keep);
  }

  void _keep() {
    _soon?.cancel();
    if (_done) return;
    // An emptied field isn't something written: what was saved shows.
    text.trim().isEmpty || text == _saved
        ? _left.forget(name)
        : _left.keep(name, text);
  }

  /// Saved, or given up with the sheet's own button: nothing to keep.
  void done() {
    _done = true;
    _soon?.cancel();
    _left.forget(name);
  }

  /// Back to how they were saved.
  void discard() {
    restored.value = false;
    value = TextEditingValue(
      text: _saved,
      selection: TextSelection.collapsed(offset: _saved.length),
    );
    _keep();
  }

  @override
  void dispose() {
    _keep();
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
