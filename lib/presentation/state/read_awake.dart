import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

// A provider nobody listens to stays paused (its stream held), so a plain
// read of its future can wait for good: the library before the app draws,
// read from a notice's button, or with the screens that show it hidden.
// These listen to it until its value comes (even if the caller stopped
// waiting, so it keeps loading for the screens that follow).

extension ReadAwake on ProviderContainer {
  /// [future]'s value, read awake.
  Future<T> readAwake<T>(ProviderListenable<Future<T>> future) {
    final sub = listen(future, (_, _) {});
    return sub.read().whenComplete(sub.close);
  }
}

extension RefReadAwake on Ref {
  /// [future]'s value, read awake.
  Future<T> readAwake<T>(ProviderListenable<Future<T>> future) {
    final sub = listen(future, (_, _) {});
    return sub.read().whenComplete(sub.close);
  }
}

extension WidgetRefReadAwake on WidgetRef {
  /// [future]'s value, read awake.
  Future<T> readAwake<T>(ProviderListenable<Future<T>> future) {
    final sub = listenManual(future, (_, _) {});
    return sub.read().whenComplete(sub.close);
  }
}
