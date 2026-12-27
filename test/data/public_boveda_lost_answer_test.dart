import 'package:constelar/data/cloud/cloud_mirror.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/repositories/boveda_repositories.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gets what's sent, but once its answer never arrives.
class _LostAnswer extends MemoryCloudStore {
  var lose = true;

  @override
  Future<void> writePublic(Map<String, Map<String, Object?>> docs) async {
    await super.writePublic(docs);
    if (lose && docs.isNotEmpty) {
      lose = false;
      throw Exception('no answer');
    }
  }
}

void main() {
  test('a public Bóveda whose sending was cut short still comes down when '
      'it is deleted', () async {
    var at = DateTime(2026, 12);
    final cloud = _LostAnswer()..clock = () => at;
    final bovedas = MemoryBovedaRepository();
    final sync = CloudSync(
      games: MemoryGameRepository(),
      seron: MemorySeronRepository(),
      trophies: MemoryTrophyRepository(),
      prefs: MemoryPrefsRepository(),
      store: cloud,
      now: () => at,
      bovedas: bovedas,
      mirror: MemoryCloudMirror(),
    );
    await sync.syncAll('u');
    await bovedas.save(
      Boveda(
        id: 'b',
        name: 'Mía',
        isPublic: true,
        createdAt: at,
        updatedAt: at,
      ),
    );
    at = at.add(const Duration(minutes: 5));
    await expectLater(sync.syncAll('u'), throwsException);
    expect(cloud.public, hasLength(1));

    await bovedas.delete('b');
    at = at.add(const Duration(minutes: 5));
    await sync.syncAll('u');
    await sync.stop();
    expect(cloud.public, isEmpty);
  });
}
