import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../domain/entities/game.dart';
import '../domain/entities/game_guide.dart' show LogroTier;
import '../domain/entities/rango.dart';
import '../domain/logic/festivity.dart';
import '../domain/logic/greeting_moment.dart';
import '../domain/logic/library_query.dart';
import '../domain/logic/release_day.dart';
import '../domain/logic/seron.dart';
import '../domain/progress/avatar_frame.dart';
import '../domain/sky/sky_map.dart';
import '../domain/sky/sky_theme.dart';
import '../domain/stats/insights.dart';
import '../domain/travesias/travesia.dart';
import '../domain/usurpadores/requirement.dart';
import '../domain/usurpadores/usurpador.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// A Sunny genre key's name in the app's language.
String movieGenreName(AppLocalizations l, String key) => switch (key) {
  'accion' => l.movieGenreAccion,
  'aventura' => l.movieGenreAventura,
  'animacion' => l.movieGenreAnimacion,
  'comedia' => l.movieGenreComedia,
  'crimen' => l.movieGenreCrimen,
  'documental' => l.movieGenreDocumental,
  'drama' => l.movieGenreDrama,
  'familia' => l.movieGenreFamilia,
  'fantasia' => l.movieGenreFantasia,
  'historia' => l.movieGenreHistoria,
  'terror' => l.movieGenreTerror,
  'musica' => l.movieGenreMusica,
  'misterio' => l.movieGenreMisterio,
  'romance' => l.movieGenreRomance,
  'cienciaFiccion' => l.movieGenreCienciaFiccion,
  'suspenso' => l.movieGenreSuspenso,
  'belica' => l.movieGenreBelica,
  'western' => l.movieGenreWestern,
  'telefilme' => l.movieGenreTelefilme,
  _ => key,
};

/// The languages Constelar speaks, and "follow the phone".
enum AppLanguage {
  sistema(null),
  es('es'),
  en('en'),
  ja('ja');

  const AppLanguage(this.code);
  final String? code;

  /// Each language named in itself, so anyone can find theirs.
  String label(AppLocalizations l) => switch (this) {
    sistema => l.languageSystem,
    es => 'Español',
    en => 'English',
    ja => '日本語',
  };

  static AppLanguage byCode(String? code) => values.firstWhere(
    (x) => x.code == code && code != null,
    orElse: () => sistema,
  );
}

/// The language actually used: the chosen one, or the phone's if Constelar
/// speaks it, or Spanish.
Locale resolveLocale(AppLanguage chosen, Locale device) {
  if (chosen.code != null) return Locale(chosen.code!);
  final supported = AppLocalizations.supportedLocales.map(
    (l) => l.languageCode,
  );
  return supported.contains(device.languageCode)
      ? Locale(device.languageCode)
      : const Locale('es');
}

extension L10nContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

/// How it's going in a world with no end, in the current language.
extension RangoWords on AppLocalizations {
  /// A rank's name: the app's own word for those it knows.
  String tierName(String name) =>
      name.startsWith('#') ? rangoTier(name.substring(1)) : name;

  /// "Diamante 2", or "2.º lugar".
  String markName(Rango rango, Marca m) => rango.kind == RangoKind.temporada
      ? rangoPlace(formatPlace(m.place))
      : [
          tierName(rango.scale.names[m.tier]),
          if (m.level case final level?) '$level',
        ].join(' ');

  /// "18 ganados, 6 empates, 4 perdidos": only what was told. In a racing
  /// game, the races won.
  String markCount(Marca m, {required bool races}) => races
      ? (m.won == null ? '' : rangoRaces(m.won!))
      : [
          if (m.won case final n?) rangoWon(n),
          if (m.drawn case final n?) rangoDrawn(n),
          if (m.lost case final n?) rangoLost(n),
        ].join(Intl.getCurrentLocale().startsWith('ja') ? '、' : ', ');
}

/// How the domain's words read in the current language. The domain itself
/// speaks no language: these are the only place its values become text.
extension DomainWords on AppLocalizations {
  String status(GameStatus s) => switch (s) {
    GameStatus.jugando => statusPlaying,
    GameStatus.terminado => statusFinished,
    GameStatus.completo => statusComplete,
    GameStatus.pendiente => statusPending,
    GameStatus.abandonado => statusAbandoned,
  };

