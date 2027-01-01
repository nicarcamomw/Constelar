import 'dart:async';
import 'dart:convert';
import 'dart:ui' show DartPluginRegistrant;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../../domain/logic/avisos.dart';
import 'firebase_config.dart';

/// Where a Controller's phones are listed, each with its push address:
/// users/{uid}/devices/{deviceId}.
const devicesCollection = 'devices';

/// The streak between a Controller's phones: the day lit on one, the others
/// take back that night's call, even closed. Only a word between them: the
/// ledger itself travels with the sync.
abstract interface class RachaRelay {
  /// Lists this phone under [uid], so the others can reach it.
  Future<void> register(String uid);

  /// Takes this phone off [uid]'s list (signing out): it no longer hears
  /// that account's days.
  Future<void> unregister(String uid);

  /// Tells [uid]'s other phones that [day] lit here. True once it's said.
  Future<bool> lit(String uid, DateTime day);
}

/// Where there's no cloud (the web preview, tests).
class NoRachaRelay implements RachaRelay {
  const NoRachaRelay();

  @override
  Future<void> register(String uid) async {}

  @override
  Future<void> unregister(String uid) async {}

  @override
  Future<bool> lit(String uid, DateTime day) async => false;
}

/// Whether the phone [listed] under a name is another than the one reached at
/// [token]. The name travels to a new phone with the library, in Android's
/// own backup; the address doesn't. With one name for both, neither would
/// hear of the other's days.
///
/// An address the phone itself changed passes for another's too: the name it
/// leaves is dropped by the function once it stops answering.
bool nameTaken(Map<String, Object?>? listed, String token) =>
    listed != null && listed['token'] != token;

/// Firebase Cloud Messaging: each phone's push address in Firestore, and
/// the function `racha` that sends the word to the others (a quiet push,
/// high priority so it arrives in battery saving too).
class FcmRachaRelay implements RachaRelay {
  FcmRachaRelay({
    required this.device,
    required this.renamed,
    required this.url,
  });

  /// This phone, as the list knows it (random, kept in its prefs).
  final Future<String> Function() device;

  /// Another name for this phone, from now on: the one it had is another's.
  final Future<String> Function() renamed;

  /// The function's address: …/racha.
  final Uri url;

  StreamSubscription<String>? _refresh;

  /// The last [register]: what's told waits for the name it settles on.
  Future<void>? _listing;

  Future<DocumentReference<Map<String, dynamic>>> _doc(String uid) async =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(devicesCollection)
          .doc(await device());

  Future<void> _write(String uid, String token) async => (await _doc(uid)).set({
    'token': token,
    'platform': 'android',
    'at': DateTime.now().millisecondsSinceEpoch,
  });

  @override
  Future<void> register(String uid) => _listing = _register(uid);

  Future<void> _register(String uid) async {
    try {
      // The token, not the newer installation id: it's what the server's
      // sendEachForMulticast takes, and the id needs its own opt-in.
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      // On the server: what's kept here may be this phone's own word.
      final listed = await (await _doc(uid))
          .get(const GetOptions(source: Source.server));
      if (nameTaken(listed.data(), token)) await renamed();
      await _write(uid, token);
      await _refresh?.cancel();
      // ignore: deprecated_member_use
      _refresh = FirebaseMessaging.instance.onTokenRefresh.listen(
        (t) => _write(uid, t).catchError((Object _) {}),
      );
    } on Object {
      // Without its address this phone just isn't told: its own calls stay.
    }
  }

  @override
  Future<void> unregister(String uid) async {
    await _refresh?.cancel();
    _refresh = null;
    try {
      // With no connection Firestore keeps it waiting and never answers:
      // signing out doesn't wait for it.
      await (await _doc(uid)).delete().timeout(const Duration(seconds: 5));
    } on Object {
      // Offline: the function forgets addresses that stop answering.
    }
  }

  @override
  Future<bool> lit(String uid, DateTime day) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid) return false;
      await _listing?.timeout(const Duration(seconds: 15), onTimeout: () {});
      final token = await user.getIdToken();
      if (token == null) return false;
      final res = await http
          .post(
            url,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'day': rachaDay(day), 'device': await device()}),
          )
          .timeout(const Duration(seconds: 15));
      return res.statusCode == 200;
    } on Object {
      return false;
    }
  }
}

/// What the push says: the streak's [day] lit on another phone.
const rachaLitMessage = 'racha';

/// The ids of the streak's calls on [day], to take back.
Set<int> rachaCallIdsOn(String day) => {
  for (final k in rachaKeysOn(day)) Aviso.idOf(k),
};

/// Takes back the calls of the day a push says lit elsewhere. Run by
/// Android with the app closed (its own isolate), and by the app open.
Future<void> takeBackLitDay(RemoteMessage message) async {
  if (message.data['type'] != rachaLitMessage) return;
  final day = message.data['day'];
  if (day is! String || day.isEmpty) return;
  try {
    // Cancelling needs no setting up: and setting it up again here would
    // take the app's own handling of taps away.
    final plugin = FlutterLocalNotificationsPlugin();
    for (final id in rachaCallIdsOn(day)) {
      await plugin.cancel(id: id);
    }
  } on Object {
    // Nothing to take back, or the plugin isn't there.
  }
}

/// A push with the app closed: Android wakes this, alone, for a moment.
@pragma('vm:entry-point')
Future<void> rachaPushInBackground(RemoteMessage message) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  // Alone, the plugins have to be found again.
  DartPluginRegistrant.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: FirebaseConfig.android);
    }
  } on Object {
    // Taking back a notice needs no Firebase.
  }
  await takeBackLitDay(message);
}
