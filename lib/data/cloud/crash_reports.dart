import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show NetworkImageLoadException;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:http/http.dart' as http;

import '../remote/game_search_service.dart'
    show SearchFailed, SearchNotConfigured;

/// Where a trouble is told: what it was, where, and what the app was doing.
typedef CrashSink = void Function(
  String what,
  StackTrace stack, {
  String? doing,
});

/// What goes wrong in the Controllers' phones, told to Crashlytics so it can
/// be fixed. Nothing of theirs goes with it: not who they are, nor what they
/// wrote ([tell] keeps only what the trouble is).
abstract final class CrashReports {
  /// Null: nothing is told (the web, tests, a build of one's own).
  @visibleForTesting
  static CrashSink? sink;

  /// What this run already told: a trouble on every frame is one trouble.
  static final _told = <String>{};
  static const _most = 40;

  /// What went wrong before Firebase was up, told once it is; null: nothing
  /// is kept.
  static List<void Function()>? _early;

  /// Hears from now, with Firebase still on its way.
  static void expect() {
    if (!kReleaseMode) return;
    hold();
    listen();
  }

  @visibleForTesting
  static void hold() => _early = [];

  /// Now there's who to tell, or nobody ever.
  @visibleForTesting
  static void settle(CrashSink? to) {
    sink = to;
    final early = _early ?? const [];
    _early = null;
    for (final tell in early) {
      tell();
    }
  }

  /// Once Firebase is up.
  static Future<void> start() async {
    try {
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode);
      if (!kReleaseMode) return;
      // None of them is fatal: the app goes on. What closes it is caught by
      // Crashlytics itself, on Android's side.
      settle(
        (what, stack, {doing}) => crashlytics
            .recordError(what, stack, reason: doing, printDetails: false)
            .ignore(),
      );
    } on Object {
      settle(null);
    }
  }

  /// Hears what nobody caught.
  @visibleForTesting
  static void listen() {
    final shown = FlutterError.onError;
    FlutterError.onError = (details) {
      shown?.call(details);
      // A cover that didn't come, or a blink of the drawing nobody saw.
      if (details.silent || details.library == 'image resource service') {
        return;
      }
      report(
        details.exception,
        details.stack,
        doing: details.context?.toDescription(),
      );
    };
    final before = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack);
      // Said in the phone's log too, as without this.
      return before?.call(error, stack) ?? false;
    };
  }

  /// Tells of [error], unless it's just the connection or was told already.
  static void report(Object error, StackTrace? stack, {String? doing}) {
    final sink = CrashReports.sink;
    if (sink == null) {
      if (_early case final early? when early.length < 10) {
        final at = stack ?? StackTrace.current;
        early.add(() => report(error, at, doing: doing));
      }
      return;
    }
    // A provider that reads one that failed fails with it: it's that one's.
    while (error is ProviderException) {
      stack = error.stackTrace;
      error = error.exception;
    }
    if (isConnection(error)) return;
    final what = tell(error);
    final at = stack ?? StackTrace.current;
    final top = '$at'.split('\n').take(6).join('\n');
    if (_told.length >= _most || !_told.add('$what\n$top')) return;
    sink(what, at, doing: doing);
  }

  @visibleForTesting
  static void forget() => _told.clear();

  /// Whether it's the connection's, or a server's: nothing in the app to fix.
  static bool isConnection(Object error) => switch (error) {
    SocketException() ||
    HttpException() ||
    TlsException() ||
    TimeoutException() ||
    http.ClientException() ||
    NetworkImageLoadException() ||
    SearchFailed() ||
    SearchNotConfigured() => true,
    FirebaseException(:final code) => const {
      'unavailable',
      'deadline-exceeded',
      'network-request-failed',
    }.contains(code),
    _ => false,
  };

  /// The trouble in a line, without what the Controller wrote: a database's
  /// or a file's error carries the very text it was handling after its first
  /// line, and a bad argument carries it as its value.
  static String tell(Object error) {
    final said = switch (error) {
      FormatException(:final message) => 'FormatException: $message',
      RangeError(:final name, :final message) =>
        'RangeError (${name ?? ''}): $message',
      ArgumentError(:final name, :final message) =>
        'ArgumentError (${name ?? ''}): $message',
      PlatformException(:final code) => 'PlatformException($code)',
      _ => '$error',
    };
    final line = said.trimLeft().split('\n').first.trimRight();
    return line.length <= 300 ? line : line.substring(0, 300);
  }
}

/// The troubles of what the screens read (the library, the ledger…): caught
/// and shown there, they would never be known otherwise.
final class CrashObserver extends ProviderObserver {
  const CrashObserver();

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) => CrashReports.report(error, stackTrace, doing: 'reading a provider');
}