  String statusPlural(GameStatus s) => switch (s) {
    GameStatus.jugando => pluralPlaying,
    GameStatus.terminado => pluralFinished,
    GameStatus.completo => pluralComplete,
    GameStatus.pendiente => pluralPending,
    GameStatus.abandonado => pluralAbandoned,
  };

  String logroTier(LogroTier t) => switch (t) {
    LogroTier.platino => logrosPlatino,
    LogroTier.oro => logrosOro,
    LogroTier.plata => logrosPlata,
    LogroTier.bronce => logrosBronce,
  };

  /// How a status reads in Constelar's own words.
  String statusLore(GameStatus s) => switch (s) {
    GameStatus.jugando => lorePlaying,
    GameStatus.terminado => loreFinished,
    GameStatus.completo => loreComplete,
    GameStatus.pendiente => lorePending,
    GameStatus.abandonado => loreAbandoned,
  };

  String sort(LibrarySort s) => switch (s) {
    LibrarySort.recientes => sortRecent,
    LibrarySort.titulo => sortTitle,
    LibrarySort.horas => sortHours,
    LibrarySort.nota => sortRating,
    LibrarySort.corto => sortShortest,
  };

  String rank(Rank r) => switch (r) {
    Rank.controlador => rankControlador,
    Rank.viajero => rankViajero,
    Rank.cartografo => rankCartografo,
    Rank.archivista => rankArchivista,
    Rank.astronomo => rankAstronomo,
    Rank.heraldo => rankHeraldo,
    Rank.usurpador => rankUsurpador,
  };

  String rarityName(Rarity r) => switch (r) {
    Rarity.r => rarityR,
    Rarity.sr => raritySr,
    Rarity.ssr => raritySsr,
    Rarity.ul => rarityUl,
    Rarity.dios => rarityDios,
  };

  String frame(AvatarFrame f) => switch (f) {
    AvatarFrame.luz => frameLuz,
    AvatarFrame.orbita => frameOrbita,
    AvatarFrame.brujula => frameBrujula,
    AvatarFrame.archivo => frameArchivo,
    AvatarFrame.constelacion => frameConstelacion,
    AvatarFrame.heraldo => frameHeraldo,
    AvatarFrame.brasa => frameBrasa,
  };

  /// R, SR, SSR, UL stay as they are everywhere; the gods are named.
  String rarityCode(Rarity r) => r == Rarity.dios ? rarityCodeDios : r.label;

  String skyTheme(SkyTheme t) => switch (t) {
    SkyTheme.vacio => themeVacio,
    SkyTheme.nebulosa => themeNebulosa,
    SkyTheme.aurora => themeAurora,
    SkyTheme.eclipse => themeEclipse,
  };

  String skyThemeDescription(SkyTheme t) => switch (t) {
    SkyTheme.vacio => themeVacioDesc,
    SkyTheme.nebulosa => themeNebulosaDesc,
    SkyTheme.aurora => themeAuroraDesc,
    SkyTheme.eclipse => themeEclipseDesc,
  };

  /// A catalog genre as it reads in this language; anything else, as is.
  String genre(String g) => switch (normalize(g)) {
    'accion' => genreAccion,
    'aventura' => genreAventura,
    'rpg' => genreRpg,
    'metroidvania' => genreMetroidvania,
    'soulslike' => genreSoulslike,
    'plataformas' => genrePlataformas,
    'shooter' => genreShooter,
    'terror' => genreTerror,
    'roguelike' => genreRoguelike,
    'estrategia' => genreEstrategia,
    'puzzle' => genrePuzzle,
    'lucha' => genreLucha,
    'carreras' => genreCarreras,
    'deportes' => genreDeportes,
    'simulacion' => genreSimulacion,
    'mundo abierto' => genreMundoAbierto,
    'narrativo' => genreNarrativo,
    'sandbox' => genreSandbox,
    'indie' => genreIndie,
    'multijugador' => genreMultijugador,
    _ when g == SkyMap.errantes => genreErrantes,
    _ => g,
  };

  /// Platform names are brands, except these three.
  String platform(String p) => switch (p) {
    'Móvil' => platformMovil,
    'Retro' => platformRetro,
    'Otra' => platformOtra,
    _ => p,
  };

