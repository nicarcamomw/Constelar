import 'package:flutter/widgets.dart';

/// How much of a body is seen as it comes in, put into its own drawing.
///
/// Faded from outside, a body needs a layer of its own: the GPU draws it
/// apart, in a picture as large as what of it is on screen, and lays that.
/// Rolling in from the side, that's another size on every frame, up to 1200
/// pixels square, and each a new picture to find room for: on a phone, one
/// frame in the middle of the change took 30 to 150 ms. Its light, its face
/// and its rocks are few pictures already: each laid that much fainter, it
/// looks the same and needs no layer.
///
/// Read as the body is painted, on the sky's beats: it isn't painted any
/// more often for it.
class BodyFade extends ChangeNotifier {
  Animation<double> _opacity = kAlwaysCompleteAnimation;

  /// What the body fades by from now on; it's painted once with it.
  set opacity(Animation<double> value) {
    if (identical(value, _opacity)) return;
    _opacity = value;
    notifyListeners();
  }

  double get value => _opacity.value.clamp(0.0, 1.0);

  /// The body draws itself this faint: whoever shows it needn't.
  bool byItself = false;

  /// Something lies over it that knows nothing of this (an eclipse's
  /// shadow): both have to fade as one.
  bool covered = false;

  bool get alone => byItself && !covered;

  static BodyFade? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BodyFadeScope>()?.fade;
}

/// Gives a body its [fade].
class BodyFadeScope extends InheritedWidget {
  const BodyFadeScope({super.key, required this.fade, required super.child});

  final BodyFade fade;

  @override
  bool updateShouldNotify(BodyFadeScope old) => !identical(old.fade, fade);
}
