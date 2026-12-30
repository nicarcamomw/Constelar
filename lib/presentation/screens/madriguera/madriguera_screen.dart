import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data' show Float64List;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/remote/cover_cache.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/remote/game_search_service.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../state/movie_providers.dart';
import '../../state/search_providers.dart';
import '../../state/sky_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/boveda/boveda_pieces.dart' show BovedaButton;
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/glow_decoration.dart';
import '../../widgets/settled_fade.dart';
import '../../widgets/sky/starfield.dart';
import 'burrow.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/pressable.dart';
import '../../widgets/net_image.dart';

part 'madriguera_widgets.dart';

// Brought over from Tsuki Tunes' rabbit hole, where it was tuned by hand:
// artists became worlds and "related artists" became IGDB's similar games.

// The canvas is far larger than the screen so nodes stay hit-testable anywhere.
const double _kCanvas = 6000;
const Offset _kOrigin = Offset(_kCanvas / 2, _kCanvas / 2);
const double _kMinScale = 0.2;
const double _kMaxScale = 2.5;
const int _kMaxNodes = 120;
// Children whose own similar games are fetched ahead, so the next tap is instant.
const int _kPrefetchChildren = 4;
const double _kPanelHeight = 176;

const double _kRepulsion = 9000;
// Pulled in more from the sides than from above and below: the web takes a
// phone's shape.
const double _kGravityX = 0.005;
const double _kGravityY = 0.0009;
const double _kDamping = 0.82;
const double _kMaxSpeed = 14;

enum _NodeState { idle, loading, expanded, deadEnd, error }

enum _SeedProblem { none, empty, offline, notConnected, notFound }

class _GraphNode {
  final BurrowTitle title;
  final String? parentId;
  final int depth;
  final double radius;
  Offset position;
  Offset velocity = Offset.zero;
  _NodeState state = _NodeState.idle;
  double appear = 0;
  bool pinned = false;
  int connections = 0;

  _GraphNode({
    required this.title,
    required this.position,
    this.parentId,
    this.depth = 0,
  }) : radius = radiusFor(title, depth);

  String get id => title.id;

  /// The cover it's drawn as: a poster's shape, [radius] each side of its
  /// middle, more or less.
  Size get cover => Size(radius * 1.56, radius * 2.34);

  /// The seed is the biggest; the rest grow with how well rated they are
  /// and shrink a little with each step away.
  static double radiusFor(BurrowTitle title, int depth) {
    if (depth == 0) return 42;
    // rating 60 -> 0, rating 95 -> 1
    final acclaim = (((title.rating ?? 70) - 60) / 35).clamp(0.0, 1.0);
    final base = 25 + acclaim * 8;
    return max(21.0, base - (depth - 1) * 2);
  }
}

/// The first family coming out, all of it; the one touched, which its own
/// family pushes away as it comes out; or nothing.
enum _Follow { family, focused, nothing }

/// A title about to come out of [parent], [from] it.
class _Sprout {
  _Sprout(this.title, this.parent, this.from);
  final BurrowTitle title;
  final _GraphNode parent;
  final Offset from;
}

class _GraphEdge {
  final String a; // parent for tree edges
  final String b;
  final bool isTree;
  double appear = 0;

  _GraphEdge(this.a, this.b, {required this.isTree});

  bool touches(String id) => a == id || b == id;
  bool connects(String x, String y) => (a == x && b == y) || (a == y && b == x);
}

/// La Madriguera: a world in the middle; tap it and the games IGDB calls
/// similar spring out around it (in Sunny, a movie or a series, and TMDB's
/// recommendations). Tap any of them to go one step deeper.
/// The web settles by itself (nodes push apart, threads pull together).
/// Long-press to drag a world around.
class MadrigueraScreen extends ConsumerStatefulWidget {
  /// Starts from an IGDB result.
  const MadrigueraScreen.fromResult(GameResult this.result, {super.key})
    : game = null,
      movieResult = null,
      movie = null;

  /// Starts from a library world: by its IGDB id, or found by its title.
  const MadrigueraScreen.fromGame(Game this.game, {super.key})
    : result = null,
      movieResult = null,
      movie = null;

  /// Sunny's: starts from a TMDB movie or series.
  const MadrigueraScreen.fromMovieResult(
    MovieResult this.movieResult, {
    super.key,
  }) : result = null,
       game = null,
       movie = null;

