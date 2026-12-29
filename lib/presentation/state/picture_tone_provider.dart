import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/picture_tone.dart';
import '../widgets/net_image.dart';
import 'search_providers.dart' show noRetry;

/// The color the picture at a URL leaves in the eye ([pictureTone]); null
/// if it has none. Read from a thumbnail decoded for it, off the screen's
/// thread. One that couldn't come is asked for again the next time.
final pictureToneProvider = FutureProvider.autoDispose.family<Color?, String>((
  ref,
  url,
) async {
  final came = Completer<ui.Image>();
  final stream = NetImage.providerFor(
    url,
    16,
  ).resolve(ImageConfiguration.empty);
  final listener = ImageStreamListener(
    (info, _) {
      if (came.isCompleted) return info.dispose();
      came.complete(info.image.clone());
      info.dispose();
    },
    onError: (e, s) {
      if (!came.isCompleted) came.completeError(e, s);
    },
  );
  stream.addListener(listener);
  try {
    final image = await came.future;
    final bytes = await image.toByteData();
    image.dispose();
    ref.keepAlive();
    return bytes == null ? null : pictureTone(bytes.buffer.asUint8List());
  } finally {
    stream.removeListener(listener);
  }
}, retry: noRetry);