  String requirement(Requirement r) => switch (r.kind) {
    RequirementKind.seron => reqSeron(formatSeron(r.target)),
    RequirementKind.estrellas => reqStars(r.target),
    RequirementKind.completos => reqComplete(r.target),
    RequirementKind.genero => reqGenre(r.target, genre(r.genre ?? '')),
    RequirementKind.horas => reqHours(r.target),
    RequirementKind.horasEnUno => reqHoursOne(r.target),
    RequirementKind.solen => reqSolen(formatSeron(r.target)),
    RequirementKind.vistas => reqSeen(r.target),
    RequirementKind.generoVisto => reqSeenGenre(
      r.target,
      movieGenreName(this, r.genre ?? ''),
    ),
    RequirementKind.series => reqSeries(r.target),
    RequirementKind.horasVistas => reqWatched(r.target),
  };

  String travesiaTitle(Travesia t) => switch (t.festivity) {
    final f? => _seasonTitle(f, sunny: t.isSunny),
    null => _kindTitle(t),
  };

  String _seasonTitle(Festivity f, {required bool sunny}) => switch (f) {
    Festivity.christmas => sunny ? travChristmasSunny : travChristmasTsuki,
    Festivity.newYear => sunny ? travNewYearSunny : travNewYearTsuki,
    Festivity.valentine => sunny ? travValentineSunny : travValentineTsuki,
    Festivity.halloween => sunny ? travHalloweenSunny : travHalloweenTsuki,
  };

  String _kindTitle(Travesia t) => switch (t.kind) {
    TravesiaKind.horas =>
      t.span == TravesiaSpan.semana ? travTitleHoursWeek : travTitleHoursMonth,
    TravesiaKind.dias => travTitleDays,
    TravesiaKind.terminar =>
      t.target == 1 ? travTitleFinishOne : travTitleFinishMany,
    TravesiaKind.completar => travTitleComplete,
    TravesiaKind.genero => travTitleGenre(genre(t.genre ?? '')),
    TravesiaKind.peliculas =>
      t.span == TravesiaSpan.semana ? travTitleFilmsWeek : travTitleFilmsMonth,
    TravesiaKind.horasSunny =>
      t.span == TravesiaSpan.semana ? travTitleLightWeek : travTitleLightMonth,
    TravesiaKind.diasSunny => travTitleSunnyDays,
    TravesiaKind.serie => travTitleSeries,
    TravesiaKind.generoSunny => travTitleSunnyGenre(
      movieGenreName(this, t.genre ?? ''),
    ),
    TravesiaKind.guardada => travTitleKept,
    TravesiaKind.clasico => travTitleClassic,
  };

  /// "Travesía cumplida", and what it paid, in its world's light.
  String travesiaDone(Travesia t, String amount) => t.isSunny
      ? travesiaNoticeSolen(travesiaTitle(t), amount)
      : travesiaNotice(travesiaTitle(t), amount);

  String travesiaDescription(Travesia t) {
    final when = switch (t.festivity) {
      Festivity.christmas => travWhenChristmas,
      Festivity.newYear => travWhenNewYear,
      Festivity.valentine => travWhenValentine,
      Festivity.halloween => travWhenHalloween,
      null => t.span == TravesiaSpan.semana ? travWhenWeek : travWhenMonth,
    };
    return switch (t.kind) {
      TravesiaKind.horas => travDescHours(t.target, when),
      TravesiaKind.dias => travDescDays(t.target, when),
      TravesiaKind.terminar => travDescFinish(t.target, when),
      TravesiaKind.completar => travDescComplete(t.target, when),
      TravesiaKind.genero => travDescGenre(genre(t.genre ?? ''), when),
      TravesiaKind.peliculas => travDescFilms(t.target, when),
      TravesiaKind.horasSunny => travDescLight(t.target, when),
      TravesiaKind.diasSunny => travDescSunnyDays(t.target, when),
      TravesiaKind.serie => travDescSeries(when),
      TravesiaKind.generoSunny when t.target > 1 => travDescSunnyGenreMany(
        movieGenreName(this, t.genre ?? ''),
        t.target,
        when,
      ),
      TravesiaKind.generoSunny => travDescSunnyGenre(
        movieGenreName(this, t.genre ?? ''),
        when,
      ),
      TravesiaKind.guardada => travDescKept(when),
      TravesiaKind.clasico => travDescClassic(when),
    };
  }

