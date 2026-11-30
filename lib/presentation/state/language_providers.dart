import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import 'sky_providers.dart';

const _languageKey = 'language';

final _chosenLanguageProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_languageKey),
);

/// The language the Controller chose; "Sistema" follows the phone.
final appLanguageProvider = Provider<AppLanguage>(
  (ref) => AppLanguage.byCode(ref.watch(_chosenLanguageProvider).value),
);

class LanguageActions {
  LanguageActions(this._ref);
  final Ref _ref;

  Future<void> choose(AppLanguage language) => _ref
      .read(prefsRepositoryProvider)
      .set(_languageKey, language.code ?? 'sistema');
}

final languageActionsProvider = Provider<LanguageActions>(LanguageActions.new);
