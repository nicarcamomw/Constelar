import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import 'sky_providers.dart';

const _languageKey = 'language';

/// The language kept on the phone. Public so the app can read it before
/// its first frame.
final chosenLanguageProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_languageKey),
);

/// The language the Controller chose; "Sistema" follows the phone.
final appLanguageProvider = Provider<AppLanguage>(
  (ref) => AppLanguage.byCode(ref.watch(chosenLanguageProvider).value),
);

class LanguageActions {
  LanguageActions(this._ref);
  final Ref _ref;

  Future<void> choose(AppLanguage language) => _ref
      .read(prefsRepositoryProvider)
      .set(_languageKey, language.code ?? 'sistema');
}

final languageActionsProvider = Provider<LanguageActions>(LanguageActions.new);
