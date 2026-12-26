import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/lore/lore_texts.dart';

import 'sky_providers.dart' show prefsRepositoryProvider;

const _trueNameKey = 'lore_nombre_verdadero';

final _trueNameRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_trueNameKey),
);

/// Whether the Controller has seen the Usurpadores' true name, at the end
/// of the Crónica. From then on the greeting's "Usurpador" sometimes lets
/// the translation slip.
final trueNameKnownProvider = Provider<bool>(
  (ref) => ref.watch(_trueNameRawProvider).value != null,
);

/// Marks the true name as seen, once.
Future<void> markTrueNameKnown(WidgetRef ref) async {
  if (ref.read(trueNameKnownProvider)) return;
  await ref
      .read(prefsRepositoryProvider)
      .set(_trueNameKey, DateTime.now().toIso8601String());
}

Map<String, dynamic> _decode(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

/// The lore in a language, read once and kept. Spanish is in the code; the
/// others are a file, decoded out of the way of the frames (it's a few
/// hundred kilobytes of prose).
final loreTextsProvider = FutureProvider.family<LoreTexts, String>((
  ref,
  language,
) async {
  if (language == 'es') return const LoreTexts.spanish();
  final raw = await rootBundle.loadString(
    'assets/lore/$language.json',
    cache: false,
  );
  return LoreTexts.translated(await compute(_decode, raw));
});

/// The lore in the app's language. While a translation is still being read
/// (or if it can't be), the original.
LoreTexts loreOf(BuildContext context, WidgetRef ref) {
  final language = Localizations.localeOf(context).languageCode;
  if (language == 'es') return const LoreTexts.spanish();
  return ref.watch(loreTextsProvider(language)).value ??
      const LoreTexts.spanish();
}
