import 'package:constelar/presentation/state/keep_a_while.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an answer outlives its screen a while, however long it was open', () {
    fakeAsync((async) {
      var made = 0;
      final answer = Provider.autoDispose<int>((ref) {
        keepAWhile(ref);
        return ++made;
      });
      final container = ProviderContainer();

      // Open longer than an answer is held.
      var screen = container.listen(answer, (_, _) {});
      async.elapse(fichaMemory * 3);
      expect(screen.read(), 1);
      screen.close();

      // Back a moment later: the same one.
      async.elapse(fichaMemory ~/ 2);
      screen = container.listen(answer, (_, _) {});
      expect(screen.read(), 1);
      screen.close();

      // Much later: let go, and asked again.
      async.elapse(fichaMemory * 2);
      screen = container.listen(answer, (_, _) {});
      expect(screen.read(), 2);
      screen.close();

      container.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });
}
