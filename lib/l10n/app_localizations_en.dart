// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navLibrary => 'Library';

  @override
  String get navSearch => 'Search';

  @override
  String get navProfile => 'Profile';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsBrowse => 'Search and watch';

  @override
  String get settingsData => 'Import and back up';

  @override
  String get back => 'Back';

  @override
  String get save => 'Save';

  @override
  String get done => 'Done';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Try again';

  @override
  String get undo => 'Undo';

  @override
  String get change => 'Change';

  @override
  String get notChosen => 'Not set';

  @override
  String get later => 'Later';

  @override
  String get add => 'Add';

  @override
  String get seeSimilar => 'See similar worlds';

  @override
  String get similarGames => 'Similar worlds';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get statusPlaying => 'Playing';

  @override
  String get statusFinished => 'Finished';

  @override
  String get statusComplete => '100%';

  @override
  String get statusPending => 'Backlog';

  @override
  String get statusAbandoned => 'Dropped';

  @override
  String get pluralPlaying => 'Playing';

  @override
  String get pluralFinished => 'Finished';

  @override
  String get pluralComplete => '100%';

  @override
  String get pluralPending => 'Backlog';

  @override
  String get pluralAbandoned => 'Dropped';

  @override
  String get lorePlaying => 'Generating Seron';

  @override
  String get loreFinished => 'One more star in the sky';

  @override
  String get loreComplete => 'A star shining whole';

  @override
  String get lorePending => 'Seron yet to harvest';

  @override
  String get loreAbandoned => 'A world gone dark';

  @override
  String get sortRecent => 'Recent';

  @override
  String get sortTitle => 'A–Z';

  @override
  String get sortHours => 'Most hours';

  @override
  String get sortRating => 'Top rated';

  @override
  String get sortShortest => 'Shortest first';

  @override
  String get rankControlador => 'Controller';

  @override
  String get rankViajero => 'Traveler';

  @override
  String get rankCartografo => 'Cartographer';

  @override
  String get rankArchivista => 'Archivist';

  @override
  String get rankAstronomo => 'Astronomer';

  @override
  String get rankHeraldo => 'Herald';

  @override
  String get rankUsurpador => 'Usurper';

  @override
  String get rarityR => 'Rare';

  @override
  String get raritySr => 'Super rare';

  @override
  String get raritySsr => 'Super super rare';

  @override
  String get rarityUl => 'Ultra';

  @override
  String get rarityDios => 'Divine';

  @override
  String get rarityCodeDios => 'GOD';

  @override
  String get themeVacio => 'Void';

  @override
  String get themeVacioDesc => 'The usual sky: deep blue and quiet nebulae.';

  @override
  String get themeNebulosa => 'Violet nebula';

  @override
  String get themeNebulosaDesc => 'A violet cloud opens behind Tsuki.';

  @override
  String get themeAurora => 'Aurora';

  @override
  String get themeAuroraDesc => 'Green and blue curtains ripple over Asobi.';

  @override
  String get themeEclipse => 'Eclipse';

  @override
  String get themeEclipseDesc =>
      'The light goes out and only the edges of things burn.';

  @override
  String get genreAccion => 'Action';

  @override
  String get genreAventura => 'Adventure';

  @override
  String get genreRpg => 'RPG';

  @override
  String get genreMetroidvania => 'Metroidvania';

  @override
  String get genreSoulslike => 'Soulslike';

  @override
  String get genrePlataformas => 'Platformer';

  @override
  String get genreShooter => 'Shooter';

  @override
  String get genreTerror => 'Horror';

  @override
  String get genreRoguelike => 'Roguelike';

  @override
  String get genreEstrategia => 'Strategy';

  @override
  String get genrePuzzle => 'Puzzle';

  @override
  String get genreLucha => 'Fighting';

  @override
  String get genreCarreras => 'Racing';

  @override
  String get genreDeportes => 'Sports';

  @override
  String get genreSimulacion => 'Simulation';

  @override
  String get genreMundoAbierto => 'Open world';

  @override
  String get genreNarrativo => 'Narrative';

  @override
  String get genreSandbox => 'Sandbox';

  @override
  String get genreIndie => 'Indie';

  @override
  String get genreMultijugador => 'Multiplayer';

  @override
  String get genreErrantes => 'Wanderers';

  @override
  String get platformMovil => 'Mobile';

  @override
  String get platformRetro => 'Retro';

  @override
  String get platformOtra => 'Other';

  @override
  String reqSeron(String amount) {
    return 'Gather $amount Seron';
  }

  @override
  String reqStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finish $count worlds',
      one: 'Finish a world',
    );
    return '$_temp0';
  }

  @override
  String reqComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get 100% in $count worlds',
      one: 'Get 100% in a world',
    );
    return '$_temp0';
  }

  @override
  String reqGenre(int count, String genre) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finish $count $genre worlds',
      one: 'Finish a $genre world',
    );
    return '$_temp0';
  }

  @override
  String reqHours(int count) {
    return 'Log $count hours across your library';
  }

  @override
  String reqHoursOne(int count) {
    return 'Spend $count hours in a single world';
  }

  @override
  String get travTitleHoursWeek => 'The long week';

  @override
  String get travTitleHoursMonth => 'The Controller\'s month';

  @override
  String get travTitleDays => 'Steady hands';

  @override
  String get travTitleFinishOne => 'One more star';

  @override
  String get travTitleFinishMany => 'Constellation underway';

  @override
  String get travTitleComplete => 'Whole shine';

  @override
  String travTitleGenre(String genre) {
    return '$genre sky';
  }

  @override
  String get travWhenWeek => 'this week';

  @override
  String get travWhenMonth => 'this month';

  @override
  String travDescHours(int count, String when) {
    return 'Log $count hours $when';
  }

  @override
  String travDescDays(int count, String when) {
    return 'Make progress in your worlds on $count different days $when';
  }

  @override
  String travDescFinish(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finish $count worlds $when',
      one: 'Finish a world $when',
    );
    return '$_temp0';
  }

  @override
  String travDescComplete(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get 100% in $count worlds $when',
      one: 'Get 100% in a world $when',
    );
    return '$_temp0';
  }

  @override
  String travDescGenre(String genre, String when) {
    return 'Finish a $genre world $when';
  }

  @override
  String ledgerWorld(String title) {
    return '$title joined your library';
  }

  @override
  String ledgerHours(String title) {
    return 'Hours in $title';
  }

  @override
  String ledgerStar(String title) {
    return '$title became a star';
  }

  @override
  String ledgerWhole(String title) {
    return '$title shines whole';
  }

  @override
  String ledgerTravesia(String title) {
    return 'Journey complete: $title';
  }

  @override
  String get ledgerTravesiaAny => 'Journey complete';

  @override
  String ledgerSolenStreak(int count) {
    return '$count-day streak in Sunny';
  }

  @override
  String ledgerStreak(int count) {
    return '$count-day streak in Tsuki';
  }

  @override
  String get homeNowPlaying => 'Now playing';

  @override
  String get solenGathered => 'SOLEN GATHERED';

  @override
  String get homeNowWatching => 'Watching now';

  @override
  String get homeLight => 'Light';

  @override
  String get homeEpisode => 'episode';

  @override
  String homeSeeAll(int count) {
    return 'See all $count';
  }

  @override
  String get statHours => 'Hours';

  @override
  String get homeUnharvested => 'Seron yet to harvest';

  @override
  String streakActive(int count) {
    return '$count-day streak';
  }

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingNight => 'Good evening';

  @override
  String get greetingLateNight => 'Up late';

  @override
  String get greetingEclipseDay => 'Eclipse day';

  @override
  String get greetingEclipseNight => 'Eclipse night';

  @override
  String get greetingMeteors => 'Stars are falling';

  @override
  String greetingAnniversary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years in Constelar',
      one: 'One year in Constelar',
    );
    return '$_temp0';
  }

  @override
  String greetingLine(String greeting) {
    return '$greeting, Controller';
  }

  @override
  String greetingLineUsurpador(String greeting) {
    return '$greeting, Usurper';
  }

  @override
  String get seronTrueName =>
      'The true name, written in the letters of the Seron: no one can read it';

  @override
  String get seronGathered => 'SERON GATHERED';

  @override
  String levelShort(int count) {
    return 'Lv. $count';
  }

  @override
  String toNextRank(String amount, String rank) {
    return '$amount to $rank';
  }

  @override
  String get firstWorldTitle => 'Light your first world';

  @override
  String get firstWorldBody => 'Every world you add starts generating Seron.';

  @override
  String wakeTitle(String title) {
    return 'Wake $title';
  }

  @override
  String get wakeOnly => 'It\'s your only sleeping world.';

  @override
  String wakeLongest(int count) {
    return 'It has waited the longest of your $count sleeping worlds.';
  }

  @override
  String get statStars => 'Stars';

  @override
  String get statComplete => '100%';

  @override
  String get searchHere => 'Search here';

  @override
  String get librarySearchHint => 'Search your library';

  @override
  String worldsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count worlds',
      one: '1 world',
    );
    return '$_temp0';
  }

  @override
  String starsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String constellationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count constellations',
      one: '1 constellation',
    );
    return '$_temp0';
  }

  @override
  String darkCount(int count) {
    return '$count dark';
  }

  @override
  String get filterAll => 'All';

  @override
  String get libraryEmptyTitle => 'The sky is dark';

  @override
  String get libraryEmptyBody =>
      'Add the worlds you\'re crossing, the ones you finished and the ones waiting. Every video game is a world of Asobi.';

  @override
  String get addFirstGame => 'Add my first world';

  @override
  String get noWorldsHere => 'No worlds here';

  @override
  String get gameName => 'World name';

  @override
  String get hoursPlayed => 'Hours played';

  @override
  String get fieldPlatform => 'Platform';

  @override
  String get fieldGenres => 'Genres';

  @override
  String get searchResults => 'Results';

  @override
  String get searchTrending => 'Shining this year';

  @override
  String noWorldNamed(String query) {
    return 'No world is called \"$query\"';
  }

  @override
  String get searchNotConnected => 'Search isn\'t connected yet';

  @override
  String get searchUnreachable => 'We couldn\'t reach Asobi';

  @override
  String get searchNotConnectedBody =>
      'Meanwhile, you can add your worlds by hand.';

  @override
  String get igdbCredit => 'Data from IGDB.com';

  @override
  String get remove => 'Remove';

  @override
  String removedSnack(String title) {
    return '$title is gone';
  }

  @override
  String get hoursLabel => 'Hours';

  @override
  String get progressLabel => 'Progress';

  @override
  String progressAbout(String main) {
    return 'Of about $main';
  }

  @override
  String get notesLabel => 'Notes';

  @override
  String get notesHint => 'What you thought, where you left off, what is left…';

  @override
  String get controllerOfAsobi => 'Controller of Asobi';

  @override
  String get usurpadoresTrophies => 'Usurpadores · Trophies';

  @override
  String get usurpadoresTitle => 'Usurpadores';

  @override
  String get skyOfAsobi => 'The sky of Asobi';

  @override
  String revealedPct(int count) {
    return '$count% revealed';
  }

  @override
  String get vitrinaNearest => 'Closest to being revealed';

  @override
  String get skyCardDark => 'Finishing a world lights the first star.';

  @override
  String starsInConstellations(String stars, String constellations) {
    return '$stars in $constellations';
  }

  @override
  String get moreUsurpadores => 'More Usurpadores are on their way';

  @override
  String get skyThemes => 'Sky themes';

  @override
  String get skyThemesBody =>
      'Unlocked with Seron, they show across Constelar.';

  @override
  String get skyDark =>
      'The sky is dark. Finishing a world lights the first star.';

  @override
  String get skyTapHint => 'Tap a star to visit its world';

  @override
  String get skySeeAll => 'See the whole sky';

  @override
  String get wanderingStar => 'WANDERING STAR';

  @override
  String constellationOf(String genre) {
    return '$genre CONSTELLATION';
  }

  @override
  String get darkWorldLine =>
      'A world gone dark. Finish it and it will shine again.';

  @override
  String litOn(String date) {
    return 'Lit on $date';
  }

  @override
  String get visitWorld => 'Visit this world';

  @override
  String seronNeeded(String amount) {
    return '$amount\nSeron';
  }

  @override
  String get unknownUsurpador => 'Unknown Usurpador';

  @override
  String trophyEarnedOn(String date) {
    return 'Trophy earned on $date';
  }

  @override
  String get trophyToReveal => 'Trophy yet to be revealed';

  @override
  String get toRevealIt => 'To reveal it';

  @override
  String chaptersWaiting(int count) {
    return '$count chapters wait to be read';
  }

  @override
  String get newUsurpador => 'NEW USURPADOR';

  @override
  String get somethingCrosses => 'SOMETHING CROSSES THE SKY';

  @override
  String get readStory => 'Read their story';

  @override
  String get travesiasTitle => 'Journeys';

  @override
  String get travesiasIntro =>
      'Every week and every month, Tsuki opens a path. Whoever walks it to the end takes its Seron.';

  @override
  String get travesiasAllDone => 'All done';

  @override
  String get travesiasToWin => 'Still to win';

  @override
  String travesiasDoneOf(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get thisWeek => 'This week';

  @override
  String get thisMonth => 'This month';

  @override
  String get pastTravesias => 'Past journeys';

  @override
  String get wentOut => 'Went out';

  @override
  String get completedLabel => 'Done';

  @override
  String get lastDay => 'Last day';

  @override
  String daysLeft(int count) {
    return '$count days left';
  }

  @override
  String travesiaNotice(String title, String amount) {
    return 'Journey complete · $title · +$amount Seron';
  }

  @override
  String get madTitle => 'Rabbit hole';

  @override
  String get madFull =>
      'The rabbit hole is full. Start again from a world to keep going.';

  @override
  String get startHere => 'Start here';

  @override
  String get madHint =>
      'Tap a world to open its similar ones. Long-press to move it.';

  @override
  String madSearching(String title) {
    return 'Looking for $title on IGDB…';
  }

  @override
  String get madFullSunny =>
      'The rabbit hole is full. Start again from a title to keep going.';

  @override
  String get madHintSunny =>
      'Tap a title to open its similar ones. Long-press to move it.';

  @override
  String madSearchingSunny(String title) {
    return 'Looking for $title on TMDB…';
  }

  @override
  String get madOfflineBodySunny =>
      'TMDB couldn\'t be reached. Check your internet and try again.';

  @override
  String get madNotConnectedBodySunny =>
      'Once Constelar connects to TMDB, similar movies and series will show up here.';

  @override
  String get madNotFoundTitleSunny => 'We couldn\'t find this title on TMDB';

  @override
  String get madNotFoundBodySunny =>
      'Try its exact name, or look it up from the Search tab.';

  @override
  String get madEmptyTitleSunny => 'No similar titles';

  @override
  String get madEmptyBodySunny =>
      'TMDB doesn\'t know movies or series like this one yet.';

  @override
  String titlesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
    );
    return '$_temp0';
  }

  @override
  String get madLoadingSunny => 'Finding similar titles…';

  @override
  String get madDeadEndSunny => 'No similar titles';

  @override
  String get madIdleSunny => 'Tap to see similar titles';

  @override
  String get yourTitle => 'Go to your title';

  @override
  String get seeTitle => 'See and add';

  @override
  String get madSeeAll => 'See the whole rabbit hole';

  @override
  String get madCenter => 'Center on the chosen one';

  @override
  String get madOfflineTitle => 'Offline';

  @override
  String get madOfflineBody =>
      'IGDB couldn\'t be reached. Check your internet and try again.';

  @override
  String get madNotConnectedBody =>
      'Once Constelar connects to IGDB, similar worlds will show up here.';

  @override
  String get madNotFoundTitle => 'We couldn\'t find this world on IGDB';

  @override
  String get madNotFoundBody =>
      'Try its exact name, or look it up from the Search tab.';

  @override
  String get madEmptyTitle => 'No similar worlds';

  @override
  String get madEmptyBody => 'IGDB doesn\'t know worlds like this one yet.';

  @override
  String gamesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games',
      one: '1 game',
    );
    return '$_temp0';
  }

  @override
  String depthLabel(int count) {
    return 'Depth $count';
  }

  @override
  String get madLoading => 'Finding similar worlds…';

  @override
  String madSimilarCount(int count) {
    return '$count similar';
  }

  @override
  String get madDeadEnd => 'No similar worlds';

  @override
  String get madError => 'Didn\'t load · Tap to retry';

  @override
  String get madIdle => 'Tap to see similar worlds';

  @override
  String get yourWorld => 'Go to your world';

  @override
  String get seeGame => 'See and add';

  @override
  String get statsTitle => 'Stats';

  @override
  String get statsSubtitle => 'Your worlds, in numbers';

  @override
  String get statsStarsByMonth => 'Stars per month';

  @override
  String get statsHoursByConstellation => 'Hours by constellation';

  @override
  String get statsHoursNote => 'A world adds to each of its genres.';

  @override
  String get statsHoursByGenreA11y => 'Hours by genre';

  @override
  String get statsByStatus => 'Your worlds by status';

  @override
  String get statsByStatusA11y => 'Worlds by status';

  @override
  String get statsPlatforms => 'Where you cross them';

  @override
  String get statsPlatformsA11y => 'Worlds by platform';

  @override
  String get statsSeronSources => 'Where your Seron comes from';

  @override
  String get statsSeronSourcesA11y => 'Seron by source';

  @override
  String statsWorldsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'worlds',
      one: 'world',
    );
    return '$_temp0';
  }

  @override
  String statsStarsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'stars',
      one: 'star',
    );
    return '$_temp0';
  }

  @override
  String get statsInTotal => 'in total';

  @override
  String get statsFinishRate => 'of what you start, you finish';

  @override
  String get statsLongest => 'The longest world';

  @override
  String get statsAverageRating => 'Your average rating';

  @override
  String get yourSeron => 'Your Seron';

  @override
  String get statsNoneInYear => 'None in the last 12 months';

  @override
  String statsByMonthA11y(String detail) {
    return 'Per month, last 12 months. $detail';
  }

  @override
  String get statsOthers => 'Others';

  @override
  String get statsNoPlatform => 'No platform';

  @override
  String get seronSourceMundo => 'Worlds added';

  @override
  String get seronSourceHoras => 'Hours';

  @override
  String get seronSourceEstrella => 'Stars';

  @override
  String get seronSourceCompleto => '100%';

  @override
  String get seronSourceTravesia => 'Journeys';

  @override
  String get seronSourceRacha => 'Streaks';

  @override
  String get statsCardOpen => 'Your worlds in numbers';

  @override
  String statsOpensWith(String amount) {
    return 'In full with $amount Seron';
  }

  @override
  String statsCardGlimpse(String hours, int count) {
    return '$hours · you finish $count% of what you start';
  }

  @override
  String get statsCardLocked =>
      'Hours by constellation, stars per month and where your Seron comes from.';

  @override
  String get avatarWearing => 'It\'s your portrait';

  @override
  String get avatarUse => 'Wear their face as your portrait';

  @override
  String get revealWear => 'Wear as portrait';

  @override
  String get avatarNoFace =>
      'No face yet: the first Usurpador earned will lend theirs.';

  @override
  String avatarSkyWorlds(String month, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count worlds finished',
      one: '1 world finished',
    );
    return '$month\'s constellation: $_temp0';
  }

  @override
  String avatarSkySeen(String month, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles seen',
      one: '1 title seen',
    );
    return '$month\'s constellation: $_temp0';
  }

  @override
  String rachaDaysInARow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row',
      one: '1 day in a row',
    );
    return '$_temp0';
  }

  @override
  String get rachaTodayCounts =>
      'Today counts already. One more step tomorrow, and it stays lit.';

  @override
  String get rachaRelight =>
      'Progress in any world, or something watched under Sunny, lights it again.';

  @override
  String get rachaUntilMidnight =>
      'Today doesn\'t count yet: there\'s until midnight.';

  @override
  String get rachaLore =>
      'Every day a Controller makes progress in a world, or watches something under Sunny, the light rises unbroken. Tsuki and Sunny keep the same flame: the more days in a row, the deeper it burns.';

  @override
  String rachaBest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Best streak: $_temp0';
  }

  @override
  String rachaDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days to go',
      one: '1 day to go',
    );
    return '$_temp0';
  }

  @override
  String get rachaWeek => 'Last 7 days';

  @override
  String get rachaMilestones => 'Milestones';

  @override
  String rachaAtRisk(int count) {
    return '$count-day streak: today does not count yet';
  }

  @override
  String rachaMilestoneDays(int count) {
    return '$count days';
  }

  @override
  String get rachaSparksTitle => 'Lit today by';

  @override
  String rachaSparkHours(String hours) {
    return '+$hours';
  }

  @override
  String get rachaSparkStar => 'Star';

  @override
  String get rachaSparkFull => '100%';

  @override
  String get rachaSparkSeen => 'Watched';

  @override
  String get rachaSparkAgain => 'Again';

  @override
  String get rachaSparkEpisodes => 'Episodes';

  @override
  String rachaSparksMore(int count) {
    return 'and $count more';
  }

  @override
  String rachaDayLit(String day) {
    return '$day: progress';
  }

  @override
  String rachaDayDark(String day) {
    return '$day: no progress';
  }

  @override
  String get rachaKindleTitle => 'To light it today';

  @override
  String get rachaKindleHour => '+1 h';

  @override
  String toNextLevel(String amount, int count) {
    return '$amount to Lv. $count';
  }

  @override
  String levelUp(int count) {
    return 'You reached Lv. $count';
  }

  @override
  String get rankUpTitle => 'NEW RANK';

  @override
  String rankUpFrame(String frame) {
    return 'Your rank opened the «$frame» frame.';
  }

  @override
  String get wearFrame => 'Wear it';

  @override
  String get frameLabel => 'Frame';

  @override
  String get frameLuz => 'Light';

  @override
  String get frameOrbita => 'Orbit';

  @override
  String get frameBrujula => 'Compass';

  @override
  String get frameArchivo => 'Archive';

  @override
  String get frameConstelacion => 'Constellation';

  @override
  String get frameHeraldo => 'Herald';

  @override
  String get frameBrasa => 'Ember';

  @override
  String get storyComing => 'Their story is still being written.';

  @override
  String get seeAll => 'See all';

  @override
  String get seeMore => 'Show more';

  @override
  String reqSolen(String amount) {
    return 'Gather $amount Solen';
  }

  @override
  String reqSeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Watch $count movies or series to the end',
      one: 'Watch a movie or series to the end',
    );
    return '$_temp0';
  }

  @override
  String reqSeenGenre(int count, String genre) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Watch $count movies or series · $genre',
      one: 'Watch a movie or series · $genre',
    );
    return '$_temp0';
  }

  @override
  String reqSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finish $count series',
      one: 'Finish a series',
    );
    return '$_temp0';
  }

  @override
  String reqWatched(int count) {
    return 'Log $count hours of movies and series';
  }

  @override
  String get vitrinaIntro =>
      'Those of Tsuki are revealed with Seron; those of Sunny, with Solen. The rarest ask for more.';

  @override
  String revealSeeOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See the other $count in the trophy case',
      one: 'See the other one in the trophy case',
    );
    return '$_temp0';
  }

  @override
  String get cronicaTitle => 'Chronicle of Constelar';

  @override
  String get cronicaIntro =>
      'Sora\'s stained glass: each level lights a chapter.';

  @override
  String cronicaProgress(int count, int total) {
    return '$count of $total chapters lit';
  }

  @override
  String cronicaNext(int number, int level, String seron) {
    return 'Chapter $number lights at Lv. $level: $seron Seron to go';
  }

  @override
  String tomoLabel(String numeral) {
    return 'Tome $numeral';
  }

  @override
  String chapterLabel(int count) {
    return 'Chapter $count';
  }

  @override
  String chapterLocked(int count) {
    return 'Lights up at Lv. $count';
  }

  @override
  String storySealed(int number, int level) {
    return 'What the story owes them can be read once chapter $number of the Chronicle lights up, at Lv. $level.';
  }

  @override
  String storyFromCronica(int number) {
    return 'Chapter $number of the Chronicle';
  }

  @override
  String storySealedPared(int number, int level) {
    return 'What they lived in Sunny can be read once chapter $number of the white wall lights up, at Lv. $level of Sunny.';
  }

  @override
  String storyFromPared(int number) {
    return 'Chapter $number of the white wall';
  }

  @override
  String get claseLabel => 'Class';

  @override
  String get poderLabel => 'Power';

  @override
  String get linajeLabel => 'Lineage';

  @override
  String claseOf(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'nekros': 'Primordial',
      'valthor': 'Infernal knight',
      'astraeus': 'Archmage',
      'thanatos': 'Reaper',
      'celes': 'Sorcerer',
      'aurelia': 'Paladin of the dawn',
      'lyra': 'Astral cleric',
      'caelum': 'Bard',
      'malakor': 'Necromancer',
      'kargoth': 'Warlord',
      'ignis_vrak': 'Colossus',
      'lilith': 'Witch',
      'valkan': 'Fallen paladin',
      'vaelor': 'Blood cleric',
      'ignis_umbra': 'Twin assassin',
      'kaelen': 'Assassin',
      'kitsune': 'Illusionist',
      'vectron': 'Sentinel',
      'midas': 'Seeker',
      'kurogane': 'Fist monk',
      'pyros': 'Warlock',
      'gorgoroth': 'War smith',
      'anselmo': 'Brute',
      'ironclad': 'Guardian',
      'ragnar': 'Barbarian',
      'akane': 'Fan dancer',
      'ares_x': 'Sentinel',
      'jadkar': 'Lancer',
      'kael': 'Technomancer',
      'kaida': 'Druid',
      'khora': 'Artificer',
      'nerida': 'Sea witch',
      'ren': 'Ronin',
      'sora': 'Mystic',
      'vanguard': 'Marksman',
      'vespera': 'Assassin',
      'vulkan': 'Barbarian',
      'amaya': 'Guardian mystic',
      'tatsu': 'Martial artist',
      'afelio': 'The one who watches',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String poderName(String poder) {
    String _temp0 = intl.Intl.selectLogic(poder, {
      'cosmico': 'Cosmic',
      'infernal': 'Infernal',
      'necromancia': 'Necromancy',
      'abismo': 'Abyss',
      'sangre': 'Blood',
      'sagrado': 'Holy',
      'sombra': 'Shadow',
      'tecnomancia': 'Technomancy',
      'naturaleza': 'Nature',
      'bestial': 'Beast',
      'ilusion': 'Illusion',
      'forja': 'Forge',
      'memoria': 'Memory',
      'jade': 'Jade',
      'inframundo': 'Underworld',
      'fin': 'Ending',
      'reliquia': 'Keepsake',
      'trueque': 'Barter',
      'calcinacion': 'Calcination',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String linajeName(String linaje) {
    String _temp0 = intl.Intl.selectLogic(linaje, {
      'humano': 'Human',
      'astral': 'Astral',
      'cornudo': 'Horned',
      'escamado': 'Scaled',
      'driade': 'Dryad',
      'bestial': 'Beastfolk',
      'forjado': 'Forged',
      'draconido': 'Draconic',
      'cristalino': 'Crystalline',
      'infernal': 'Infernal',
      'alado': 'Winged',
      'noMuerto': 'Undead',
      'sombrio': 'Shade',
      'dual': 'Dual',
      'sangriento': 'Bloodborne',
      'oni': 'Half oni',
      'chispa': 'Spark',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get cronicaGoOn => 'Keep reading';

  @override
  String get cronicaGoesOn => 'Their story goes on from here';

  @override
  String get nextChapter => 'Next chapter';

  @override
  String get previousChapter => 'Previous';

  @override
  String get levelGiftStar => 'Your ring gained a star';

  @override
  String get levelGiftChapter => 'A Chronicle chapter lit up';

  @override
  String get paredTitle => 'The white wall';

  @override
  String get paredIntro =>
      'The Chronicle of Sunny, told by those who sat down to watch. Each level of Sunny lights a little more.';

  @override
  String paredProgress(int count, int total) {
    return '$count of $total chapters lit';
  }

  @override
  String paredNext(int number, int level, String solen) {
    return 'Chapter $number lights at Lv. $level of Sunny: $solen Solen to go';
  }

  @override
  String paredLocked(int count) {
    return 'Lights up at Lv. $count of Sunny';
  }

  @override
  String get paredSit => 'Sit down to watch';

  @override
  String get paredGoOn => 'Keep watching';

  @override
  String get paredAgain => 'Watch again';

  @override
  String get paredLightDown => 'Turn the light down';

  @override
  String get paredLightUp => 'Turn the light up';

  @override
  String get paredToCronica =>
      'The other half is told in Tsuki’s stained glass';

  @override
  String get paredReadLast => 'Read “The stone in the middle”';

  @override
  String get cronicaToPared => 'The other half is told on Sunny’s white wall';

  @override
  String get chapterUnread => 'Unread';

  @override
  String get levelGiftPared => 'A chapter lit up on the white wall';

  @override
  String get lazosTitle => 'Bonds';

  @override
  String get lazosIntro =>
      'Stories between two Usurpadores, outside the Chronicle. They open once both are earned.';

  @override
  String lazosProgress(int count, int total) {
    return '$count of $total bonds open';
  }

  @override
  String lazoBetween(String a, String b) {
    return '$a and $b';
  }

  @override
  String lazoLockedRarity(String rarity) {
    return 'Opens when you earn a $rarity Usurpador';
  }

  @override
  String get lazoLockedBoth => 'Opens once you have both Usurpadores';

  @override
  String get lazoAmor => 'Love';

  @override
  String get lazoFamilia => 'Family';

  @override
  String get lazoRivalidad => 'Rivalry';

  @override
  String get lazoMaestro => 'Master and apprentice';

  @override
  String get lazoDeuda => 'Debt';

  @override
  String get lazoPacto => 'Pact';

  @override
  String get lazosMap => 'Map of bonds';

  @override
  String get lazosMapTab => 'Map';

  @override
  String get lazosMapIntro =>
      'Who is who to the others. Tap one to see what ties them to the rest. A line lights up once both are earned.';

  @override
  String get lazosSeeOne => 'See their story';

  @override
  String get lazoLockedTitle => 'Still closed';

  @override
  String get duelosTitle => 'Duels';

  @override
  String get duelosIntro =>
      'Two face to face: why they fight and how it ended. No one dies in a duel.';

  @override
  String get dueloNoWinner => 'No winner';

  @override
  String get hermandadesTitle => 'Brotherhoods';

  @override
  String get hermandadesIntro =>
      'Groups with a story of their own. It opens once you have them all.';

  @override
  String get lazosMapSunny => 'Those of Sunny';

  @override
  String get lazosMapTsuki => 'Those of Tsuki';

  @override
  String get casaTsuki => 'Belongs to Tsuki';

  @override
  String get casaSunny => 'Belongs to Sunny';

  @override
  String duelosProgress(int count, int total) {
    return '$count of $total duels gathered';
  }

  @override
  String hermandadesProgress(int count, int total) {
    return '$count of $total brotherhoods complete';
  }

  @override
  String dueloWinner(String name) {
    return '$name won';
  }

  @override
  String hermandadMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Usurpadores missing',
      one: '1 Usurpador missing',
    );
    return '$_temp0';
  }

  @override
  String loreSealed(int number, int level) {
    return 'It can be read once chapter $number of the Chronicle lights up, at Lv. $level.';
  }

  @override
  String get transcendTitle => 'Transcendence';

  @override
  String get transcendCardLocked =>
      'Lv. 1000 in Tsuki and in Sunny · the ethereal plane.';

  @override
  String get transcendCardOpen =>
      'You reached the top level in both worlds. You can transcend.';

  @override
  String get transcendIntro =>
      'Almost no one gets here. To transcend, a Controller must take both Tsuki and Sunny to Lv. 1000: hundreds of worlds crossed and thousands of worlds watched. Whoever does rises to the ethereal plane, becomes a Usurpador and chooses where their power will come from. This is a gift for the truly committed: whoever asks will have a Usurpador of their own created for them, with their own form, class, power and lineage.';

  @override
  String transcendLocked(int tsuki, int sunny) {
    return 'Tsuki is at Lv. $tsuki and Sunny at Lv. $sunny. Both must reach 1000.';
  }

  @override
  String get transcendRequest => 'Request my transformation';

  @override
  String get transcendCopied =>
      'Request copied. Send it so we can create your Usurpador.';

  @override
  String transcendSendTo(String contact) {
    return 'Send it to $contact';
  }

  @override
  String transcendRequestBody(
    String level,
    String seron,
    String stars,
    String sunnyLevel,
    String solen,
    String source,
    String date,
  ) {
    return 'Transcendence request · Tsuki Lv. $level · $seron Seron · $stars stars · Sunny Lv. $sunnyLevel · $solen Solen · Power: $source · $date';
  }

  @override
  String get transcendReadChapter => 'Read “Transcend”';

  @override
  String get historyTitle => 'History';

  @override
  String historyAdded(String status) {
    return 'Entered your library · $status';
  }

  @override
  String get historyArrived => 'Entered your library';

  @override
  String historyStatus(String status) {
    return 'Moved to $status';
  }

  @override
  String get timelineSpanUnderDay => 'Less than a day';

  @override
  String timelineSpanDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get timelineToday => 'Today';

  @override
  String get timelineUnknown => 'Before the history';

  @override
  String timelineSemantics(String spans) {
    return 'Timeline: $spans';
  }

  @override
  String get historyReview => 'You wrote a review';

  @override
  String historyShowAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get historyShowLess => 'Show less';

  @override
  String get reviewsTitle => 'Reviews';

  @override
  String get reviewsEmpty => 'You haven\'t reviewed this world yet.';

  @override
  String get writeReview => 'Write a review';

  @override
  String get editReview => 'Edit review';

  @override
  String get reviewHint => 'What did you think? (optional)';

  @override
  String reviewWhile(String date, String status) {
    return '$date · $status';
  }

  @override
  String get reviewDelete => 'Delete review';

  @override
  String get reviewDeleted => 'Review deleted';

  @override
  String releaseUpcoming(String date) {
    return 'Out $date';
  }

  @override
  String get releasesTitle => 'Release';

  @override
  String get releasesBody => 'When it came out on each platform.';

  @override
  String get releaseUnknown => 'No date yet';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountPitch =>
      'Keep your library in the cloud and get it back on any phone.';

  @override
  String get signInGoogle => 'Sign in with Google';

  @override
  String get signOut => 'Sign out';

  @override
  String get syncing => 'Saving to the cloud…';

  @override
  String get synced => 'Everything is saved in the cloud';

  @override
  String get syncFailed => 'Couldn\'t sync. Tap to try again.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get signInFailed => 'Couldn\'t sign in with Google';

  @override
  String get moreOptions => 'More options';

  @override
  String retireFrom(String status) {
    return 'Remove from $status';
  }

  @override
  String get addToBoveda => 'Add to a vault';

  @override
  String get addToBovedaHint => 'A room where time stands still';

  @override
  String get bovedasTitle => 'Vaults';

  @override
  String get bovedasIntro =>
      'A vault is a room where time stands still. Keep in them the worlds you want to look at again.';

  @override
  String get bovedasEmpty => 'You have no vaults yet.';

  @override
  String get bovedaNew => 'New vault';

  @override
  String get bovedaNameHint => 'Vault name';

  @override
  String get bovedaCreate => 'Create';

  @override
  String get bovedaEmpty =>
      'This vault is empty. Tap “Add” and choose the worlds it keeps.';

  @override
  String bovedaWorlds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count worlds',
      one: '1 world',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String bovedaTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get bovedasIntroSunny =>
      'A vault is a room where time stands still. Keep in them the movies and series you want to look at again.';

  @override
  String get bovedaEmptySunny =>
      'This vault is empty. Tap “Add” and choose the movies and shows it keeps.';

  @override
  String get bovedaPickEmpty =>
      'Your library is still empty. Whatever you add to it can be kept here.';

  @override
  String get bovedaPickNone => 'Nothing by that name in your library.';

  @override
  String get bovedaWords => 'Name and description';

  @override
  String get bovedaNoteHint => 'What it’s about (optional)';

  @override
  String get bovedaNoteAdd => 'Add a description';

  @override
  String get bovedaCoverChoose => 'Choose a cover';

  @override
  String get bovedaCoverFirst => 'Always the first one';

  @override
  String get bovedaOrder => 'Reorder';

  @override
  String get bovedaOrderHint =>
      'Drag by the handle. Anything new you keep goes in at the top.';

  @override
  String get skySeeInLibrary => 'See in Library';

  @override
  String get bovedaDeleteBodySunny => 'What it keeps stays in your library.';

  @override
  String get bovedaDelete => 'Delete vault';

  @override
  String bovedaDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get bovedaDeleteBody => 'The worlds stay in your library.';

  @override
  String bovedaDeleted(String name) {
    return '$name deleted';
  }

  @override
  String get bovedasOpen => 'Your vaults';

  @override
  String get bovedasPublicTitle => 'Public vaults';

  @override
  String get bovedasPublicIntro =>
      'Vaults other Controllers left open. Step in and see what they keep.';

  @override
  String get bovedasPublicEmpty => 'No public vaults yet.';

  @override
  String get bovedasPublicError => 'Couldn\'t load them. Tap to try again.';

  @override
  String get bovedasExplore => 'Explore public vaults';

  @override
  String get bovedasExploreHint => 'What other Controllers keep';

  @override
  String get bovedaPublic => 'Public';

  @override
  String get bovedaPrivate => 'Private';

  @override
  String get bovedaMakePrivate => 'Make private';

  @override
  String get bovedaMakePublic => 'Make public';

  @override
  String get bovedaPublicHint => 'Anyone can see it';

  @override
  String get bovedaPrivateHint => 'Only you see it';

  @override
  String get bovedasPublicNote =>
      'A new vault is private: only you see it. You can make it public from its ⋯ menu.';

  @override
  String get bovedaNeedsAccount =>
      'For others to see your public vaults, sign in with Google in Profile → Settings → Account.';

  @override
  String bovedaBy(String name) {
    return 'by $name';
  }

  @override
  String get someController => 'A Controller';

  @override
  String get ambienteTsuki => 'Tsuki';

  @override
  String get ambienteSunny => 'Sunny';

  @override
  String get ambienteTsukiHint => 'video games';

  @override
  String get ambienteSunnyHint => 'movies and series';

  @override
  String get ambienteNews => 'something new there';

  @override
  String get sunnyTitle => 'Sunny';

  @override
  String get sunnyEpithet => 'The primordial star';

  @override
  String get sunnyWakingBody =>
      'Movies and series will live here: found, marked as watched, lighting up the sun.';

  @override
  String get signingIn => 'Opening Google…';

  @override
  String get celestialCredits =>
      'The Moon: NASA\'s Scientific Visualization Studio. The Sun: courtesy of NASA/SDO and the AIA science team.';

  @override
  String get manchaHere => 'Here lives';

  @override
  String get manchaName => 'La Mancha';

  @override
  String get manchaLoreLight =>
      'On Sunny\'s face there is a place the light doesn\'t come back from: La Mancha. Everything that burns in Sunny passes near it sooner or later, and what falls in goes out. But nothing disappears: it is transformed. The light that dies in La Mancha sinks to its depths and turns to ember.';

  @override
  String get manchaLoreDweller =>
      'That is where Afelio lives. No one has seen Afelio whole, only the breathing: a red ember that kindles and dims at the very bottom. Celes is 月蝕, the eclipse of the moon; Afelio is 日蝕, the eclipse of the sun. They say that on the day Tsuki covers Sunny, both will open their eyes at once.';

  @override
  String get manchaWake => 'What waking him takes';

  @override
  String get manchaVisit => 'Go to Afelio';

  @override
  String get manchaSemantics => 'La Mancha, Sunny\'s dead zone';

  @override
  String cicloLabel(String numeral) {
    return 'Cycle $numeral';
  }

  @override
  String get cicloFotosfera => 'Photosphere';

  @override
  String get cicloCromosfera => 'Chromosphere';

  @override
  String get cicloCorona => 'Corona';

  @override
  String get cicloFotosferaBody =>
      'The Sun as Asobi\'s eyes see it: boiling granulation and, on its face, La Mancha.';

  @override
  String get cicloCromosferaBody =>
      'Its skin of plasma, seen by NASA at 304 Å: red, alive, restless.';

  @override
  String get cicloCoronaBody =>
      'Its corona, seen by NASA at 171 Å: golden loops of plasma bound to its magnetic field.';

  @override
  String cicloOpensAt(int level) {
    return 'Opens at level $level';
  }

  @override
  String cicloLevel(int level) {
    return 'Lv. $level';
  }

  @override
  String cicloNext(String numeral, int level, String seron) {
    return 'Cycle $numeral at Sunny Lv. $level · $seron Solen to go';
  }

  @override
  String get cicloSection => 'Sunny\'s sun';

  @override
  String get cicloNewTitle => 'Sunny entered a new cycle';

  @override
  String get cicloNewSee => 'See it';

  @override
  String get cicloNewLater => 'Later';

  @override
  String get cicloPeek =>
      'A glimpse: this is how this cycle burns. It comes to the sky with the next levels.';

  @override
  String get movieName => 'Movie or series';

  @override
  String movieNoMatch(String query) {
    return 'Nothing is called “$query”';
  }

  @override
  String get movieTrending => 'This week';

  @override
  String get movieSearchUnreachable => 'We couldn\'t reach Sunny';

  @override
  String get movieSearchNotConnectedBody =>
      'Meanwhile, you can add your movies and series by hand.';

  @override
  String get movieShelfSeeAll => 'See all';

  @override
  String get movieViewShelves => 'Shelves by status';

  @override
  String get movieViewGrid => 'Everything together';

  @override
  String get movieShelfPorVer => 'To watch';

  @override
  String get movieShelfViendo => 'Watching';

  @override
  String get movieShelfVistas => 'Watched';

  @override
  String get movieShelfAbandonadas => 'Dropped';

  @override
  String get movieStatusPorVer => 'To watch';

  @override
  String get movieStatusVista => 'Watched';

  @override
  String get movieStatusAbandonada => 'Dropped';

  @override
  String get movieMarkSeen => 'I saw it';

  @override
  String get movieOpen => 'Open';

  @override
  String get movieInLibrary => 'In your cinema';

  @override
  String movieDirectedBy(String names) {
    return 'Directed by $names';
  }

  @override
  String movieRuntimeShort(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String movieHoursShort(int hours) {
    return '${hours}h';
  }

  @override
  String movieMinutesShort(int minutes) {
    return '${minutes}m';
  }

  @override
  String movieSeasonsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seas.',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String movieHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String movieMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get movieImdbOpen => 'See on IMDb';

  @override
  String movieImdbVotes(String votes) {
    return '$votes votes';
  }

  @override
  String get movieRecommended => 'If you liked it, watch';

  @override
  String get movieSagaHere => 'This movie';

  @override
  String movieSagaPhase(int number) {
    return 'Phase $number';
  }

  @override
  String movieSagaSeen(int seen, int total) {
    return '$seen of $total seen';
  }

  @override
  String get movieCast => 'Cast';

  @override
  String get movieViewings => 'Viewings';

  @override
  String get movieSeenAgain => 'I saw it again';

  @override
  String movieViewingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You saw it $count times',
      one: 'You saw it once',
      zero: 'Not seen yet',
    );
    return '$_temp0';
  }

  @override
  String get homeLayoutTitle => 'Your Home, your way';

  @override
  String get homeLayoutHint =>
      'Drag to reorder and turn off what you don\'t want to see. Tsuki and Sunny each have their own.';

  @override
  String get homeLayoutBody => 'Which cards show, and in what order';

  @override
  String get homeLayoutReset => 'Reset';

  @override
  String get homeCardWorlds => 'Your worlds at a glance';

  @override
  String get homeCardCine => 'Your cinema at a glance';

  @override
  String get homeCardLiked => 'Like your favorite';

  @override
  String get homeCardGlanceBody => 'Numbers and the week';

  @override
  String get homeCardYearBody => 'Shows in December and January';

  @override
  String get homeCardWeekBody => 'Shows on Sundays';

  @override
  String get homeCardMemoryBody => 'Shows when this date has memories';

  @override
  String get capsuleTitle => 'Time capsule';

  @override
  String get capsuleInvite =>
      'Write what you expect. It opens when you reach the end.';

  @override
  String get capsuleSealed => 'Capsule sealed';

  @override
  String capsuleSealedBody(String date) {
    return 'From $date. It opens when you reach the end.';
  }

  @override
  String get capsuleOpened => 'What you expected';

  @override
  String capsuleWritten(String date) {
    return 'You wrote it on $date';
  }

  @override
  String get capsuleHint => 'What do you expect? Why do you want to start?';

  @override
  String get capsuleSeal => 'Seal';

  @override
  String get capsuleDelete => 'Delete capsule';

  @override
  String get capsuleDeleted => 'Capsule deleted';

  @override
  String capsuleOpenedNotice(String title) {
    return 'Your capsule for $title has opened';
  }

  @override
  String get capsuleRead => 'Read';

  @override
  String get caminoTitle => 'Your path';

  @override
  String get caminoInvite => 'Mark where you are: every stop lights a star';

  @override
  String caminoOf(int n, int total) {
    return '$n of $total';
  }

  @override
  String caminoStops(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n stops',
      one: '1 stop',
    );
    return '$_temp0';
  }

  @override
  String caminoStop(int n) {
    return 'Stop $n';
  }

  @override
  String get caminoHere => 'You’re at';

  @override
  String get caminoHereNow => 'You are here';

  @override
  String caminoAt(String stop) {
    return 'You’re at $stop';
  }

  @override
  String get caminoWhole => 'Path complete';

  @override
  String get caminoNext => 'Reached the next one';

  @override
  String get caminoEnd => 'I finished it';

  @override
  String get caminoEndBody => 'The whole constellation lights up';

  @override
  String get caminoWhere => 'Where are you?';

  @override
  String get caminoArrived => 'Where did you get to?';

  @override
  String get caminoHowFar => 'How far did you get?';

  @override
  String caminoStay(String stop) {
    return 'Still at $stop';
  }

  @override
  String get caminoStayBody => 'Where you were';

  @override
  String get caminoNextStop => 'Reached the next stop';

  @override
  String get caminoNextBody => 'Lights another star';

  @override
  String get caminoFurther => 'Further on';

  @override
  String get caminoFurtherBody => 'Choose on the path';

  @override
  String get caminoNameHint => 'Chapter, mission or place';

  @override
  String get caminoNoteHint => 'What were you about to do? (optional)';

  @override
  String get caminoNumber => 'It’s number';

  @override
  String get caminoTotal => 'Stops in all';

  @override
  String get caminoUnknown => 'Not sure';

  @override
  String caminoReached(String stop) {
    return 'You reached $stop';
  }

  @override
  String get caminoRemove => 'Remove stop';

  @override
  String get caminoRemoved => 'Stop removed';

  @override
  String get caminoClear => 'Delete the path';

  @override
  String get caminoCleared => 'Path deleted';

  @override
  String get caminoTap => 'Tap it when you get there';

  @override
  String caminoMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n more stops',
      one: '1 more stop',
    );
    return '$_temp0';
  }

  @override
  String get caminoLast => 'The end';

  @override
  String get caminoDone => 'walked';

  @override
  String get caminoPlayed => 'played';

  @override
  String get caminoPace => 'at your pace';

  @override
  String get memoryTitle => 'On this day';

  @override
  String memoryYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years ago',
      one: 'A year ago',
    );
    return '$_temp0';
  }

  @override
  String memoryFinished(String title) {
    return 'You finished $title';
  }

  @override
  String memorySeen(String title) {
    return 'You watched $title';
  }

  @override
  String get homeCardMetasBody => 'How this year\'s are going';

  @override
  String get homeCardTravesiasBody => 'They still count while hidden';

  @override
  String get homeCardSleepingBody => 'The one that has waited longest';

  @override
  String get homeCardLikedBody => 'Worlds you don\'t have yet';

  @override
  String get searchOutside => 'Search the whole catalog';

  @override
  String get nothingHere => 'Nothing here';

  @override
  String get bovedasPublicFirst =>
      'Open the first one: from the ⋯ menu of one of your vaults.';

  @override
  String get travesiasEmpty => 'Journeys open once you keep something.';

  @override
  String statsUnlockTitle(String amount) {
    return 'Open with $amount Seron';
  }

  @override
  String statsUnlockLeft(String amount, String hours) {
    return '$amount Seron to go: about $hours of play';
  }

  @override
  String get moodAsk => 'What are you in the mood for?';

  @override
  String get moodShort => 'Something short';

  @override
  String get moodLight => 'Something light';

  @override
  String get moodTears => 'A good cry';

  @override
  String get moodTense => 'Edge of my seat';

  @override
  String get moodFriends => 'With friends';

  @override
  String get moodElsewhere => 'Another world';

  @override
  String get metasTitle => 'Goals';

  @override
  String metasOf(String year) {
    return '$year goals';
  }

  @override
  String get metasIntro =>
      'What you want from the year. Progress counts itself, from what you mark.';

  @override
  String get metaMundos => 'Worlds finished';

  @override
  String get metaHoras => 'Hours played';

  @override
  String get metaPeliculas => 'Movies seen';

  @override
  String get metaSeries => 'Series finished';

  @override
  String get metaHorasSunny => 'Hours of movies and series';

  @override
  String get metaNone => 'No goal';

  @override
  String get metaSet => 'Set goal';

  @override
  String get metaRemove => 'Remove goal';

  @override
  String get metaLess => 'Less';

  @override
  String get metaMore => 'More';

  @override
  String metaProgress(String value, String target) {
    return '$value of $target';
  }

  @override
  String get metaDone => 'Goal reached';

  @override
  String metaDoneNotice(String goal, String target) {
    return 'Goal reached · $goal: $target';
  }

  @override
  String get metaStarts => 'Starts January 1';

  @override
  String get metaEnded => 'That’s how far you got';

  @override
  String get metaOnPace => 'On track';

  @override
  String metaPaceBoth(String pace, String rate) {
    return '$pace · $rate';
  }

  @override
  String metaToGetThere(String rate) {
    return 'To get there: $rate';
  }

  @override
  String metaPerDay(String count) {
    return '$count a day';
  }

  @override
  String metaPerWeek(String count) {
    return '$count a week';
  }

  @override
  String metaPerMonth(String count) {
    return '$count a month';
  }

  @override
  String metaLeft(int count) {
    return '$count to go';
  }

  @override
  String metaHoursLeft(String count) {
    return '$count to go';
  }

  @override
  String metaEveryMonths(String count, int months) {
    return '$count every $months months';
  }

  @override
  String metaThatYear(String year, String count) {
    return 'In $year: $count';
  }

  @override
  String metasAsk(String year) {
    return 'What do you want from $year?';
  }

  @override
  String get metasAskBody => 'Set a goal of worlds or hours and watch it grow.';

  @override
  String get metasAskBodySunny =>
      'Set a goal of movies, series or hours and watch it grow.';

  @override
  String metasEmpty(String year) {
    return 'Set a goal for $year';
  }

  @override
  String get movieRemoveViewing => 'Remove this viewing';

  @override
  String get movieViewingRemoved => 'Viewing removed';

  @override
  String get movieWantAgain => 'I want to see it again';

  @override
  String get movieAgain => 'See again';

  @override
  String get movieViewingNoteAdd => 'Add a comment';

  @override
  String get movieViewingNoteHint => 'How was it this time?';

  @override
  String get tonightAgain => 'You want to see it again';

  @override
  String get movieYourRating => 'Your rating';

  @override
  String get movieReview => 'Your review';

  @override
  String get movieWriteReview => 'Write a review';

  @override
  String get movieReviewHint => 'What did it leave you with?';

  @override
  String get movieSave => 'Save';

  @override
  String movieDeleted(String title) {
    return '“$title” left your cinema';
  }

  @override
  String get movieUndo => 'Undo';

  @override
  String get movieLibraryEmpty => 'Your cinema is empty';

  @override
  String get movieLibraryEmptyBody =>
      'Find a movie or a series and mark it as watched, watching or to watch.';

  @override
  String get movieGoSearch => 'Find movies and series';

  @override
  String get movieFilterAll => 'All';

  @override
  String get movieSortRecent => 'Recent';

  @override
  String get movieSortTitle => 'Title';

  @override
  String get movieSortYear => 'Year';

  @override
  String get movieSortRating => 'Top rated';

  @override
  String get movieStatSeen => 'Watched';

  @override
  String get movieStatToSee => 'To watch';

  @override
  String get movieStatHours => 'Hours';

  @override
  String get movieSearchLibrary => 'Search your cinema';

  @override
  String get movieNoneShown => 'Nothing with these filters';

  @override
  String get movieGone => 'It\'s no longer in your cinema';

  @override
  String get posterPeek => 'See a scene';

  @override
  String get posterUnpeek => 'Back to the cover';

  @override
  String movieTopGenre(String genre) {
    return 'Your thing: $genre';
  }

  @override
  String get movieCredits =>
      'Movie and series data: TMDB. This product uses the TMDB API but is not endorsed or certified by TMDB. Ratings: information courtesy of IMDb (imdb.com), used with permission. Where to watch: JustWatch.';

  @override
  String get movieGenreAccion => 'Action';

  @override
  String get movieGenreAventura => 'Adventure';

  @override
  String get movieGenreAnimacion => 'Animation';

  @override
  String get movieGenreComedia => 'Comedy';

  @override
  String get movieGenreCrimen => 'Crime';

  @override
  String get movieGenreDocumental => 'Documentary';

  @override
  String get movieGenreDrama => 'Drama';

  @override
  String get movieGenreFamilia => 'Family';

  @override
  String get movieGenreFantasia => 'Fantasy';

  @override
  String get movieGenreHistoria => 'History';

  @override
  String get movieGenreTerror => 'Horror';

  @override
  String get movieGenreMusica => 'Music';

  @override
  String get movieGenreMisterio => 'Mystery';

  @override
  String get movieGenreRomance => 'Romance';

  @override
  String get movieGenreCienciaFiccion => 'Science fiction';

  @override
  String get movieGenreSuspenso => 'Thriller';

  @override
  String get movieGenreBelica => 'War';

  @override
  String get movieGenreWestern => 'Western';

  @override
  String get movieGenreTelefilme => 'TV movie';

  @override
  String get movieWhereToWatch => 'Where to watch';

  @override
  String get movieWatchStream => 'Subscription';

  @override
  String get movieWatchFree => 'Free';

  @override
  String get movieWatchRent => 'Rent';

  @override
  String get movieWatchBuy => 'Buy';

  @override
  String get movieWatchCredit => 'Where to watch: JustWatch.';

  @override
  String get movieWatchOpen => 'See options';

  @override
  String homeTonightFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sunny picks from the $count waiting',
      one: 'One is waiting for you',
    );
    return '$_temp0';
  }

  @override
  String get movieTonight => 'What should I watch?';

  @override
  String get movieTonightPick => 'Sunny picked this one';

  @override
  String get movieTonightGo => 'Let\'s go';

  @override
  String get movieTonightAnother => 'Another';

  @override
  String ledgerSolenObra(String title) {
    return '$title joined Sunny';
  }

  @override
  String ledgerSolenVista(String title) {
    return 'You watched $title';
  }

  @override
  String ledgerSolenRevista(String title) {
    return 'You rewatched $title';
  }

  @override
  String ledgerSolenResena(String title) {
    return 'You reviewed $title';
  }

  @override
  String ledgerSolenEpisodios(String title) {
    return 'Episodes of $title';
  }

  @override
  String get solenSourceObra => 'Library';

  @override
  String get solenSourceVista => 'Watched';

  @override
  String get solenSourceRevista => 'Rewatches';

  @override
  String get solenSourceResena => 'Reviews';

  @override
  String get solenSourceEpisodios => 'Episodes';

  @override
  String get movieStatusViendo => 'Watching';

  @override
  String get movieStatusTerminada => 'Finished';

  @override
  String get movieKindAll => 'All';

  @override
  String get movieKindMovies => 'Movies';

  @override
  String get movieKindSeries => 'Series';

  @override
  String get movieSeriesBadge => 'Series';

  @override
  String get movieMovieBadge => 'Movie';

  @override
  String movieSeasons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seasons',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String movieEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String movieEpisodesSeen(int seen, int total) {
    return '$seen of $total episodes';
  }

  @override
  String movieEpisodesSeenOpen(int seen) {
    String _temp0 = intl.Intl.pluralLogic(
      seen,
      locale: localeName,
      other: '$seen episodes seen',
      one: '1 episode seen',
      zero: 'No episodes seen',
    );
    return '$_temp0';
  }

  @override
  String get movieEpisodeNext => '+1 episode';

  @override
  String get movieEpisodeBack => 'One episode less';

  @override
  String get movieEpisodesTitle => 'Episodes';

  @override
  String get movieEpisodesSet => 'How many episodes have you seen?';

  @override
  String movieCreatedBy(String names) {
    return 'Created by $names';
  }

  @override
  String get solenName => 'Solen';

  @override
  String solenLevelLine(int level, String solen) {
    return 'Lv. $level · $solen Solen';
  }

  @override
  String solenToNext(String count, int level) {
    return '$count Solen to Lv. $level';
  }

  @override
  String solenLevelUp(int level) {
    return 'Sunny reached Lv. $level';
  }

  @override
  String get transcendChoose => 'Where will your power come from?';

  @override
  String get transcendChooseTsuki => 'Steal from Tsuki';

  @override
  String get transcendChooseTsukiBody =>
      'Go down to the moon and take the Seron it keeps, like the Usurpadores always have.';

  @override
  String get transcendChooseSunny => 'Orbit Sunny';

  @override
  String get transcendChooseSunnyBody =>
      'Sunny can\'t be robbed: its fire doesn\'t burn, it disintegrates. You can only orbit its power from a tumulto, one of the globes of earth floating near it.';

  @override
  String get transcendMaxReached =>
      'You reached the top level in Tsuki and in Sunny';

  @override
  String get cineStatsTitle => 'Your cinema in numbers';

  @override
  String get cineStatsOpen => 'See stats';

  @override
  String cineStatsMovies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'movies seen',
      one: 'movie seen',
    );
    return '$_temp0';
  }

  @override
  String cineStatsSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'series finished',
      one: 'series finished',
    );
    return '$_temp0';
  }

  @override
  String cineStatsEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'episodes seen',
      one: 'episode seen',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsHours => 'in front of the screen';

  @override
  String cineStatsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count whole days of cinema',
      one: 'one whole day of cinema',
    );
    return '$_temp0';
  }

  @override
  String cineStatsAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rewatches',
      one: 'rewatch',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsByMonth => 'What you watched, month by month';

  @override
  String cineStatsViewings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count viewings',
      one: '1 viewing',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsGenres => 'Hours by genre';

  @override
  String get cineStatsGenresNote => 'A work counts in each of its genres.';

  @override
  String get cineStatsDirectors => 'Who told you the most stories';

  @override
  String get cineStatsDirectorsA11y => 'Works seen by director';

  @override
  String get cineStatsDecades => 'By decade';

  @override
  String get cineStatsDecadesA11y => 'Works seen by decade';

  @override
  String cineStatsDecade(String decade) {
    return '${decade}s';
  }

  @override
  String get cineStatsByStatus => 'Your cinema by status';

  @override
  String get cineStatsByStatusA11y => 'Works by status';

  @override
  String get cineStatsSolen => 'Where your Solen comes from';

  @override
  String get cineStatsSolenA11y => 'Solen by source';

  @override
  String get cineStatsFavorite => 'Your favorite';

  @override
  String get cineStatsLongest => 'The longest you watched';

  @override
  String get cineStatsEmpty => 'Nothing to count yet';

  @override
  String get cineStatsEmptyBody =>
      'Mark a movie as seen, or an episode of a series, and your numbers will show up here.';

  @override
  String movieEpisodeRuntime(int minutes) {
    return '$minutes min per episode';
  }

  @override
  String get lightLedger => 'Where your light comes from';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteTitle => 'Delete your account?';

  @override
  String get accountDeleteBody =>
      'This permanently deletes your copy in the cloud (games, movies and series, Seron, Solen, Usurpadores, Bóvedas, Journeys and reviews) and the account itself. Google will ask you to pick your account again to confirm. It can\'t be undone.';

  @override
  String get accountDeleteClearPhone =>
      'Also delete what\'s saved on this phone';

  @override
  String get accountDeleteClearPhoneOn =>
      'The app is left empty, as if just installed.';

  @override
  String get accountDeleteClearPhoneOff =>
      'What\'s on this phone stays, and you can keep using the app without an account.';

  @override
  String get accountDeleteConfirm => 'Delete forever';

  @override
  String get accountDeleting => 'Deleting your account…';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get accountDeleteFailed =>
      'We couldn\'t delete the account. Check your connection and try again.';

  @override
  String get accountDeleteMismatch =>
      'Pick the same Google account you signed in with. Nothing was deleted.';

  @override
  String get navHoldToSwitch => 'Hold to switch between Tsuki and Sunny';

  @override
  String get navProfileNew => 'Something new';

  @override
  String get navLibraryNew => 'Something you were waiting for is out';

  @override
  String get estrenosTitle => 'Just out';

  @override
  String get calendarTitle => 'Coming up';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarTomorrow => 'Tomorrow';

  @override
  String calendarInDays(int n) {
    return 'In $n days';
  }

  @override
  String get calendarWeek => 'In the next 7 days';

  @override
  String calendarSometime(int year) {
    return 'Sometime in $year';
  }

  @override
  String releaseQuarter(String quarter, int year) {
    String _temp0 = intl.Intl.selectLogic(quarter, {
      'q1': 'Q1',
      'q2': 'Q2',
      'q3': 'Q3',
      'other': 'Q4',
    });
    return '$_temp0 $year';
  }

  @override
  String get calendarGame => 'Game';

  @override
  String get calendarFilm => 'Movie';

  @override
  String get calendarEpisode => 'New episode';

  @override
  String get calendarEmpty => 'Nothing dated yet';

  @override
  String get calendarEmptyBody =>
      'Your pending games, the movies you want to see and the series you follow show up here once they have a date.';

  @override
  String get shortcutContinue => 'Keep playing';

  @override
  String shortcutContinueWith(String title) {
    return 'Back to $title';
  }

  @override
  String estrenoGameOut(String date) {
    return 'Out now · $date';
  }

  @override
  String estrenoEpisode(int season, int episode, String date) {
    return 'New episode · S$season E$episode · $date';
  }

  @override
  String estrenoEpisodeDate(String date) {
    return 'New episode · $date';
  }

  @override
  String estrenoComing(String date) {
    return 'Out $date';
  }

  @override
  String estrenoNextEpisode(String date) {
    return 'Next episode: $date';
  }

  @override
  String get avisosTitle => 'Phone notifications';

  @override
  String get avisosBody =>
      'New releases, new episodes, a streak about to go out and Journeys about to close.';

  @override
  String get avisosDenied =>
      'Turn on Constelar\'s notifications in your phone\'s settings.';

  @override
  String get avisosSection => 'Notifications';

  @override
  String get avisoRachaChannel => 'Streak';

  @override
  String get avisoRachaChannelBody => 'When the streak is about to go out';

  @override
  String avisoRachaTitle(int count) {
    return 'The $count-day streak goes out tonight';
  }

  @override
  String get avisoRachaBody =>
      'Progress in a world, or something watched under Sunny, keeps it alive until midnight.';

  @override
  String avisoRachaBestTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Your best streak, $_temp0, goes out tonight';
  }

  @override
  String avisoRachaMilestoneTitle(int milestone) {
    return 'One day from $milestone: don\'t let it go out';
  }

  @override
  String avisoRachaLastTitle(int count) {
    return 'One hour left for your $count-day streak';
  }

  @override
  String avisoRachaBodyBoth(String world, String series) {
    return 'An hour in $world or an episode of $series keeps it alive until midnight.';
  }

  @override
  String avisoRachaBodyWorld(String world) {
    return 'An hour in $world keeps it alive until midnight.';
  }

  @override
  String avisoRachaBodySeries(String series) {
    return 'An episode of $series keeps it alive until midnight.';
  }

  @override
  String get avisoRachaActionHour => 'Add an hour';

  @override
  String get avisoRachaActionEpisode => 'One more episode';

  @override
  String get avisoTravesiaChannelBody =>
      'When one is about to end and you\'re close';

  @override
  String avisoTravesiaTitle(String travesia) {
    return '$travesia ends today';
  }

  @override
  String avisoTravesiaBody(int progress, int target, String goal) {
    return 'You\'re at $progress of $target: $goal';
  }

  @override
  String get avisoChannel => 'Releases';

  @override
  String get avisoChannelBody =>
      'Worlds you\'re waiting for and new episodes of your series';

  @override
  String avisoGameTitle(String title) {
    return '$title is out';
  }

  @override
  String get avisoGameBody =>
      'The world you were waiting for is available now.';

  @override
  String avisoEpisodeTitle(String title) {
    return 'New episode of $title';
  }

  @override
  String get avisoEpisodeBody =>
      'It\'s out. Mark it in Constelar when you\'ve watched it.';

  @override
  String get movieHoldToAdd => 'Hold to choose where to keep it';

  @override
  String get movieSearchLoading => 'Searching…';

  @override
  String movieKeptAs(String title, String status) {
    return '“$title” is in $status';
  }

  @override
  String get movieKindPeople => 'People';

  @override
  String get moviePersonHint => 'Actor, actress or director';

  @override
  String get movieExploreClear => 'Clear genre';

  @override
  String get moviePeoplePopular => 'Popular people';

  @override
  String get movieLoadMoreFailed => 'Couldn\'t load more';

  @override
  String get movieEndOfList => 'That\'s all';

  @override
  String get movieLoadingMore => 'Loading more';

  @override
  String movieHiddenOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count you already have are hidden',
      one: '1 you already have is hidden',
    );
    return '$_temp0';
  }

  @override
  String movieStreamsOn(String services) {
    return 'On $services';
  }

  @override
  String personNoMatch(String query) {
    return 'No one named “$query”';
  }

  @override
  String get personWorks => 'Their titles';

  @override
  String personWorksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
    );
    return '$_temp0';
  }

  @override
  String get personGone => 'We couldn\'t find this person';

  @override
  String get pageGone => 'This is no longer in Constelar';

  @override
  String get personNoWorks => 'No titles of theirs in TMDB yet';

  @override
  String get personDeptActing => 'Acting';

  @override
  String get personDeptDirecting => 'Directing';

  @override
  String get personDeptWriting => 'Writing';

  @override
  String get personDeptProduction => 'Production';

  @override
  String get personDeptSound => 'Music and sound';

  @override
  String get personDeptCamera => 'Cinematography';

  @override
  String get personDeptEditing => 'Editing';

  @override
  String get personDeptOther => 'Crew';

  @override
  String get personOpenHint => 'See their movies and series';

  @override
  String get searchSettingsTitle => 'Search';

  @override
  String get searchHideOwned => 'Hide what I already have';

  @override
  String get searchHideOwnedBody =>
      'Search leaves out what\'s already in your library.';

  @override
  String get searchLogos => 'Where to watch on posters';

  @override
  String get searchLogosBody =>
      'Each service\'s official logo in your country, kept current.';

  @override
  String get personRoleCreator => 'Creator';

  @override
  String get personRoleSelf => 'Appears';

  @override
  String get searchConsoles => 'Consoles under the covers';

  @override
  String get searchConsolesBody =>
      'In Tsuki, where each world lives: PlayStation, Xbox, Switch, PC.';

  @override
  String platformMore(int count) {
    return '+$count';
  }

  @override
  String platformsA11y(String platforms) {
    return 'On $platforms';
  }

  @override
  String myPlatform(String name) {
    return 'Your platform: $name';
  }

  @override
  String get ownedOn => 'Owned';

  @override
  String get filterOwned => 'Owned';

  @override
  String get bovedaKeep => 'Keep in a vault';

  @override
  String inBovedas(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count vaults',
      one: 'In 1 vault',
    );
    return '$_temp0';
  }

  @override
  String get ownedLore => 'It\'s yours, physical or digital';

  @override
  String get mediaTitle => 'Trailers and pictures';

  @override
  String get mediaTrailer => 'Trailer';

  @override
  String mediaImage(int n, int total) {
    return 'Picture $n of $total';
  }

  @override
  String get summaryTitle => 'Summary';

  @override
  String get readMore => 'Read more';

  @override
  String get readLess => 'Read less';

  @override
  String get summaryTranslated => 'Translated automatically';

  @override
  String get summaryOnlyEnglish => 'Only in English for now';

  @override
  String get storyTitle => 'Story';

  @override
  String developers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Developers',
      one: 'Developer',
    );
    return '$_temp0';
  }

  @override
  String publishers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Publishers',
      one: 'Publisher',
    );
    return '$_temp0';
  }

  @override
  String get durationTitle => 'Estimated length';

  @override
  String get durationMain => 'Main story';

  @override
  String get durationExtras => 'Main and extras';

  @override
  String get durationComplete => '100% complete';

  @override
  String durationYours(String yours, String main) {
    return 'You\'ve played $yours of about $main of main story';
  }

  @override
  String durationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From $count players',
      one: 'From 1 player',
    );
    return '$_temp0';
  }

  @override
  String get onlineOnlyTitle => 'Online only';

  @override
  String get onlineOnlyBody =>
      'There\'s no story to finish: it\'s crossed with others, with no ending.';

  @override
  String get modeSingle => 'Single player';

  @override
  String get modeMulti => 'Multiplayer';

  @override
  String get modeCoop => 'Co-op';

  @override
  String get modeSplit => 'Split screen';

  @override
  String get modeMmo => 'MMO';

  @override
  String get modeRoyale => 'Battle royale';

  @override
  String starsA11y(String stars) {
    return '$stars of 5 moons';
  }

  @override
  String get reviewAdd => 'Add a review';

  @override
  String get reviewOptional => 'Optional: moons and, if you like, a few words';

  @override
  String get reviewStarsOnly =>
      'Moons alone leave your score; write something and it becomes a review. Saved when you close.';

  @override
  String reviewOnlyRating(String stars) {
    return 'You gave it $stars of 5 moons';
  }

  @override
  String get extrasTitle => 'DLC and add-ons';

  @override
  String get extraDlc => 'DLC';

  @override
  String get extraExpansion => 'Expansion';

  @override
  String get extraStandalone => 'Standalone expansion';

  @override
  String get extraRemake => 'Remake';

  @override
  String get extraRemaster => 'Remaster';

  @override
  String get similarExplore => 'Explore';

  @override
  String get filterPlatform => 'Platform';

  @override
  String get filterKind => 'Type';

  @override
  String get filterGenre => 'Genre';

  @override
  String get filterEra => 'Era';

  @override
  String get filterTimeLeft => 'Time left';

  @override
  String get filterLength => 'Length';

  @override
  String filterUpTo(String time) {
    return 'Up to $time';
  }

  @override
  String foundWorlds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count worlds',
      one: '1 world',
      zero: 'No worlds',
    );
    return '$_temp0';
  }

  @override
  String foundTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
      zero: 'No titles',
    );
    return '$_temp0';
  }

  @override
  String get filterSort => 'Order';

  @override
  String get filterHideOwned => 'Hide mine';

  @override
  String get filtersClear => 'Clear filters';

  @override
  String get eraUpcoming => 'Upcoming';

  @override
  String get era2020s => '2020s';

  @override
  String get era2010s => '2010s';

  @override
  String get era2000s => '2000s';

  @override
  String get era1990s => '1990s';

  @override
  String get eraClassic => 'Classics (before 1990)';

  @override
  String get sortRelevance => 'Relevance';

  @override
  String get sortPopular => 'Most played';

  @override
  String get sortNewest => 'Newest';

  @override
  String get searchExploring => 'Exploring';

  @override
  String searchHiddenOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hidden: already yours',
      one: '1 hidden: already yours',
    );
    return '$_temp0';
  }

  @override
  String get searchNothingFiltered => 'Nothing with these filters';

  @override
  String get welcomeTitle => 'A universe awaits';

  @override
  String get welcomeBody => 'Moon and sun, under one sky.';

  @override
  String get welcomeSkip => 'Continue without an account';

  @override
  String get loginArriving => 'Bringing the sky…';

  @override
  String loginHello(String name) {
    return 'Hi, $name';
  }

  @override
  String get loginReady => 'The sky has arrived.';

  @override
  String get loginStillArriving =>
      'The sky is still on its way: it will keep appearing.';

  @override
  String get loginNoCloud =>
      'Signed in, but the cloud didn\'t answer. It can be retried in Profile → Settings → Account.';

  @override
  String get movieSortPopular => 'Most popular';

  @override
  String get movieSortNewest => 'Newest';

  @override
  String get movieEraUpcoming => 'Coming soon';

  @override
  String get filterRating => 'Rating';

  @override
  String ratingAtLeast(int n) {
    return '$n and up';
  }

  @override
  String get filterStreaming => 'Where to watch';

  @override
  String get streamersFailed => 'Couldn\'t load the services in your country';

  @override
  String get movieStoring => 'Storing Solen';

  @override
  String get seasonsTitle => 'Seasons';

  @override
  String seasonShort(int n) {
    return 'S$n';
  }

  @override
  String episodeFallback(int n) {
    return 'Episode $n';
  }

  @override
  String get episodeMarkUpTo => 'Mark seen up to here';

  @override
  String get episodeUnmark => 'Unmark from here';

  @override
  String get seasonsFailed => 'Couldn\'t fetch the episodes. Tap to try again.';

  @override
  String episodeShort(int n) {
    return 'E$n';
  }

  @override
  String get filtersTitle => 'Filters';

  @override
  String get filtersShow => 'Show results';

  @override
  String filtersShowExact(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Show $nString results',
      one: 'Show 1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String filtersShowAbout(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return 'Show about $nString results';
  }

  @override
  String get searchSeveral => 'Several';

  @override
  String filtersOn(int n) {
    return 'Filters, $n on';
  }

  @override
  String filterRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get movieFiltersHint => 'Genre, era, rating, where to watch';

  @override
  String get gameFiltersHint => 'Platform, genre, era, order';

  @override
  String get hidingOwned => 'Without mine';

  @override
  String get trailerOpenYoutube => 'Open in YouTube';

  @override
  String get trailerLoading => 'Loading the trailer';

  @override
  String get searchHistoryTitle => 'History';

  @override
  String get searchHistoryOpened => 'What you opened';

  @override
  String get searchHistoryQueries => 'Searches';

  @override
  String get searchHistoryClear => 'Clear history';

  @override
  String get searchHistoryEmpty =>
      'What you open and search will show up here.';

  @override
  String get searchOwn => 'In your library';

  @override
  String searchInWorld(String world) {
    return 'Look in $world';
  }

  @override
  String get searchAsPerson => 'Look among people';

  @override
  String get searchAsTitle => 'Look among films and series';

  @override
  String get searchInAll => 'Look in everything';

  @override
  String get addOneHour => 'Add 1 hour';

  @override
  String get takeOneHour => 'Take back the hour you added';

  @override
  String get notesSaved => 'Saved';

  @override
  String get progressCardHint => 'Tap to change hours and progress';

  @override
  String shelfWaitingSince(String title, String when) {
    return '“$title” waiting since $when';
  }

  @override
  String get tonightNight => 'For tonight';

  @override
  String get tonightAfternoon => 'For this afternoon';

  @override
  String get tonightMorning => 'For today';

  @override
  String tonightNextEpisode(int n) {
    return 'Next: episode $n';
  }

  @override
  String tonightFits(String time) {
    return 'Fits tonight · $time';
  }

  @override
  String tonightGenre(String genre) {
    return 'Your kind: $genre';
  }

  @override
  String tonightWaiting(String when) {
    return 'Waiting since $when';
  }

  @override
  String tonightStart(String time) {
    return 'To start · $time';
  }

  @override
  String tonightProgress(int percent) {
    return 'You\'re at $percent%';
  }

  @override
  String tonightHours(String hours) {
    return '$hours in';
  }

  @override
  String get tonightStarted => 'Already started';

  @override
  String get tonightOwned => 'Already yours';

  @override
  String get statusArcMore => 'More';

  @override
  String get statusArcHint => 'Slide to a status and let go';

  @override
  String movieEpisodesShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eps.',
      one: '1 ep.',
    );
    return '$_temp0';
  }

  @override
  String movieEpisodesOf(int seen, int total) {
    return 'Ep. $seen of $total';
  }

  @override
  String get libraryLayoutSection => 'View';

  @override
  String get libraryLayoutCovers => 'Covers';

  @override
  String get libraryLayoutList => 'List';

  @override
  String get libraryLayoutSpines => 'Spines';

  @override
  String get libraryGroupByStatus => 'Group by status';

  @override
  String personInLibrary(String titles) {
    return 'In your library: $titles';
  }

  @override
  String get sunSky => 'Sunny\'s sky';

  @override
  String sunEmbers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count embers',
      one: '1 ember',
    );
    return '$_temp0';
  }

  @override
  String sunOrbits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orbits',
      one: '1 orbit',
    );
    return '$_temp0';
  }

  @override
  String sunOrbitOf(String genre) {
    return 'ORBIT OF $genre';
  }

  @override
  String get sunWandering => 'WANDERING EMBER';

  @override
  String get sunNoGenre => 'No genre';

  @override
  String get sunDark =>
      'The sun has no embers yet. Every film or series you watch lights one around it.';

  @override
  String get sunTapHint => 'Tap an ember to see its title';

  @override
  String get sunSeeAll => 'See the whole sky';

  @override
  String get sunKeySeen => 'Seen';

  @override
  String get sunKeyLoved => 'Favorite';

  @override
  String get sunKeyAsh => 'Dropped';

  @override
  String get sunAshLine =>
      'You left it halfway: its ash stays here, in case you come back.';

  @override
  String sunSeenOn(String date) {
    return 'Watched on $date';
  }

  @override
  String sunCardBody(String embers, String orbits) {
    return '$embers in $orbits';
  }

  @override
  String get priorityAction => 'Reorder';

  @override
  String get priorityTitle => 'Order by priority';

  @override
  String get priorityHint => 'Drag by the handle: what matters most on top.';

  @override
  String get priorityHandle => 'Drag to reorder';

  @override
  String shelfMovedTo(String title, String shelf) {
    return '“$title” moved to $shelf';
  }

  @override
  String get filterOwnedOnly => 'Only the ones I have';

  @override
  String get motionSection => 'Motion';

  @override
  String get animationsTitle => 'Animations';

  @override
  String get animationsBody =>
      'The sky opening, the eclipse and the flying covers. Turn them off if you\'d rather everything stayed still.';

  @override
  String get skyMoodTitle => 'Sky';

  @override
  String get skyMoodFull => 'Full';

  @override
  String get skyMoodCalm => 'Calm';

  @override
  String get skyMoodStill => 'Still';

  @override
  String get skyMoodFullBody =>
      'Everything on. It calms by itself when the phone saves battery.';

  @override
  String get skyMoodCalmBody =>
      'Quieter, with no shooting stars: easier on the battery.';

  @override
  String get skyMoodStillBody =>
      'The stars, the moon and the sun hold still. The rest of the app still moves.';

  @override
  String get bridgeInSunny => 'In Sunny';

  @override
  String get bridgeFromTsuki => 'From Tsuki';

  @override
  String get bridgeWorldFinished =>
      'You finished this world. Its story goes on in Sunny.';

  @override
  String get bridgeMovieSeen =>
      'You\'ve seen it. The world it was born in waits in Tsuki.';

  @override
  String searchCorrected(String title) {
    return 'Showing results for “$title”';
  }

  @override
  String get searchCorrectedUse => 'Tap to search it this way';

  @override
  String get yearTitle => 'Your year in Constelar';

  @override
  String yearCardOpen(int year) {
    return 'Look back on your $year';
  }

  @override
  String yearSoFar(int year) {
    return '$year, so far';
  }

  @override
  String get yearSwipe => 'Swipe through it';

  @override
  String yearTsukiStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'worlds became stars',
      one: 'world became a star',
    );
    return '$_temp0';
  }

  @override
  String get yearTsukiHours => 'hours crossing worlds';

  @override
  String yearGenre(String genre) {
    return 'Your constellation: $genre';
  }

  @override
  String yearPlatform(String platform) {
    return 'Mostly on $platform';
  }

  @override
  String get yearBestWorld => 'Your world of the year';

  @override
  String yearSunnySeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'movies watched',
      one: 'movie watched',
    );
    return '$_temp0';
  }

  @override
  String yearSeriesFinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count series finished',
      one: 'and 1 series finished',
    );
    return '$_temp0';
  }

  @override
  String yearSeriesOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'series finished',
      one: 'series finished',
    );
    return '$_temp0';
  }

  @override
  String get yearScreenTime => 'hours in front of the screen';

  @override
  String yearScreenDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Over $count whole days, non-stop.',
      one: 'Over a whole day, non-stop.',
    );
    return '$_temp0';
  }

  @override
  String yearPeakMonth(String month) {
    return 'Your month: $month';
  }

  @override
  String yearDirector(String name, int count) {
    return 'You went back to $name $count times';
  }

  @override
  String get yearBestWork => 'The best thing you watched';

  @override
  String get yearStreak => 'days in a row: your longest streak this year';

  @override
  String yearActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days of light this year',
      one: '1 day of light this year',
    );
    return '$_temp0';
  }

  @override
  String get yearGathered => 'What you gathered';

  @override
  String yearSkyTitle(int year) {
    return 'Your $year sky';
  }

  @override
  String get yearSkyLegend =>
      'Each light is a world finished or something watched, on its day of the year.';

  @override
  String get yearStarsLabel => 'stars';

  @override
  String get yearSeenLabel => 'watched';

  @override
  String get yearDaysLabel => 'days of light';

  @override
  String get yearShare => 'Share';

  @override
  String yearShareText(int year) {
    return 'My $year in Constelar';
  }

  @override
  String get yearShareFailed => 'Couldn\'t share the picture';

  @override
  String get shareSky => 'Share my sky';

  @override
  String get shareSkyText => 'My sky in Constelar';

  @override
  String get yearCardSky => 'My sky';

  @override
  String get yearCardSummary => 'My summary';

  @override
  String get yearCardWorld => 'World of the year';

  @override
  String get yearCardMovie => 'Film of the year';

  @override
  String get yearCardSeries => 'Series of the year';

  @override
  String get yearCardPlayed => 'hours played';

  @override
  String get yearCardWatched => 'hours watched';

  @override
  String get yearCardStreak => 'day streak';

  @override
  String get shareCard => 'Share a card';

  @override
  String get shareWithReview => 'With my review';

  @override
  String shareCardText(String title) {
    return '$title on Constelar';
  }

  @override
  String get yearEmpty =>
      'Your year is only starting to shine. Come back when there\'s more light.';

  @override
  String get steamTitle => 'From Steam';

  @override
  String get steamBody => 'Your games, with their hours.';

  @override
  String get steamHint => 'Your profile: link, name or number';

  @override
  String get steamPublic =>
      'Your game details must be public: on Steam, Edit Profile, Privacy Settings.';

  @override
  String get steamFind => 'Find my games';

  @override
  String get steamReading => 'Looking at your Steam library';

  @override
  String get steamSaving => 'Bringing your games';

  @override
  String get steamMissing =>
      'There\'s no such profile on Steam. Try your profile\'s full link.';

  @override
  String get steamPrivate =>
      'That profile doesn\'t show its games. On Steam, Edit Profile, Privacy Settings, set “Game details” to public and try again.';

  @override
  String get steamOffline => 'We couldn\'t ask Steam. Try again in a moment.';

  @override
  String steamFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games on Steam',
      one: '1 game on Steam',
      zero: 'No games on Steam',
    );
    return '$_temp0';
  }

  @override
  String steamFresh(int fresh, int played) {
    String _temp0 = intl.Intl.pluralLogic(
      fresh,
      locale: localeName,
      other: '$fresh new',
      zero: 'None new',
    );
    String _temp1 = intl.Intl.pluralLogic(
      played,
      locale: localeName,
      other: '$played played',
      zero: 'none played',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String steamBetter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count you have get completed',
      one: '1 you have gets completed',
    );
    return '$_temp0';
  }

  @override
  String get steamNothingNew => 'It\'s all in your library already';

  @override
  String get steamStatusNote =>
      'The ones you played this past month arrive as Playing; the rest go to your Backlog, with their hours. Steam doesn\'t say which ones you finished: that\'s yours to mark.';

  @override
  String steamBringPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bring the $count I played',
      one: 'Bring the one I played',
    );
    return '$_temp0';
  }

  @override
  String steamBringAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bring all $count new',
      one: 'Bring the new one',
    );
    return '$_temp0';
  }

  @override
  String get steamUpdate => 'Update my hours';

  @override
  String get steamOther => 'Another profile';

  @override
  String steamDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games arrived',
      one: '1 game arrived',
      zero: 'Nothing new arrived',
    );
    return '$_temp0';
  }

  @override
  String get steamMissingHint => 'You can search for them by hand in Tsuki.';

  @override
  String get steamAgain => 'Look at Steam again';

  @override
  String get importSection => 'Bring your history';

  @override
  String get importTitle => 'From Letterboxd or IMDb';

  @override
  String get importBody =>
      'What you\'ve watched, with its dates, ratings and reviews, and your watchlist.';

  @override
  String get importHowLetterboxd =>
      'On its website: Settings, Data, Export. Pick the ZIP you get here.';

  @override
  String get importHowImdb =>
      'On its website: your ratings or your watchlist, then Export. Pick the CSV here; if you have both, one and then the other.';

  @override
  String get importChoose => 'Choose file';

  @override
  String get importRunning => 'Bringing your history';

  @override
  String importProgress(int looked, int total, int added) {
    return '$looked of $total · $added new';
  }

  @override
  String get importKeepUsing => 'You can keep using the app while they arrive.';

  @override
  String get importStop => 'Stop';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles arrived',
      one: '1 title arrived',
      zero: 'Nothing new arrived',
    );
    return '$_temp0';
  }

  @override
  String importUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count you already had are now more complete',
      one: '1 you already had is now more complete',
    );
    return '$_temp0';
  }

  @override
  String importMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weren\'t found',
      one: '1 wasn\'t found',
    );
    return '$_temp0';
  }

  @override
  String get importMissingHint => 'You can search for them by hand in Sunny.';

  @override
  String get importAgain => 'Import another file';

  @override
  String get importEmpty =>
      'There are no films or series in it. Pick Letterboxd\'s export (the ZIP or one of its CSV files) or a CSV from IMDb.';

  @override
  String get importOffline =>
      'The connection was lost. What arrived is saved: try again and it will go on from there.';

  @override
  String get importRetry => 'Try again';

  @override
  String get seasonMarkWhole => 'Mark season';

  @override
  String get seasonSeenWhole => 'Season seen';

  @override
  String get seriesKeptWatching => 'Kept in Watching';

  @override
  String get widgetLit => 'Today counts';

  @override
  String get widgetAtRisk => 'Light it today';

  @override
  String get widgetOut => 'Start today';

  @override
  String widgetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'day streak',
      one: 'day streak',
    );
    return '$_temp0';
  }

  @override
  String get widgetNothing =>
      'Nothing underway. What you\'re watching or crossing shows up here.';

  @override
  String get moonNew => 'New moon';

  @override
  String get moonWaxingCrescent => 'Waxing crescent';

  @override
  String get moonFirstQuarter => 'First quarter';

  @override
  String get moonWaxingGibbous => 'Waxing gibbous';

  @override
  String get moonFull => 'Full moon';

  @override
  String get moonWaningGibbous => 'Waning gibbous';

  @override
  String get moonLastQuarter => 'Last quarter';

  @override
  String get moonWaningCrescent => 'Waning crescent';

  @override
  String get spoilerTap => 'Tap to see';

  @override
  String get spoilerNotSeen => 'Not seen yet';

  @override
  String get spoilerEnding => 'May tell the ending';

  @override
  String get spoilersSection => 'Spoilers';

  @override
  String get spoilersTitle => 'Guard against spoilers';

  @override
  String get spoilersBody =>
      'Covers the episodes after your next one. A tap shows them.';

  @override
  String get myStreamersTitle => 'My services';

  @override
  String get myStreamersPick => 'Choose your services';

  @override
  String get myStreamersBody =>
      'Mark the ones you have: each title tells you if you can watch it there, and Search can look there alone.';

  @override
  String watchOnMine(String names) {
    return 'On your $names';
  }

  @override
  String get watchNotMine => 'Not on your services';

  @override
  String streamersMore(String name, int count) {
    return '$name +$count';
  }

  @override
  String get searchOffline => 'No connection';

  @override
  String get searchOfflineBody =>
      'Connect to the internet and try again. We\'ll retry on our own when you\'re back in the app.';

  @override
  String get searchSlow => 'The search took too long';

  @override
  String get searchSlowBody =>
      'It can wake up slowly after a quiet while. Try again.';

  @override
  String get searchServerBody =>
      'The problem is on our side. Try again in a while.';

  @override
  String get searchWaking => 'One moment, this can take a few seconds…';

  @override
  String sunsA11y(String stars) {
    return '$stars of 5 suns';
  }

  @override
  String llegadaTitle(String service) {
    return 'Now on $service';
  }

  @override
  String llegadaBody(String title) {
    return '$title, on your watchlist, is there now.';
  }

  @override
  String llegadasManyTitle(int count) {
    return '$count titles on your watchlist reached your services';
  }

  @override
  String get llegadasManyBody => 'Tap to see them in your cinema.';

  @override
  String get llegadaChannel => 'Arrivals on your services';

  @override
  String get llegadaChannelBody =>
      'When something on your watchlist comes to one of your services.';

  @override
  String get respaldoSection => 'Backup';

  @override
  String get respaldoTitle => 'Your library in a file';

  @override
  String get respaldoBody =>
      'Keep everything (worlds, cinema, Seron, Usurpadores, Bóvedas, Journeys) wherever you like and bring it back on this or another phone, with or without an account.';

  @override
  String get respaldoSave => 'Save backup';

  @override
  String get respaldoBring => 'Restore';

  @override
  String get respaldoBringTitle => 'Restore this backup?';

  @override
  String get respaldoBringBody =>
      'It joins what you already have: the newest version of each thing stays. Nothing is deleted.';

  @override
  String get respaldoBrought => 'Backup restored';

  @override
  String respaldoBroughtDetail(int worlds, int titles) {
    return '$worlds worlds and $titles titles in the file';
  }

  @override
  String get respaldoNotOne => 'That file isn\'t a Constelar backup';

  @override
  String get respaldoSaveFailed => 'Couldn\'t save the backup';

  @override
  String get respaldoBringFailed => 'Couldn\'t restore the backup';

  @override
  String get movieNameMovie => 'Movie title';

  @override
  String get movieNameSeries => 'Series title';

  @override
  String cineWeekSolen(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString Solen';
  }

  @override
  String get cineWeekQuiet => 'Watch something and the day lights up';

  @override
  String get tsukiEpithet => 'The moon of worlds';

  @override
  String homeWeekSeron(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString Seron';
  }

  @override
  String get tsukiWeekQuiet => 'Make progress in a world and the day lights up';

  @override
  String get navExplore => 'Explore';

  @override
  String get exploreMoviesNow => 'Movies right now';

  @override
  String get exploreSeriesNow => 'Series right now';

  @override
  String get exploreUpcomingMovies => 'Coming soon';

  @override
  String exploreOn(String name) {
    return 'On $name';
  }

  @override
  String get exploreDecadeBest => 'The best of this decade';

  @override
  String get exploreClassics => 'Classics';

  @override
  String get exploreCartoons => 'Animated: Disney, Pixar and more';

  @override
  String get exploreCartoonsBest => 'The best animated films ever';

  @override
  String get movieFilterCartoons => 'Disney, Pixar and more';

  @override
  String exploreTopWeek(int count) {
    return 'This week\'s top $count';
  }

  @override
  String exploreTopYear(int count) {
    return 'This year\'s top $count';
  }

  @override
  String exploreRank(int n) {
    return 'Number $n';
  }

  @override
  String get exploreBecauseShort => 'Because you liked';

  @override
  String get exploreRenewFailed =>
      'Couldn\'t bring anything new. Check your connection.';

  @override
  String get surpriseTitle => 'Surprise me';

  @override
  String get surpriseTitles => 'A movie or series picked for you';

  @override
  String get surpriseWorlds => 'A world picked for you';

  @override
  String get surpriseLuck => 'Among the best rated';

  @override
  String get surpriseAgain => 'Another';

  @override
  String get surpriseAgainWorld => 'Another';

  @override
  String get surpriseNothing => 'Nothing you don\'t have this time.';

  @override
  String get surpriseFailed =>
      'The star got lost on its way. Check your connection.';

  @override
  String exploreTonightMovies(String time) {
    return 'Films of up to $time';
  }

  @override
  String exploreTonightSeries(int minutes) {
    return 'Episodes of $minutes minutes or less';
  }

  @override
  String exploreTonightWorlds(int hours) {
    return 'Finished in $hours hours or less';
  }

  @override
  String get exploreOnMine => 'on your services';

  @override
  String get filterShort => 'For one night';

  @override
  String get exploreCartoonsKind => 'Animated';

  @override
  String get exploreCartoonSeries => 'Animated series';

  @override
  String get exploreCartoonSeriesBest => 'The best animated series';

  @override
  String get exploreTensBest => 'Best of the 2010s';

  @override
  String exploreTopOn(int count, String name) {
    return 'Top $count on $name';
  }

  @override
  String get surpriseMovie => 'A film picked for you';

  @override
  String get surpriseSeries => 'A series picked for you';

  @override
  String get surpriseCartoon => 'Something animated, picked for you';

  @override
  String surpriseWorldOn(String name) {
    return 'A $name world picked for you';
  }

  @override
  String get asideAction => 'Not interested';

  @override
  String get asideDone => 'You won\'t see it again';

  @override
  String get asideTitle => 'Not interested';

  @override
  String get asideBody =>
      'These don\'t show up in Explore or Surprise me. Tap one to let it come back.';

  @override
  String asideBring(String title) {
    return 'Show $title again';
  }

  @override
  String get asideNone => 'Nothing here. Anything can show up again.';

  @override
  String get exploreUpcomingWorlds => 'Coming soon';

  @override
  String episodesEarlier(int count) {
    return 'See $count earlier';
  }

  @override
  String episodesMore(int count) {
    return 'See $count more';
  }

  @override
  String get weekTitle => 'Your week';

  @override
  String weekSpan(String from, String to) {
    return '$from to $to';
  }

  @override
  String weekDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'finished',
      one: 'finished',
    );
    return '$_temp0';
  }

  @override
  String weekSeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'seen',
      one: 'seen',
    );
    return '$_temp0';
  }

  @override
  String get weekHours => 'hours';

  @override
  String get weekHighlight => 'Light of the week';

  @override
  String weekMore(String hours) {
    return '$hours more than last week';
  }

  @override
  String weekLess(String hours) {
    return '$hours less than last week';
  }

  @override
  String get weekSame => 'Same as last week';

  @override
  String weekDaysLit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of 7 days lit',
      one: '1 of 7 days lit',
    );
    return '$_temp0';
  }

  @override
  String get weekWorlds => 'Worlds you crossed';

  @override
  String get weekStars => 'Worlds finished';

  @override
  String get weekWatched => 'What you watched';

  @override
  String get weekNoticeTitle => 'Your week notice';

  @override
  String get weekNoticeBody =>
      'On Sunday afternoon, a notice with what you lit from Monday to Sunday.';

  @override
  String get weekNotice => 'Your week is ready';

  @override
  String get weekNoticeText => 'See what you lit from Monday to Sunday.';

  @override
  String get weekChannel => 'Your week';

  @override
  String get weekChannelBody => 'The week\'s summary, on Sunday afternoon.';

  @override
  String exploreBecause(String title) {
    return 'Because you liked $title';
  }

  @override
  String exploreBestOf(String genre) {
    return 'The best of $genre';
  }

  @override
  String hoursAhead(String hours) {
    return '~$hours left';
  }

  @override
  String hoursAheadExtras(String hours) {
    return '~$hours left with extras';
  }

  @override
  String storyLength(String hours) {
    return '~$hours of story';
  }

  @override
  String sagaTitle(String name) {
    return '$name saga';
  }

  @override
  String get sagaHere => 'This one';

  @override
  String get studioWorks => 'Its worlds';

  @override
  String get studioLabel => 'Studio';

  @override
  String get studioNoWorlds => 'No worlds from this studio yet';

  @override
  String get storesTitle => 'Where to get it';

  @override
  String storesYours(String platform) {
    return 'For your $platform';
  }

  @override
  String get sessionStart => 'Light this world';

  @override
  String get sessionStartHint => 'Counts the hours while you live it';

  @override
  String sessionElsewhere(String title) {
    return 'Puts out $title and lights this one';
  }

  @override
  String get sessionLit => 'Lit';

  @override
  String get sessionEnd => 'Put out';

  @override
  String sessionAdded(String hours, String title) {
    return '+$hours to $title';
  }

  @override
  String get sessionTooShort => 'Only a few minutes: nothing added';

  @override
  String sessionLongTitle(String hours) {
    return 'Lit for $hours?';
  }

  @override
  String get sessionLongBody =>
      'It stayed lit a long while. Add all that time anyway?';

  @override
  String get sessionLongAdd => 'Add';

  @override
  String get sessionLongDrop => 'Don\'t add';

  @override
  String get sessionLongDropped => 'Put out, no hours added';

  @override
  String get statsFavorite => 'Your favorite world';

  @override
  String get statsAheadTitle => 'What awaits you';

  @override
  String statsAheadBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The stories of your $count worlds under way and waiting',
      one: 'The story of the world under way or waiting',
    );
    return '$_temp0';
  }

  @override
  String get statsAheadShortest => 'The shortest waiting for you';

  @override
  String get sessionNote => 'Add a note';

  @override
  String get sessionLog => 'Log a session';

  @override
  String get sessionEdit => 'Edit session';

  @override
  String get sessionNoteHint => 'What happened, where you left off… (optional)';

  @override
  String get sessionDelete => 'Delete session';

  @override
  String sessionDeleted(String hours) {
    return 'Session deleted: −$hours';
  }

  @override
  String get sessionLess => 'Less time';

  @override
  String get sessionMore => 'More time';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get dayBefore => 'A day earlier';

  @override
  String get dayAfter => 'A day later';

  @override
  String historySession(String hours) {
    return '$hours session';
  }

  @override
  String get sessionChannel => 'World lit';

  @override
  String get sessionChannelBody => 'The clock of the world you have lit';

  @override
  String get sessionNoticeBody => 'Lit · its time goes to its hours';

  @override
  String get aboutTitle => 'About Constelar';

  @override
  String get aboutCard => 'Privacy, credits and version';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutTagline => 'Your universe of video games and movies';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyPolicyHint => 'What is kept, where, and how to delete it';

  @override
  String get aboutDelete => 'Delete your account';

  @override
  String get aboutDeleteHint => 'From the app or on the web';

  @override
  String get aboutPrivacy => 'Privacy';

  @override
  String get aboutCredits => 'Credits';

  @override
  String get aboutLicenses => 'Open source licenses';

  @override
  String get aboutLicensesHint => 'What Constelar uses from others';

  @override
  String get creditGames => 'Games';

  @override
  String get creditGamesBody =>
      'Data and images from IGDB.com. Summaries in your language are translated by Google.';

  @override
  String get creditMovies => 'Movies and series';

  @override
  String get creditTrailers => 'Trailers';

  @override
  String get creditTrailersBody => 'YouTube.';

  @override
  String get creditSky => 'The Moon and the Sun';

  @override
  String get linkFailed => 'Couldn\'t open the link';

  @override
  String get constelacionOrion => 'Orion';

  @override
  String get constelacionOsaMayor => 'Big Dipper';

  @override
  String get constelacionCasiopea => 'Cassiopeia';

  @override
  String get constelacionCruzDelSur => 'Southern Cross';

  @override
  String get constelacionEscorpio => 'Scorpius';

  @override
  String get constelacionLira => 'Lyra';

  @override
  String get festivityChristmas => 'Christmas';

  @override
  String get festivityNewYear => 'New Year';

  @override
  String get festivityValentine => 'Valentine\'s Day';

  @override
  String get festivityHalloween => 'Halloween';

  @override
  String get greetingChristmas => 'Merry Christmas';

  @override
  String get greetingNewYear => 'Happy New Year';

  @override
  String get greetingValentine => 'Happy Valentine\'s Day';

  @override
  String get greetingHalloween => 'Happy Halloween';

  @override
  String get filterFestivity => 'Holidays';

  @override
  String get seasonTouches => 'Seasonal touches';

  @override
  String get seasonTouchesBody =>
      'Snow at Christmas, fireworks at New Year, and other surprises on their days.';

  @override
  String explorePlayOn(String festivity) {
    return 'Games for $festivity';
  }

  @override
  String exploreWatchOn(String festivity) {
    return 'Picks for $festivity';
  }

  @override
  String searchUnderstood(String what) {
    return 'Showing $what';
  }

  @override
  String searchAsTyped(String query) {
    return 'Search “$query” as a title';
  }

  @override
  String searchMaybe(String what) {
    return 'Looking for $what? See all';
  }

  @override
  String searchElsewhere(String what, String world) {
    return 'Looking for $what? It’s in $world';
  }

  @override
  String get travTitleFilmsWeek => 'This week’s bill';

  @override
  String get travTitleFilmsMonth => 'Marathon month';

  @override
  String get travTitleLightWeek => 'A week of sun';

  @override
  String get travTitleLightMonth => 'Sunny’s month';

  @override
  String get travTitleSunnyDays => 'The sun stays up';

  @override
  String get travTitleSeries => 'To the last episode';

  @override
  String travTitleSunnyGenre(String genre) {
    return '$genre light';
  }

  @override
  String get travTitleKept => 'The one that waited';

  @override
  String get travTitleClassic => 'Old light';

  @override
  String travDescFilms(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Watch $count movies $when',
      one: 'Watch a movie $when',
    );
    return '$_temp0';
  }

  @override
  String travDescLight(int count, String when) {
    return 'Watch $count hours of movies and series $when';
  }

  @override
  String travDescSunnyDays(int count, String when) {
    return 'Watch something on $count different days $when';
  }

  @override
  String travDescSeries(String when) {
    return 'Finish a series $when';
  }

  @override
  String travDescSunnyGenre(String genre, String when) {
    return '$genre: watch a movie or finish a series $when';
  }

  @override
  String travDescKept(String when) {
    return 'Watch or start something you had saved $when';
  }

  @override
  String travDescClassic(String when) {
    return 'Watch a movie from before 1990 $when';
  }

  @override
  String get travesiasIntroSunny =>
      'Every week and every month, Sunny lights a path. Whoever walks it to the end takes its Solen.';

  @override
  String travesiaNoticeSolen(String title, String amount) {
    return 'Journey complete · $title · +$amount Solen';
  }

  @override
  String get firstStepsSkip => 'Skip';

  @override
  String get firstStepsNext => 'Next';

  @override
  String get firstStepsLook => 'Look around first';

  @override
  String firstStepsPage(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get firstStepsTsukiTitle => 'Tsuki keeps your games';

  @override
  String get firstStepsTsukiBody =>
      'Note what you play, what you finish and what’s waiting. Every hour gives her Seron, the energy of the moon.';

  @override
  String firstStepsPerHour(int count) {
    return '+$count Seron per hour played';
  }

  @override
  String firstStepsPerGame(int count) {
    return '+$count for finishing a game';
  }

  @override
  String get firstStepsSunnyTitle => 'Sunny keeps your movies and series';

  @override
  String get firstStepsSunnyBody =>
      'Mark what you watch, rate it and follow your series episode by episode. Everything you watch gives it Solen, its light.';

  @override
  String get firstStepsPerMinute => '+1 Solen per minute watched';

  @override
  String firstStepsPerMovie(int count) {
    return '+$count for each movie';
  }

  @override
  String get firstStepsUsurpadores => 'Usurpadores';

  @override
  String get firstStepsUsurpadoresTitle => 'Someone is coming for the Seron';

  @override
  String firstStepsUsurpadoresBody(String name) {
    return 'They are the Usurpadores. Some are revealed by the games you finish and others by what you watch, and each brings a story. $name comes with the first game you finish.';
  }

  @override
  String firstStepsToReveal(int count) {
    return '$count to reveal';
  }

  @override
  String get firstStepsBeginTitle => 'Where do you begin?';

  @override
  String get firstStepsBeginBody =>
      'You can go from one to the other whenever you like, from Home.';

  @override
  String get firstStepsSunnyChoice => 'With a movie or series';

  @override
  String get firstStepsSunnyChoiceBody =>
      'Find one you’ve seen and keep it in Sunny.';

  @override
  String get firstStepsTsukiChoice => 'With a game';

  @override
  String get firstStepsTsukiChoiceBody =>
      'Find one you’ve played and keep it in Tsuki.';

  @override
  String get firstStepsImport => 'Bring my history from other apps';

  @override
  String get firstStepsAgain => 'See the welcome';

  @override
  String get firstStepsAgainHint => 'What Tsuki, Sunny and the Usurpadores are';

  @override
  String get travWhenChristmas => 'around Christmas';

  @override
  String get travWhenNewYear => 'around New Year';

  @override
  String get travWhenValentine => 'around Valentine’s Day';

  @override
  String get travWhenHalloween => 'around Halloween';

  @override
  String get travChristmasTsuki => 'Holidays on the moon';

  @override
  String get travChristmasSunny => 'Movies with the family';

  @override
  String get travNewYearTsuki => 'Closing the year';

  @override
  String get travNewYearSunny => 'Year-end marathon';

  @override
  String get travValentineTsuki => 'A date with your worlds';

  @override
  String get travValentineSunny => 'A show for two';

  @override
  String get travHalloweenTsuki => 'Nights in the Void';

  @override
  String get travHalloweenSunny => 'Midnight show';

  @override
  String travDescSunnyGenreMany(String genre, int count, String when) {
    return '$genre: watch or finish $count movies or series $when';
  }

  @override
  String get wordsUnsaved => 'What you wrote and didn’t save';

  @override
  String get wordsDiscard => 'Discard';

  @override
  String get logrosTitle => 'Achievements';

  @override
  String logrosOf(int n, int total) {
    return '$n of $total';
  }

  @override
  String logrosHave(int n, int total) {
    return '$n of $total achievements';
  }

  @override
  String get logrosHere => 'What you can get around here';

  @override
  String logrosAll(int n) {
    return 'See all $n';
  }

  @override
  String get logrosVeiled => 'Secret for now';

  @override
  String get logrosVeiledBody =>
      'It may tell you something of the story. Tap to see it anyway.';

  @override
  String get logrosMissable => 'Can be missed';

  @override
  String get logrosShowAll => 'All';

  @override
  String get logrosShowLeft => 'To get';

  @override
  String get logrosShowStory => 'Story';

  @override
  String logrosHours(String hours) {
    return 'All of them: about $hours';
  }

  @override
  String logrosRuns(int n) {
    return '$n playthroughs';
  }

  @override
  String get logrosWhole => 'Mark it 100%';

  @override
  String get logrosTrophies => 'Trophies';

  @override
  String logrosHaveTrophies(int n, int total) {
    return '$n of $total trophies';
  }

  @override
  String get logrosWhere => 'Where do you play it?';

  @override
  String logrosNone(String platform) {
    return '$platform has no achievements.';
  }

  @override
  String logrosBorrowed(String from, String platform) {
    return 'This is the $from list: a few may differ on $platform.';
  }

  @override
  String logrosRare(String percent) {
    return 'Rare: $percent have it';
  }

  @override
  String get logrosPlatino => 'Platinum';

  @override
  String get logrosOro => 'Gold';

  @override
  String get logrosPlata => 'Silver';

  @override
  String get logrosBronce => 'Bronze';

  @override
  String get caminoOffer => 'This world comes with its way';

  @override
  String caminoOfferBody(String title) {
    return '$title. You\'ll only see the places you reach.';
  }

  @override
  String get caminoStory => 'The way of the story';

  @override
  String caminoStarts(int n, String stop) {
    return '$n stops, starting at $stop';
  }

  @override
  String get caminoOfferGo => 'Start with this one';

  @override
  String get caminoOfferMine => 'I\'d rather write my own';

  @override
  String get caminoUse => 'This world comes with its way';

  @override
  String get caminoUseBody => 'Use it and your stops take its names';

  @override
  String get caminoNames => 'Show the names ahead';

  @override
  String get caminoNamesHide => 'Hide the names ahead';

  @override
  String get caminoNamesBody => 'If you\'re further on, find it and tap it';

  @override
  String get hallazgosTitle => 'To discover';

  @override
  String get hallazgosItems => 'Collectibles';

  @override
  String get hallazgosBosses => 'Bosses';

  @override
  String get hallazgosEnds => 'Endings';

  @override
  String get hallazgosBossVeiled => 'A boss to discover';

  @override
  String get hallazgosEndVeiled => 'An ending to discover';

  @override
  String get hallazgosVeiledBody => 'Tap to see its name';

  @override
  String get hallazgosOneMore => 'One more';

  @override
  String get hallazgosOneLess => 'One less';

  @override
  String get hallazgosAll => 'See all';

  @override
  String get hallazgosSaves => 'Manual saves';

  @override
  String get hallazgosAgain => 'New Game+';

  @override
  String get lastTimeTitle => 'Last time';

  @override
  String lastTimeAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0 ago';
  }

  @override
  String lastTimeHours(String hours) {
    return 'You played $hours';
  }

  @override
  String lastTimeLogros(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You got $count achievements',
      one: 'You got 1 achievement',
    );
    return '$_temp0';
  }

  @override
  String hallazgosMore(int n) {
    return '$n more to discover';
  }

  @override
  String lastTimeTrophies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You got $count trophies',
      one: 'You got 1 trophy',
    );
    return '$_temp0';
  }

  @override
  String get rangoTitle => 'Your rank';

  @override
  String get rangoSeasonsTitle => 'Your season';

  @override
  String get rangoInvite => 'Note how you’re doing: every change lights a star';

  @override
  String get rangoInviteSeasons =>
      'Note how you’re doing: every season lights a star';

  @override
  String rangoSeason(int n) {
    return 'Season $n';
  }

  @override
  String rangoSeasons(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n seasons',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String rangoTier(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'rookie': 'Rookie',
      'iron': 'Iron',
      'copper': 'Copper',
      'bronze': 'Bronze',
      'silver': 'Silver',
      'gold': 'Gold',
      'platinum': 'Platinum',
      'emerald': 'Emerald',
      'diamond': 'Diamond',
      'ascendant': 'Ascendant',
      'immortal': 'Immortal',
      'radiant': 'Radiant',
      'master': 'Master',
      'grandmaster': 'Grandmaster',
      'champion': 'Champion',
      'grandChampion': 'Grand Champion',
      'supersonic': 'Supersonic Legend',
      'challenger': 'Challenger',
      'predator': 'Apex Predator',
      'other': '$key',
    });
    return '$_temp0';
  }

  @override
  String rangoPlace(String place) {
    return '$place place';
  }

  @override
  String get rangoYourBest => 'Your best';

  @override
  String rangoBest(String rank, String day) {
    return 'Your best: $rank, on $day';
  }

  @override
  String get rangoBestNow => 'Your best so far';

  @override
  String rangoWon(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n wins',
      one: '1 win',
    );
    return '$_temp0';
  }

  @override
  String rangoDrawn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n draws',
      one: '1 draw',
    );
    return '$_temp0';
  }

  @override
  String rangoLost(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n losses',
      one: '1 loss',
    );
    return '$_temp0';
  }

  @override
  String rangoRaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n races won',
      one: '1 race won',
    );
    return '$_temp0';
  }

  @override
  String get rangoChanged => 'My rank changed';

  @override
  String get rangoTell => 'Note how I’m doing';

  @override
  String get rangoWhich => 'What rank are you?';

  @override
  String get rangoHow => 'How’s the season going?';

  @override
  String get rangoLevel => 'Level';

  @override
  String get rangoPractice => 'What do you want to practice? (optional)';

  @override
  String get rangoMissing => 'What’s missing? (optional)';

  @override
  String get rangoNewSeason => 'A new season started';

  @override
  String rangoSameSeason(int n) {
    return 'Still season $n';
  }

  @override
  String get rangoSeasonNumber => 'Season';

  @override
  String get rangoOthers => 'It has other ranks';

  @override
  String get rangoNames => 'Its ranks, lowest to highest';

  @override
  String get rangoNamesHint => 'Separate them with commas';

  @override
  String get rangoLevels => 'Levels in each';

  @override
  String get rangoNone => 'None';

  @override
  String get rangoOneTop => 'Level 1 is the highest';

  @override
  String get rangoOk => 'Done';

  @override
  String get rangoYourPlace => 'Your place';

  @override
  String get rangoTeams => 'Out of';

  @override
  String get rangoWins => 'Wins';

  @override
  String get rangoDraws => 'Draws';

  @override
  String get rangoLosses => 'Losses';

  @override
  String get rangoRaceWins => 'Races won';

  @override
  String get rangoByStops => 'I’d rather note chapters';

  @override
  String get rangoByRank => 'Note by rank';

  @override
  String get rangoBySeasons => 'Note by season';

  @override
  String rangoStill(String rank) {
    return 'Still $rank?';
  }

  @override
  String get rangoMoved => 'It changed';

  @override
  String get rangoNote => 'Note';

  @override
  String rangoSaved(String what) {
    return 'Noted: $what';
  }

  @override
  String get rangoRemove => 'Remove';

  @override
  String get rangoRemoved => 'Star removed';

  @override
  String get rangoClear => 'Clear it all';

  @override
  String get rangoCleared => 'Cleared';

  @override
  String get rangoStars => 'Stars';

  @override
  String get rangoLadder => 'This game’s ranks';
}
