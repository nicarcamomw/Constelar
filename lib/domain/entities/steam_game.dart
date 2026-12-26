import 'game.dart';
import 'game_result.dart';

/// Why a Steam library didn't come.
enum SteamTrouble {
  /// No profile by that name.
  missing,

  /// It's there, but its games aren't public.
  private,
}

/// One world of a Steam library: how long it was played, when last, and
/// which of IGDB's it is (null: not known there).
class SteamGame {
  const SteamGame({
    required this.name,
    required this.minutes,
    this.lastPlayed,
    this.result,
  });

  factory SteamGame.fromJson(Map<String, dynamic> j) => SteamGame(
    name: j['name'] as String,
    minutes: (j['minutes'] as num).toInt(),
    lastPlayed: switch (j['lastPlayed']) {
      final num s => DateTime.fromMillisecondsSinceEpoch(s.toInt() * 1000),
      _ => null,
    },
    result: switch (j['game']) {
      final Map<String, dynamic> g => GameResult.fromJson(g),
      _ => null,
    },
  );

  final String name;
  final int minutes;
  final DateTime? lastPlayed;
  final GameResult? result;

  bool get played => minutes > 0;

  /// In tenths, as the library keeps them; some played is never none.
  double get hours =>
      minutes == 0 ? 0 : ((minutes / 6).round() / 10).clamp(0.1, 99999);

  /// Played within this long is still being played.
  static const recent = Duration(days: 30);

  /// Steam doesn't say what was finished, so it's never guessed: being
  /// played, or waiting (with its hours) for the Controller to say.
  GameStatus statusAt(DateTime now) =>
      played && lastPlayed != null && now.difference(lastPlayed!) <= recent
      ? GameStatus.jugando
      : GameStatus.pendiente;
}

/// A Steam library: its worlds, each once, the most played first.
class SteamShelf {
  const SteamShelf(this.games, {this.trouble});

  factory SteamShelf.fromJson(Map<String, dynamic> j) => SteamShelf(
    _joined([
      for (final g in j['games'] as List)
        SteamGame.fromJson(g as Map<String, dynamic>),
    ]),
    trouble: SteamTrouble.values.asNameMap()[j['trouble']],
  );

  final List<SteamGame> games;
  final SteamTrouble? trouble;

  /// Two of Steam's that are one world (it and its edition): their time
  /// together.
  static List<SteamGame> _joined(List<SteamGame> games) {
    final worlds = <int, SteamGame>{};
    final unknown = <SteamGame>[];
    for (final g in games) {
      final id = g.result?.id;
      if (id == null) {
        unknown.add(g);
        continue;
      }
      final had = worlds[id];
      final last = [?had?.lastPlayed, ?g.lastPlayed];
      worlds[id] = had == null
          ? g
          : SteamGame(
              name: had.name,
              minutes: had.minutes + g.minutes,
              lastPlayed: last.isEmpty
                  ? null
                  : last.reduce((a, b) => a.isAfter(b) ? a : b),
              result: had.result,
            );
    }
    return [...worlds.values, ...unknown]
      ..sort((a, b) => b.minutes.compareTo(a.minutes));
  }
}