  /// A ledger line. Travesía lines hold the Travesía's id: [travesias]
  /// finds its title, if it's still around.
  String ledgerLine(SeronEntry e, {Travesia? Function(String id)? travesias}) =>
      switch (e.source) {
        SeronSource.mundo => ledgerWorld(e.title),
        SeronSource.horas => ledgerHours(e.title),
        SeronSource.estrella => ledgerStar(e.title),
        SeronSource.completo => ledgerWhole(e.title),
        SeronSource.travesia || SeronSource.solenTravesia => switch (travesias
            ?.call(e.title)) {
          final Travesia t => ledgerTravesia(travesiaTitle(t)),
          null => ledgerTravesiaAny,
        },
        SeronSource.racha => ledgerStreak(_streakDays(e)),
        SeronSource.solenRacha => ledgerSolenStreak(_streakDays(e)),
        SeronSource.solenObra => ledgerSolenObra(e.title),
        SeronSource.solenVista => ledgerSolenVista(e.title),
        SeronSource.solenRevista => ledgerSolenRevista(e.title),
        SeronSource.solenResena => ledgerSolenResena(e.title),
        SeronSource.solenEpisodios => ledgerSolenEpisodios(e.title),
      };

  /// Older lines held "7 días": the number is what matters.
  static int _streakDays(SeronEntry e) =>
      int.tryParse(RegExp(r'^\d+').stringMatch(e.title) ?? '') ?? 0;

  /// Where Seron came from, in the stats.
  String seronSource(SeronSource s) => switch (s) {
    SeronSource.mundo => seronSourceMundo,
    SeronSource.horas => seronSourceHoras,
    SeronSource.estrella => seronSourceEstrella,
    SeronSource.completo => seronSourceCompleto,
    SeronSource.travesia || SeronSource.solenTravesia => seronSourceTravesia,
    SeronSource.racha || SeronSource.solenRacha => seronSourceRacha,
    SeronSource.solenObra => solenSourceObra,
    SeronSource.solenVista => solenSourceVista,
    SeronSource.solenRevista => solenSourceRevista,
    SeronSource.solenResena => solenSourceResena,
    SeronSource.solenEpisodios => solenSourceEpisodios,
  };

  /// A stats bar's label: a genre, a platform, or one of Insights' own.
  String statsLabel(String key) => switch (key) {
    Insights.others => statsOthers,
    Insights.noPlatform => statsNoPlatform,
    _ => platform(genre(key)),
  };

  /// What the greeting says at a [GreetingMoment] (see
  /// [GreetingMoment.at]). Changes at 5, 12, 20 and midnight (the hour
  /// is looked at again each hour: `nextHourTurn`).
  String greeting(GreetingMoment m) => switch (m.kind) {
    GreetingKind.morning => greetingMorning,
    GreetingKind.afternoon => greetingAfternoon,
    GreetingKind.night => greetingNight,
    GreetingKind.lateNight => greetingLateNight,
    GreetingKind.eclipseDay => greetingEclipseDay,
    GreetingKind.eclipseNight => greetingEclipseNight,
    GreetingKind.meteors => greetingMeteors,
    GreetingKind.anniversary => greetingAnniversary(m.years),
    GreetingKind.festivity => switch (m.festivity!) {
      Festivity.christmas => greetingChristmas,
      Festivity.newYear => greetingNewYear,
      Festivity.valentine => greetingValentine,
      Festivity.halloween => greetingHalloween,
    },
  };

  /// "Quedan 3 días", or "Último día".
  String timeLeft(DateTime end, DateTime now) {
    // Counted as dates: a day the clocks change lasts 23 hours here.
    final days = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    return days <= 1 ? lastDay : daysLeft(days);
  }
}

// Numbers, hours and dates in the language in use (Intl.defaultLocale,
// which the app sets with the language).

/// 12480 → "12.480" in Spanish, "12,480" in English and Japanese.
String formatSeron(int n) =>
    NumberFormat.decimalPattern(Intl.getCurrentLocale()).format(n);

bool get _japanese => Intl.getCurrentLocale().startsWith('ja');

