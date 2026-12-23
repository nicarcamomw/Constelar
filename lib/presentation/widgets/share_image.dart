import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import 'glass/glass_controls.dart';

/// What the [RepaintBoundary] of [card] shows, given to Android to share as
/// a picture 1080 pixels wide (what a story is), with [text] for where
/// words go too. If it can't be, a notice says so.
Future<void> shareAsImage(
  BuildContext context,
  GlobalKey card, {
  required String name,
  required String text,
}) async {
  final l = context.l;
  try {
    final box =
        card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await box.toImage(pixelRatio: 1080 / box.size.width);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/constelar-$name.png');
    await file.writeAsBytes(png!.buffer.asUint8List(), flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: text,
      ),
    );
  } on Object {
    if (!context.mounted) return;
    showGlassSnack(
      context,
      l.yearShareFailed,
      icon: Icons.error_outline_rounded,
      trouble: true,
    );
  }
}
