import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/local/page_store.dart';

/// Where search lists are kept between launches (none on the web preview).
final pageStoreProvider = Provider<PageStore?>((ref) {
  if (kIsWeb) return null;
  return FilePageStore(getApplicationCacheDirectory());
});
