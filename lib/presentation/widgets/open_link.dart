import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import 'glass/glass_controls.dart';

/// Opens [url] outside the app, or says it couldn't.
Future<void> openLink(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    opened = false;
  }
  if (opened || !context.mounted) return;
  showGlassSnack(
    context,
    context.l.linkFailed,
    icon: Icons.link_off_rounded,
    trouble: true,
  );
}
