import 'package:constelar/domain/logic/world_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a session is kept and read back', () {
    final s = (gameId: 'a|b', since: DateTime.utc(2026, 12, 20, 21, 5));
    final back = parseSession(encodeSession(s))!;
    expect(back.gameId, 'a|b');
    expect(back.since, s.since);
    expect(parseSession(''), isNull);
    expect(parseSession(null), isNull);
    expect(parseSession('x|nope'), isNull);
  });

  test('hours in tenths, nothing for a few minutes', () {
    expect(sessionHours(const Duration(minutes: 4)), 0);
    expect(sessionHours(const Duration(minutes: 5)), 0.1);
    expect(sessionHours(const Duration(minutes: 42)), 0.7);
    expect(sessionHours(const Duration(hours: 2, minutes: 3)), 2.1);
  });

  test('the clock', () {
    expect(sessionClock(const Duration(minutes: 42, seconds: 7)), '42:07');
    expect(
      sessionClock(const Duration(hours: 1, minutes: 5, seconds: 9)),
      '1:05:09',
    );
    expect(sessionClock(const Duration(seconds: -3)), '00:00');
  });
}
