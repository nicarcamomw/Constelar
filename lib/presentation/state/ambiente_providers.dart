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
  @override
  Ambiente? build() => null;

  void choose(Ambiente a) => state = a;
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

/// When the ambiente last changed by the switch: the moon or the sun that
/// arrives then lights up as the new sky finishes opening.
DateTime? ambienteSwitchedAt;

class AmbienteActions {
  AmbienteActions(this._ref);
  final Ref _ref;

  /// Moves to [to]; [from] is where the touch was, for the reveal.
  Future<void> switchTo(Ambiente to, {Offset? from}) async {
    if (to == _ref.read(ambienteProvider)) return;
    ambienteRevealOrigin.value = from;
    ambienteSwitchedAt = DateTime.now();
    await _ref.read(prefsRepositoryProvider).set(_ambienteKey, to.name);
  }
}

final ambienteActionsProvider = Provider<AmbienteActions>(AmbienteActions.new);
