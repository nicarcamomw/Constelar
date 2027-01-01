import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/frame_log.dart';

/// The phone's own launch screen (Android 12 and up), which stays over the
/// app, alive, until the app lets go of it (`MainActivity`): the phone draws
/// it apart from the app, so it never stumbles while the app gets ready.
abstract final class PhoneLaunch {
  static const _channel = MethodChannel('constelar/launch');

  static bool _stays = false;

  /// Whether there's one, waiting to be let go of.
  static bool get stays => _stays;

  /// Asked once as the app starts, before its first frame.
  ///
  /// The phone answers on the thread the app is loading on: on the first
  /// opening after installing, well after it was asked. Given up on too soon,
  /// its launch screen was left over the app with nobody to let go of it,
  /// until it was cut off seconds later. The app loads meanwhile, and there's
  /// no first frame before the answer can come in.
  static Future<void> ask() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      _stays =
          await _channel
              .invokeMethod<bool>('stays')
              .timeout(const Duration(seconds: 3)) ??
          false;
    } on Object {
      _stays = false;
      _nobody();
    }
  }

  /// Notes, in a measuring build, what went by before the app's own code
  /// ran: the phone starting it, and Flutter with its plugins.
  static Future<void> noteBefore() async {
    if (!FrameLog.enabled) return;
    try {
      final ms = await _channel.invokeListMethod<int>('before');
      if (ms case [final phone, final flutter, final now]) {
        FrameLog.mark(
          'antes de Dart: el teléfono $phone ms, Flutter $flutter ms, '
          'ahora van $now ms',
        );
      }
      // What held the phone's main thread as the app opened, once it has.
      await Future<void>.delayed(const Duration(seconds: 9));
      final held = await _channel.invokeListMethod<String>('opening');
      for (final line in held ?? const <String>[]) {
        FrameLog.mark('hilo del teléfono: $line');
      }
    } on Object {
      // Only a note.
    }
  }

  /// [told] once it's over the app's first frame: how it is, or null when
  /// the phone opened the app without a picture of it.
  static void onShown(ValueChanged<PhoneEclipse?> told) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'shown') throw MissingPluginException();
      final said = (call.arguments as Map?)?.cast<String, num>();
      told(
        said == null
            ? null
            : (
                ms: said['ms']!.toDouble(),
                center: Offset(said['x']!.toDouble(), said['y']!.toDouble()),
                width: said['width']!.toDouble(),
              ),
      );
      return true;
    });
  }

  /// Nothing of the app's goes on from it (the login comes first): it goes by
  /// itself. Said, for a word with nobody to hear it is kept, not answered.
  static void leave() {
    if (!_stays) return;
    _stays = false;
    _nobody();
  }

  static void _nobody() =>
      _channel.setMethodCallHandler((_) => throw MissingPluginException());

  /// Takes it away; done once it's gone.
  static Future<void> letGo() async {
    _stays = false;
    try {
      await _channel
          .invokeMethod<void>('letGo')
          .timeout(const Duration(milliseconds: 500));
    } on Object {
      // It goes by itself a little later.
    }
    // It may come up only now, over an app already open.
    _nobody();
  }

  @visibleForTesting
  static void pretend({required bool stays}) => _stays = stays;
}

/// The eclipse on the phone's launch screen: how long ago it started, in
/// milliseconds, and where its picture is and how wide, in pixels.
typedef PhoneEclipse = ({double ms, Offset center, double width});
