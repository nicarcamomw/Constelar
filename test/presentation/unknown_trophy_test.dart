import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a trophy from a newer version of the app holds up no other: the next '
      'one is revealed, and the avatar has a face', () async {
    final known = UsurpadorCatalog.all.first;
    final prefs = MemoryPrefsRepository();
    await prefs.set('avatar', 'de_una_version_nueva');
    final container = ProviderContainer(
      overrides: [
        prefsRepositoryProvider.overrideWithValue(prefs),
        trophyRepositoryProvider.overrideWithValue(
          MemoryTrophyRepository([
            EarnedTrophy(
              id: 'de_una_version_nueva',
              earnedAt: DateTime(2026, 12, 1),
            ),
            EarnedTrophy(id: known.id, earnedAt: DateTime(2026, 12, 2)),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(pendingRevealProvider, (_, _) {})
      ..listen(avatarUsurpadorProvider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(pendingRevealProvider)?.id, known.id);
    expect(container.read(avatarUsurpadorProvider)?.id, known.id);
  });
}
