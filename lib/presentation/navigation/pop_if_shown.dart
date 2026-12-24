import 'package:flutter/widgets.dart';

/// Closes the page or sheet [context] is in, only while it's the one on
/// top: called after something was saved, a second quick tap would find it
/// already leaving and take the page below with it.
void popIfShown(BuildContext context) {
  if (ModalRoute.isCurrentOf(context) ?? false) Navigator.pop(context);
}
