import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../lore/reading_gutter.dart';

/// A notice that drops in from the top, under the status bar, over
/// whatever screen is showing: it slides down and settles with a small
/// give, stays a while, and goes back up on its own (or flicked up, or
/// when its button is pressed). Pulled and let go, it springs back.
///
/// One at a time: [replace] takes the place of the one showing; otherwise
/// it waits its turn. [news] is told once and never again: it waits too,
/// and what's shown in between doesn't send it away. [about]: of those that
/// wait saying the same thing (a level reached, and then the next), only
/// the last is told, in the place of the first.
void showTopNotice(
  OverlayState overlay, {
  required Widget content,
  required Color tint,
  required Color ground,
  Duration duration = const Duration(seconds: 3),
  bool replace = true,
  bool news = false,
  String? about,
}) {
  final notice = _Notice(
    content,
    tint,
    ground,
    duration,
    news: news,
    about: about,
  );
  if (replace && !news) {
    _forgetWaiting();
    _show(overlay, notice, replaces: true);
  } else if (_current == null && !_held) {
    _show(overlay, notice);
  } else {
    final same = _waitingAbout(about);
    if (same < 0) {
      _queue.add((overlay, notice));
    } else {
      _queue[same] = (overlay, notice);
    }
  }
}

int _waitingAbout(String? about) => about == null
    ? -1
    : _queue.indexWhere((q) => q.$2.about == about && q.$1.mounted);

/// Whether one [about] this waits its turn, not told yet: the next one
/// takes its place, and should say what it was going to.
bool topNoticeWaiting(String about) => _waitingAbout(about) >= 0;

/// The ones waiting that can go untold (all of them wait while held).
void _forgetWaiting() {
  if (!_held) _queue.removeWhere((q) => !q.$2.news);
}

/// Sends the one showing back up (and forgets those waiting, save news).
void hideTopNotice() {
  _forgetWaiting();
  _current?.state?.leave();
}

/// Something that fills the screen is being told (a new Usurpador): notices
/// that can wait their turn wait for it to end ([releaseTopNotices]), and
/// one of them just come in goes back to wait. What answers a tap there
/// still shows.
void holdTopNotices() {
  if (_held) return;
  _held = true;
  final now = _current;
  if (now == null || now.replaces) return;
  _queue.insert(0, (now.overlay, now.notice));
  if (now.state case final state?) {
    state.leave(fast: true);
  } else {
    // Not even drawn yet.
    now.entry.remove();
    _current = null;
  }
}

/// The ones that waited, one after another.
void releaseTopNotices() {
  if (!_held) return;
  _held = false;
  if (_current == null) _showNext();
}

bool _held = false;

void _showNext() {
  while (!_held && _queue.isNotEmpty) {
    final (o, n) = _queue.removeAt(0);
    if (!o.mounted) continue;
    _show(o, n);
    return;
  }
}

class _Notice {
  const _Notice(
    this.content,
    this.tint,
    this.ground,
    this.duration, {
    required this.news,
    this.about,
  });
  final Widget content;
  final Color tint;
  final Color ground;
  final Duration duration;
  final bool news;
  final String? about;
}

class _Showing {
  _Showing(this.entry, this.overlay, this.notice, {required this.replaces});
  final OverlayEntry entry;
  final OverlayState overlay;
  final _Notice notice;

  /// Answers something just done: said now or not at all.
  final bool replaces;
  _TopNoticeViewState? state;
}

_Showing? _current;
final _queue = <(OverlayState, _Notice)>[];

void _show(OverlayState overlay, _Notice notice, {bool replaces = false}) {
  final old = _current;
  late final _Showing showing;
  final entry = OverlayEntry(
    builder: (_) => _TopNoticeView(
      notice: notice,
      onReady: (s) => showing.state = s,
      // Taken down with the app (its overlay gone): not showing anymore.
      onDropped: () {
        if (identical(_current, showing)) _current = null;
      },
      onGone: () {
        showing.entry.remove();
        if (identical(_current, showing)) {
          _current = null;
          _showNext();
        }
      },
    ),
  );
  showing = _Showing(entry, overlay, notice, replaces: replaces);
  _current = showing;
  // The one before leaves at once, under the new one.
  if (old != null) {
    if (old.state case final state?) {
      state.leave(fast: true);
    } else {
      // Not even drawn yet (both told on the same frame): never shown, or
      // the two would sit one on the other. News waits its turn again.
      old.entry.remove();
      if (old.notice.news) _queue.insert(0, (old.overlay, old.notice));
    }
  }
  overlay.insert(entry);
}

class _TopNoticeView extends StatefulWidget {
  const _TopNoticeView({
    required this.notice,
    required this.onReady,
    required this.onGone,
    required this.onDropped,
  });

  final _Notice notice;
  final void Function(_TopNoticeViewState) onReady;
  final VoidCallback onGone;
  final VoidCallback onDropped;

