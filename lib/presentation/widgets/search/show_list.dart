import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/ambiente/ambiente.dart';
import '../../state/search_page_providers.dart';

/// If someone came to Buscar for [world]'s list ([showSearchListProvider])
/// and it's in sight ([there]): the page goes to where it begins ([list]).
void goToSearchList(
  WidgetRef ref,
  Ambiente world,
  GlobalKey list, {
  required bool there,
}) {
  if (ref.watch(showSearchListProvider) != world || !there) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final at = list.currentContext;
    if (at == null || !at.mounted) return;
    ref.read(showSearchListProvider.notifier).done();
    Scrollable.ensureVisible(at);
  });
}
