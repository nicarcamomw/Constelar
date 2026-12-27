import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/cloud_sync.dart' show CloudSync;
import '../../domain/lore/cronica.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

final _lastProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(CloudSync.cronicaKey),
);

/// Where the reading of the Crónica goes on: the chapter after the last one
/// read to its end. Null before any, and after the last of all.
final cronicaGoOnProvider = Provider<CronicaChapter?>((ref) {
  final last = int.tryParse(ref.watch(_lastProvider).value ?? '');
  if (last == null || last < 0) return null;
  return Cronica.chapters.elementAtOrNull(last + 1);
});

/// The chapter at [index] was read to its end.
Future<void> markCronicaRead(WidgetRef ref, int index) =>
    ref.read(prefsRepositoryProvider).set(CloudSync.cronicaKey, '$index');
