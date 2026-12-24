import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/logic/greeting_moment.dart';
import '../widgets/sky/moon_phase.dart' show phoneInTheSouth;
import 'cloud_providers.dart';
import 'library_providers.dart';
import 'season_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// The day this phone first opened Constelar (with this version or later),
/// kept on the phone: the anniversary of those who never signed in.
const firstDayKey = 'primer_dia';

final _firstDayHereProvider = StreamProvider<DateTime?>((ref) async* {
  final prefs = ref.watch(prefsRepositoryProvider);
  await for (final raw in prefs.watch(firstDayKey)) {
    final day = raw == null ? null : DateTime.tryParse(raw);
    if (day != null) {
      yield day;
    } else {
      // Not kept yet: today is the first day. The stream brings it back.
      final now = ref.read(clockProvider)();
      await prefs.set(
        firstDayKey,
        DateTime(now.year, now.month, now.day).toIso8601String(),
      );
    }
  }
});

/// The day the Controller came to Constelar: the earlier of the day their
/// account was made (it follows them to a new phone) and the day this
/// phone first opened it. Null while neither is known.
final firstDayProvider = Provider<DateTime?>((ref) {
  final account = ref.watch(cloudUserProvider).value?.createdAt?.toLocal();
  final here = ref.watch(_firstDayHereProvider).value;
  if (account == null) return here;
  if (here == null) return account;
  return account.isBefore(here) ? account : here;
});

/// What Inicio's greeting says now ([GreetingMoment.at]): looked at again
/// when an hour turns, or the first day becomes known.
final greetingMomentProvider = Provider<GreetingMoment>((ref) {
  ref.watch(hourTurnProvider);
  final now = ref.watch(clockProvider)();
  return GreetingMoment.at(
    now,
    south: phoneInTheSouth(),
    firstDay: ref.watch(firstDayProvider),
    festive: ref.watch(seasonTouchesProvider),
  );
});
