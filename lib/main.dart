import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'core/app_binding.dart';
import 'core/fast_cores.dart';
import 'core/frame_log.dart';
import 'core/theme/app_theme.dart';
import 'data/cloud/app_check.dart';
import 'data/cloud/crash_reports.dart';
import 'data/cloud/firebase_config.dart';
import 'data/cloud/racha_relay.dart';
import 'data/notifications/notification_service.dart';
import 'data/repositories/memory_game_repository.dart';
import 'data/repositories/memory_seron_repository.dart';
import 'data/repositories/movie_repositories.dart';
import 'dev/perf_seed.dart';
import 'domain/ambiente/ambiente.dart';
import 'l10n/l10n.dart';
import 'presentation/navigation/from_outside.dart';
import 'presentation/navigation/launch_cover.dart';
import 'presentation/navigation/phone_launch.dart';
import 'presentation/navigation/progress_host.dart';
import 'presentation/navigation/router.dart';
import 'presentation/navigation/share_inbox.dart';
import 'presentation/screens/profile/login_screen.dart';
import 'presentation/screens/sunny/ciclo_picker.dart' show CicloLook;
import 'presentation/state/ambiente_providers.dart';
import 'presentation/state/avisos_providers.dart';
import 'presentation/state/ciclo_providers.dart';
import 'presentation/state/cloud_providers.dart';
import 'presentation/state/home_layout_providers.dart';
import 'presentation/state/home_widget_providers.dart';
import 'presentation/state/language_providers.dart';
import 'presentation/state/library_providers.dart';
import 'presentation/state/library_view_providers.dart';
import 'presentation/state/llegadas_providers.dart';
import 'presentation/state/motion_providers.dart';
import 'presentation/state/movie_providers.dart';
import 'presentation/state/read_awake.dart';
import 'presentation/state/seron_providers.dart';
import 'presentation/state/session_providers.dart' show sessionNoticeProvider;
import 'presentation/state/travesia_providers.dart';
import 'presentation/widgets/glass/glass_snapshot.dart';
import 'presentation/widgets/sky/celestial.dart';
import 'presentation/widgets/usurpador/framed_avatar.dart';
import 'presentation/widgets/usurpador/usurpador_visuals.dart';

/// How much room decoded pictures have while the app is seen, and while
/// it's behind other apps.
const _imagesShown = 200 << 20;
const _imagesHidden = 48 << 20;

