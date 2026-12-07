import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'core/theme/ambient_palette.dart';
import 'core/theme/app_theme.dart';
import 'data/cloud/firebase_config.dart';
import 'data/notifications/notification_service.dart';
import 'l10n/l10n.dart';
import 'presentation/navigation/progress_host.dart';
import 'presentation/navigation/router.dart';
import 'presentation/state/ambiente_providers.dart';
import 'presentation/state/cloud_providers.dart';
import 'presentation/state/language_providers.dart';
import 'presentation/widgets/sky/celestial.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // What stands between the tap on the icon and the first frame, all at
  // once instead of one after another: month names and number formats for
  // every language, the GPU programs of Tsuki and Sunny, and the cloud
  // (account and sync) on the Android app. Without the cloud, everything
  // still works on the phone alone.
  await Future.wait([
    initializeDateFormatting(),
    CelestialShaders.load(),
    _startCloud(),
    // Phone notices of releases; a tap on one opens what it's about.
    LocalNotifications.start(onOpen: _openFromNotice),
  ]);
  // Inter ships inside the app: its license goes with it.
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], ofl);
  });
  // Edge to edge: the sky runs under the status and navigation bars.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  if (_perfLog) _logFrameTimes();
  // No automatic retries anywhere: a failure is shown (with a way to retry)
  // instead of an endless spinner.
  runApp(ProviderScope(retry: (_, _) => null, child: const ConstelarApp()));
}

/// Set at build time (--dart-define=PERF_LOG=true) to print how long frames
/// take, every two seconds: for finding what makes the app slow.
const _perfLog = bool.fromEnvironment('PERF_LOG');

void _logFrameTimes() {
  final build = <int>[], raster = <int>[];
  var since = DateTime.now();
  SchedulerBinding.instance.addTimingsCallback((timings) {
    for (final t in timings) {
      build.add(t.buildDuration.inMicroseconds);
      raster.add(t.rasterDuration.inMicroseconds);
    }
    final now = DateTime.now();
    if (now.difference(since).inMilliseconds < 2000 || build.isEmpty) return;
    String stats(List<int> v) {
      v.sort();
      final avg = v.reduce((a, b) => a + b) / v.length / 1000;
      final p90 = v[(v.length * 0.9).floor().clamp(0, v.length - 1)] / 1000;
      return 'avg ${avg.toStringAsFixed(1)} p90 ${p90.toStringAsFixed(1)} '
          'max ${(v.last / 1000).toStringAsFixed(1)}';
    }

    debugPrint(
      'PERF frames ${build.length} | build ${stats(build)} | '
      'raster ${stats(raster)} | tickers '
      '${SchedulerBinding.instance.transientCallbackCount}',
    );
    build.clear();
    raster.clear();
    since = now;
  });
}

/// Opens a notice's page once the app is drawing (also when the notice is
/// what launched it).
void _openFromNotice(String route) {
  WidgetsBinding.instance
    ..addPostFrameCallback((_) => appRouter.push(route))
    ..scheduleFrame();
}

Future<void> _startCloud() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Firebase.initializeApp(options: FirebaseConfig.android);
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false;
  }
}

class ConstelarApp extends ConsumerWidget {
  const ConstelarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = resolveLocale(
      ref.watch(appLanguageProvider),
      WidgetsBinding.instance.platformDispatcher.locale,
    );
    // Numbers and dates outside widgets (formatSeron, formatDay…) follow it too.
    Intl.defaultLocale = locale.languageCode;
    return MaterialApp.router(
      title: 'Constelar',
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(
        AmbientPalette.forAmbiente(ref.watch(ambienteProvider)),
      ),
      routerConfig: appRouter,
      builder: (context, child) =>
          ProgressHost(router: appRouter, child: child!),
    );
  }
}
