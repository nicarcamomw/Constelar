import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

void main() {
  Future<T> settle<T>(ProviderContainer c, ProviderListenable<T> p) async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    return c.read(p);
  }

  test('no trophy, no avatar; only earned Usurpadores can be worn', () async {
    final store = MemoryStore();
    final c = ProviderContainer(overrides: store.overrides);
    addTearDown(c.dispose);
    c.listen(avatarUsurpadorProvider, (_, _) {});
    c.listen(earnedByIdProvider, (_, _) {});

    expect(await settle(c, avatarUsurpadorProvider), isNull);
    expect(
      await c.read(avatarActionsProvider).wear('celes'),
      isFalse,
      reason: 'not earned yet',
    );

    await store.trophies.earn('celes', DateTime(2026, 11, 20));
    expect(
      (await settle(c, avatarUsurpadorProvider))?.id,
      'celes',
      reason: 'the latest earned by default',
    );

    expect(await c.read(avatarActionsProvider).wear('celes'), isTrue);
    expect(await c.read(avatarActionsProvider).wear('nadie'), isFalse);
    expect((await settle(c, avatarUsurpadorProvider))?.id, 'celes');
  });

  test(
    'a chosen avatar that is not earned falls back to the latest earned',
    () async {
      final store = MemoryStore();
      await store.prefs.set('avatar', 'nadie');
      await store.trophies.earn('celes', DateTime(2026, 11, 20));
      final c = ProviderContainer(overrides: store.overrides);
      addTearDown(c.dispose);
      c.listen(avatarUsurpadorProvider, (_, _) {});
      expect((await settle(c, avatarUsurpadorProvider))?.id, 'celes');
    },
  );
}
