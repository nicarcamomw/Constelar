import 'dart:async';
import 'dart:io';

import 'package:constelar/data/cloud/crash_reports.dart';
import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/remote/game_search_service.dart';
import 'package:drift/native.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late List<(String, String?)> told;

  setUp(() {
    told = [];
    CrashReports.forget();
    CrashReports.sink = (what, _, {doing}) => told.add((what, doing));
    addTearDown(() => CrashReports.sink = null);
  });

  test('what went wrong before Firebase was up is told once it is', () {
    CrashReports.sink = null;
    CrashReports.report(StateError('nobody hears'), StackTrace.current);
    CrashReports.hold();
    CrashReports.report(StateError('early'), StackTrace.current, doing: 'x');
    expect(told, isEmpty);
    CrashReports.settle((what, _, {doing}) => told.add((what, doing)));
    expect(told, [('Bad state: early', 'x')]);
    // Nobody to tell in the end: let go of.
    CrashReports.hold();
    CrashReports.sink = null;
    CrashReports.report(StateError('late'), StackTrace.current);
    CrashReports.settle(null);
    expect(told, hasLength(1));
  });

  test('what the Controller wrote never goes with a report', () async {
    const review = 'Mi reseña secreta';
    Future<Object> thrown(Future<void> Function() f) async {
      try {
        await f();
      } on Object catch (e) {
        return e;
      }
      return fail('nothing thrown');
    }

    final db = AppDatabase(NativeDatabase.memory());
    await db.customStatement('CREATE TABLE t (a TEXT UNIQUE)');
    Future<void> write() =>
        db.customStatement('INSERT INTO t VALUES (?)', [review]);
    await write();
    addTearDown(db.close);
    final errors = [
      FormatException('Unexpected character', '{"text": "$review"', 3),
      FormatException('Bad', review),
      ArgumentError.value(review, 'text', 'too long'),
      RangeError.value(3, 'i', 'no'),
      PlatformException(code: 'channel', message: review, details: review),
      await thrown(write),
      StateError('No element'),
    ];
    for (final e in errors) {
      CrashReports.report(e, StackTrace.current);
    }
    expect(told, hasLength(errors.length));
    for (final (what, _) in told) {
      expect(what, isNot(contains('secreta')));
    }
    expect(told.first.$1, 'FormatException: Unexpected character');
    expect(told[2].$1, 'ArgumentError (text): too long');
    expect(told[5].$1, contains('UNIQUE constraint failed'));
    expect(told.last.$1, 'Bad state: No element');
  });

  test('the connection is no trouble of the app', () {
    for (final e in [
      const SocketException('no'),
      TimeoutException('slow'),
      http.ClientException('no'),
      const SearchFailed('http 500'),
      const SearchNotConfigured(),
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    ]) {
      CrashReports.report(e, null);
    }
    expect(told, isEmpty);
    CrashReports.report(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      null,
      doing: 'syncing',
    );
    expect(told.single.$1, contains('permission-denied'));
    expect(told.single.$2, 'syncing');
  });

  test('the same trouble is told once', () {
    final stack = StackTrace.current;
    for (var i = 0; i < 5; i++) {
      CrashReports.report(StateError('x'), stack);
    }
    expect(told, hasLength(1));
  });

  test('a provider that fails is told of, once, also through the ones that '
      'read it; it was caught on screen', () async {
    final broken = FutureProvider<int>((ref) async => throw StateError('no'));
    final reader = FutureProvider<int>(
      (ref) async => await ref.watch(broken.future) + 1,
    );
    final direct = Provider<int>((ref) => ref.watch(broken).requireValue);
    final c = ProviderContainer(
      retry: (_, _) => null,
      observers: const [CrashObserver()],
    );
    addTearDown(c.dispose);
    c.listen(reader, (_, _) {}, onError: (_, _) {});
    await expectLater(c.read(reader.future), throwsStateError);
    expect(() => c.read(direct), throwsA(anything));
    expect(told.map((t) => t.$1), ['Bad state: no']);
  });

  test('what nobody caught is told, and still shown; a cover that did not '
      'come is not told', () {
    final shown = <Object>[];
    final before = FlutterError.onError;
    final platform = PlatformDispatcher.instance.onError;
    FlutterError.onError = (d) => shown.add(d.exception);
    PlatformDispatcher.instance.onError = null;
    CrashReports.listen();
    FlutterError.onError!(
      FlutterErrorDetails(
        exception: StateError('layout'),
        context: ErrorDescription('during layout'),
      ),
    );
    FlutterError.onError!(
      FlutterErrorDetails(
        exception: StateError('decode'),
        library: 'image resource service',
      ),
    );
    final handled = PlatformDispatcher.instance.onError!(
      StateError('alone'),
      StackTrace.current,
    );
    FlutterError.onError = before;
    PlatformDispatcher.instance.onError = platform;
    expect(shown, hasLength(2));
    expect(handled, isFalse);
    expect(told, [
      ('Bad state: layout', 'during layout'),
      ('Bad state: alone', null),
    ]);
  });
}
