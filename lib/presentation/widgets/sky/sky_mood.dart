import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How alive the sky is behind everything. Stored by [name]: never rename
/// one.
enum SkyMood {
  /// Everything it has.
  full,

  /// Half the frames, and no shooting stars: a calm sky that spends less.
  calm,

  /// Nothing up there moves by itself; the rest of the app still does.
  still;

  static SkyMood byName(String? name) =>
      values.firstWhere((m) => m.name == name, orElse: () => full);
}

/// The sky's mood now: the one chosen in Ajustes, calmed by itself while the
/// phone saves battery. Every sky clock listens to it.
abstract final class SkyMoods {
  static SkyMood _chosen = SkyMood.full;
  static bool _saving = false;

  static final now = ValueNotifier(SkyMood.full);

  static void choose(SkyMood mood) {
    _chosen = mood;
    _settle();
  }

  /// The phone saves battery (or no longer does).
  static set saving(bool value) {
    _saving = value;
    _settle();
  }

  static void _settle() =>
      now.value = _saving && _chosen == SkyMood.full ? SkyMood.calm : _chosen;

  static const _channel = MethodChannel('constelar/power');
  static var _heard = false;

  /// Hears from the phone whether it saves battery. Only Android tells;
  /// elsewhere the mood is the one chosen.
  static Future<void> hearPhone() async {
    if (_heard || kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _heard = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'saving') saving = call.arguments == true;
    });
    try {
      saving = await _channel.invokeMethod<bool>('saving') ?? false;
    } on Object {
      // Nobody to ask (a test, an older build): as if it didn't.
    }
  }
}
