import 'package:constelar/data/repositories/boveda_repositories.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/presentation/state/boveda_providers.dart';
import 'package:flutter_test/flutter_test.dart';

/// Takes a moment to keep a change, as the phone's database does.
class _Slow extends MemoryBovedaRepository {
  @override
  Future<void> save(Boveda boveda) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await super.save(boveda);
  }
}

void main() {
  test('deleted with a change still on its way, a Bóveda doesn\'t come '
      'back; its undo brings it whole', () async {
    final repo = _Slow();
    addTearDown(repo.dispose);
    final actions = BovedaActions(repo, () => DateTime(2026, 12, 28, 12));
    final made = await actions.create('Favoritos', holding: 'a');

    final change = actions.toggle(made, 'b');
    // The change has read the Bóveda, and is writing it.
    await Future<void>.delayed(const Duration(milliseconds: 1));
    await actions.delete(made);
    await change;
    expect(await repo.watchAll().first, isEmpty);

    await actions.restore(made);
    expect((await repo.watchAll().first).single.gameIds, ['a']);
  });
}