Future<void> main() async {
  AppBinding.ensureInitialized();
  // A measuring build writes down every frame from here on.
  FrameLog.start();
  FastCores.keep();
  if (FrameLog.enabled) {
    FrameLog.mark('núcleos: ${FastCores.note}');
    PhoneLaunch.noteBefore().ignore();
  }
  // No automatic retries anywhere: a failure is shown (with a way to retry)
  // instead of an endless spinner.
  // The measuring build keeps its made-up library in memory: never in the
  // phone's real one, and never in the cloud.
  final container = ProviderContainer(
    retry: (_, _) => null,
    observers: const [CrashObserver()],
    overrides: _perfLog
        ? [
            gameRepositoryProvider.overrideWithValue(MemoryGameRepository()),
            movieRepositoryProvider.overrideWithValue(MemoryMovieRepository()),
            seronRepositoryProvider.overrideWithValue(MemorySeronRepository()),
            trophyRepositoryProvider.overrideWithValue(
              MemoryTrophyRepository(),
            ),
          ]
        : const [],
  );
  // The measuring build fills the libraries before anything reads them.
  if (_perfLog) await seedForPerf(container);
  // What stands between the tap on the icon and the first frame, all at
  // once instead of one after another: month names and number formats for
  // every language, the GPU programs of Tsuki and Sunny, and what Inicio
  // shows. The cloud (account and sync, on the Android app) starts now too,
  // but only the first opening waits for it, for the login: everything
  // works on the phone alone, and it's taken as it comes.
  await Future.wait([
    FrameLog.timed('eclipse', PhoneLaunch.ask()),
    FrameLog.timed('fechas', initializeDateFormatting()),
    FrameLog.timed('dibujos', CelestialShaders.load()),
    FrameLog.timed('letras', _loadInter()),
    FrameLog.timed('sesión', _readLogin(container, _startCloud(container))),
    FrameLog.timed('primera pantalla', _readFirstScreen(container)),
  ]);
  FrameLog.mark('carga lista');
  // The launch screen carries on while Inicio gets ready under it; not
  // over the login, which comes first.
  loginFirst ? PhoneLaunch.leave() : LaunchCover.raise();
  // Inter ships inside the app: its license goes with it.
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], ofl);
    final mincho = await rootBundle.loadString(
      'assets/google_fonts/OFL-ShipporiMincho.txt',
    );
    yield LicenseEntryWithLineBreaks(['Shippori Mincho'], mincho);
  });
  // Room for a big library's covers in memory (Flutter keeps 100 MB):
  // scrolling back to a cover should draw it, not decode it again. The
  // phone still empties it when it runs short of memory. Out of sight,
  // behind other apps, only the latest few stay (the ones on screen are
  // kept whatever the room): a phone short of memory closes the app that
  // holds the most first, and coming back to it should find it as it was.
  if (!kIsWeb) {
    final images = PaintingBinding.instance.imageCache;
    images.maximumSizeBytes = _imagesShown;
    AppLifecycleListener(
      onHide: () => images.maximumSizeBytes = _imagesHidden,
      onShow: () => images.maximumSizeBytes = _imagesShown,
    );
  }
  // As many frames a second as the screen can show (90, 120): many Android
  // phones keep an app at 60 unless it asks.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    FlutterDisplayMode.setHighRefreshRate().catchError((_) {});
  }
  // The finger, smoothed to the screen's frames. The phone reads the touch
  // at its own pace (120, 240 a second), not in step with the frames: left
  // as it comes, one frame moves a list by two readings and the next by
  // one, and a scroll at full frames still looks uneven. Each frame takes
  // where the finger was at one moment instead, a few milliseconds behind:
  // too short to feel, long enough to always have a reading on each side.
  if (!kIsWeb) {
    GestureBinding.instance
      ..resamplingEnabled = true
      ..samplingOffset = const Duration(milliseconds: -16);
  }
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
  // Not a glimpse of Inicio before the login covers it.
  if (loginFirst) WidgetsBinding.instance.deferFirstFrame();
  if (FrameLog.enabled) _markForLog(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const ConstelarApp(),
    ),
  );
  // What an earlier measuring build left in the real library, out.
  if (!_perfLog) purgePerfSeedIfAny(container).ignore();
  _hearOtherPhones().ignore();
  // A link shared from another app (also the one that launched it).
  ShareInbox.start(container);
  // The home-screen widget: its +1s, and where a tap on it goes.
  HomeWidget.start(container);
  // Phone notices (a tap on one opens what it's about): set up
  // once the app is drawing, so they don't hold the first frame. The notices
  // planned before then are planned again with them.
  // Listened for good, like the arrivals' watcher below: so the notice's
  // buttons and the plan read the library awake.
  final avisos = container.listen(avisosSchedulerProvider, (_, _) {}).read();
  final notices = await LocalNotifications.start(
    onOpen: openRoute,
    // The streak's buttons light the day as the app opens; the lit
    // world's puts it out.
    onAction: (action) async {
      if (await container.read(sessionNoticeProvider).act(action)) return;
      await avisos.kindle(action);
    },
  );
  if (notices != null) {
    container.invalidate(notificationServiceProvider);
    await avisos.sync();
    // The lit world's notice, for as long as the app lives.
    container.listen(sessionNoticeProvider, (_, _) {});
    // Titles kept to see that came to the Controller's services: looked at
    // a while after opening (not to compete with the first screens) and
    // whenever the app comes back to the front, at most twice a day.
    // Listened for good: what it listens to stays awake with it.
    final llegadas = container
        .listen(llegadasWatcherProvider, (_, _) {})
        .read();
    Timer(const Duration(seconds: 8), llegadas.check);
    AppLifecycleListener(onResume: llegadas.check);
  }
}

/// Inter, from inside the app, in every weight the interface uses, before
/// the first frame. google_fonts only starts loading a font when a text
/// first asks for it: without this the first frames are drawn in the
/// phone's own font and jump to Inter a moment later (Inicio's
/// "CONSTELAR" and greeting, first of all).
Future<void> _loadInter() {
  for (final w in const [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ]) {
    GoogleFonts.inter(fontWeight: w);
  }
  // The avatar's 面 before a face is earned, and the Usurpadores' kanji.
  GoogleFonts.shipporiMincho();
  return GoogleFonts.pendingFonts().then((_) {}, onError: (Object _) {});
}

