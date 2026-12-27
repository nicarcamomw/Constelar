import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/lore/cronica.dart';
import '../../domain/lore/cronica_sunny.dart';
import 'seron_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// What Profile holds that can be new: Usurpadores earned, chapters lit in
/// both halves of the Crónica, and the Trascendencia open.
class ProfileMarks {
  const ProfileMarks({
    required this.trophies,
    required this.chapters,
    required this.transcend,
  });

  final int trophies;
  final int chapters;
  final bool transcend;

  String encode() => '$trophies:$chapters:${transcend ? 1 : 0}';

  static ProfileMarks? parse(String? raw) {
    final p = raw?.split(':');
    if (p == null || p.length != 3) return null;
    final t = int.tryParse(p[0]), c = int.tryParse(p[1]);
    if (t == null || c == null) return null;
    return ProfileMarks(trophies: t, chapters: c, transcend: p[2] == '1');
  }

  /// Whether [now] has something this didn't.
  bool isBehind(ProfileMarks now) =>
      now.trophies > trophies ||
      now.chapters > chapters ||
      (now.transcend && !transcend);
}

const _seenKey = 'seen_profile';

final _seenProfileProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_seenKey),
);

/// Profile as it stands; null while the ledger and trophies still load (so a
/// half-loaded count never looks like news).
final profileMarksProvider = Provider<ProfileMarks?>((ref) {
  final trophies = ref.watch(earnedTrophiesProvider);
  final ledger = ref.watch(lightEntriesProvider);
  if (!trophies.hasValue || !ledger.hasValue) return null;
  final tsuki = ref.watch(seronStandingProvider).level;
  final sunny = ref.watch(solenStandingProvider).level;
  return ProfileMarks(
    trophies: trophies.value!.length,
    chapters: Cronica.openAt(tsuki) + CronicaSunny.openAt(sunny),
    transcend: tsuki >= Cronica.finalLevel && sunny >= Cronica.finalLevel,
  );
});

enum ProfileNews {
  /// Not known yet (loading).
  unknown,

  /// Nothing seen was ever kept: the first look becomes the baseline.
  noBaseline,
  none,
  some,
}

/// Whether Profile has something new since the Controller last opened it:
/// the dot on its tab.
final profileNewsProvider = Provider<ProfileNews>((ref) {
  final now = ref.watch(profileMarksProvider);
  final seen = ref.watch(_seenProfileProvider);
  if (now == null || !seen.hasValue) return ProfileNews.unknown;
  final last = ProfileMarks.parse(seen.value);
  if (last == null) return ProfileNews.noBaseline;
  return last.isBehind(now) ? ProfileNews.some : ProfileNews.none;
});

/// Profile was looked at: what it holds now is no longer news.
Future<void> markProfileSeen(WidgetRef ref) async {
  final now = ref.read(profileMarksProvider);
  if (now == null) return;
  await ref.read(prefsRepositoryProvider).set(_seenKey, now.encode());
}
