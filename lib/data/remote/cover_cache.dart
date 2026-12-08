import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Where covers, posters, photos and stills are kept on the phone.
///
/// The library's default keeps only 200 pictures: a library of a hundred
/// worlds and films, plus what Buscar and the fichas show, went past it,
/// and the oldest covers were thrown away and fetched again (a shimmer, a
/// download, a decode) every time the library scrolled back to them. Same
/// folder as before, so nothing already saved is lost.
final coverCache = CacheManager(
  Config(
    DefaultCacheManager.key,
    stalePeriod: const Duration(days: 60),
    maxNrOfCacheObjects: 3000,
  ),
);