  @override
  State<_TopNoticeView> createState() => _TopNoticeViewState();
}

class _TopNoticeViewState extends State<_TopNoticeView>
    with TickerProviderStateMixin {
  // In with a small give at the end, as if it landed; out quicker.
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 240),
  );
  late final _in = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );

  /// Let go before it was flicked away: back to its place, springing.
  late final AnimationController _back =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 360),
      )..addListener(() {
        setState(() {
          _drag = _from * (1 - Curves.easeOutBack.transform(_back.value));
        });
      });
  var _from = 0.0;
  Timer? _stay;
  bool _leaving = false;

  /// How far a finger has pulled it: up freely, down only a little, held
  /// back.
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    widget.onReady(this);
    _c.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && _leaving) _finish();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed && !_leaving) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
      _stay = Timer(widget.notice.duration, leave);
    }
  }

  /// Flicked away (or making room for the next): it goes on at once, with
  /// the finger's speed, instead of easing off from a standstill.
  bool _flung = false;

  /// Back up and away. [fast]: another takes its place, so quicker.
  /// [velocity]: flicked up this fast (logical pixels a second).
  void leave({bool fast = false, double velocity = 0}) {
    if (_leaving || !mounted) return;
    _leaving = true;
    _stay?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 0;
      // A status change from a set value isn't always reported.
      _finish();
      return;
    }
    if (fast || velocity > 0) {
      _flung = true;
      // The faster the flick, the sooner it's gone.
      final ms = fast
          ? 160
          : (52000 / velocity.clamp(260, 2600)).clamp(140, 220);
      _c.animateBack(0, duration: Duration(milliseconds: ms.round()));
    } else {
      _c.reverse();
    }
  }

  bool _finished = false;

  /// Out of the overlay, once.
  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onGone();
  }

  @override
  void dispose() {
    _stay?.cancel();
    widget.onDropped();
    _c.dispose();
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.notice;
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: top + AppSpacing.sm,
      left: readingGutter(context, column: 560),
      right: readingGutter(context, column: 560),
      // Read as one thing that stays put while it slides: told apart from
      // the finger's part, and cut by the edge as it left, a screen reader
      // was given it twice.
      child: Semantics(
        liveRegion: true,
        container: true,
        onDismiss: leave,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) {
            _stay?.cancel();
            _back.stop();
          },
          onVerticalDragUpdate: (d) => setState(() {
            final dy = d.delta.dy;
            // Down, it gives less and less: it only goes up and away.
            _drag = _drag + (_drag > 0 || dy > 0 ? dy * 0.3 : dy);
            _drag = _drag.clamp(-200.0, 18.0);
          }),
          onVerticalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (_drag < -28 || v < -300) {
              leave(velocity: math.max(-v, 600));
            } else {
              _from = _drag;
              _back.forward(from: 0);
              _stay = Timer(widget.notice.duration, leave);
            }
          },
          child: AnimatedBuilder(
            animation: _in,
            builder: (_, child) {
              final leaving = _c.status == AnimationStatus.reverse;
              // Flung: quickest as it starts, like the finger let it go.
              final t = leaving && _flung
                  ? 1 - Curves.easeOutCubic.transform(1 - _c.value)
                  : _in.value;
              return Transform.translate(
                offset: Offset(0, -(1 - t) * (top + 96) + _drag),
                child: Transform.scale(
                  // Grows the last bit as it lands; shrinks a touch going.
                  scale: leaving
                      ? 0.96 + 0.04 * t
                      : 0.94 + 0.06 * t.clamp(0, 1),
                  alignment: Alignment.topCenter,
                  child: Opacity(
                    opacity: (leaving ? t : t * 1.6).clamp(0.0, 1.0),
                    alwaysIncludeSemantics: true,
                    child: child,
                  ),
                ),
              );
            },
            child: Material(
              type: MaterialType.transparency,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: n.ground.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(AppRadius.card - 4),
                  border: Border.all(color: n.tint.withValues(alpha: 0.35)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                  ),
                  child: DefaultTextStyle(
                    style: AppFonts.ui(size: AppFontSize.bodyLg),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 28),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 1,
                        child: n.content,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Where the notices drop in: an overlay over the whole app (its pages,
/// sheets and dialogs), so a notice can come from anywhere, even from
/// above the navigator.
class TopNoticeLayer extends StatefulWidget {
  const TopNoticeLayer({super.key, required this.child});
  final Widget child;

  @override
  State<TopNoticeLayer> createState() => _TopNoticeLayerState();
}

class _TopNoticeLayerState extends State<TopNoticeLayer> {
  late final _app = OverlayEntry(
    builder: (_) => widget.child,
    maintainState: true,
  );

  @override
  void didUpdateWidget(TopNoticeLayer old) {
    super.didUpdateWidget(old);
    if (old.child != widget.child) _app.markNeedsBuild();
  }

  @override
  void dispose() {
    _held = false;
    hideTopNotice();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_app]);
}
