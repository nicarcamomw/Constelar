import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/cloud/auth_service.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/cloud_providers.dart';
import '../../state/sky_providers.dart' show prefsRepositoryProvider;
import '../../widgets/arrive.dart';
import '../../widgets/google_button.dart';
import '../../widgets/metaworks_mark.dart';
import '../../widgets/sheen.dart';
import '../../widgets/sky/celestial.dart';
import '../../widgets/sky/sky_clock.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sky/sunny_sun.dart';
import '../../widgets/sky/tsuki_moon.dart';
import '../../state/read_awake.dart';
import '../welcome/first_steps_screen.dart';
import 'about_screen.dart' show openPrivacyPolicy;
import 'login_gate.dart';
import 'login_orbit.dart';
import '../../widgets/settled_fade.dart';

const _seenKey = 'welcome_seen';

/// Whether someone was signed in here. The library may come back on a new
/// phone with Android's own backup, but not who was signed in: then it's
/// asked again, or nothing would go up with nobody told.
const _accountKey = 'con_cuenta';

/// Set by main before the first frame: the login covers the app from the
/// start (see [loginDue]). The screen isn't shown until it does.
var loginFirst = false;

/// Whether the Controller chose before (an account, or none): the app opens
/// on Inicio without asking the cloud who's there.
Future<bool> loginChosen(ProviderContainer c) async =>
    await c.read(prefsRepositoryProvider).watch(_seenKey).first == 'yes';

/// Whether the login is to be offered: the cloud is there, nobody is signed
/// in, and the Controller hasn't chosen yet to go on without an account (or
/// had one here, and the session is gone).
Future<bool> loginDue(ProviderContainer c) async {
  if (!c.read(authServiceProvider).available) return false;
  final prefs = c.read(prefsRepositoryProvider);
  // Who's signed in is only known once Firebase answers.
  try {
    if (await c.readAwake(cloudUserProvider.future) == null) {
      return !await loginChosen(c) ||
          await prefs.watch(_accountKey).first == 'yes';
    }
  } catch (_) {
    return false;
  }
  for (final key in const [_seenKey, _accountKey]) {
    if (await prefs.watch(key).first != 'yes') await prefs.set(key, 'yes');
  }
  return false;
}

/// The login at launch, already there when the first frame shows. Inicio
/// waits under it, built but still, and is what it opens onto.
void openOnLogin(BuildContext context) {
  loginFirst = false;
  _push(context, transition: Duration.zero);
  // The login is drawn on the next frame: that one can be shown.
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => WidgetsBinding.instance.allowFirstFrame(),
  );
}

/// The login over the app, when it wasn't known in time to open on it (a
/// slow phone). True if it's the login's turn: what follows it is its own.
Future<bool> maybeShowLogin(BuildContext context) async {
  if (_loginOpen) return true;
  final container = ProviderScope.containerOf(context, listen: false);
  // Who's signed in can't be known before (and what follows asks it too).
  if (cloudStarted case final started?) await started;
  if (!await loginDue(container) || !context.mounted) return _loginOpen;
  unawaited(_push(context, transition: AppMotion.slow));
  return true;
}

/// The login again, once the session ends (signed out, or the account
/// deleted): the next choice is the Controller's to make again, and the
/// gate opens onto Inicio as it did the first time.
Future<void> showLoginAfterSignOut(BuildContext context) async {
  if (_loginOpen) return;
  final container = ProviderScope.containerOf(context, listen: false);
  if (!container.read(authServiceProvider).available) return;
  // Not chosen yet: without this the next launch wouldn't offer it either.
  await container.read(prefsRepositoryProvider).set(_seenKey, 'no');
  if (!context.mounted) return;
  await _push(context, transition: AppMotion.slow);
}

/// Whether the login is up (or on its way up): never two of it. Cleared when
/// its screen goes, however it goes.
var _loginOpen = false;

