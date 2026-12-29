import 'dart:async';

import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a few ask at once, the rest in order; one that fails lets the next '
      'in', () async {
    final turns = ExploreTurns(2);
    final asked = <int>[];
    final answers = [for (var i = 0; i < 5; i++) Completer<int>()];
    final got = [
      for (var i = 0; i < 5; i++)
        turns.take(() {
          asked.add(i);
          return answers[i].future;
        }),
    ];
    final failed = expectLater(got[1], throwsStateError);
    await pumpEventQueue();
    expect(asked, [0, 1]);
    answers[1].completeError(StateError('no signal'));
    await failed;
    await pumpEventQueue();
    expect(asked, [0, 1, 2]);
    for (final i in [0, 2, 3, 4]) {
      answers[i].complete(i);
    }
    expect(await Future.wait([got[0], got[2], got[3], got[4]]), [0, 2, 3, 4]);
    expect(asked, [0, 1, 2, 3, 4]);
  });
}
