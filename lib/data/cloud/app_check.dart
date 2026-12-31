import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Where a request to the functions says it comes from this app.
const appCheckHeader = 'X-Firebase-AppCheck';

/// Firebase App Check: Google vouches for this app, on this phone, and the
/// functions can tell it from anyone who found their address.
abstract final class AppCheck {
  static bool _on = false;

  /// While Firebase is on its way up: a token asked for meanwhile waits for
  /// it, instead of being taken for one there isn't.
  static Future<void>? starting;

  /// Once Firebase is up, before anything is asked of it. Without it the
  /// app works the same, only nobody vouches for it.
  static Future<void> start() async {
    try {
      await FirebaseAppCheck.instance.activate(
        // A build of one's own isn't the signed one Google knows: it writes a
        // code in the log to add in the console (docs/FIREBASE.md).
        providerAndroid: kReleaseMode
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
      );
      _on = true;
    } on Object {
      _on = false;
    }
  }

  /// What vouches for the app now; null when nothing does. [fresh]: a new
  /// one, not the one kept.
  static Future<String?> token({bool fresh = false}) async {
    if (starting case final starting?) await starting;
    return _on ? FirebaseAppCheck.instance.getToken(fresh) : null;
  }
}

/// Asks the functions with the app's token on. It never keeps anyone waiting
/// for long: a phone Google won't vouch for (no Play Services, no
/// connection) asks without one, and it's the function that decides. Only
/// told no does it wait for a token, and asks once more.
class AppCheckClient extends http.BaseClient {
  AppCheckClient({
    http.Client? inner,
    this.token = AppCheck.token,
    this.now = DateTime.now,
    this.wait = const Duration(seconds: 2),
    this.waitIfRefused = const Duration(seconds: 6),
  }) : _inner = inner ?? http.Client();

  final http.Client _inner;
  final Future<String?> Function({bool fresh}) token;
  final DateTime Function() now;

  /// How long a request is held for a token that isn't there yet.
  final Duration wait;

  /// And once the function said no without one.
  final Duration waitIfRefused;

  /// With no token, it's not asked for again until this long after; nor is a
  /// new one, when one was refused.
  static const rest = Duration(minutes: 5);

  Future<String?>? _asking;
  DateTime? _noneAt;
  DateTime? _freshAt;

  bool _resting(DateTime? since) =>
      since != null && now().difference(since) < rest;

  /// Shared between the requests of a moment (Inicio asks several at once).
  Future<String?> _ask({bool fresh = false}) => _asking ??= () async {
    String? got;
    try {
      got = await token(fresh: fresh);
    } on Object {
      got = null;
    }
    _noneAt = got == null ? now() : null;
    return got;
  }().whenComplete(() => _asking = null);

  Future<String?> _within(Duration time, {bool fresh = false}) =>
      _ask(fresh: fresh).timeout(time, onTimeout: () => null);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final had = _resting(_noneAt) ? null : await _within(wait);
    if (had != null) request.headers[appCheckHeader] = had;
    final res = await _inner.send(request);
    if (res.statusCode != 401 || request.method != 'GET') return res;

    String? next;
    if (had == null) {
      next = await _within(waitIfRefused);
    } else if (!_resting(_freshAt)) {
      _freshAt = now();
      next = await _within(waitIfRefused, fresh: true);
    }
    if (next == null || next == had) return res;
    // The refusal isn't read by anyone: its connection is let go.
    unawaited(res.stream.drain<void>().catchError((Object _) {}));
    return _inner.send(
      http.Request('GET', request.url)
        ..headers.addAll(request.headers)
        ..headers[appCheckHeader] = next,
    );
  }

  @override
  void close() => _inner.close();
}