Future<void> _push(BuildContext context, {required Duration transition}) {
  if (_loginOpen) return Future.value();
  _loginOpen = true;
  return _route(
    context,
    transition: transition,
  ).whenComplete(() => _loginOpen = false);
}

Future<void> _route(BuildContext context, {required Duration transition}) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder(
        transitionDuration: transition,
        reverseTransitionDuration: GatePainter.duration,
        pageBuilder: (_, _, _) => const LoginScreen(),
        // It fades in; on its way out it opens by itself.
        transitionsBuilder: (_, animation, _, child) => SettledFade(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
            reverseCurve: const Threshold(0),
          ),
          child: child,
        ),
      ),
    );

/// Where signing in stands.
enum _Step {
  /// Waiting for the Controller to choose.
  idle,

  /// Google's sheet is open.
  google,

  /// Signed in: their library is landing on this phone.
  arriving,

  /// All here; on to the app.
  done,
}

/// The way in: Sunny and Tsuki, one body split by a line of light, and
/// "Ingresar con Google" or going on without an account. Signing in, the line
/// shines ever brighter as their sky arrives; when it's all here it flares
/// and the screen opens along it, like a gate, onto Inicio. Perfil → Cuenta signs in any time after.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  var _step = _Step.idle;

  /// Why the last try failed, small under what happened.
  String? _failure;
  CloudUser? _user;

  /// The sync when the wait for it ended; null if it was still going.
  SyncState? _sync;

  /// How bright the line is: how far along their sky is, signing in.
  late final AnimationController _light;

  /// The login coming together: Sunny and Tsuki in orbit until they touch
  /// and sink into one ([Orbit]); then the line where they met runs on to
  /// both edges as both skies come out.
  late final AnimationController _intro;
  static const _together = 0.78;
  late final _orbit = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, _together),
  );

  /// From the body's rim, where the weld ends, to the edges.
  late final _drawn = CurvedAnimation(
    parent: _intro,
    curve: const Interval(_together, 0.95, curve: Curves.easeOutCubic),
  );
  late final _dark = Tween(begin: 1.0, end: 0.0).animate(
    CurvedAnimation(
      parent: _intro,
      curve: const Interval(_together, 1, curve: Curves.easeOut),
    ),
  );
  var _touched = false, _struck = false;

  /// Tsuki's rocks, thrown off by the blow: until then she has none.
  late final AnimationController _rocks;
  late final _thrown = CurvedAnimation(
    parent: _rocks,
    curve: Curves.easeOutBack,
  );

  /// The flash as they become one, and the body giving a little with it.
  late final AnimationController _blow;

  /// The light that runs along the line now and then; without rest while
  /// signing in.
  late final AnimationController _spark;
  Timer? _sparks;

  /// What moves slowly here: the two bodies, the words' sheen.
  late final SkyClock _clock;

  /// What moves quicker: the dust, the motes, the rim.
  late final SkyPace _pace;

  /// The side each is drawn on, once they're one.
  final _sunnyHalf = CelestialHalf(), _tsukiHalf = CelestialHalf();

  /// The turn Sunny and Tsuki share: one body.
  late final CelestialMotion _turn;

  /// The library lands in a second or two; a slow network doesn't keep
  /// anyone at the door: it goes on landing inside.
  static const _patience = Duration(seconds: 6);

  /// How long the greeting stays.
  static const _greeting = Duration(milliseconds: 1300);

  /// Around the whole login: what's photographed as it opens.
  final _whole = GlobalKey();
  ui.Image? _shot;

  /// The line it opens along, as last laid out.
  Seam? _seam;
  var _leaving = false;

  @override
  void initState() {
    super.initState();
    _light = AnimationController(vsync: this);
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..addListener(_watch);
    _blow = AnimationController(vsync: this, duration: BlowPainter.duration);
    _rocks = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    BlowPainter.load();
    _spark = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _clock = SkyClock(this);
    _pace = SkyPace(_clock, this);
    _turn = CelestialMotion(_clock, speed: 0.05, pace: _pace);
    // From the first frame that shows, not from the work before it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_clock.still) {
        _intro.value = 1;
        _rocks.value = 1;
        return;
      }
      _intro.forward();
      _sparks = Timer.periodic(const Duration(seconds: 16), (_) {
        if (_step == _Step.idle) _spark.forward(from: 0);
      });
    });
    ref.read(syncControllerProvider.notifier).warmUp();
  }

  @override
  void dispose() {
    _loginOpen = false;
    _sparks?.cancel();
    _drawn.dispose();
    _orbit.dispose();
    _intro.dispose();
    _blow.dispose();
    _thrown.dispose();
    _rocks.dispose();
    _spark.dispose();
    _turn.dispose();
    _pace.dispose();
    _clock.dispose();
    _light.dispose();
    _shot?.dispose();
    super.dispose();
  }

  /// Seconds since it began: the entrance's own while it lasts, then the
  /// sky's from there.
  double _seconds() {
    const all = DustPainter.together / _together;
    if (_intro.value < 1) return _intro.value * all;
    return all + _pace.t - (_settled ??= _pace.t);
  }

  double? _settled;

  void _watch() {
    if (!_intro.isAnimating) return;
    if (!_touched && Orbit(_orbit.value).touching) {
      _touched = true;
      HapticFeedback.lightImpact();
    }
    if (!_struck && _intro.value >= _together) {
      _struck = true;
      _strike();
      _rocks.forward();
    }
  }

  /// They become one: a flash, and the hand feels it.
  void _strike() {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    if (!_clock.still) _blow.forward(from: 0);
  }

  /// How much bigger the flash leaves the body, settling at once.
  double get _swell {
    final t = _blow.value;
    if (t <= 0 || t >= 1) return 0;
    return 0.045 * math.exp(-t * 7) * math.sin(t * 18);
  }

  /// The light on the line runs on and on, or stops where it ends.
  void _hurry(bool on) {
    if (_clock.still) return;
    if (on) {
      _spark.repeat(period: const Duration(milliseconds: 1150));
    } else {
      _spark.forward();
    }
  }

  Future<void> _signIn() async {
    if (_step != _Step.idle) return;
    setState(() {
      _step = _Step.google;
      _failure = null;
    });
    _hurry(true);
    final CloudUser? user;
    try {
      user = await ref.read(syncControllerProvider.notifier).signIn();
    } catch (e) {
      if (!mounted) return;
      _hurry(false);
      setState(() {
        _step = _Step.idle;
        _failure = signInErrorDetail(e);
      });
      return;
    }
    if (!mounted) return;
    if (user == null) {
      _hurry(false);
      return setState(() => _step = _Step.idle);
    }

    setState(() {
      _step = _Step.arriving;
      _user = user;
    });
    // Quick at first and ever slower: it only gets there when the sky does.
    unawaited(
      _light.animateTo(
        0.92,
        duration: const Duration(seconds: 3),
        curve: Curves.easeOutQuart,
      ),
    );
    final sync = await _arrival(user.uid);
    if (!mounted) return;
    await _remember(account: true);
    if (!mounted) return;

    _strike();
    unawaited(
      _light.animateTo(1, duration: AppMotion.normal, curve: AppMotion.enter),
    );
    _hurry(false);
    setState(() {
      _step = _Step.done;
      _sync = sync;
    });
    await Future<void>.delayed(_greeting);
    await _leave();
  }

  /// Opens onto the app; or, with nothing kept in it yet, onto the first
  /// steps.
  Future<void> _leave() async {
    if (!mounted || _leaving) return;
    final first = await firstStepsDue(
      ProviderScope.containerOf(context, listen: false),
    );
    if (!mounted || _leaving) return;
    setState(() {
      _leaving = true;
      _shot = _photograph();
    });
    if (first) {
      final shot = _shot;
      // Its own hold on the picture: this screen goes before that one.
      openGateOnFirstSteps(
        context,
        shot == null ? null : (shot: shot.clone(), seam: _seam!),
      );
    } else {
      Navigator.pop(context);
    }
    // The lock giving way, then the sides swinging open.
    HapticFeedback.lightImpact();
    if (_shot != null) {
      Timer(GatePainter.swings, HapticFeedback.mediumImpact);
    }
  }

  /// Null where it can't be taken, or with reduced motion: it then fades.
  ui.Image? _photograph() {
    if (MediaQuery.disableAnimationsOf(context)) return null;
    final box = _whole.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize) return null;
    try {
      return box.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    } on Object {
      return null;
    }
  }

  /// Once what [uid] had in the cloud is on this phone (or the sync gave
  /// up); null if it takes longer than [_patience].
  Future<SyncState?> _arrival(String uid) async {
    final here = Completer<SyncState?>();
    final wait = Timer(_patience, () {
      if (!here.isCompleted) here.complete(null);
    });
    final sub = ref.listenManual(syncControllerProvider, (_, s) {
      final over =
          s.merged ||
          s.phase == SyncPhase.synced ||
          s.phase == SyncPhase.failed;
      if (over && s.user?.uid == uid && !here.isCompleted) here.complete(s);
    }, fireImmediately: true);
    try {
      return await here.future;
    } finally {
      wait.cancel();
      sub.close();
    }
  }

  Future<void> _remember({required bool account}) async {
    final prefs = ref.read(prefsRepositoryProvider);
    await prefs.set(_accountKey, account ? 'yes' : 'no');
    await prefs.set(_seenKey, 'yes');
  }

  Future<void> _skip() async {
    if (_step != _Step.idle) return;
    await _remember(account: false);
    await _leave();
  }

  /// What the Controller is called, short: the first of their names.
  String get _name {
    final name = _user?.name?.trim() ?? '';
    return name.isEmpty ? _user?.email ?? '' : name.split(' ').first;
  }

  /// Where Sunny and Tsuki stand, and how big: just above the middle of the
  /// screen, the words close under them.
  static (Seam, double) _sky(Size size, double top) {
    final high = size.height - top;
    final body = math.min(size.width * 0.66, high * 0.34);
    return (Seam(Offset(size.width / 2, top + high * 0.2 + body * 0.6)), body);
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final size = MediaQuery.sizeOf(context);
    final bar = MediaQuery.paddingOf(context).top;
    final (seam, body) = _sky(size, bar);
    _seam = seam;
    final shot = _shot;
    if (shot != null) {
      return CustomPaint(
        size: Size.infinite,
        painter: GatePainter(shot, seam, ModalRoute.of(context)!.animation!),
      );
    }
    final login = AmbientScope(
      ambiente: Ambiente.tsuki,
      child: RepaintBoundary(
        key: _whole,
        child: Scaffold(
          backgroundColor: AppColors.vacio,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Each sky only on its side, and neither before the dark lifts:
              // what's hidden isn't drawn.
              _lit(
                ClipPath(
                  clipper: SeamClipper(seam, upper: false),
                  child: const Starfield(ambiente: Ambiente.tsuki),
                ),
              ),
              // The void rising from below, so the words rest on calm sky.
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x0004060D),
                        Color(0xB304060D),
                        AppColors.vacio,
                      ],
                      stops: [0.35, 0.72, 1],
                    ),
                  ),
                ),
              ),
              _lit(
                ClipPath(
                  clipper: SeamClipper(seam, upper: true),
                  child: const Starfield(ambiente: Ambiente.sunny),
                ),
              ),
              // The dark it all comes out of.
              IgnorePointer(
                child: SettledFade(
                  opacity: _dark,
                  child: const ColoredBox(color: AppColors.vacio),
                ),
              ),
              SafeArea(
                child: LayoutBuilder(
                  // Fills the screen; scrolls on a small one or with big type.
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                        child: _content(
                          context,
                          // Clear of the body, whose middle is the seam's.
                          seam.center.dy - bar + body * 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // On its own layer, as the others: turning with the orbit, it
              // would have the whole screen drawn over each frame.
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: TrailPainter(seam, body, _orbit)),
                ),
              ),
              RepaintBoundary(child: _bodies(seam, body)),
              // On its own layer, as the others: turning with the orbit, it
              // would have the whole screen drawn over each frame.
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: WeldPainter(seam, body, _orbit)),
                ),
              ),
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: DustPainter(
                      seam,
                      body,
                      _seconds,
                      repaint: Listenable.merge([_intro, _pace]),
                    ),
                  ),
                ),
              ),
              // A drag on either turns both; a tap makes them meet again.
              Positioned.fromRect(
                rect: Rect.fromCircle(center: seam.center, radius: body / 2),
                child: ExcludeSemantics(
                  child: CelestialGestures(
                    motion: _turn,
                    radius: body / 2,
                    label: '',
                    enabled: true,
                    onTapAt: (_) {
                      if (!_blow.isAnimating && !_intro.isAnimating) _strike();
                      return true;
                    },
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: MotesPainter(
                      seam,
                      _pace,
                      drawn: _drawn,
                      light: _light,
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: SeamPainter(
                      seam,
                      from: body / size.width,
                      drawn: _drawn,
                      light: _light,
                      spark: _spark,
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: BlowPainter(
                      seam,
                      body / 2,
                      _blow,
                      breaks: () => _step == _Step.idle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return PopScope(
      canPop: _leaving,
      // Going back is going on without an account.
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _skip();
      },
      child: _leaving
          ? SettledFade(
              opacity: ModalRoute.of(context)!.animation!,
              child: login,
            )
          : login,
    );
  }

  /// [sky], drawn only once the dark over it starts to lift; and on the very
  /// first frame, under the dark, so what it draws just once is ready and
  /// the blow doesn't wait for it.
  Widget _lit(Widget sky) => AnimatedBuilder(
    animation: _dark,
    builder: (_, child) =>
        Offstage(offstage: _dark.value == 1 && _intro.value > 0, child: child),
    child: sky,
  );

  /// Sunny and Tsuki: whole while they orbit, the nearer one in front; from
  /// the moment they touch, each up to the line where they meet.
  Widget _bodies(Seam seam, double body) {
    // Their dust is the login's own (DustPainter): it trails behind them.
    final sunny = SunnySun(
      size: body,
      look: SunnyLook.dorado,
      motion: _turn,
      dust: false,
      half: _sunnyHalf,
    );
    final tsuki = TsukiMoon(
      size: body,
      motion: _turn,
      dust: false,
      half: _tsukiHalf,
      rocks: _thrown,
    );
    final box = body * 2.2;
    Widget one(Orbit orbit, Widget child, {required bool isSunny}) => ClipPath(
      key: ValueKey(isSunny),
      clipper: OrbitClipper(
        seam.center,
        body,
        orbit,
        apart: _drawn.value,
        sunny: isSunny,
      ),
      child: Stack(
        children: [
          Positioned(
            left: seam.center.dx - box / 2,
            top: seam.center.dy - box / 2,
            width: box,
            height: box,
            child: Transform.translate(
              offset: orbit.place(body, sunny: isSunny),
              child: Transform.scale(
                scale: orbit.size(sunny: isSunny) * (1 + _swell),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: Listenable.merge([_orbit, _drawn, _blow]),
      builder: (context, _) {
        final orbit = Orbit(_orbit.value);
        // One: each only has its side left to draw, and in a moment its
        // light too ([OrbitClipper.apart]).
        if (_orbit.value >= 1) {
          _sunnyHalf.face = Seam.up;
          _tsukiHalf.face = -Seam.up;
        }
        if (_drawn.value >= OrbitClipper.clear) {
          _sunnyHalf.light = Seam.up;
          _tsukiHalf.light = -Seam.up;
        }
        final both = [
          one(orbit, tsuki, isSunny: false),
          one(orbit, sunny, isSunny: true),
        ];
        return Stack(
          fit: StackFit.expand,
          children: orbit.near(sunny: true) < 0 ? both.reversed.toList() : both,
        );
      },
    );
  }

  /// The words and the buttons, from [top] down.
  Widget _content(BuildContext context, double top) {
    final l = context.l;
    final idle = _step == _Step.idle;
    final (String title, String body) = switch (_step) {
      _Step.done => (
        l.loginHello(_name),
        switch (_sync) {
          null => l.loginStillArriving,
          SyncState(phase: SyncPhase.failed) => l.loginNoCloud,
          _ => l.loginReady,
        },
      ),
      _ => (l.welcomeTitle, l.welcomeBody),
    };

    Widget arrive(int ms, Widget child) => Arrive(
      play: true,
      // While the two are on their way.
      delay: Duration(milliseconds: 800 + ms),
      duration: AppMotion.slow,
      rise: 0.12,
      child: child,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          SizedBox(height: top),
          const SizedBox(height: AppSpacing.lg),
          const Spacer(flex: 2),
          arrive(
            120,
            Text(
              'CONSTELAR',
              style: AppFonts.ui(
                size: AppFontSize.body,
                weight: FontWeight.w600,
                color: AppColors.lunaDim,
                letterSpacing: 7,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          arrive(
            200,
            AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.enter,
              transitionBuilder: (child, a) => SettledFade(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.18),
                    end: Offset.zero,
                  ).animate(a),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey(title),
                children: [
                  Sheen(
                    clock: _clock,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppFonts.display(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      body,
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(height: AppSpacing.lg),
          AnimatedSize(
            duration: AppMotion.fast,
            curve: AppMotion.move,
            alignment: Alignment.bottomCenter,
            child: _failure == null
                ? const SizedBox(width: double.infinity)
                : _Failure(detail: _failure!),
          ),
          arrive(
            380,
            AnimatedOpacity(
              opacity: _step == _Step.done ? 0 : 1,
              duration: AppMotion.fast,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SizedBox(
                  width: double.infinity,
                  // The light runs on a layer of its own: the glass under it
                  // is drawn once.
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      RepaintBoundary(
                        child: GoogleButton(
                          label: switch (_step) {
                            _Step.idle => l.signInGoogle,
                            _Step.google => l.signingIn,
                            _ => l.loginArriving,
                          },
                          busy: !idle,
                          height: 54,
                          onPressed: _signIn,
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RepaintBoundary(
                            child: CustomPaint(painter: RimPainter(_pace)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          arrive(
            460,
            IgnorePointer(
              ignoring: !idle,
              child: AnimatedOpacity(
                opacity: idle ? 1 : 0,
                duration: AppMotion.fast,
                child: TextButton(
                  onPressed: _skip,
                  child: Text(
                    l.welcomeSkip,
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // What signing in keeps, before choosing.
          arrive(
            500,
            IgnorePointer(
              ignoring: !idle,
              child: AnimatedOpacity(
                opacity: idle ? 1 : 0,
                duration: AppMotion.fast,
                child: TextButton(
                  onPressed: () => openPrivacyPolicy(context),
                  child: Text(
                    l.privacyPolicy,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          arrive(540, const MetaworksMark()),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

/// What went wrong, over the button that tries again.
class _Failure extends StatelessWidget {
  const _Failure({required this.detail});
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      children: [
        Text(
          context.l.signInFailed,
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            weight: FontWeight.w600,
            color: AppColors.brasa,
          ),
        ),
        Text(
          detail,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
      ],
    ),
  );
}
