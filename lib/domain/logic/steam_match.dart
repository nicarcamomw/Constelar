import '../entities/game.dart';
import '../entities/steam_game.dart';
import 'library_query.dart' show normalize;

/// Which of the library's worlds a Steam one is.
class SteamMatch {
  SteamMatch(Iterable<Game> library) {
    for (final g in library) {
      if (g.igdbId case final id?) {
        _byId[id] ??= g;
      } else {
        // Added by hand, with nothing but its name.
        _byName[normalize(g.title)] ??= g;
      }
    }
  }

  final _byId = <int, Game>{};
  final _byName = <String, Game>{};

  Game? of(SteamGame s) {
    final r = s.result;
    if (r == null) return null;
    return _byId[r.id] ?? _byName[normalize(r.name)];
  }

  /// Whether Steam says more of [here] than the library does.
  static bool improves(Game here, SteamGame s) =>
      !here.owned || s.hours > here.hours;
}