/// "31 h", "12,5 h", "2.730 h", "45 min"; in Japanese "31時間", "45分". The
/// number and its unit never part at the end of a line.
String formatHours(double h) {
  if (h <= 0) return _japanese ? '0時間' : '0\u00a0h';
  final m = (h * 60).round();
  if (m < 60) {
    return _japanese ? '$m分' : '$m\u00a0min';
  }
  final n = NumberFormat('#,##0.#', Intl.getCurrentLocale()).format(h);
  return _japanese ? '$n時間' : '$n\u00a0h';
}

/// "35 %" in Spanish, "35%" in English and Japanese.
String formatPercent(int n) =>
    Intl.getCurrentLocale().startsWith('es') ? '$n\u00a0%' : '$n%';

/// "12 nov 2026", "Nov 12, 2026", "2026年11月12日".
String formatDate(DateTime d) =>
    DateFormat.yMMMd(Intl.getCurrentLocale()).format(d);

/// "19 de noviembre de 2026", "November 19, 2026", "2026年11月19日".
String formatLongDate(DateTime d) =>
    DateFormat.yMMMMd(Intl.getCurrentLocale()).format(d);

/// "29 nov", or with its year outside the current one.
String formatDay(DateTime d, {DateTime? now}) {
  final locale = Intl.getCurrentLocale();
  final sameYear = d.year == (now ?? DateTime.now()).year;
  return (sameYear ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale)).format(
    d,
  );
}

/// "14 de diciembre", "December 14", "12月14日"; with its year only when
/// the day alone could be taken for another.
String formatWholeDay(DateTime d, {DateTime? now}) =>
    (now ?? DateTime.now()).difference(d).inDays.abs() < 300
    ? DateFormat.MMMMd(Intl.getCurrentLocale()).format(d)
    : formatLongDate(d);

/// "2.º", "2nd", "2位".
String formatPlace(int n) {
  final locale = Intl.getCurrentLocale();
  if (locale.startsWith('es')) return '$n.º';
  if (locale.startsWith('ja')) return '$n位';
  final teen = n % 100 >= 11 && n % 100 <= 13;
  return '$n${switch (n % 10) {
    1 when !teen => 'st',
    2 when !teen => 'nd',
    3 when !teen => 'rd',
    _ => 'th',
  }}';
}

/// When a title came out, as a poster's line says it: its year, or the
/// day itself ("12 mar") while it's still to come.
/// One of which only the year or the quarter is known says its year; only
/// the month, that month.
String? releaseLine(
  int? year,
  DateTime? day, {
  DatePrecision precision = DatePrecision.day,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  if (day != null &&
      precision != DatePrecision.year &&
      precision != DatePrecision.quarter &&
      day.isAfter(DateTime(today.year, today.month, today.day))) {
    return precision == DatePrecision.month
        ? formatMonth(day, now: today)
        : formatDay(day, now: today);
  }
  return year == null ? null : '$year';
}

/// A launch still to come of which only the year, the quarter or the month
/// is known, [d] being the last day of it: "Durante 2027", "Primer trimestre
/// de 2027", "Marzo de 2027".
String vagueDate(
  AppLocalizations l,
  DateTime d,
  DatePrecision precision, {
  DateTime? now,
}) => switch (precision) {
  DatePrecision.year => l.calendarSometime(d.year),
  DatePrecision.quarter => l.releaseQuarter('q${(d.month + 2) ~/ 3}', d.year),
  DatePrecision.month => toBeginningOfSentenceCase(formatMonth(d, now: now)),
  DatePrecision.day => formatDay(d, now: now),
};

/// When a game came out, in full, as far as it's known: "25 de febrero de
/// 2022", "Marzo de 2020", "1987".
String formatRelease(AppLocalizations l, DateTime d, DatePrecision precision) =>
    switch (precision) {
      DatePrecision.year => '${d.year}',
      DatePrecision.quarter => vagueDate(l, d, precision),
      DatePrecision.month => toBeginningOfSentenceCase(
        DateFormat.yMMMM(Intl.getCurrentLocale()).format(d),
      ),
      DatePrecision.day => formatLongDate(d),
    };

/// A month to say since when: "marzo" this year, "marzo de 2025" before.
String formatMonth(DateTime d, {DateTime? now}) {
  final locale = Intl.getCurrentLocale();
  final sameYear = d.year == (now ?? DateTime.now()).year;
  return (sameYear ? DateFormat.MMMM(locale) : DateFormat.yMMMM(locale)).format(
    d,
  );
}
