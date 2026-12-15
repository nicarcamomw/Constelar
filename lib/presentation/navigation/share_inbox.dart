import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import '../../domain/share/shared_link.dart';
import '../state/ambiente_providers.dart';
import '../state/movie_providers.dart';
import '../state/search_providers.dart';
import 'router.dart';

/// What other apps share with Constelar (Android's share sheet): a link or
/// a title, looked for in its ambiente, or its page opened when the link
/// names one.
abstract final class ShareInbox {
  static const _channel = MethodChannel('constelar/share');

  /// Listens for shares while the app is open, and takes the one that
  /// launched it. Android only; nothing to do elsewhere.
  static Future<void> start(ProviderContainer c) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shared') await _take(c, call.arguments);
    });
    try {
      await _take(c, await _channel.invokeMethod<Object?>('initial'));
    } on Object {
      // An older build without the channel: nothing was shared.
    }
  }

  static Future<void> _take(ProviderContainer c, Object? shared) async {
    if (shared is! Map) return;
    final link = SharedLink.parse(
      shared['text'] as String?,
      subject: shared['subject'] as String?,
    );
    if (link == null) return;
    final route = await prepare(c, link);
    WidgetsBinding.instance
      ..addPostFrameCallback(
        (_) => route == '/buscar' ? appRouter.go(route) : appRouter.push(route),
      )
      ..scheduleFrame();
  }

  /// Moves to the link's ambiente and leaves its words in that search;
  /// returns where to go: the title's page, or the search.
  @visibleForTesting
  static Future<String> prepare(ProviderContainer c, SharedLink link) async {
    final Ambiente to = link.ambiente ?? c.read(ambienteProvider);
    await c.read(ambienteActionsProvider).switchTo(to);
    if (link.title != null) return '/pelicula/${link.title}';
    if (to == Ambiente.sunny) {
      c.read(movieSearchTextProvider.notifier).setNow(link.query);
    } else {
      c.read(searchTextProvider.notifier).setNow(link.query);
    }
    return '/buscar';
  }
}
