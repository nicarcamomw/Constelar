import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/cloud_sync.dart' show CloudSync;
import '../../domain/ambiente/ambiente.dart';
import '../../domain/ambiente/home_layout.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// A world's arrangement of Inicio as kept on the phone. Public so the app
/// can read it before its first frame.
final storedHomeLayoutProvider = StreamProvider.family<String?, Ambiente>(
  (ref, a) => ref.watch(prefsRepositoryProvider).watch(CloudSync.homeKey(a)),
);

/// How a world's Inicio is arranged.
final homeLayoutProvider = Provider.family<HomeLayout, Ambiente>(
  (ref, a) => HomeLayout.parse(a, ref.watch(storedHomeLayoutProvider(a)).value),
);

Future<void> setHomeLayout(WidgetRef ref, HomeLayout layout) => ref
    .read(prefsRepositoryProvider)
    .set(CloudSync.homeKey(layout.ambiente), layout.encode());
