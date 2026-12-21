import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

extension LiveWatch on WidgetRef {
  /// [watch], but heard while the tab is out of sight too.
  ///
  /// Riverpod pauses what a widget watches while its ticker is off (a tab
  /// behind), and hands it every change at once when the tab comes back:
  /// a world changed on Inicio, or rows that came meanwhile, were all
  /// built on the frame the tab was tapped. Heard live, a screen behind
  /// takes them in quietly, as they come, and the tap only shows it.
  ///
  /// For a screen's few big inputs, from its build: not for small parts.
  T watchLive<T>(ProviderListenable<T> provider) {
    final element = this as Element;
    listen(provider, (_, _) {
      if (element.mounted) element.markNeedsBuild();
    });
    return read(provider);
  }
}
