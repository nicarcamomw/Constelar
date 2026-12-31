import 'dart:async';

import 'package:constelar/data/cloud/app_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final at = Uri.parse('https://example.test/igdb/search?q=hollow');
  late List<String?> seen;
  late int asked;
  late DateTime now;
  late Set<String?> good;

  setUp(() {
    seen = [];
    asked = 0;
    now = DateTime(2026, 12, 23, 12);
    good = {null, 'a', 'b'};
  });

  AppCheckClient client(Future<String?> Function(bool fresh) token) =>
      AppCheckClient(
        inner: MockClient((r) async {
          final t = r.headers[appCheckHeader];
          seen.add(t);
          return http.Response('{}', good.contains(t) ? 200 : 401);
        }),
        token: ({fresh = false}) {
          asked++;
          return token(fresh);
        },
        now: () => now,
        wait: const Duration(milliseconds: 20),
        waitIfRefused: const Duration(milliseconds: 200),
      );

  test(
    'asked while Firebase is on its way up, the token waits for it',
    () async {
      final up = Completer<void>();
      AppCheck.starting = up.future;
      addTearDown(() => AppCheck.starting = null);
      var said = false;
      final token = AppCheck.token().then((_) => said = true);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(said, isFalse);
      up.complete();
      await token;
      expect(said, isTrue);
    },
  );

  test('the token goes with the request; asked once for several', () async {
    final c = client((_) async => 'a');
    await Future.wait([c.get(at), c.get(at), c.get(at)]);
    expect(seen, ['a', 'a', 'a']);
    expect(asked, 1);
  });

  test('a phone nobody vouches for asks anyway, and is not held again '
      'for a while', () async {
    final c = client((_) async => throw StateError('no Play Services'));
    expect((await c.get(at)).statusCode, 200);
    await c.get(at);
    expect(seen, [null, null]);
    expect(asked, 1);
    now = now.add(const Duration(minutes: 6));
    await c.get(at);
    expect(asked, 2);
  });

  test('a token that is slow does not hold the request; it goes with the '
      'next one', () async {
    final slow = Completer<String?>();
    final c = client((_) => slow.future);
    await c.get(at);
    expect(seen, [null]);
    slow.complete('a');
    await c.get(at);
    expect(seen, [null, 'a']);
    expect(asked, 1);
  });

  test('refused without one, it waits for it and asks once more', () async {
    good = {'a'};
    final c = client(
      (_) => Future.delayed(const Duration(milliseconds: 60), () => 'a'),
    );
    expect((await c.get(at)).statusCode, 200);
    expect(seen, [null, 'a']);
  });

  test('refused with an old one, it brings a new one; only one in a while '
      'if that is refused too', () async {
    good = {'b'};
    var next = 'b';
    final c = client((fresh) async => fresh ? next : 'a');
    expect((await c.get(at)).statusCode, 200);
    expect(seen, ['a', 'b']);

    seen.clear();
    now = now.add(const Duration(minutes: 6));
    next = 'c';
    expect((await c.get(at)).statusCode, 401);
    expect((await c.get(at)).statusCode, 401);
    expect(seen, ['a', 'c', 'a']);
  });

  test('a phone that never gets one hears the refusal', () async {
    good = {'a'};
    final c = client((_) async => null);
    expect((await c.get(at)).statusCode, 401);
    expect(seen, [null]);
  });
}
