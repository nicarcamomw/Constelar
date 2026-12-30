import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import 'sky_providers.dart';

const _ambienteKey = 'ambiente';

/// The ambiente kept on the phone (null: never chosen). Public so the app
/// can read it before its first frame.
final storedAmbienteProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_ambienteKey),
);

/// The ambiente chosen in this run, ahead of the phone's own copy: a touch
/// on the switch moves the app at once, and the slower write to the phone
/// follows behind. Null until the switch is touched.
class ChosenAmbiente extends Notifier<Ambiente?> {
  /// Writes of its own still on their way to the phone.
  var _writing = 0;

  @override
  Ambiente? build() {
    // Changed on the phone by something else (a backup brought back): the
    // phone's copy leads again.
    ref.listen(storedAmbienteProvider, (_, next) {
      final stored = next.value;
      if (_writing > 0 || stored == null || state == null) return;
      if (Ambiente.byName(stored) != state) state = null;
    });
    return null;
  }

  /// Moves the app to [a] now, while [write] keeps it on the phone.
  Future<void> choose(Ambiente a, Future<void> Function() write) async {
    state = a;
    _writing++;
    try {
      await write();
    } finally {
      _writing--;
    }
  }
}

final chosenAmbienteProvider = NotifierProvider<ChosenAmbiente, Ambiente?>(
  ChosenAmbiente.new,
);

/// The ambiente the app is in. Kept on the phone: Constelar opens where the
/// Controller left it.
final ambienteProvider = Provider<Ambiente>(
  (ref) =>
      ref.watch(chosenAmbienteProvider) ??
      Ambiente.byName(ref.watch(storedAmbienteProvider).value),
);

/// The other world, while the change to it is rehearsed out of sight
/// (WorldRehearsal); null the rest of the time.
class RehearsedAmbiente extends Notifier<Ambiente?> {
  @override
  Ambiente? build() => null;

  void show(Ambiente? a) => state = a;
}

final rehearsedAmbienteProvider =
    NotifierProvider<RehearsedAmbiente, Ambiente?>(RehearsedAmbiente.new);

/// The ambiente on screen: what the app's look follows. The one the app is
/// in, but for a rehearsal.
final shownAmbienteProvider = Provider<Ambiente>(
  (ref) => ref.watch(rehearsedAmbienteProvider) ?? ref.watch(ambienteProvider),
);

/// Where the last switch was touched, in global coordinates: the new sky
/// opens from there. Null means from the top of the screen.
final ambienteRevealOrigin = ValueNotifier<Offset?>(null);

/// The switch being dragged: the other sky opens as far as the finger has
/// gone ([progress], 0..1), from [origin]. Null when no finger holds it.
typedef AmbientePeek = ({Ambiente to, Offset origin, double progress});
final ambientePeek = ValueNotifier<AmbientePeek?>(null);

/// True while a new sky opens: a touch on the switch then waits for it,
/// rather than turning back halfway.
final ambienteOpening = ValueNotifier<bool>(false);

/// Takes a picture of the whole screen as it is now (set by the shell):
/// null when it can't, or with reduced motion.
ui.Image? Function()? ambienteSnapshot;

/// The wave over the whole screen as the ambiente changes: [shot] is the
/// screen as it was, and a circle opening from [origin] wipes it away over
/// the new one, from [from] of the way (where a drag left it; 0 for a
/// touch). Null when no wave is on. Whoever ends the wave disposes [shot].
typedef AmbienteWave = ({ui.Image shot, Offset? origin, double from});
final ambienteWave = ValueNotifier<AmbienteWave?>(null);

/// The most of the way a drag on the switch opens the other sky: the rest
/// opens once let go.
const ambientePeekReach = 0.6;

/// When the ambiente last changed by the switch: the moon or the sun that
/// arrives then lights up as the new sky finishes opening.
DateTime? ambienteSwitchedAt;

class AmbienteActions {
  AmbienteActions(this._ref);
  final Ref _ref;

  /// Moves to [to]; [from] is where the touch was, for the reveal. Without
  /// [wave] it's simply changed (the app is covered: nobody would see it).
  Future<void> switchTo(Ambiente to, {Offset? from, bool wave = true}) async {
    if (to == _ref.read(ambienteProvider)) return;
    ambienteRevealOrigin.value = from;
    ambienteSwitchedAt = DateTime.now();
    // The screen as it is, before anything changes: the wave wipes it away
    // over the new one. A drag let go goes on from where it was.
    final shot = wave ? ambienteSnapshot?.call() : null;
    if (shot != null) {
      final peek = ambientePeek.value;
      final held = peek != null && peek.to == to;
      ambienteWave.value?.shot.dispose();
      ambienteWave.value = (
        shot: shot,
        origin: held ? peek.origin : from,
        from: held ? peek.progress * ambientePeekReach : 0,
      );
    }
    // The app moves on this very frame; the phone's copy is written behind
    // it (waiting for it put a database round trip between the touch and
    // the sky starting to open).
    final prefs = _ref.read(prefsRepositoryProvider);
    await _ref
        .read(chosenAmbienteProvider.notifier)
        .choose(to, () => prefs.set(_ambienteKey, to.name));
  }
}

final ambienteActionsProvider = Provider<AmbienteActions>(AmbienteActions.new);
