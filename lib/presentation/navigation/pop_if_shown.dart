import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Closes the page or sheet [context] is in, only while it's the one on
/// top: called after something was saved, a second quick tap would find it
/// already leaving and take the page below with it. A page with none below
/// (opened by its address, on the web) gives way to Inicio.
void popIfShown(BuildContext context) {
  if (!(ModalRoute.isCurrentOf(context) ?? false)) return;
  final navigator = Navigator.of(context);
  navigator.canPop()
      ? navigator.pop()
      : GoRouter.maybeOf(context)?.go('/inicio');
}
