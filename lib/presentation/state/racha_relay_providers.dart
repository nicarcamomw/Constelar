import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/racha_relay.dart';
import '../../domain/logic/avisos.dart' show rachaDay;
import '../../domain/repositories/prefs_repository.dart';
import 'cloud_providers.dart';
import 'library_providers.dart' show todayProvider;
import 'search_providers.dart' show igdbProxyUrl;
import 'seron_providers.dart' show rachaProvider;
import 'sky_providers.dart' show prefsRepositoryProvider;

/// The relay's function: set at build time, or the IGDB proxy's neighbour
/// (…/igdb → …/racha). Null where there's neither.
Uri? rachaRelayUrl({
  String explicit = const String.fromEnvironment('RACHA_URL'),
  String igdb = igdbProxyUrl,
}) {
  if (explicit.isNotEmpty) return Uri.tryParse(explicit);
  if (igdb.isEmpty) return null;
  final base = Uri.tryParse(igdb);
  if (base == null || base.pathSegments.isEmpty) return null;
  final path = [...base.pathSegments.where((p) => p.isNotEmpty)];
  if (path.isEmpty) return null;
  path[path.length - 1] = 'racha';
  return base.replace(pathSegments: path, query: null);
}

/// This phone's name on the relay's list: random, made once, never synced.
const deviceKey = 'dispositivo';

Future<String> deviceIdOf(PrefsRepository prefs) async {
  final known = await prefs.watch(deviceKey).first;
  if (known != null && known.isNotEmpty) return known;
  return newDeviceId(prefs);
}

/// Another name for this phone, kept from now on.
Future<String> newDeviceId(PrefsRepository prefs) async {
  final rnd = math.Random.secure();
  final id = [
    for (var i = 0; i < 16; i++)
      rnd.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
  await prefs.set(deviceKey, id);
  return id;
}

final rachaRelayProvider = Provider<RachaRelay>((ref) {
  final url = rachaRelayUrl();
  if (!firebaseReady || url == null) return const NoRachaRelay();
  return FcmRachaRelay(
    device: () => deviceIdOf(ref.read(prefsRepositoryProvider)),
    renamed: () => newDeviceId(ref.read(prefsRepositoryProvider)),
    url: url,
  );
});

/// The day the relay was last told of, here.
const _toldKey = 'racha_avisada';

/// Keeps the relay in step: this phone listed while signed in, and the
/// other phones told once a day, when the day lights. Watched once, above
/// every screen.
final rachaRelayKeeperProvider = Provider<void>((ref) {
  final relay = ref.watch(rachaRelayProvider);
  if (relay is NoRachaRelay) return;
  final prefs = ref.read(prefsRepositoryProvider);
  String? listed;
  var telling = false;

  Future<void> tell() async {
    final uid = listed;
    if (uid == null || telling || !ref.read(rachaProvider).today) return;
    final day = ref.read(todayProvider);
    // From before the look at what was told: two at once were both sent.
    telling = true;
    try {
      if (await prefs.watch(_toldKey).first == '$uid@${rachaDay(day)}') return;
      if (await relay.lit(uid, day)) {
        await prefs.set(_toldKey, '$uid@${rachaDay(day)}');
      }
    } finally {
      telling = false;
    }
  }

  ref.listen(syncControllerProvider, (_, next) {
    // Signed out, the phone is taken off the list: signed in again (the
    // same account too), it's put back on it.
    if (next.user == null) listed = null;
    final uid = next.phase == SyncPhase.synced ? next.user?.uid : null;
    if (uid == null) return;
    if (uid != listed) {
      listed = uid;
      relay.register(uid);
    }
    // Each time it's in step again: a day lit with no connection is told
    // once there is one, not only if the app is closed and opened.
    tell();
  }, fireImmediately: true);
  ref.listen(rachaProvider.select((r) => r.today), (_, lit) {
    if (lit) tell();
  });
});