  /// Sunny's: starts from a library title, by its TMDB id or found by its
  /// name.
  const MadrigueraScreen.fromMovie(Movie this.movie, {super.key})
    : result = null,
      game = null,
      movieResult = null;

  final GameResult? result;
  final Game? game;
  final MovieResult? movieResult;
  final Movie? movie;

  @override
  ConsumerState<MadrigueraScreen> createState() => _MadrigueraScreenState();
}

class _MadrigueraScreenState extends ConsumerState<MadrigueraScreen>
    with TickerProviderStateMixin {
  static const String _hintPrefKey = 'madriguera_hint_seen';

  late final BurrowSource _api = switch (widget) {
    MadrigueraScreen(movie: null, movieResult: null) => GameBurrow(
      ref.read(gameSearchServiceProvider),
    ),
    MadrigueraScreen(:final movie) => MovieBurrow(
      ref.read(movieSearchServiceProvider),
      series: movie?.isSeries,
      year: movie?.year,
    ),
  };

  /// The name of the library title it starts from, if it does.
  String? get _libraryName => widget.game?.title ?? widget.movie?.title;
  final Random _rng = Random();
  final Map<String, _GraphNode> _nodes = {};
  final List<_GraphEdge> _edges = [];

  /// Found, and not in the web yet: they come out a couple per frame. All
  /// at once, a dozen and a half covers were made on the very same one.
  final Queue<_Sprout> _coming = Queue();
  static const _perFrame = 2;

  /// The web's nodes as they were last drawn: only what changed of one
  /// (its state, being looked at) makes it be made again.
  final Map<String, (Object, Widget)> _views = {};

  /// The panel under it, kept the same way: titles coming out don't touch it.
  (Object, Widget)? _panel;
  ((int, int), Widget)? _bar;
  final TransformationController _transform = TransformationController();

  late final Ticker _physics;
  late final AnimationController _pulse;
  late final AnimationController _camera;
  Animation<Matrix4>? _cameraAnim;
  // Bumped every physics step: only the painters and the node layout listen,
  // so moving nodes repaints without rebuilding the screen.
  final ValueNotifier<int> _frame = ValueNotifier(0);

  String? _seedId;

  /// The title the library one we started from turned out to be.
  String? _fromLibrary;
  String? _focusedId;
  String? _draggingId;
  Size _viewport = Size.zero;
  double _topInset = 0;
  double _bottomInset = 0;
  bool _cameraReady = false;

  /// What the camera keeps in sight while the web moves, until a finger
  /// says otherwise.
  _Follow _follow = _Follow.nothing;
  static const _kFramedScale = 0.72, _kFocusScale = 0.9;
  bool _resolving = false;
  _SeedProblem _seedProblem = _SeedProblem.none;
  bool _showHint = false;
  bool _maxNotified = false;
  bool _reduceMotion = false;
  Timer? _hintTimer;
  // Completes once the page has finished sliding in: new nodes wait for it
  // so their pop-in doesn't fight the route transition for frames.
  final Completer<void> _routeSettled = Completer<void>();
  bool _routeHooked = false;
  Duration? _lastTick;
  Timer? _prefetchTimer;

  @override
  void initState() {
    super.initState();
    _physics = createTicker(_onTick);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _camera = AnimationController(vsync: this, duration: AppMotion.slow)
      ..addListener(() {
        final anim = _cameraAnim;
        if (anim != null) _transform.value = anim.value;
      });
    _start();
    _loadHint();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_routeHooked) {
      _routeHooked = true;
      final anim = ModalRoute.of(context)?.animation;
      if (anim == null || anim.isCompleted) {
        _routeSettled.complete();
      } else {
        void onStatus(AnimationStatus status) {
          if (status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed) {
            anim.removeStatusListener(onStatus);
            if (!_routeSettled.isCompleted) _routeSettled.complete();
          }
        }

        anim.addStatusListener(onStatus);
      }
    }
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _prefetchTimer?.cancel();
    _physics.dispose();
    _pulse.dispose();
    _camera.dispose();
    _transform.dispose();
    _frame.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // The seed
  // ---------------------------------------------------------------------------

  /// A result seeds right away; a library world without an IGDB id is looked
  /// up by its title first.
  Future<void> _start() async {
    final seed = switch (widget) {
      MadrigueraScreen(:final result?) => BurrowGame(result),
      MadrigueraScreen(:final movieResult?) => BurrowMovie(movieResult),
      MadrigueraScreen(game: Game(:final igdbId?) && final g) => BurrowGame(
        GameResult.fromLibrary(
          igdbId: igdbId,
          title: g.title,
          coverUrl: g.coverUrl,
          genres: g.genres,
        ),
      ),
      MadrigueraScreen(movie: Movie(:final tmdbId?) && final m) => BurrowMovie(
        MovieResult(
          id: tmdbId,
          title: m.title,
          isSeries: m.isSeries,
          year: m.year,
          poster: m.poster,
          genres: m.genres,
        ),
      ),
      _ => null,
    };
    if (seed != null) {
      if (_libraryName != null) _fromLibrary = seed.id;
      return _seed(seed);
    }
    final name = _libraryName;
    if (name == null) return;
    setState(() {
      _resolving = true;
      _seedProblem = _SeedProblem.none;
    });
    try {
      final match = await _api.find(name);
      if (!mounted) return;
      setState(() => _resolving = false);
      if (match == null) {
        setState(() => _seedProblem = _SeedProblem.notFound);
      } else {
        _fromLibrary = match.id;
        _seed(match);
      }
    } on SearchNotConfigured {
      if (mounted) {
        setState(() {
          _resolving = false;
          _seedProblem = _SeedProblem.notConnected;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _resolving = false;
          _seedProblem = _SeedProblem.offline;
        });
      }
    }
  }

  void _seed(BurrowTitle title) {
    _nodes.clear();
    _edges.clear();
    _coming.clear();
    _views.clear();
    _maxNotified = false;
    _seedProblem = _SeedProblem.none;
    final node = _GraphNode(title: title, position: Offset.zero)..appear = 1;
    _nodes[node.id] = node;
    _seedId = node.id;
    _follow = _Follow.family;
    _focusedId = node.id;
    if (mounted) setState(() {});
    _expand(node.id);
  }

  // ---------------------------------------------------------------------------
  // Graph building
  // ---------------------------------------------------------------------------

  Future<void> _expand(String id) async {
    final node = _nodes[id];
    if (node == null || node.state != _NodeState.idle) return;
    if (_nodes.length >= _kMaxNodes) {
      _notifyMaxReached();
      return;
    }

    setState(() => node.state = _NodeState.loading);
    List<BurrowTitle> similar;
    try {
      similar = await _api.similar(node.title);
    } on SearchNotConfigured {
      if (!mounted || !identical(_nodes[id], node)) return;
      setState(() {
        node.state = _NodeState.error;
        if (node.depth == 0) _seedProblem = _SeedProblem.notConnected;
      });
      return;
    } catch (_) {
      // A network failure is not a dead end: keep the node retryable.
      if (!mounted || !identical(_nodes[id], node)) return;
      setState(() {
        node.state = _NodeState.error;
        if (node.depth == 0) _seedProblem = _SeedProblem.offline;
      });
      HapticFeedback.vibrate();
      return;
    }
    // Bail if the screen closed or the graph was re-seeded meanwhile.
    if (!mounted || !identical(_nodes[id], node)) return;

    final fresh = similar.where((t) => t.id != id).toList();

    // Fetch and decode the newcomers' covers before they pop in (briefly, so
    // a slow image never holds the web back), and let the page finish
    // sliding in: both would otherwise land mid-animation and drop frames.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final covers = [
      for (final g in fresh.take(_kMaxNodes - _nodes.length))
        if (!_has(g.id) && g.cover != null)
          precacheImage(
            _NodeView.imageProvider(
              g,
              _GraphNode.radiusFor(g, node.depth + 1),
              dpr,
            ),
            context,
            // One that doesn't come is drawn without it: not a fault to tell.
            onError: (_, _) {},
          ),
    ];
    await Future.wait([
      _routeSettled.future,
      Future.wait(
        covers,
      ).timeout(const Duration(milliseconds: 450), onTimeout: () => const []),
    ]);
    if (!mounted || !identical(_nodes[id], node)) return;
    final newcomers = fresh.where((t) => !_has(t.id)).length;
    final slots = max(
      0,
      min(newcomers, _kMaxNodes - _nodes.length - _coming.length),
    );

    // Fan children away from where we came from so the web grows outward.
    final parent = node.parentId == null ? null : _nodes[node.parentId!];
    final outward = parent == null
        ? _rng.nextDouble() * 2 * pi
        : (node.position - parent.position).direction;
    const spread = pi * 1.3;

    var added = 0;
    final grown = <BurrowTitle>[];
    for (final title in fresh) {
      final gid = title.id;
      if (_has(gid)) {
        if (!_edges.any((e) => e.connects(id, gid))) {
          _edges.add(_GraphEdge(id, gid, isTree: false));
        }
        continue;
      }
      if (added >= slots) continue;

      final angle = parent == null
          ? outward + 2 * pi * added / max(slots, 1)
          : outward -
                spread / 2 +
                spread * (slots <= 1 ? 0.5 : added / (slots - 1));
      final dist = 110 + _rng.nextDouble() * 30;
      _coming.add(_Sprout(title, node, Offset.fromDirection(angle, dist)));
      grown.add(title);
      added++;
    }

    setState(() {
      node.connections = fresh.length;
      node.state = fresh.isEmpty ? _NodeState.deadEnd : _NodeState.expanded;
      if (node.depth == 0 && fresh.isEmpty) _seedProblem = _SeedProblem.empty;
    });

    if (fresh.isEmpty && node.depth > 0) HapticFeedback.vibrate();
    if (added < newcomers) _notifyMaxReached();
    _wakePhysics();
    // Warm the next level once the pop-in is over, not during it.
    _prefetchTimer?.cancel();
    _prefetchTimer = Timer(const Duration(milliseconds: 900), () {
      unawaited(_api.prefetch(grown.take(_kPrefetchChildren)));
    });
  }

  /// In the web, or on its way there.
  bool _has(String id) =>
      _nodes.containsKey(id) || _coming.any((c) => c.title.id == id);

  /// The next of those on their way, out.
  void _sprout() {
    for (var k = 0; k < _perFrame && _coming.isNotEmpty; k++) {
      final c = _coming.removeFirst();
      final node = _GraphNode(
        title: c.title,
        parentId: c.parent.id,
        depth: c.parent.depth + 1,
        position: c.parent.position + c.from,
      );
      _nodes[node.id] = node;
      _edges.add(_GraphEdge(c.parent.id, node.id, isTree: true));
    }
    setState(() {});
  }

  void _retrySeed() {
    if (_seedId == null) {
      _start();
      return;
    }
    final seed = _nodes[_seedId!];
    if (seed == null) return;
    setState(() {
      _seedProblem = _SeedProblem.none;
      seed.state = _NodeState.idle;
    });
    _expand(seed.id);
  }

  void _restartFromFocused() {
    // Asked for by the notice, which may outlive the page.
    if (!mounted) return;
    final node = _focusedId == null ? null : _nodes[_focusedId!];
    if (node == null || node.depth == 0) return;
    HapticFeedback.mediumImpact();
    hideTopNotice();
    _seed(node.title);
    _flyToPoint(_kOrigin, 1.0);
    _follow = _Follow.family;
  }

  void _notifyMaxReached() {
    if (_maxNotified || !mounted) return;
    _maxNotified = true;
    final focused = _focusedId == null ? null : _nodes[_focusedId!];
    showGlassSnack(
      context,
      _api.ambiente == Ambiente.sunny
          ? context.l.madFullSunny
          : context.l.madFull,
      icon: Icons.info_outline_rounded,
      action: focused != null && focused.depth > 0 ? context.l.startHere : null,
      onAction: _restartFromFocused,
    );
  }

  // ---------------------------------------------------------------------------
  // Physics
  // ---------------------------------------------------------------------------

  void _wakePhysics() {
    if (!_physics.isActive) {
      _lastTick = null;
      _physics.start();
    }
  }

  void _onTick(Duration elapsed) {
    // Steps are tuned for 60 fps; scale by the real frame time so motion
    // keeps its speed on 90/120 Hz screens and after a dropped frame
    // (capped, so a long hitch slows the web instead of flinging it).
    final last = _lastTick;
    _lastTick = elapsed;
    final f = last == null
        ? 1.0
        : ((elapsed - last).inMicroseconds / 16667).clamp(0.25, 2.0);
    if (_coming.isNotEmpty) _sprout();
    final settled = _step(f) && _coming.isEmpty;
    _frame.value++;
    _track(f);
    if (settled) _physics.stop();
  }

  bool _step(double f) {
    final nodes = _nodes.values.toList(growable: false);
    final n = nodes.length;

    // Every pair, every frame (some seven thousand in a full web): in plain
    // numbers, with nothing made along the way.
    final x = Float64List(n), y = Float64List(n), r = Float64List(n);
    final vx = Float64List(n), vy = Float64List(n);
    for (var i = 0; i < n; i++) {
      final a = nodes[i];
      x[i] = a.position.dx;
      y[i] = a.position.dy;
      vx[i] = a.velocity.dx;
      vy[i] = a.velocity.dy;
      r[i] = a.radius;
    }
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        var dx = x[i] - x[j], dy = y[i] - y[j];
        var square = dx * dx + dy * dy;
        if (square > 1200 * 1200) continue;
        if (square < 0.25) {
          dx = _rng.nextDouble() - 0.5;
          dy = _rng.nextDouble() - 0.5;
          square = max(dx * dx + dy * dy, 0.0001);
        }
        final dist = sqrt(square);
        var force = _kRepulsion / square;
        // Hard-ish collision so covers and names never overlap.
        final gap = r[i] + r[j] + 46;
        if (dist < gap) force += (gap - dist) * 0.28;
        final push = force * f / dist;
        vx[i] += dx * push;
        vy[i] += dy * push;
        vx[j] -= dx * push;
        vy[j] -= dy * push;
      }
    }
    for (var i = 0; i < n; i++) {
      nodes[i].velocity = Offset(vx[i], vy[i]);
    }

    var animating = false;
    for (final e in _edges) {
      final a = _nodes[e.a];
      final b = _nodes[e.b];
      if (a == null || b == null) continue;
      final delta = b.position - a.position;
      final dist = max(delta.distance, 0.01);
      final ideal = (a.radius + b.radius + 70) * (e.isTree ? 1.0 : 1.8);
      final k = e.isTree ? 0.025 : 0.004;
      final pull = delta * ((dist - ideal) * k * f / dist);
      a.velocity += pull;
      b.velocity -= pull;
      if (e.appear < 1) {
        e.appear = min(1.0, e.appear + 0.035 * f);
        animating = true;
      }
    }

    const limit = _kCanvas / 2 - 150;
    var maxSpeed = 0.0;
    final damping = pow(_kDamping, f).toDouble();
    for (final n in nodes) {
      if (n.appear < 1) {
        n.appear = min(1.0, n.appear + 0.05 * f);
        animating = true;
      }
      if (n.pinned) {
        n.velocity = Offset.zero;
        continue;
      }
      n.velocity =
          (n.velocity - n.position.scale(_kGravityX * f, _kGravityY * f)) *
          damping;
      final speed = n.velocity.distance;
      if (speed > _kMaxSpeed) n.velocity = n.velocity * (_kMaxSpeed / speed);
      final next = n.position + n.velocity * f;
      n.position = Offset(
        next.dx.clamp(-limit, limit),
        next.dy.clamp(-limit, limit),
      );
      maxSpeed = max(maxSpeed, n.velocity.distance);
    }

    return !animating && maxSpeed < 0.06 && _draggingId == null;
  }

  // ---------------------------------------------------------------------------
  // Interaction
  // ---------------------------------------------------------------------------

  _GraphNode? _nodeAt(Offset canvasPos) {
    final p = canvasPos - _kOrigin;
    final scale = _transform.value.getMaxScaleOnAxis();
    _GraphNode? hit;
    var best = double.infinity;
    for (final n in _nodes.values) {
      final d = (n.position - p).distance;
      // Keep a ~52px on-screen touch target even when zoomed far out.
      final reach = max(n.radius + 8, 26 / scale);
      if (d <= reach && d < best) {
        best = d;
        hit = n;
      }
    }
    return hit;
  }

  void _activate(_GraphNode node) {
    HapticFeedback.selectionClick();
    _dismissHint();
    setState(() {
      _focusedId = node.id;
      // Tapping a dead end or a failed node retries.
      if ((node.state == _NodeState.deadEnd && node.depth > 0) ||
          node.state == _NodeState.error) {
        node.state = _NodeState.idle;
        if (node.depth == 0) _seedProblem = _SeedProblem.none;
      }
    });
    _expand(node.id);
    _flyTo(node);
  }

  void _focusOnly(_GraphNode node) {
    HapticFeedback.selectionClick();
    setState(() => _focusedId = node.id);
    _flyTo(node);
  }

  void _onTapUp(TapUpDetails details) {
    final node = _nodeAt(details.localPosition);
    if (node != null) _activate(node);
  }

  void _onLongPressStart(LongPressStartDetails details) {
    final node = _nodeAt(details.localPosition);
    if (node == null) return;
    HapticFeedback.heavyImpact();
    _camera.stop();
    _follow = _Follow.nothing;
    _dismissHint();
    setState(() {
      _draggingId = node.id;
      _focusedId = node.id;
      node.pinned = true;
    });
  }

  void _onLongPressMove(LongPressMoveUpdateDetails details) {
    final node = _draggingId == null ? null : _nodes[_draggingId!];
    if (node == null) return;
    node.position = details.localPosition - _kOrigin;
    node.velocity = Offset.zero;
    _wakePhysics();
  }

  /// Let go, or taken away (a call, the system's own gesture): held for
  /// good, the web would never come to rest.
  void _letGo() {
    if (_draggingId == null) return;
    final node = _draggingId == null ? null : _nodes[_draggingId!];
    node?.pinned = false;
    _draggingId = null;
    _wakePhysics();
  }

  /// A title in the library opens its page; any other, its sheet (from
  /// which it can be added).
  void _open(_GraphNode node, BurrowOwned? owned) {
    HapticFeedback.lightImpact();
    if (owned != null) {
      context.push(owned.route);
    } else {
      node.title.showSheet(context);
    }
  }

  // ---------------------------------------------------------------------------
  // Camera
  // ---------------------------------------------------------------------------

  Matrix4 _matrixFor(Offset canvasPoint, double scale) {
    final center = Offset(
      _viewport.width / 2,
      (_topInset + _viewport.height - _bottomInset) / 2,
    );
    return Matrix4.translationValues(
      center.dx - canvasPoint.dx * scale,
      center.dy - canvasPoint.dy * scale,
      0,
    )..multiply(Matrix4.diagonal3Values(scale, scale, scale));
  }

  void _flyTo(_GraphNode node, {double? scale}) {
    _flyToPoint(
      _kOrigin + node.position,
      // Never so far that its name can't be read.
      scale ?? max(_transform.value.getMaxScaleOnAxis(), _kFocusScale),
    );
    _follow = _Follow.focused;
  }

  void _flyToPoint(Offset canvasPoint, double scale) {
    if (_viewport == Size.zero) return;
    _follow = _Follow.nothing;
    final target = _matrixFor(canvasPoint, scale.clamp(_kMinScale, _kMaxScale));
    if (_reduceMotion) {
      _transform.value = target;
      return;
    }
    _cameraAnim = _camera
        .drive(CurveTween(curve: Curves.easeOutCubic))
        .drive(Matrix4Tween(begin: _transform.value.clone(), end: target));
    _camera
      ..reset()
      ..forward();
  }

  void _recenter() {
    final node = _focusedId == null ? null : _nodes[_focusedId!];
    if (node != null) _flyTo(node, scale: 1.0);
  }

  /// Where the whole web is seen, no smaller than [least].
  (Offset, double) _framed(double least, double most) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final n in _nodes.values) {
      final half = n.cover.height / 2;
      minX = min(minX, n.position.dx - _NodeView._labelWidth / 2);
      maxX = max(maxX, n.position.dx + _NodeView._labelWidth / 2);
      minY = min(minY, n.position.dy - half);
      maxY = max(maxY, n.position.dy + half + 24);
    }
    final bounds = Rect.fromLTRB(minX, minY, maxX, maxY).inflate(12);
    final availH = _viewport.height - _topInset - _bottomInset;
    final scale = min(_viewport.width / bounds.width, availH / bounds.height);
    return (_kOrigin + bounds.center, scale.clamp(least, most));
  }

  void _fitAll() {
    if (_nodes.isEmpty || _viewport == Size.zero) return;
    final (at, scale) = _framed(_kMinScale, 1.2);
    _flyToPoint(at, scale);
  }

  /// A step of the camera after what it follows, in the time of the physics
  /// ([f] frames of 60 a second).
  void _track(double f) {
    if (_viewport == Size.zero || _camera.isAnimating) return;
    final focused = _nodes[_focusedId];
    final (at, scale) = switch (_follow) {
      _Follow.family => _framed(_kFramedScale, 1),
      _Follow.focused when focused != null => (
        _kOrigin + focused.position,
        _transform.value.getMaxScaleOnAxis(),
      ),
      _ => (Offset.zero, 0.0),
    };
    if (scale == 0) return;
    final from = _transform.value, to = _matrixFor(at, scale);
    final k = 1 - pow(0.9, f).toDouble();
    _transform.value = Matrix4.fromList([
      for (var i = 0; i < 16; i++)
        from.storage[i] + (to.storage[i] - from.storage[i]) * k,
    ]);
  }

  // ---------------------------------------------------------------------------
  // First-run hint
  // ---------------------------------------------------------------------------

  Future<void> _loadHint() async {
    try {
      final seen = await ref
          .read(prefsRepositoryProvider)
          .watch(_hintPrefKey)
          .first;
      if (seen != null || !mounted) return;
      setState(() => _showHint = true);
      _hintTimer = Timer(const Duration(seconds: 8), _dismissHint);
    } catch (_) {
      // The hint is a nicety; ignore storage failures.
    }
  }

  void _dismissHint() {
    if (!_showHint) return;
    _hintTimer?.cancel();
    if (mounted) setState(() => _showHint = false);
    ref
        .read(prefsRepositoryProvider)
        .set(_hintPrefKey, '1')
        .catchError((Object _) {});
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  List<_GraphNode> _trail() {
    final out = <_GraphNode>[];
    var node = _focusedId == null ? null : _nodes[_focusedId!];
    while (node != null) {
      out.add(node);
      node = node.parentId == null ? null : _nodes[node.parentId!];
    }
    return out.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final sunny = _api.ambiente == Ambiente.sunny;
    final ink = BurrowInk.forAmbiente(_api.ambiente);
    final gameOf = sunny ? null : ref.watch(ownedWorldProvider);
    final movieOf = sunny ? ref.watch(ownedMovieProvider) : null;
    BurrowOwned? ownedOf(BurrowTitle t) {
      final start = t.id == _fromLibrary;
      switch (t) {
        case BurrowGame(:final result):
          final g = gameOf?.call(result) ?? (start ? widget.game : null);
          return g == null ? null : BurrowOwned.game(g);
        case BurrowMovie(:final result):
          final m = movieOf?.call(result) ?? (start ? widget.movie : null);
          return m == null ? null : BurrowOwned.movie(m);
      }
    }

    _topInset = MediaQuery.paddingOf(context).top + 64;
    _bottomInset = _kPanelHeight + MediaQuery.paddingOf(context).bottom;

    final focused = _focusedId == null ? null : _nodes[_focusedId!];
    final trail = _trail();
    final trailIds = trail.map((n) => n.id).toSet();

    int z(_GraphNode n) =>
        n.id == _focusedId ? 2 : (trailIds.contains(n.id) ? 1 : 0);
    final ordered = _nodes.values.toList()
      ..sort((a, b) => z(a).compareTo(z(b)));

    Widget viewOf(_GraphNode node, bool onTrail) {
      final focused = node.id == _focusedId;
      final owned = ownedOf(node.title);
      final look = (
        node,
        node.state,
        focused,
        onTrail,
        owned?.route,
        owned?.icon,
      );
      final made = _views[node.id];
      if (made != null && made.$1 == look) return made.$2;
      final view = RepaintBoundary(
        key: ValueKey(node.id),
        child: _NodeView(
          node: node,
          state: node.state,
          focused: focused,
          onTrail: onTrail,
          owned: owned,
          onActivate: () => _activate(node),
        ),
      );
      _views[node.id] = (look, view);
      return view;
    }

    // The ones on their way are counted already.
    final count = _nodes.length + _coming.length;
    final owned = focused == null ? null : ownedOf(focused.title);
    final panelLook = (
      focused,
      focused?.state,
      focused?.connections,
      owned?.route,
      owned?.icon,
      trail.map((n) => n.id).join('>'),
    );
    if (_panel?.$1 != panelLook) {
      _panel = (
        panelLook,
        _BottomPanel(
          focused: focused,
          owned: owned,
          trail: trail,
          onOpen: focused == null ? null : () => _open(focused, owned),
          onRestart: _restartFromFocused,
          onTrailTap: _focusOnly,
        ),
      );
    }
    final panel = _panel!.$2;
    final barLook = (count, focused?.depth ?? 0);
    if (_bar?.$1 != barLook) {
      _bar = (
        barLook,
        _TopBar(
          count: count,
          depth: barLook.$2,
          onFitAll: _fitAll,
          onRecenter: _recenter,
        ),
      );
    }

    final screen = Scaffold(
      backgroundColor: ink.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          _viewport = constraints.biggest;
          if (!_cameraReady) {
            _cameraReady = true;
            _transform.value = _matrixFor(_kOrigin, 1.0);
          }

          return Stack(
            children: [
              const Positioned.fill(child: Starfield(seed: 53)),
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _GridPainter(_transform, ink.focus),
                  ),
                ),
              ),
              // The web moves on every frame (its pulse, its threads): on a
              // layer of its own, the bars over it aren't drawn again with it.
              Positioned.fill(
                child: RepaintBoundary(
                  child: InteractiveViewer(
                    transformationController: _transform,
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(_kCanvas / 2),
                    minScale: _kMinScale,
                    maxScale: _kMaxScale,
                    onInteractionStart: (_) {
                      _camera.stop();
                      _follow = _Follow.nothing;
                      _dismissHint();
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _onTapUp,
                      onLongPressStart: _onLongPressStart,
                      onLongPressMoveUpdate: _onLongPressMove,
                      onLongPressEnd: (_) => _letGo(),
                      onLongPressCancel: _letGo,
                      child: SizedBox(
                        width: _kCanvas,
                        height: _kCanvas,
                        // Each on its own: at rest, only the beads move.
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            RepaintBoundary(
                              child: CustomPaint(
                                painter: _ThreadsPainter(
                                  nodes: _nodes,
                                  edges: _edges,
                                  focusedId: _focusedId,
                                  trailIds: trailIds,
                                  frame: _frame,
                                  ink: ink,
                                ),
                              ),
                            ),
                            RepaintBoundary(
                              child: CustomPaint(
                                painter: _BeadsPainter(
                                  nodes: _nodes,
                                  edges: _edges,
                                  focusedId: _focusedId,
                                  trailIds: trailIds,
                                  pulse: _pulse,
                                  frame: _frame,
                                  animate: !_reduceMotion,
                                  ink: ink,
                                ),
                              ),
                            ),
                            RepaintBoundary(
                              child: Flow.unwrapped(
                                delegate: _NodeFlowDelegate(
                                  nodes: ordered,
                                  frame: _frame,
                                ),
                                children: [
                                  for (final node in ordered)
                                    viewOf(node, trailIds.contains(node.id)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Covers going by don't cross its name.
              TopScrim(color: ink.background, firm: true),
              Positioned(
                top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                left: AppSpacing.page,
                right: AppSpacing.page,
                child: _bar!.$2,
              ),
              if (_showHint)
                Positioned(
                  top: _topInset + 8,
                  left: AppSpacing.page,
                  right: AppSpacing.page,
                  child: _HintPill(
                    text: sunny ? context.l.madHintSunny : context.l.madHint,
                  ),
                ),
              if (_resolving)
                Positioned.fill(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ink.focus,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          sunny
                              ? context.l.madSearchingSunny(_libraryName ?? '')
                              : context.l.madSearching(_libraryName ?? ''),
                          style: AppFonts.ui(color: AppColors.lunaDim),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_seedProblem != _SeedProblem.none)
                Positioned.fill(
                  child: _EmptyState(
                    problem: _seedProblem,
                    onRetry: _retrySeed,
                  ),
                ),
              Positioned(left: 0, right: 0, bottom: 0, child: panel),
            ],
          );
        },
      ),
    );
    // Its own world's, wherever it was opened from.
    return AmbientScope(ambiente: _api.ambiente, child: screen);
  }
}