/// Reads what the first screen shows before it's drawn: the world it opens
/// in (Tsuki or Sunny), the language, the library, Seron and the
/// Travesías, and the header's avatar (its face decoded, too). Without it the first frames show Tsuki, the phone's language
/// and an empty library, then jump and play their entrance again. A slow
/// phone waits no longer than a moment: the screen fills in as it comes.
Future<void> _readFirstScreen(ProviderContainer c) async {
  try {
    await Future.wait<Object?>([
      c.readAwake(storedAmbienteProvider.future),
      c.readAwake(chosenLanguageProvider.future),
      for (final a in Ambiente.values)
        c.readAwake(storedHomeLayoutProvider(a).future),
      c.readAwake(gamesProvider.future),
      c.readAwake(libraryViewRawProvider.future),
      c.readAwake(moviesProvider.future),
      c.readAwake(seronLedgerProvider.future),
      c.readAwake(rachaLitSeenProvider.future),
      c.readAwake(travesiasProvider.future),
      c.readAwake(avatarReadyProvider.future).then((_) {
        final face = c.read(avatarUsurpadorProvider);
        if (face == null) return null;
        final view = PlatformDispatcher.instance.implicitView;
        return UsurpadorAvatar.warm(
          face,
          FramedAvatar.header,
          view?.devicePixelRatio ?? 3,
        );
      }),
    ]).timeout(const Duration(milliseconds: 700));
  } on Object {
    // Late or failed: the screens show it as they always could.
  }
  // The Sun of the Ciclo shown, and only that one (each is 16 pictures of
  // its own). Waited for when the app opens in Sunny, where it's on the
  // first frame; in Tsuki only started.
  try {
    final ciclo = await c
        .readAwake(cicloSolarReadyProvider.future)
        .timeout(const Duration(milliseconds: 200));
    final sun = SolarLoop.of(ciclo.look).prime();
    if (c.read(ambienteProvider) == Ambiente.sunny) {
      await sun.timeout(const Duration(milliseconds: 400));
    } else {
      sun.ignore();
    }
  } on Object {
    // It loads as it's first shown.
  }
}

/// Whether the app opens on the login. A phone that takes too long to say
/// opens on Inicio, and the login comes over it.
///
/// Chosen before, nothing of the cloud is waited for.
Future<void> _readLogin(ProviderContainer c, Future<void> cloud) async {
  if (!cloudStarting) return;
  try {
    const slow = Duration(milliseconds: 700);
    if (await loginChosen(c).timeout(slow)) return;
    await cloud.timeout(const Duration(seconds: 3));
    loginFirst = await loginDue(c).timeout(slow);
  } on Object {
    // Asked again once Inicio is up.
  }
}

/// Set at build time (--dart-define=PERF_LOG=true) to print how long frames
/// take, every two seconds: for finding what makes the app slow.
const _perfLog = bool.fromEnvironment('PERF_LOG');

/// What the measuring build's log notes besides frames: the first one, each
/// page and each world shown.
void _markForLog(ProviderContainer container) {
  FrameLog.mark('runApp');
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => FrameLog.mark('primer cuadro'),
  );
  String? page;
  void paged() {
    final now = appRouter.routerDelegate.currentConfiguration.uri.toString();
    if (now == page) return;
    page = now;
    FrameLog.mark('página $now');
  }

  appRouter.routerDelegate.addListener(paged);
  FrameLog.mark('mundo ${container.read(ambienteProvider).name}');
  container.listen(
    ambienteProvider,
    (_, now) => FrameLog.mark('mundo ${now.name}'),
  );
}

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

Future<void> _startCloud(ProviderContainer c) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  // Measuring: no account, nothing goes up.
  if (_perfLog) return;
  CrashReports.expect();
  await (AppCheck.starting = startCloud(c, () async {
    await Firebase.initializeApp(options: FirebaseConfig.android);
    // Before the cloud is asked anything: its first answer already needs it.
    await Future.wait([CrashReports.start(), AppCheck.start()]);
  }));
}

/// The streak lit on another phone: tonight's call is taken back, with the
/// app closed (its own isolate) or open. Once the app has opened: Android
/// gets that isolate ready then and there, a second engine.
Future<void> _hearOtherPhones() async {
  await LaunchCover.calm;
  await cloudStarted;
  if (!firebaseReady) return;
  FirebaseMessaging.onBackgroundMessage(rachaPushInBackground);
  FirebaseMessaging.onMessage.listen(takeBackLitDay);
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
    final still = !ref.watch(animationsOnProvider);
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
      scrollBehavior: const SmoothScroll(),
      theme: appThemeFor(ref.watch(shownAmbienteProvider)),
      // The new ambiente's theme at once, on the frame it changes. Eased in
      // over 200 ms it would rebuild everything that reads it (every tab,
      // those out of sight too) on each frame of the sky opening; the
      // change is already shown by the sky, the wheel and the crossfades.
      themeAnimationDuration: Duration.zero,
      routerConfig: appRouter,
      // What glass sheets and dialogs photograph as they open.
      builder: (context, child) {
        Widget app = RepaintBoundary(
          key: GlassSnapshot.rootKey,
          child: ProgressHost(router: appRouter, child: child!),
        );
        // The launch screen, carried on while the first seconds' work is
        // done under it.
        app = LaunchCover(child: app);
        // Animations off in Perfil: everything that asks the phone whether
        // to move hears no, as with the phone's own setting.
        if (!still) {
          return app;
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: app,
        );
      },
    );
  }
}

/// Every list in the app glides: a fling carries on and slows gently, and
/// the edge gives a little and springs back, instead of stopping dead.
class SmoothScroll extends MaterialScrollBehavior {
  const SmoothScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: RangeMaintainingScrollPhysics());
}
