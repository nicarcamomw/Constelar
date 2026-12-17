import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

/// How long a ficha's answer stays in memory once nothing shows it: going
/// back to a ficha a moment later shows it at once.
const fichaMemory = Duration(minutes: 3);

/// Keeps an auto-disposing provider's answer [time] past its last
/// listener (or past its making, if nothing ever listens), then lets it go:
/// a long session doesn't hold every ficha ever opened. What it fetched is
/// kept on the phone anyway (see keptAnswer), so asking again is quick; a
/// failure let go is simply tried again.
void keepAWhile(Ref ref, [Duration time = fichaMemory]) {
  KeepAliveLink? link;
  Timer? timer;
  void hold() {
    timer?.cancel();
    link ??= ref.keepAlive();
    timer = Timer(time, () {
      link?.close();
      link = null;
    });
  }

  hold();
  ref.onCancel(hold);
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
}
