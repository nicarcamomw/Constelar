// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navHome => 'Inicio';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navSearch => 'Buscar';

  @override
  String get navProfile => 'Perfil';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsBrowse => 'Buscar y ver';

  @override
  String get settingsData => 'Traer y respaldar';

  @override
  String get back => 'Volver';

  @override
  String get save => 'Guardar';

  @override
  String get done => 'Listo';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Cerrar';

  @override
  String get retry => 'Reintentar';

  @override
  String get undo => 'Deshacer';

  @override
  String get change => 'Cambiar';

  @override
  String get notChosen => 'Sin elegir';

  @override
  String get later => 'Después';

  @override
  String get add => 'Añadir';

  @override
  String get seeSimilar => 'Ver mundos similares';

  @override
  String get similarGames => 'Mundos similares';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Sistema';

  @override
  String get statusPlaying => 'En curso';

  @override
  String get statusFinished => 'Terminado';

  @override
  String get statusComplete => '100 %';

  @override
  String get statusPending => 'Pendiente';

  @override
  String get statusAbandoned => 'Abandonado';

  @override
  String get pluralPlaying => 'En curso';

  @override
  String get pluralFinished => 'Terminados';

  @override
  String get pluralComplete => '100 %';

  @override
  String get pluralPending => 'Pendientes';

  @override
  String get pluralAbandoned => 'Abandonados';

  @override
  String get lorePlaying => 'Generando Seron';

  @override
  String get loreFinished => 'Una estrella más en el cielo';

  @override
  String get loreComplete => 'Una estrella que brilla entera';

  @override
  String get lorePending => 'Seron sin cosechar';

  @override
  String get loreAbandoned => 'Un mundo apagado';

  @override
  String get sortRecent => 'Recientes';

  @override
  String get sortTitle => 'A–Z';

  @override
  String get sortHours => 'Más horas';

  @override
  String get sortRating => 'Mejor valorados';

  @override
  String get sortShortest => 'Lo más corto primero';

  @override
  String get rankControlador => 'Controlador';

  @override
  String get rankViajero => 'Viajero';

  @override
  String get rankCartografo => 'Cartógrafo';

  @override
  String get rankArchivista => 'Archivista';

  @override
  String get rankAstronomo => 'Astrónomo';

  @override
  String get rankHeraldo => 'Heraldo';

  @override
  String get rankUsurpador => 'Usurpador';

  @override
  String get rarityR => 'Raro';

  @override
  String get raritySr => 'Súper raro';

  @override
  String get raritySsr => 'Súper súper raro';

  @override
  String get rarityUl => 'Ultra';

  @override
  String get rarityDios => 'Divino';

  @override
  String get rarityCodeDios => 'DIOS';

  @override
  String get themeVacio => 'Vacío';

  @override
  String get themeVacioDesc =>
      'El cielo de siempre: azul hondo y nebulosas tranquilas.';

  @override
  String get themeNebulosa => 'Nebulosa violeta';

  @override
  String get themeNebulosaDesc => 'Una nube violeta se abre detrás de Tsuki.';

  @override
  String get themeAurora => 'Aurora';

  @override
  String get themeAuroraDesc => 'Cortinas verdes y azules ondean sobre Asobi.';

  @override
  String get themeEclipse => 'Eclipse';

  @override
  String get themeEclipseDesc =>
      'La luz se apaga y solo arde el borde de las cosas.';

  @override
  String get genreAccion => 'Acción';

  @override
  String get genreAventura => 'Aventura';

  @override
  String get genreRpg => 'RPG';

  @override
  String get genreMetroidvania => 'Metroidvania';

  @override
  String get genreSoulslike => 'Soulslike';

  @override
  String get genrePlataformas => 'Plataformas';

  @override
  String get genreShooter => 'Shooter';

  @override
  String get genreTerror => 'Terror';

  @override
  String get genreRoguelike => 'Roguelike';

  @override
  String get genreEstrategia => 'Estrategia';

  @override
  String get genrePuzzle => 'Puzzle';

  @override
  String get genreLucha => 'Lucha';

  @override
  String get genreCarreras => 'Carreras';

  @override
  String get genreDeportes => 'Deportes';

  @override
  String get genreSimulacion => 'Simulación';

  @override
  String get genreMundoAbierto => 'Mundo abierto';

  @override
  String get genreNarrativo => 'Narrativo';

  @override
  String get genreSandbox => 'Sandbox';

  @override
  String get genreIndie => 'Indie';

  @override
  String get genreMultijugador => 'Multijugador';

  @override
  String get genreErrantes => 'Errantes';

  @override
  String get platformMovil => 'Móvil';

  @override
  String get platformRetro => 'Retro';

  @override
  String get platformOtra => 'Otra';

  @override
  String reqSeron(String amount) {
    return 'Junta $amount Seron';
  }

  @override
  String reqStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina $count mundos',
      one: 'Termina un mundo',
    );
    return '$_temp0';
  }

  @override
  String reqComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saca el 100 % de $count mundos',
      one: 'Saca el 100 % de un mundo',
    );
    return '$_temp0';
  }

  @override
  String reqGenre(int count, String genre) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina $count mundos de $genre',
      one: 'Termina un mundo de $genre',
    );
    return '$_temp0';
  }

  @override
  String reqHours(int count) {
    return 'Suma $count horas en tu biblioteca';
  }

  @override
  String reqHoursOne(int count) {
    return 'Pasa $count horas en un mismo mundo';
  }

  @override
  String get travTitleHoursWeek => 'La semana larga';

  @override
  String get travTitleHoursMonth => 'El mes del Controlador';

  @override
  String get travTitleDays => 'Constancia';

  @override
  String get travTitleFinishOne => 'Una estrella más';

  @override
  String get travTitleFinishMany => 'Constelación en marcha';

  @override
  String get travTitleComplete => 'Brillo entero';

  @override
  String travTitleGenre(String genre) {
    return 'Cielo de $genre';
  }

  @override
  String get travWhenWeek => 'esta semana';

  @override
  String get travWhenMonth => 'este mes';

  @override
  String travDescHours(int count, String when) {
    return 'Suma $count horas $when';
  }

  @override
  String travDescDays(int count, String when) {
    return 'Avanza en tus mundos $count días distintos $when';
  }

  @override
  String travDescFinish(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina $count mundos $when',
      one: 'Termina un mundo $when',
    );
    return '$_temp0';
  }

  @override
  String travDescComplete(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saca el 100 % de $count mundos $when',
      one: 'Saca el 100 % de un mundo $when',
    );
    return '$_temp0';
  }

  @override
  String travDescGenre(String genre, String when) {
    return 'Termina un mundo de $genre $when';
  }

  @override
  String ledgerWorld(String title) {
    return '$title entró a tu biblioteca';
  }

  @override
  String ledgerHours(String title) {
    return 'Horas en $title';
  }

  @override
  String ledgerStar(String title) {
    return '$title se volvió estrella';
  }

  @override
  String ledgerWhole(String title) {
    return '$title brilla entero';
  }

  @override
  String ledgerTravesia(String title) {
    return 'Travesía cumplida: $title';
  }

  @override
  String get ledgerTravesiaAny => 'Travesía cumplida';

  @override
  String ledgerSolenStreak(int count) {
    return 'Racha de $count días en Sunny';
  }

  @override
  String ledgerStreak(int count) {
    return 'Racha de $count días en Tsuki';
  }

  @override
  String get homeNowPlaying => 'Recorriendo';

  @override
  String get solenGathered => 'SOLEN ACUMULADO';

  @override
  String get homeNowWatching => 'Viendo ahora';

  @override
  String get homeLight => 'Encender';

  @override
  String get homeEpisode => 'episodio';

  @override
  String homeSeeAll(int count) {
    return 'Ver los $count';
  }

  @override
  String get statHours => 'Horas';

  @override
  String get homeUnharvested => 'Seron sin cosechar';

  @override
  String streakActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'Racha de $_temp0';
  }

  @override
  String get greetingMorning => 'Buenos días';

  @override
  String get greetingAfternoon => 'Buenas tardes';

  @override
  String get greetingNight => 'Buenas noches';

  @override
  String get greetingLateNight => 'Trasnochando';

  @override
  String get greetingEclipseDay => 'Día de eclipse';

  @override
  String get greetingEclipseNight => 'Noche de eclipse';

  @override
  String get greetingMeteors => 'Llueven estrellas';

  @override
  String greetingAnniversary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count años en Constelar',
      one: 'Un año en Constelar',
    );
    return '$_temp0';
  }

  @override
  String greetingLine(String greeting) {
    return '$greeting, Controlador';
  }

  @override
  String greetingLineUsurpador(String greeting) {
    return '$greeting, Usurpador';
  }

  @override
  String get seronTrueName =>
      'El nombre verdadero, escrito en las letras del Seron: nadie puede leerlo';

  @override
  String get seronGathered => 'SERON ACUMULADO';

  @override
  String levelShort(int count) {
    return 'Nv. $count';
  }

  @override
  String toNextRank(String amount, String rank) {
    return '$amount para $rank';
  }

  @override
  String get firstWorldTitle => 'Enciende tu primer mundo';

  @override
  String get firstWorldBody => 'Cada mundo que añades empieza a generar Seron.';

  @override
  String wakeTitle(String title) {
    return 'Despierta $title';
  }

  @override
  String get wakeOnly => 'Es tu único mundo dormido.';

  @override
  String wakeLongest(int count) {
    return 'Lleva más tiempo esperando de tus $count mundos dormidos.';
  }

  @override
  String get statStars => 'Estrellas';

  @override
  String get statComplete => '100 %';

  @override
  String get searchHere => 'Buscar aquí';

  @override
  String get librarySearchHint => 'Buscar en tu biblioteca';

  @override
  String worldsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mundos',
      one: '1 mundo',
    );
    return '$_temp0';
  }

  @override
  String starsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estrellas',
      one: '1 estrella',
    );
    return '$_temp0';
  }

  @override
  String constellationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count constelaciones',
      one: '1 constelación',
    );
    return '$_temp0';
  }

  @override
  String darkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apagados',
      one: '1 apagado',
    );
    return '$_temp0';
  }

  @override
  String get filterAll => 'Todos';

  @override
  String get libraryEmptyTitle => 'El cielo está a oscuras';

  @override
  String get libraryEmptyBody =>
      'Añade los mundos que estás recorriendo, los que terminaste y los que esperan. Cada videojuego es un mundo de Asobi.';

  @override
  String get addFirstGame => 'Añadir mi primer mundo';

  @override
  String get noWorldsHere => 'Ningún mundo por aquí';

  @override
  String get gameName => 'Nombre del mundo';

  @override
  String get hoursPlayed => 'Horas recorridas';

  @override
  String get fieldPlatform => 'Plataforma';

  @override
  String get fieldGenres => 'Géneros';

  @override
  String get searchResults => 'Resultados';

  @override
  String get searchTrending => 'Brillando este año';

  @override
  String noWorldNamed(String query) {
    return 'Ningún mundo se llama \"$query\"';
  }

  @override
  String get searchNotConnected => 'La búsqueda todavía no está conectada';

  @override
  String get searchUnreachable => 'No pudimos llegar a Asobi';

  @override
  String get searchNotConnectedBody =>
      'Mientras tanto, puedes añadir tus mundos a mano.';

  @override
  String get igdbCredit => 'Datos de IGDB.com';

  @override
  String get remove => 'Quitar';

  @override
  String removedSnack(String title) {
    return '«$title» salió de tu biblioteca';
  }

  @override
  String get hoursLabel => 'Horas';

  @override
  String get progressLabel => 'Progreso';

  @override
  String progressAbout(String main) {
    return 'De unas $main';
  }

  @override
  String get notesLabel => 'Apuntes';

  @override
  String get notesHint => 'Qué te pareció, dónde quedaste, qué te falta…';

  @override
  String get controllerOfAsobi => 'Controlador de Asobi';

  @override
  String get usurpadoresTrophies => 'Usurpadores · Trofeos';

  @override
  String get usurpadoresTitle => 'Usurpadores';

  @override
  String get skyOfAsobi => 'El cielo de Asobi';

  @override
  String revealedPct(int count) {
    return 'Revelado al $count %';
  }

  @override
  String get vitrinaNearest => 'El más cerca de revelarse';

  @override
  String get skyCardDark =>
      'Al terminar un mundo se enciende la primera estrella.';

  @override
  String starsInConstellations(String stars, String constellations) {
    return '$stars en $constellations';
  }

  @override
  String get moreUsurpadores => 'Más Usurpadores vienen en camino';

  @override
  String get skyThemes => 'Temas del cielo';

  @override
  String get skyThemesBody => 'Se abren con Seron y se ven en todo Constelar.';

  @override
  String get skyDark =>
      'El cielo está a oscuras. Al terminar un mundo se enciende la primera estrella.';

  @override
  String get skyTapHint => 'Toca una estrella para visitar su mundo';

  @override
  String get skySeeAll => 'Ver todo el cielo';

  @override
  String get wanderingStar => 'ESTRELLA ERRANTE';

  @override
  String constellationOf(String genre) {
    return 'CONSTELACIÓN DE $genre';
  }

  @override
  String get darkWorldLine =>
      'Un mundo apagado. Termínalo y volverá a brillar.';

  @override
  String litOn(String date) {
    return 'Encendida el $date';
  }

  @override
  String get visitWorld => 'Visitar este mundo';

  @override
  String seronNeeded(String amount) {
    return '$amount\nSeron';
  }

  @override
  String get unknownUsurpador => 'Usurpador desconocido';

  @override
  String trophyEarnedOn(String date) {
    return 'Trofeo ganado el $date';
  }

  @override
  String get trophyToReveal => 'Trofeo por revelar';

  @override
  String get toRevealIt => 'Para revelarlo';

  @override
  String chaptersWaiting(int count) {
    return '$count capítulos esperan ser leídos';
  }

  @override
  String get newUsurpador => 'NUEVO USURPADOR';

  @override
  String get somethingCrosses => 'ALGO CRUZA EL CIELO';

  @override
  String get readStory => 'Leer su historia';

  @override
  String get travesiasTitle => 'Travesías';

  @override
  String get travesiasIntro =>
      'Cada semana y cada mes, Tsuki abre un camino. Quien lo recorre entero se lleva su Seron.';

  @override
  String get travesiasAllDone => 'Todas cumplidas';

  @override
  String get travesiasToWin => 'Por ganar';

  @override
  String travesiasDoneOf(int done, int total) {
    return '$done de $total cumplidas';
  }

  @override
  String get thisWeek => 'Esta semana';

  @override
  String get thisMonth => 'Este mes';

  @override
  String get pastTravesias => 'Travesías pasadas';

  @override
  String get wentOut => 'Se apagó';

  @override
  String get completedLabel => 'Cumplida';

  @override
  String get lastDay => 'Último día';

  @override
  String daysLeft(int count) {
    return 'Quedan $count días';
  }

  @override
  String travesiaNotice(String title, String amount) {
    return 'Travesía cumplida · $title · +$amount Seron';
  }

  @override
  String get madTitle => 'Madriguera';

  @override
  String get madFull =>
      'La madriguera está llena. Empieza de nuevo desde un mundo para seguir.';

  @override
  String get startHere => 'Empezar aquí';

  @override
  String get madHint =>
      'Toca un mundo para abrir sus similares. Mantén presionado para moverlo.';

  @override
  String madSearching(String title) {
    return 'Buscando $title en IGDB…';
  }

  @override
  String get madFullSunny =>
      'La madriguera está llena. Empieza de nuevo desde un título para seguir.';

  @override
  String get madHintSunny =>
      'Toca un título para abrir sus similares. Mantén presionado para moverlo.';

  @override
  String madSearchingSunny(String title) {
    return 'Buscando $title en TMDB…';
  }

  @override
  String get madOfflineBodySunny =>
      'No se pudo llegar a TMDB. Revisa tu internet e inténtalo de nuevo.';

  @override
  String get madNotConnectedBodySunny =>
      'Cuando Constelar se conecte a TMDB, aquí aparecerán las películas y series similares.';

  @override
  String get madNotFoundTitleSunny => 'No encontramos este título en TMDB';

  @override
  String get madNotFoundBodySunny =>
      'Prueba con su nombre exacto, o búscalo desde la pestaña Buscar.';

  @override
  String get madEmptyTitleSunny => 'Sin títulos similares';

  @override
  String get madEmptyBodySunny =>
      'TMDB no conoce películas o series parecidas todavía.';

  @override
  String titlesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count títulos',
      one: '1 título',
    );
    return '$_temp0';
  }

  @override
  String get madLoadingSunny => 'Buscando similares…';

  @override
  String get madDeadEndSunny => 'Sin similares';

  @override
  String get madIdleSunny => 'Toca para ver similares';

  @override
  String get yourTitle => 'Ir a tu título';

  @override
  String get seeTitle => 'Ver y añadir';

  @override
  String get madSeeAll => 'Ver toda la madriguera';

  @override
  String get madCenter => 'Centrar en el elegido';

  @override
  String get madOfflineTitle => 'Sin conexión';

  @override
  String get madOfflineBody =>
      'No se pudo llegar a IGDB. Revisa tu internet e inténtalo de nuevo.';

  @override
  String get madNotConnectedBody =>
      'Cuando Constelar se conecte a IGDB, aquí aparecerán los mundos similares.';

  @override
  String get madNotFoundTitle => 'No encontramos este mundo en IGDB';

  @override
  String get madNotFoundBody =>
      'Prueba con su nombre exacto, o búscalo desde la pestaña Buscar.';

  @override
  String get madEmptyTitle => 'Sin mundos similares';

  @override
  String get madEmptyBody => 'IGDB no conoce mundos parecidos a este todavía.';

  @override
  String gamesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mundos',
      one: '1 mundo',
    );
    return '$_temp0';
  }

  @override
  String depthLabel(int count) {
    return 'Profundidad $count';
  }

  @override
  String get madLoading => 'Buscando similares…';

  @override
  String madSimilarCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count similares',
      one: '1 similar',
    );
    return '$_temp0';
  }

  @override
  String get madDeadEnd => 'Sin similares';

  @override
  String get madError => 'No cargó · Toca para reintentar';

  @override
  String get madIdle => 'Toca para ver similares';

  @override
  String get yourWorld => 'Ir a tu mundo';

  @override
  String get seeGame => 'Ver y añadir';

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get statsSubtitle => 'Tus mundos, en números';

  @override
  String get statsStarsByMonth => 'Estrellas por mes';

  @override
  String get statsHoursByConstellation => 'Horas por constelación';

  @override
  String get statsHoursNote => 'Un mundo suma en cada uno de sus géneros.';

  @override
  String get statsHoursByGenreA11y => 'Horas por género';

  @override
  String get statsByStatus => 'Tus mundos por estado';

  @override
  String get statsByStatusA11y => 'Mundos por estado';

  @override
  String get statsPlatforms => 'Dónde los cruzas';

  @override
  String get statsPlatformsA11y => 'Mundos por plataforma';

  @override
  String get statsSeronSources => 'De dónde viene tu Seron';

  @override
  String get statsSeronSourcesA11y => 'Seron por fuente';

  @override
  String statsWorldsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mundos',
      one: 'mundo',
    );
    return '$_temp0';
  }

  @override
  String statsStarsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'estrellas',
      one: 'estrella',
    );
    return '$_temp0';
  }

  @override
  String get statsInTotal => 'en total';

  @override
  String get statsFinishRate => 'de lo que empiezas, lo terminas';

  @override
  String get statsLongest => 'El mundo más largo';

  @override
  String get statsAverageRating => 'Tu nota promedio';

  @override
  String get yourSeron => 'Tu Seron';

  @override
  String get statsNoneInYear => 'Ninguna en los últimos 12 meses';

  @override
  String statsByMonthA11y(String detail) {
    return 'Por mes, últimos 12 meses. $detail';
  }

  @override
  String get statsOthers => 'Otros';

  @override
  String get statsNoPlatform => 'Sin plataforma';

  @override
  String get seronSourceMundo => 'Mundos añadidos';

  @override
  String get seronSourceHoras => 'Horas';

  @override
  String get seronSourceEstrella => 'Estrellas';

  @override
  String get seronSourceCompleto => '100 %';

  @override
  String get seronSourceTravesia => 'Travesías';

  @override
  String get seronSourceRacha => 'Rachas';

  @override
  String get statsCardOpen => 'Tus mundos en números';

  @override
  String statsOpensWith(String amount) {
    return 'Completas con $amount Seron';
  }

  @override
  String statsCardGlimpse(String hours, int count) {
    return '$hours · terminas el $count % de lo que empiezas';
  }

  @override
  String get statsCardLocked =>
      'Horas por constelación, estrellas por mes y de dónde viene tu Seron.';

  @override
  String get avatarWearing => 'Es tu retrato';

  @override
  String get avatarUse => 'Usar su rostro como retrato';

  @override
  String get revealWear => 'Usar como retrato';

  @override
  String get avatarNoFace =>
      'Sin rostro aún: el primer Usurpador ganado le dará el suyo.';

  @override
  String avatarSkyWorlds(String month, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mundos terminados',
      one: '1 mundo terminado',
    );
    return 'Constelación de $month: $_temp0';
  }

  @override
  String avatarSkySeen(String month, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count obras vistas',
      one: '1 obra vista',
    );
    return 'Constelación de $month: $_temp0';
  }

  @override
  String rachaDaysInARow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días seguidos',
      one: '1 día seguido',
    );
    return '$_temp0';
  }

  @override
  String get rachaTodayCounts =>
      'Hoy ya cuenta. Mañana, otro paso, y no se apaga.';

  @override
  String get rachaRelight =>
      'Un avance en cualquier mundo, o algo visto bajo Sunny, la vuelve a encender.';

  @override
  String get rachaUntilMidnight =>
      'Hoy todavía no cuenta: queda hasta medianoche.';

  @override
  String get rachaLore =>
      'Cada día que un Controlador avanza en un mundo, o mira algo bajo Sunny, la luz sube sin cortarse. Tsuki y Sunny guardan la misma llama: mientras más días seguidos, más hondo arde.';

  @override
  String rachaBest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'Mejor racha: $_temp0';
  }

  @override
  String rachaDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'faltan $count días',
      one: 'falta 1 día',
    );
    return '$_temp0';
  }

  @override
  String get rachaWeek => 'Últimos 7 días';

  @override
  String get rachaMilestones => 'Hitos';

  @override
  String rachaAtRisk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'Racha de $_temp0: hoy todavía no cuenta';
  }

  @override
  String rachaMilestoneDays(int count) {
    return '$count días';
  }

  @override
  String get rachaSparksTitle => 'Hoy la encendió';

  @override
  String rachaSparkHours(String hours) {
    return '+$hours';
  }

  @override
  String get rachaSparkStar => 'Estrella';

  @override
  String get rachaSparkFull => '100 %';

  @override
  String get rachaSparkSeen => 'Vista';

  @override
  String get rachaSparkAgain => 'Otra vez';

  @override
  String get rachaSparkEpisodes => 'Episodios';

  @override
  String rachaSparksMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count más',
      one: 'y 1 más',
    );
    return '$_temp0';
  }

  @override
  String rachaDayLit(String day) {
    return '$day: con avance';
  }

  @override
  String rachaDayDark(String day) {
    return '$day: sin avance';
  }

  @override
  String get rachaKindleTitle => 'Para encenderla hoy';

  @override
  String get rachaKindleHour => '+1 h';

  @override
  String toNextLevel(String amount, int count) {
    return '$amount para Nv. $count';
  }

  @override
  String levelUp(int count) {
    return 'Subiste a Nv. $count';
  }

  @override
  String get rankUpTitle => 'NUEVO RANGO';

  @override
  String rankUpFrame(String frame) {
    return 'Tu rango abrió el marco «$frame».';
  }

  @override
  String get wearFrame => 'Ponérmelo';

  @override
  String get frameLabel => 'Marco';

  @override
  String get frameLuz => 'Luz';

  @override
  String get frameOrbita => 'Órbita';

  @override
  String get frameBrujula => 'Brújula';

  @override
  String get frameArchivo => 'Archivo';

  @override
  String get frameConstelacion => 'Constelación';

  @override
  String get frameHeraldo => 'Heraldo';

  @override
  String get frameBrasa => 'Brasa';

  @override
  String get storyComing => 'Su historia todavía se está escribiendo.';

  @override
  String get seeAll => 'Ver todo';

  @override
  String get seeMore => 'Ver más';

  @override
  String reqSolen(String amount) {
    return 'Junta $amount Solen';
  }

  @override
  String reqSeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mira $count películas o series hasta el final',
      one: 'Mira una película o serie hasta el final',
    );
    return '$_temp0';
  }

  @override
  String reqSeenGenre(int count, String genre) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mira $count películas o series de $genre',
      one: 'Mira una película o serie de $genre',
    );
    return '$_temp0';
  }

  @override
  String reqSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina $count series',
      one: 'Termina una serie',
    );
    return '$_temp0';
  }

  @override
  String reqWatched(int count) {
    return 'Suma $count horas de películas y series';
  }

  @override
  String get vitrinaIntro =>
      'Los de Tsuki se revelan con Seron; los de Sunny, con Solen. Los más raros piden algo más.';

  @override
  String revealSeeOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver los otros $count en la vitrina',
      one: 'Ver el otro en la vitrina',
    );
    return '$_temp0';
  }

  @override
  String get cronicaTitle => 'Crónica de Constelar';

  @override
  String get cronicaIntro =>
      'Los vitrales de Sora: cada nivel enciende un capítulo.';

  @override
  String cronicaProgress(int count, int total) {
    return '$count de $total capítulos encendidos';
  }

  @override
  String cronicaNext(int number, int level, String seron) {
    return 'El capítulo $number se enciende en el Nv. $level: te faltan $seron Seron';
  }

  @override
  String tomoLabel(String numeral) {
    return 'Tomo $numeral';
  }

  @override
  String chapterLabel(int count) {
    return 'Capítulo $count';
  }

  @override
  String chapterLocked(int count) {
    return 'Se enciende en Nv. $count';
  }

  @override
  String storySealed(int number, int level) {
    return 'Lo que la historia le debe se lee cuando se encienda el capítulo $number de la Crónica, en el Nv. $level.';
  }

  @override
  String storyFromCronica(int number) {
    return 'Capítulo $number de la Crónica';
  }

  @override
  String storySealedPared(int number, int level) {
    return 'Lo que vivió en Sunny se lee cuando se ilumine el capítulo $number de la pared blanca, en el Nv. $level de Sunny.';
  }

  @override
  String storyFromPared(int number) {
    return 'Capítulo $number de la pared blanca';
  }

  @override
  String get claseLabel => 'Clase';

  @override
  String get poderLabel => 'Poder';

  @override
  String get linajeLabel => 'Linaje';

  @override
  String claseOf(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'nekros': 'Primigenio',
      'valthor': 'Caballero infernal',
      'astraeus': 'Archimago',
      'thanatos': 'Segador',
      'celes': 'Hechicero',
      'aurelia': 'Paladina del alba',
      'lyra': 'Clériga astral',
      'caelum': 'Bardo',
      'malakor': 'Nigromante',
      'kargoth': 'Señor de la guerra',
      'ignis_vrak': 'Coloso',
      'lilith': 'Bruja',
      'valkan': 'Paladín caído',
      'vaelor': 'Clérigo de sangre',
      'ignis_umbra': 'Asesino doble',
      'kaelen': 'Asesino',
      'kitsune': 'Ilusionista',
      'vectron': 'Centinela',
      'midas': 'Buscador',
      'kurogane': 'Monje de puño',
      'pyros': 'Brujo',
      'gorgoroth': 'Herrero de guerra',
      'anselmo': 'Bruto',
      'ironclad': 'Guardián',
      'ragnar': 'Bárbaro',
      'akane': 'Danzarina del abanico',
      'ares_x': 'Centinela',
      'jadkar': 'Lancero',
      'kael': 'Tecnomaga',
      'kaida': 'Druida',
      'khora': 'Artificiera',
      'nerida': 'Bruja del mar',
      'ren': 'Ronin',
      'sora': 'Mística',
      'vanguard': 'Tirador',
      'vespera': 'Asesina',
      'vulkan': 'Bárbaro',
      'amaya': 'Mística guardiana',
      'tatsu': 'Artista marcial',
      'afelio': 'El que mira',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String poderName(String poder) {
    String _temp0 = intl.Intl.selectLogic(poder, {
      'cosmico': 'Cósmico',
      'infernal': 'Infernal',
      'necromancia': 'Necromancia',
      'abismo': 'Abismo',
      'sangre': 'Sangre',
      'sagrado': 'Sagrado',
      'sombra': 'Sombra',
      'tecnomancia': 'Tecnomancia',
      'naturaleza': 'Naturaleza',
      'bestial': 'Bestial',
      'ilusion': 'Ilusión',
      'forja': 'Forja',
      'memoria': 'Memoria',
      'jade': 'Jade',
      'inframundo': 'Inframundo',
      'fin': 'Fin',
      'reliquia': 'Reliquia',
      'trueque': 'Trueque',
      'calcinacion': 'Calcinación',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String linajeName(String linaje) {
    String _temp0 = intl.Intl.selectLogic(linaje, {
      'humano': 'Humano',
      'astral': 'Astral',
      'cornudo': 'Cornudo',
      'escamado': 'Escamado',
      'driade': 'Dríade',
      'bestial': 'Bestial',
      'forjado': 'Forjado',
      'draconido': 'Dracónido',
      'cristalino': 'Cristalino',
      'infernal': 'Infernal',
      'alado': 'Alado',
      'noMuerto': 'No muerto',
      'sombrio': 'Sombrío',
      'dual': 'Dual',
      'sangriento': 'Sangriento',
      'oni': 'Medio oni',
      'chispa': 'Chispa',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get cronicaGoOn => 'Seguir leyendo';

  @override
  String get cronicaGoesOn => 'Su historia sigue aquí';

  @override
  String get nextChapter => 'Siguiente capítulo';

  @override
  String get previousChapter => 'Anterior';

  @override
  String get levelGiftStar => 'Tu anillo ganó una estrella';

  @override
  String get levelGiftChapter => 'Se encendió un capítulo de la Crónica';

  @override
  String get paredTitle => 'La pared blanca';

  @override
  String get paredIntro =>
      'La Crónica de Sunny, contada por quienes se sentaron a mirar. Cada nivel de Sunny ilumina un poco más.';

  @override
  String paredProgress(int count, int total) {
    return '$count de $total capítulos iluminados';
  }

  @override
  String paredNext(int number, int level, String solen) {
    return 'El capítulo $number se ilumina en el Nv. $level de Sunny: te faltan $solen Solen';
  }

  @override
  String paredLocked(int count) {
    return 'Se ilumina en el Nv. $count de Sunny';
  }

  @override
  String get paredSit => 'Sentarse a mirar';

  @override
  String get paredGoOn => 'Seguir mirando';

  @override
  String get paredAgain => 'Volver a mirar';

  @override
  String get paredLightDown => 'Bajar la luz';

  @override
  String get paredLightUp => 'Subir la luz';

  @override
  String get paredToCronica =>
      'La otra mitad se cuenta en los vitrales de Tsuki';

  @override
  String get paredReadLast => 'Leer «La piedra del medio»';

  @override
  String get cronicaToPared =>
      'La otra mitad se cuenta en la pared blanca de Sunny';

  @override
  String get chapterUnread => 'Sin leer';

  @override
  String get levelGiftPared => 'Se iluminó un capítulo en la pared blanca';

  @override
  String get lazosTitle => 'Lazos';

  @override
  String get lazosIntro =>
      'Historias entre dos Usurpadores, fuera de la Crónica. Se abren al tener a los dos.';

  @override
  String lazosProgress(int count, int total) {
    return '$count de $total lazos abiertos';
  }

  @override
  String lazoBetween(String a, String b) {
    return '$a y $b';
  }

  @override
  String lazoLockedRarity(String rarity) {
    return 'Se abre al ganar a un Usurpador $rarity';
  }

  @override
  String get lazoLockedBoth => 'Se abre al tener a los dos Usurpadores';

  @override
  String get lazoAmor => 'Amor';

  @override
  String get lazoFamilia => 'Familia';

  @override
  String get lazoRivalidad => 'Rivalidad';

  @override
  String get lazoMaestro => 'Maestro y discípulo';

  @override
  String get lazoDeuda => 'Deuda';

  @override
  String get lazoPacto => 'Pacto';

  @override
  String get lazosMap => 'Mapa de lazos';

  @override
  String get lazosMapTab => 'Mapa';

  @override
  String get lazosMapIntro =>
      'Quién es quién para los demás. Toca a uno para ver lo que lo une al resto. Una línea se enciende al tener a los dos.';

  @override
  String get lazosSeeOne => 'Ver su historia';

  @override
  String get lazoLockedTitle => 'Sin abrir';

  @override
  String get duelosTitle => 'Duelos';

  @override
  String get duelosIntro =>
      'Dos frente a frente: por qué pelean y cómo terminó. En un duelo nadie muere.';

  @override
  String get dueloNoWinner => 'Sin ganador';

  @override
  String get hermandadesTitle => 'Hermandades';

  @override
  String get hermandadesIntro =>
      'Grupos con una historia propia. Se abre al tenerlos a todos.';

  @override
  String get lazosMapSunny => 'Los de Sunny';

  @override
  String get lazosMapTsuki => 'Los de Tsuki';

  @override
  String get casaTsuki => 'Pertenece a Tsuki';

  @override
  String get casaSunny => 'Pertenece a Sunny';

  @override
  String duelosProgress(int count, int total) {
    return '$count de $total duelos reunidos';
  }

  @override
  String hermandadesProgress(int count, int total) {
    return '$count de $total hermandades completas';
  }

  @override
  String dueloWinner(String name) {
    return 'Ganó $name';
  }

  @override
  String hermandadMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan $count Usurpadores',
      one: 'Falta 1 Usurpador',
    );
    return '$_temp0';
  }

  @override
  String loreSealed(int number, int level) {
    return 'Se lee cuando se encienda el capítulo $number de la Crónica, en el Nv. $level.';
  }

  @override
  String get transcendTitle => 'Trascendencia';

  @override
  String get transcendCardLocked =>
      'Nv. 1000 en Tsuki y en Sunny · el plano etéreo.';

  @override
  String get transcendCardOpen =>
      'Llegaste al nivel máximo en los dos mundos. Puedes trascender.';

  @override
  String get transcendIntro =>
      'Casi nadie llega. Para trascender, un Controlador tiene que llevar Tsuki y Sunny al Nv. 1000: cientos de mundos cruzados y miles de mundos mirados. Quien lo logra sube al plano etéreo y se vuelve Usurpador, y elige de dónde tomará su poder. Este es un regalo para quienes se comprometen de verdad: a quien lo solicite se le creará un Usurpador propio, con su forma, su clase, su poder y su linaje.';

  @override
  String transcendLocked(int tsuki, int sunny) {
    return 'Tsuki va en el Nv. $tsuki y Sunny en el Nv. $sunny. Los dos tienen que llegar al 1000.';
  }

  @override
  String get transcendRequest => 'Solicitar mi transformación';

  @override
  String get transcendCopied =>
      'Solicitud copiada. Envíala para que creemos tu Usurpador.';

  @override
  String transcendSendTo(String contact) {
    return 'Envíala a $contact';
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
    return 'Solicitud de trascendencia · Tsuki Nv. $level · $seron Seron · $stars estrellas · Sunny Nv. $sunnyLevel · $solen Solen · Poder: $source · $date';
  }

  @override
  String get transcendReadChapter => 'Leer «Trascender»';

  @override
  String get historyTitle => 'Historial';

  @override
  String historyAdded(String status) {
    return 'Entró a tu biblioteca · $status';
  }

  @override
  String get historyArrived => 'Entró a tu biblioteca';

  @override
  String historyStatus(String status) {
    return 'Pasó a $status';
  }

  @override
  String get timelineSpanUnderDay => 'Menos de un día';

  @override
  String timelineSpanDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semanas',
      one: '1 semana',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mes',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count años',
      one: '1 año',
    );
    return '$_temp0';
  }

  @override
  String get timelineToday => 'Hoy';

  @override
  String get timelineUnknown => 'Antes del historial';

  @override
  String timelineSemantics(String spans) {
    return 'Línea de tiempo: $spans';
  }

  @override
  String get historyReview => 'Escribiste una reseña';

  @override
  String historyShowAll(int count) {
    return 'Ver todo ($count)';
  }

  @override
  String get historyShowLess => 'Ver menos';

  @override
  String get reviewsTitle => 'Reseñas';

  @override
  String get reviewsEmpty =>
      'Todavía no escribiste ninguna reseña de este mundo.';

  @override
  String get writeReview => 'Escribir reseña';

  @override
  String get editReview => 'Editar reseña';

  @override
  String get reviewHint => '¿Qué te pareció? (opcional)';

  @override
  String reviewWhile(String date, String status) {
    return '$date · $status';
  }

  @override
  String get reviewDelete => 'Borrar reseña';

  @override
  String get reviewDeleted => 'Reseña borrada';

  @override
  String releaseUpcoming(String date) {
    return 'Sale el $date';
  }

  @override
  String get releasesTitle => 'Lanzamiento';

  @override
  String get releasesBody => 'Cuándo salió en cada plataforma.';

  @override
  String get releaseUnknown => 'Sin fecha';

  @override
  String get accountTitle => 'Cuenta';

  @override
  String get accountPitch =>
      'Guarda tu biblioteca en la nube y recupérala en cualquier teléfono.';

  @override
  String get signInGoogle => 'Ingresar con Google';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get syncing => 'Guardando en la nube…';

  @override
  String get synced => 'Todo guardado en la nube';

  @override
  String get syncFailed => 'No se pudo sincronizar. Toca para reintentar.';

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get signInFailed => 'No se pudo ingresar con Google';

  @override
  String get moreOptions => 'Más opciones';

  @override
  String retireFrom(String status) {
    return 'Quitar de $status';
  }

  @override
  String get addToBoveda => 'Añadir a una bóveda';

  @override
  String get addToBovedaHint => 'Una habitación donde el tiempo se detiene';

  @override
  String get bovedasTitle => 'Bóvedas';

  @override
  String get bovedasIntro =>
      'Una bóveda es una habitación donde el tiempo se detiene. Guarda en ellas los mundos que quieres volver a contemplar.';

  @override
  String get bovedasEmpty => 'Todavía no tienes bóvedas.';

  @override
  String get bovedaNew => 'Nueva bóveda';

  @override
  String get bovedaNameHint => 'Nombre de la bóveda';

  @override
  String get bovedaCreate => 'Crear';

  @override
  String get bovedaEmpty =>
      'Esta bóveda está vacía. Toca «Añadir» y elige qué mundos guarda.';

  @override
  String bovedaWorlds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mundos',
      one: '1 mundo',
      zero: 'Vacía',
    );
    return '$_temp0';
  }

  @override
  String bovedaTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count títulos',
      one: '1 título',
      zero: 'Vacía',
    );
    return '$_temp0';
  }

  @override
  String get bovedasIntroSunny =>
      'Una bóveda es una habitación donde el tiempo se detiene. Guarda en ellas las películas y series que quieres volver a contemplar.';

  @override
  String get bovedaEmptySunny =>
      'Esta bóveda está vacía. Toca «Añadir» y elige qué películas y series guarda.';

  @override
  String get bovedaPickEmpty =>
      'Tu biblioteca todavía está vacía. Lo que añadas a ella podrás guardarlo aquí.';

  @override
  String get bovedaPickNone => 'No hay nada con ese nombre en tu biblioteca.';

  @override
  String get bovedaWords => 'Nombre y descripción';

  @override
  String get bovedaNoteHint => 'De qué se trata (opcional)';

  @override
  String get bovedaNoteAdd => 'Añadir descripción';

  @override
  String get bovedaCoverChoose => 'Elegir portada';

  @override
  String get bovedaCoverFirst => 'Siempre la primera';

  @override
  String get bovedaOrder => 'Ordenar';

  @override
  String get bovedaOrderHint =>
      'Arrastra desde la manija. Lo nuevo que guardes entra arriba.';

  @override
  String get skySeeInLibrary => 'Ver en Biblioteca';

  @override
  String get bovedaDeleteBodySunny => 'Lo que guarda sigue en tu biblioteca.';

  @override
  String get bovedaDelete => 'Borrar bóveda';

  @override
  String bovedaDeleteTitle(String name) {
    return '¿Borrar $name?';
  }

  @override
  String get bovedaDeleteBody => 'Los mundos siguen en tu biblioteca.';

  @override
  String bovedaDeleted(String name) {
    return 'Se borró «$name»';
  }

  @override
  String get bovedasOpen => 'Tus bóvedas';

  @override
  String get bovedasPublicTitle => 'Bóvedas públicas';

  @override
  String get bovedasPublicIntro =>
      'Las bóvedas que otros Controladores dejaron abiertas. Entra y mira lo que guardan.';

  @override
  String get bovedasPublicEmpty => 'Todavía no hay bóvedas públicas.';

  @override
  String get bovedasPublicError =>
      'No se pudieron cargar. Toca para reintentar.';

  @override
  String get bovedasExplore => 'Explorar bóvedas públicas';

  @override
  String get bovedasExploreHint => 'Lo que otros Controladores guardan';

  @override
  String get bovedaPublic => 'Pública';

  @override
  String get bovedaPrivate => 'Privada';

  @override
  String get bovedaMakePrivate => 'Hacer privada';

  @override
  String get bovedaMakePublic => 'Hacer pública';

  @override
  String get bovedaPublicHint => 'Cualquiera puede verla';

  @override
  String get bovedaPrivateHint => 'Solo tú la ves';

  @override
  String get bovedasPublicNote =>
      'Una bóveda nueva es privada: solo tú la ves. Puedes hacerla pública desde su menú ⋯.';

  @override
  String get bovedaNeedsAccount =>
      'Para que otros vean tus bóvedas públicas, entra con Google en Perfil → Ajustes → Cuenta.';

  @override
  String bovedaBy(String name) {
    return 'de $name';
  }

  @override
  String get someController => 'Un Controlador';

  @override
  String get ambienteTsuki => 'Tsuki';

  @override
  String get ambienteSunny => 'Sunny';

  @override
  String get ambienteTsukiHint => 'videojuegos';

  @override
  String get ambienteSunnyHint => 'películas y series';

  @override
  String get ambienteNews => 'hay novedades ahí';

  @override
  String get sunnyTitle => 'Sunny';

  @override
  String get sunnyEpithet => 'La estrella primigenia';

  @override
  String get sunnyWakingBody =>
      'Aquí vivirán las películas y series: se buscan, se marcan como vistas y encienden el sol.';

  @override
  String get signingIn => 'Abriendo Google…';

  @override
  String get celestialCredits =>
      'La luna: NASA Scientific Visualization Studio. El sol: cortesía de NASA/SDO y el equipo científico de AIA.';

  @override
  String get manchaHere => 'Aquí vive';

  @override
  String get manchaName => 'La Mancha';

  @override
  String get manchaLoreLight =>
      'En la cara de Sunny hay un lugar donde la luz no vuelve: la Mancha. Todo lo que arde en Sunny pasa cerca tarde o temprano, y lo que cae ahí se apaga. Pero nada desaparece: se transforma. La luz que muere en la Mancha baja hasta su fondo y se vuelve brasa.';

  @override
  String get manchaLoreDweller =>
      'Ahí vive Afelio. Nadie lo ha visto entero, solo su respiración: una brasa roja que se enciende y se apaga en lo más hondo. Celes es 月蝕, el eclipse de la luna; Afelio es 日蝕, el del sol. Dicen que el día en que Tsuki tape a Sunny, los dos van a abrir los ojos a la vez.';

  @override
  String get manchaWake => 'Qué pide para despertar';

  @override
  String get manchaVisit => 'Ir con Afelio';

  @override
  String get manchaSemantics => 'La Mancha, la zona muerta de Sunny';

  @override
  String cicloLabel(String numeral) {
    return 'Ciclo $numeral';
  }

  @override
  String get cicloFotosfera => 'Fotosfera';

  @override
  String get cicloCromosfera => 'Cromosfera';

  @override
  String get cicloCorona => 'Corona';

  @override
  String get cicloFotosferaBody =>
      'El sol que ven los ojos de Asobi: granulación que hierve y, en su cara, La Mancha.';

  @override
  String get cicloCromosferaBody =>
      'Su piel de plasma, vista por la NASA a 304 Å: roja, viva, inquieta.';

  @override
  String get cicloCoronaBody =>
      'Su corona, vista por la NASA a 171 Å: bucles de plasma dorado atados a su campo magnético.';

  @override
  String cicloOpensAt(int level) {
    return 'Se abre en el nivel $level';
  }

  @override
  String cicloLevel(int level) {
    return 'Nv. $level';
  }

  @override
  String cicloNext(String numeral, int level, String seron) {
    return 'Ciclo $numeral en Nv. $level de Sunny · faltan $seron Solen';
  }

  @override
  String get cicloSection => 'Sol de Sunny';

  @override
  String get cicloNewTitle => 'Sunny entró en un nuevo ciclo';

  @override
  String get cicloNewSee => 'Verlo';

  @override
  String get cicloNewLater => 'Después';

  @override
  String get cicloPeek =>
      'Un adelanto: así arde este ciclo. Llega al cielo al subir de nivel.';

  @override
  String get movieName => 'Película o serie';

  @override
  String movieNoMatch(String query) {
    return 'Nada se llama «$query»';
  }

  @override
  String get movieTrending => 'Esta semana';

  @override
  String get movieSearchUnreachable => 'No pudimos llegar a Sunny';

  @override
  String get movieSearchNotConnectedBody =>
      'Mientras tanto, puedes agregar tus películas y series a mano.';

  @override
  String get movieShelfSeeAll => 'Ver todo';

  @override
  String get movieViewShelves => 'Ver por estados';

  @override
  String get movieViewGrid => 'Ver todo junto';

  @override
  String get movieShelfPorVer => 'Por ver';

  @override
  String get movieShelfViendo => 'Viendo';

  @override
  String get movieShelfVistas => 'Vistas';

  @override
  String get movieShelfAbandonadas => 'Abandonadas';

  @override
  String get movieStatusPorVer => 'Por ver';

  @override
  String get movieStatusVista => 'Vista';

  @override
  String get movieStatusAbandonada => 'Abandonada';

  @override
  String get movieMarkSeen => 'La vi';

  @override
  String get movieOpen => 'Ver ficha';

  @override
  String get movieInLibrary => 'En tu cine';

  @override
  String movieDirectedBy(String names) {
    return 'Dirigida por $names';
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
      other: '$count temp.',
      one: '1 temp.',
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
  String get movieImdbOpen => 'Ver en IMDb';

  @override
  String movieImdbVotes(String votes) {
    return '$votes votos';
  }

  @override
  String get movieRecommended => 'Si te gustó, mira';

  @override
  String get movieSagaHere => 'Esta película';

  @override
  String movieSagaPhase(int number) {
    return 'Fase $number';
  }

  @override
  String movieSagaSeen(int seen, int total) {
    return '$seen de $total vistas';
  }

  @override
  String get movieCast => 'Reparto';

  @override
  String get movieViewings => 'Visionados';

  @override
  String get movieSeenAgain => 'La vi otra vez';

  @override
  String movieViewingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La viste $count veces',
      one: 'La viste una vez',
      zero: 'Aún sin ver',
    );
    return '$_temp0';
  }

  @override
  String get homeLayoutTitle => 'Inicio a tu gusto';

  @override
  String get homeLayoutHint =>
      'Arrastra para ordenar y apaga lo que no quieras ver. Tsuki y Sunny tienen cada uno el suyo.';

  @override
  String get homeLayoutBody => 'Qué tarjetas aparecen y en qué orden';

  @override
  String get homeLayoutReset => 'Restablecer';

  @override
  String get homeCardWorlds => 'Tus mundos de un vistazo';

  @override
  String get homeCardCine => 'Tu cine de un vistazo';

  @override
  String get homeCardLiked => 'Parecidos a tu favorito';

  @override
  String get homeCardGlanceBody => 'Números y la semana';

  @override
  String get homeCardYearBody => 'Aparece en diciembre y enero';

  @override
  String get homeCardWeekBody => 'Aparece los domingos';

  @override
  String get homeCardMemoryBody => 'Aparece si esta fecha tiene recuerdos';

  @override
  String get capsuleTitle => 'Cápsula del tiempo';

  @override
  String get capsuleInvite =>
      'Escribe qué esperas. Se abre cuando llegues al final.';

  @override
  String get capsuleSealed => 'Cápsula sellada';

  @override
  String capsuleSealedBody(String date) {
    return 'Del $date. Se abre cuando llegues al final.';
  }

  @override
  String get capsuleOpened => 'Lo que esperabas';

  @override
  String capsuleWritten(String date) {
    return 'Lo escribiste el $date';
  }

  @override
  String get capsuleHint => '¿Qué esperas? ¿Por qué quieres empezar?';

  @override
  String get capsuleSeal => 'Sellar';

  @override
  String get capsuleDelete => 'Borrar cápsula';

  @override
  String get capsuleDeleted => 'Cápsula borrada';

  @override
  String capsuleOpenedNotice(String title) {
    return 'Se abrió tu cápsula de $title';
  }

  @override
  String get capsuleRead => 'Leer';

  @override
  String get caminoTitle => 'Tu camino';

  @override
  String get caminoInvite =>
      'Marca dónde vas: cada parada enciende una estrella';

  @override
  String caminoOf(int n, int total) {
    return '$n de $total';
  }

  @override
  String caminoStops(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n paradas',
      one: '1 parada',
    );
    return '$_temp0';
  }

  @override
  String caminoStop(int n) {
    return 'Parada $n';
  }

  @override
  String get caminoHere => 'Vas en';

  @override
  String get caminoHereNow => 'Vas aquí';

  @override
  String caminoAt(String stop) {
    return 'Vas en $stop';
  }

  @override
  String get caminoWhole => 'Camino completo';

  @override
  String get caminoNext => 'Llegué a la siguiente';

  @override
  String get caminoEnd => 'Lo terminé';

  @override
  String get caminoEndBody => 'Se enciende la constelación completa';

  @override
  String get caminoWhere => '¿Por dónde vas?';

  @override
  String get caminoArrived => '¿Dónde llegaste?';

  @override
  String get caminoHowFar => '¿Hasta dónde llegaste?';

  @override
  String caminoStay(String stop) {
    return 'Sigo en $stop';
  }

  @override
  String get caminoStayBody => 'Donde estabas';

  @override
  String get caminoNextStop => 'Llegué a la siguiente parada';

  @override
  String get caminoNextBody => 'Enciende otra estrella';

  @override
  String get caminoFurther => 'Más adelante';

  @override
  String get caminoFurtherBody => 'Elegir en el camino';

  @override
  String get caminoNameHint => 'Capítulo, misión o lugar';

  @override
  String get caminoNoteHint => '¿Qué estabas por hacer? (opcional)';

  @override
  String get caminoNumber => 'Es la número';

  @override
  String get caminoTotal => 'Paradas en total';

  @override
  String get caminoUnknown => 'No sé';

  @override
  String caminoReached(String stop) {
    return 'Llegaste a $stop';
  }

  @override
  String get caminoRemove => 'Quitar parada';

  @override
  String get caminoRemoved => 'Parada quitada';

  @override
  String get caminoClear => 'Borrar el camino';

  @override
  String get caminoCleared => 'Camino borrado';

  @override
  String get caminoTap => 'Tócala cuando llegues';

  @override
  String caminoMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n paradas más',
      one: '1 parada más',
    );
    return '$_temp0';
  }

  @override
  String get caminoLast => 'El final';

  @override
  String get caminoDone => 'recorrido';

  @override
  String get caminoPlayed => 'jugadas';

  @override
  String get caminoPace => 'a tu ritmo';

  @override
  String get memoryTitle => 'Un día como hoy';

  @override
  String memoryYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'Hace $years años',
      one: 'Hace un año',
    );
    return '$_temp0';
  }

  @override
  String memoryFinished(String title) {
    return 'Terminaste $title';
  }

  @override
  String memorySeen(String title) {
    return 'Viste $title';
  }

  @override
  String get homeCardMetasBody => 'Cómo van las de este año';

  @override
  String get homeCardTravesiasBody => 'Cuentan aunque no se vean';

  @override
  String get homeCardSleepingBody => 'El pendiente que más ha esperado';

  @override
  String get homeCardLikedBody => 'Mundos que aún no tienes';

  @override
  String get searchOutside => 'Buscar en todo el catálogo';

  @override
  String get nothingHere => 'Nada por aquí';

  @override
  String get bovedasPublicFirst =>
      'Abre la primera: en el menú ⋯ de una de tus bóvedas.';

  @override
  String get travesiasEmpty => 'Los caminos se abren cuando guardas algo.';

  @override
  String statsUnlockTitle(String amount) {
    return 'Se abren con $amount Seron';
  }

  @override
  String statsUnlockLeft(String amount, String hours) {
    return 'Te faltan $amount Seron: unas $hours de juego';
  }

  @override
  String get moodAsk => '¿De qué ánimo estás?';

  @override
  String get moodShort => 'Algo corto';

  @override
  String get moodLight => 'Algo liviano';

  @override
  String get moodTears => 'Para llorar';

  @override
  String get moodTense => 'Con tensión';

  @override
  String get moodFriends => 'Con amigos';

  @override
  String get moodElsewhere => 'Otro mundo';

  @override
  String get metasTitle => 'Metas';

  @override
  String metasOf(String year) {
    return 'Metas de $year';
  }

  @override
  String get metasIntro =>
      'Lo que quieres lograr en el año. El avance se cuenta solo, con lo que vas marcando.';

  @override
  String get metaMundos => 'Mundos terminados';

  @override
  String get metaHoras => 'Horas de juego';

  @override
  String get metaPeliculas => 'Películas vistas';

  @override
  String get metaSeries => 'Series terminadas';

  @override
  String get metaHorasSunny => 'Horas de cine y series';

  @override
  String get metaNone => 'Sin meta';

  @override
  String get metaSet => 'Poner meta';

  @override
  String get metaRemove => 'Quitar meta';

  @override
  String get metaLess => 'Menos';

  @override
  String get metaMore => 'Más';

  @override
  String metaProgress(String value, String target) {
    return '$value de $target';
  }

  @override
  String get metaDone => 'Meta cumplida';

  @override
  String metaDoneNotice(String goal, String target) {
    return 'Meta cumplida · $goal: $target';
  }

  @override
  String get metaStarts => 'Empieza el 1 de enero';

  @override
  String get metaEnded => 'Hasta ahí llegaste';

  @override
  String get metaOnPace => 'Vas al día';

  @override
  String metaPaceBoth(String pace, String rate) {
    return '$pace · $rate';
  }

  @override
  String metaToGetThere(String rate) {
    return 'Para llegar: $rate';
  }

  @override
  String metaPerDay(String count) {
    return '$count al día';
  }

  @override
  String metaPerWeek(String count) {
    return '$count por semana';
  }

  @override
  String metaPerMonth(String count) {
    return '$count al mes';
  }

  @override
  String metaLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'faltan $count',
      one: 'falta 1',
    );
    return '$_temp0';
  }

  @override
  String metaHoursLeft(String count) {
    return 'faltan $count';
  }

  @override
  String metaEveryMonths(String count, int months) {
    return '$count cada $months meses';
  }

  @override
  String metaThatYear(String year, String count) {
    return 'En $year: $count';
  }

  @override
  String metasAsk(String year) {
    return '¿Qué quieres lograr en $year?';
  }

  @override
  String get metasAskBody =>
      'Ponte una meta de mundos u horas y mira cómo avanza.';

  @override
  String get metasAskBodySunny =>
      'Ponte una meta de películas, series u horas y mira cómo avanza.';

  @override
  String metasEmpty(String year) {
    return 'Ponte una meta para $year';
  }

  @override
  String get movieRemoveViewing => 'Quitar este visionado';

  @override
  String get movieViewingRemoved => 'Visionado quitado';

  @override
  String get movieWantAgain => 'Quiero volver a verla';

  @override
  String get movieAgain => 'Volver a ver';

  @override
  String get movieViewingNoteAdd => 'Añadir comentario';

  @override
  String get movieViewingNoteHint => '¿Cómo fue esta vez?';

  @override
  String get tonightAgain => 'Quieres volver a verla';

  @override
  String get movieYourRating => 'Tu nota';

  @override
  String get movieReview => 'Tu reseña';

  @override
  String get movieWriteReview => 'Escribir reseña';

  @override
  String get movieReviewHint => '¿Qué te dejó?';

  @override
  String get movieSave => 'Guardar';

  @override
  String movieDeleted(String title) {
    return '«$title» salió de tu cine';
  }

  @override
  String get movieUndo => 'Deshacer';

  @override
  String get movieLibraryEmpty => 'Tu cine está vacío';

  @override
  String get movieLibraryEmptyBody =>
      'Busca una película o una serie y márcala como vista, viendo o por ver.';

  @override
  String get movieGoSearch => 'Buscar películas y series';

  @override
  String get movieFilterAll => 'Todas';

  @override
  String get movieSortRecent => 'Recientes';

  @override
  String get movieSortTitle => 'Título';

  @override
  String get movieSortYear => 'Año';

  @override
  String get movieSortRating => 'Mejor valoradas';

  @override
  String get movieStatSeen => 'Vistas';

  @override
  String get movieStatToSee => 'Por ver';

  @override
  String get movieStatHours => 'Horas';

  @override
  String get movieSearchLibrary => 'Buscar en tu cine';

  @override
  String get movieNoneShown => 'Nada con estos filtros';

  @override
  String get movieGone => 'Ya no está en tu cine';

  @override
  String get posterPeek => 'Ver una escena';

  @override
  String get posterUnpeek => 'Volver a la portada';

  @override
  String movieTopGenre(String genre) {
    return 'Lo tuyo: $genre';
  }

  @override
  String get movieCredits =>
      'Datos de películas y series: TMDB. Este producto usa la API de TMDB, pero TMDB no lo respalda ni lo certifica (This product uses the TMDB API but is not endorsed or certified by TMDB). Notas: IMDb (información cortesía de IMDb, con permiso). Dónde verla: JustWatch.';

  @override
  String get movieGenreAccion => 'Acción';

  @override
  String get movieGenreAventura => 'Aventura';

  @override
  String get movieGenreAnimacion => 'Animación';

  @override
  String get movieGenreComedia => 'Comedia';

  @override
  String get movieGenreCrimen => 'Crimen';

  @override
  String get movieGenreDocumental => 'Documental';

  @override
  String get movieGenreDrama => 'Drama';

  @override
  String get movieGenreFamilia => 'Familia';

  @override
  String get movieGenreFantasia => 'Fantasía';

  @override
  String get movieGenreHistoria => 'Historia';

  @override
  String get movieGenreTerror => 'Terror';

  @override
  String get movieGenreMusica => 'Música';

  @override
  String get movieGenreMisterio => 'Misterio';

  @override
  String get movieGenreRomance => 'Romance';

  @override
  String get movieGenreCienciaFiccion => 'Ciencia ficción';

  @override
  String get movieGenreSuspenso => 'Suspenso';

  @override
  String get movieGenreBelica => 'Bélica';

  @override
  String get movieGenreWestern => 'Western';

  @override
  String get movieGenreTelefilme => 'Telefilme';

  @override
  String get movieWhereToWatch => 'Dónde verla';

  @override
  String get movieWatchStream => 'Suscripción';

  @override
  String get movieWatchFree => 'Gratis';

  @override
  String get movieWatchRent => 'Arriendo';

  @override
  String get movieWatchBuy => 'Compra';

  @override
  String get movieWatchCredit => 'Dónde verla: JustWatch.';

  @override
  String get movieWatchOpen => 'Ver opciones';

  @override
  String homeTonightFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sunny elige entre tus $count por ver',
      one: 'Te espera una por ver',
    );
    return '$_temp0';
  }

  @override
  String get movieTonight => '¿Qué veo hoy?';

  @override
  String get movieTonightPick => 'Sunny eligió esta';

  @override
  String get movieTonightGo => 'Vamos';

  @override
  String get movieTonightAnother => 'Otra';

  @override
  String ledgerSolenObra(String title) {
    return '$title entró a Sunny';
  }

  @override
  String ledgerSolenVista(String title) {
    return 'Viste $title';
  }

  @override
  String ledgerSolenRevista(String title) {
    return 'Volviste a ver $title';
  }

  @override
  String ledgerSolenResena(String title) {
    return 'Reseñaste $title';
  }

  @override
  String ledgerSolenEpisodios(String title) {
    return 'Episodios de $title';
  }

  @override
  String get solenSourceObra => 'Biblioteca';

  @override
  String get solenSourceVista => 'Vistas';

  @override
  String get solenSourceRevista => 'Volver a ver';

  @override
  String get solenSourceResena => 'Reseñas';

  @override
  String get solenSourceEpisodios => 'Episodios';

  @override
  String get movieStatusViendo => 'Viendo';

  @override
  String get movieStatusTerminada => 'Terminada';

  @override
  String get movieKindAll => 'Todo';

  @override
  String get movieKindMovies => 'Películas';

  @override
  String get movieKindSeries => 'Series';

  @override
  String get movieSeriesBadge => 'Serie';

  @override
  String get movieMovieBadge => 'Película';

  @override
  String movieSeasons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temporadas',
      one: '1 temporada',
    );
    return '$_temp0';
  }

  @override
  String movieEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios',
      one: '1 episodio',
    );
    return '$_temp0';
  }

  @override
  String movieEpisodesSeen(int seen, int total) {
    return '$seen de $total episodios';
  }

  @override
  String movieEpisodesSeenOpen(int seen) {
    String _temp0 = intl.Intl.pluralLogic(
      seen,
      locale: localeName,
      other: '$seen episodios vistos',
      one: '1 episodio visto',
      zero: 'Ningún episodio visto',
    );
    return '$_temp0';
  }

  @override
  String get movieEpisodeNext => '+1 episodio';

  @override
  String get movieEpisodeBack => 'Quitar un episodio';

  @override
  String get movieEpisodesTitle => 'Episodios';

  @override
  String get movieEpisodesSet => '¿Cuántos episodios llevas?';

  @override
  String movieCreatedBy(String names) {
    return 'Creada por $names';
  }

  @override
  String get solenName => 'Solen';

  @override
  String solenLevelLine(int level, String solen) {
    return 'Nv. $level · $solen Solen';
  }

  @override
  String solenToNext(String count, int level) {
    return '$count Solen para el Nv. $level';
  }

  @override
  String solenLevelUp(int level) {
    return 'Sunny subió al Nv. $level';
  }

  @override
  String get transcendChoose => '¿De dónde tomarás tu poder?';

  @override
  String get transcendChooseTsuki => 'Robar en Tsuki';

  @override
  String get transcendChooseTsukiBody =>
      'Bajar a la luna a quitar el Seron que guarda, como los Usurpadores de siempre.';

  @override
  String get transcendChooseSunny => 'Orbitar a Sunny';

  @override
  String get transcendChooseSunnyBody =>
      'Sunny no se deja robar: su fuego no quema, desintegra. Solo puedes orbitar su poder desde un tumulto, uno de los globos de tierra que flotan cerca de él.';

  @override
  String get transcendMaxReached =>
      'Llegaste al nivel máximo en Tsuki y en Sunny';

  @override
  String get cineStatsTitle => 'Tu cine en números';

  @override
  String get cineStatsOpen => 'Ver estadísticas';

  @override
  String cineStatsMovies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'películas vistas',
      one: 'película vista',
    );
    return '$_temp0';
  }

  @override
  String cineStatsSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'series terminadas',
      one: 'serie terminada',
    );
    return '$_temp0';
  }

  @override
  String cineStatsEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'episodios vistos',
      one: 'episodio visto',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsHours => 'frente a la pantalla';

  @override
  String cineStatsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días enteros de cine',
      one: 'un día entero de cine',
    );
    return '$_temp0';
  }

  @override
  String cineStatsAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vistas repetidas',
      one: 'vista repetida',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsByMonth => 'Lo que viste, mes a mes';

  @override
  String cineStatsViewings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vistas',
      one: '1 vista',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsGenres => 'Horas por género';

  @override
  String get cineStatsGenresNote => 'Una obra suma en cada uno de sus géneros.';

  @override
  String get cineStatsDirectors => 'Quienes más te han contado historias';

  @override
  String get cineStatsDirectorsA11y => 'Obras vistas por director';

  @override
  String get cineStatsDecades => 'Por década';

  @override
  String get cineStatsDecadesA11y => 'Obras vistas por década';

  @override
  String cineStatsDecade(String decade) {
    return 'Años $decade';
  }

  @override
  String get cineStatsByStatus => 'Tu cine por estado';

  @override
  String get cineStatsByStatusA11y => 'Obras por estado';

  @override
  String get cineStatsSolen => 'De dónde viene tu Solen';

  @override
  String get cineStatsSolenA11y => 'Solen por fuente';

  @override
  String get cineStatsFavorite => 'Tu favorita';

  @override
  String get cineStatsLongest => 'La más larga que viste';

  @override
  String get cineStatsEmpty => 'Todavía no hay nada que contar';

  @override
  String get cineStatsEmptyBody =>
      'Marca una película como vista, o un episodio de una serie, y aquí aparecerán tus números.';

  @override
  String movieEpisodeRuntime(int minutes) {
    return '$minutes min por episodio';
  }

  @override
  String get lightLedger => 'De dónde viene tu luz';

  @override
  String get accountDelete => 'Borrar cuenta';

  @override
  String get accountDeleteTitle => '¿Borrar tu cuenta?';

  @override
  String get accountDeleteBody =>
      'Se borra para siempre tu copia en la nube (mundos, películas y series, Seron, Solen, Usurpadores, Bóvedas, Travesías y reseñas) y la cuenta misma. Google te pedirá elegir tu cuenta otra vez para confirmar. No se puede deshacer.';

  @override
  String get accountDeleteClearPhone =>
      'Borrar también lo guardado en este teléfono';

  @override
  String get accountDeleteClearPhoneOn =>
      'La app queda vacía, como recién instalada.';

  @override
  String get accountDeleteClearPhoneOff =>
      'Lo de este teléfono se queda y puedes seguir usando la app sin cuenta.';

  @override
  String get accountDeleteConfirm => 'Borrar para siempre';

  @override
  String get accountDeleting => 'Borrando tu cuenta…';

  @override
  String get accountDeleted => 'Tu cuenta se borró';

  @override
  String get accountDeleteFailed =>
      'No pudimos borrar la cuenta. Revisa tu conexión e intenta de nuevo.';

  @override
  String get accountDeleteMismatch =>
      'Elige la misma cuenta de Google con la que entraste. No se borró nada.';

  @override
  String get navHoldToSwitch =>
      'Mantén presionado para cambiar entre Tsuki y Sunny';

  @override
  String get navProfileNew => 'Hay algo nuevo';

  @override
  String get navLibraryNew => 'Salió algo que esperabas';

  @override
  String get estrenosTitle => 'Recién salido';

  @override
  String get calendarTitle => 'Próximos estrenos';

  @override
  String get calendarToday => 'Hoy';

  @override
  String get calendarTomorrow => 'Mañana';

  @override
  String calendarInDays(int n) {
    return 'En $n días';
  }

  @override
  String get calendarWeek => 'En los próximos 7 días';

  @override
  String calendarSometime(int year) {
    return 'Durante $year';
  }

  @override
  String releaseQuarter(String quarter, int year) {
    String _temp0 = intl.Intl.selectLogic(quarter, {
      'q1': 'Primer',
      'q2': 'Segundo',
      'q3': 'Tercer',
      'other': 'Cuarto',
    });
    return '$_temp0 trimestre de $year';
  }

  @override
  String get calendarGame => 'Mundo';

  @override
  String get calendarFilm => 'Película';

  @override
  String get calendarEpisode => 'Episodio nuevo';

  @override
  String get calendarEmpty => 'Nada con fecha por ahora';

  @override
  String get calendarEmptyBody =>
      'Tus mundos pendientes, tus películas por ver y las series que sigues aparecen aquí cuando tienen fecha.';

  @override
  String get shortcutContinue => 'Seguir recorriendo';

  @override
  String shortcutContinueWith(String title) {
    return 'Seguir con $title';
  }

  @override
  String estrenoGameOut(String date) {
    return 'Ya salió · $date';
  }

  @override
  String estrenoEpisode(int season, int episode, String date) {
    return 'Episodio nuevo · T$season E$episode · $date';
  }

  @override
  String estrenoEpisodeDate(String date) {
    return 'Episodio nuevo · $date';
  }

  @override
  String estrenoComing(String date) {
    return 'Sale el $date';
  }

  @override
  String estrenoNextEpisode(String date) {
    return 'Próximo episodio: $date';
  }

  @override
  String get avisosTitle => 'Avisos en el teléfono';

  @override
  String get avisosBody =>
      'Estrenos, episodios nuevos, tu racha por apagarse y Travesías por cerrar.';

  @override
  String get avisosDenied =>
      'Activa las notificaciones de Constelar en los ajustes del teléfono';

  @override
  String get avisosSection => 'Avisos';

  @override
  String get avisoRachaChannel => 'Racha';

  @override
  String get avisoRachaChannelBody => 'Cuando la racha está por apagarse';

  @override
  String avisoRachaTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'La racha de $_temp0 se apaga esta noche';
  }

  @override
  String get avisoRachaBody =>
      'Un avance en un mundo, o algo visto bajo Sunny, la mantiene viva hasta medianoche.';

  @override
  String avisoRachaBestTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'Tu mejor racha, $_temp0, se apaga esta noche';
  }

  @override
  String avisoRachaMilestoneTitle(int milestone) {
    return 'A un día de llegar a $milestone días de racha';
  }

  @override
  String avisoRachaLastTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'Última hora para salvar tu racha de $_temp0';
  }

  @override
  String avisoRachaBodyBoth(String world, String series) {
    return 'Una hora en $world o un episodio de $series la mantiene viva hasta medianoche.';
  }

  @override
  String avisoRachaBodyWorld(String world) {
    return 'Una hora en $world la mantiene viva hasta medianoche.';
  }

  @override
  String avisoRachaBodySeries(String series) {
    return 'Un episodio de $series la mantiene viva hasta medianoche.';
  }

  @override
  String get avisoRachaActionHour => 'Sumar una hora';

  @override
  String get avisoRachaActionEpisode => 'Un episodio más';

  @override
  String get avisoTravesiaChannelBody =>
      'Cuando una está por terminar y te falta poco';

  @override
  String avisoTravesiaTitle(String travesia) {
    return '$travesia termina hoy';
  }

  @override
  String avisoTravesiaBody(int progress, int target, String goal) {
    return 'Vas $progress de $target: $goal';
  }

  @override
  String get avisoChannel => 'Estrenos';

  @override
  String get avisoChannelBody =>
      'Mundos que esperas y episodios nuevos de tus series';

  @override
  String avisoGameTitle(String title) {
    return '$title ya salió';
  }

  @override
  String get avisoGameBody => 'El mundo que esperabas ya está disponible.';

  @override
  String avisoEpisodeTitle(String title) {
    return 'Episodio nuevo de $title';
  }

  @override
  String get avisoEpisodeBody =>
      'Ya puedes verlo. Márcalo en Constelar cuando lo termines.';

  @override
  String get movieHoldToAdd => 'Mantén presionado para elegir dónde guardarla';

  @override
  String get movieSearchLoading => 'Buscando…';

  @override
  String movieKeptAs(String title, String status) {
    return '«$title» quedó en $status';
  }

  @override
  String get movieKindPeople => 'Personas';

  @override
  String get moviePersonHint => 'Actor, actriz o director';

  @override
  String get movieExploreClear => 'Quitar género';

  @override
  String get moviePeoplePopular => 'Personas populares';

  @override
  String get movieLoadMoreFailed => 'No se pudo cargar más';

  @override
  String get movieEndOfList => 'Eso es todo';

  @override
  String get movieLoadingMore => 'Cargando más';

  @override
  String movieHiddenOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que ya tienes están ocultas',
      one: '1 que ya tienes está oculta',
    );
    return '$_temp0';
  }

  @override
  String movieStreamsOn(String services) {
    return 'En $services';
  }

  @override
  String personNoMatch(String query) {
    return 'Nadie llamado «$query»';
  }

  @override
  String get personWorks => 'Sus títulos';

  @override
  String personWorksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count títulos',
      one: '1 título',
    );
    return '$_temp0';
  }

  @override
  String get personGone => 'No encontramos a esta persona';

  @override
  String get pageGone => 'Esto ya no está en Constelar';

  @override
  String get personNoWorks => 'Aún no hay títulos suyos en TMDB';

  @override
  String get personDeptActing => 'Actuación';

  @override
  String get personDeptDirecting => 'Dirección';

  @override
  String get personDeptWriting => 'Guion';

  @override
  String get personDeptProduction => 'Producción';

  @override
  String get personDeptSound => 'Música y sonido';

  @override
  String get personDeptCamera => 'Fotografía';

  @override
  String get personDeptEditing => 'Montaje';

  @override
  String get personDeptOther => 'Equipo';

  @override
  String get personOpenHint => 'Ver sus películas y series';

  @override
  String get searchSettingsTitle => 'Buscar';

  @override
  String get searchHideOwned => 'Ocultar lo que ya tengo';

  @override
  String get searchHideOwnedBody =>
      'Buscar no muestra lo que ya está en tu biblioteca.';

  @override
  String get searchLogos => 'Dónde verla en los pósters';

  @override
  String get searchLogosBody =>
      'Los logos oficiales de cada plataforma en tu país, al día.';

  @override
  String get personRoleCreator => 'Creación';

  @override
  String get personRoleSelf => 'Aparece';

  @override
  String get searchConsoles => 'Consolas bajo las portadas';

  @override
  String get searchConsolesBody =>
      'En Tsuki, dónde vive cada mundo: PlayStation, Xbox, Switch, PC.';

  @override
  String platformMore(int count) {
    return '+$count';
  }

  @override
  String platformsA11y(String platforms) {
    return 'En $platforms';
  }

  @override
  String myPlatform(String name) {
    return 'Tu plataforma: $name';
  }

  @override
  String get ownedOn => 'Comprado';

  @override
  String get filterOwned => 'Comprados';

  @override
  String get bovedaKeep => 'Guardar en bóveda';

  @override
  String inBovedas(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En $count bóvedas',
      one: 'En 1 bóveda',
    );
    return '$_temp0';
  }

  @override
  String get ownedLore => 'Ya es tuyo, en físico o digital';

  @override
  String get mediaTitle => 'Tráilers e imágenes';

  @override
  String get mediaTrailer => 'Tráiler';

  @override
  String mediaImage(int n, int total) {
    return 'Imagen $n de $total';
  }

  @override
  String get summaryTitle => 'Resumen';

  @override
  String get readMore => 'Leer más';

  @override
  String get readLess => 'Leer menos';

  @override
  String get summaryTranslated => 'Traducido automáticamente del inglés';

  @override
  String get summaryOnlyEnglish => 'Por ahora solo está en inglés';

  @override
  String get storyTitle => 'Historia';

  @override
  String developers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Desarrolladoras',
      one: 'Desarrolladora',
    );
    return '$_temp0';
  }

  @override
  String publishers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Distribuidoras',
      one: 'Distribuidora',
    );
    return '$_temp0';
  }

  @override
  String get durationTitle => 'Duración estimada';

  @override
  String get durationMain => 'Historia principal';

  @override
  String get durationExtras => 'Principal y secundarias';

  @override
  String get durationComplete => '100 % completado';

  @override
  String durationYours(String yours, String main) {
    return 'Llevas $yours de unas $main de historia principal';
  }

  @override
  String durationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Según $count personas',
      one: 'Según 1 persona',
    );
    return '$_temp0';
  }

  @override
  String get onlineOnlyTitle => 'Solo en línea';

  @override
  String get onlineOnlyBody =>
      'No tiene una historia que terminar: se recorre con otros, sin final.';

  @override
  String get modeSingle => 'En solitario';

  @override
  String get modeMulti => 'En compañía';

  @override
  String get modeCoop => 'Cooperativo';

  @override
  String get modeSplit => 'Pantalla dividida';

  @override
  String get modeMmo => 'MMO';

  @override
  String get modeRoyale => 'Battle royale';

  @override
  String starsA11y(String stars) {
    return '$stars de 5 lunas';
  }

  @override
  String get reviewAdd => 'Añadir reseña';

  @override
  String get reviewOptional => 'Opcional: lunas y, si quieres, unas palabras';

  @override
  String get reviewStarsOnly =>
      'Solo con lunas queda tu nota; si escribes algo, queda como reseña. Se guarda al cerrar.';

  @override
  String reviewOnlyRating(String stars) {
    return 'Le pusiste $stars de 5 lunas';
  }

  @override
  String get extrasTitle => 'DLC y complementos';

  @override
  String get extraDlc => 'DLC';

  @override
  String get extraExpansion => 'Expansión';

  @override
  String get extraStandalone => 'Expansión independiente';

  @override
  String get extraRemake => 'Remake';

  @override
  String get extraRemaster => 'Remasterización';

  @override
  String get similarExplore => 'Explorar';

  @override
  String get filterPlatform => 'Plataforma';

  @override
  String get filterKind => 'Tipo';

  @override
  String get filterGenre => 'Género';

  @override
  String get filterEra => 'Época';

  @override
  String get filterTimeLeft => 'Lo que te queda';

  @override
  String get filterLength => 'Duración';

  @override
  String filterUpTo(String time) {
    return 'Hasta $time';
  }

  @override
  String foundWorlds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mundos',
      one: '1 mundo',
      zero: 'Ningún mundo',
    );
    return '$_temp0';
  }

  @override
  String foundTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count títulos',
      one: '1 título',
      zero: 'Ningún título',
    );
    return '$_temp0';
  }

  @override
  String get filterSort => 'Orden';

  @override
  String get filterHideOwned => 'Ocultar los míos';

  @override
  String get filtersClear => 'Limpiar filtros';

  @override
  String get eraUpcoming => 'Próximos lanzamientos';

  @override
  String get era2020s => 'Años 2020';

  @override
  String get era2010s => 'Años 2010';

  @override
  String get era2000s => 'Años 2000';

  @override
  String get era1990s => 'Años 90';

  @override
  String get eraClassic => 'Clásicos (antes de 1990)';

  @override
  String get sortRelevance => 'Relevancia';

  @override
  String get sortPopular => 'Más populares';

  @override
  String get sortNewest => 'Más nuevos';

  @override
  String get searchExploring => 'Explorando';

  @override
  String searchHiddenOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ocultos porque ya los tienes',
      one: '1 oculto porque ya lo tienes',
    );
    return '$_temp0';
  }

  @override
  String get searchNothingFiltered => 'Nada con estos filtros';

  @override
  String get welcomeTitle => 'Un universo espera';

  @override
  String get welcomeBody => 'La luna y el sol, bajo un mismo cielo.';

  @override
  String get welcomeSkip => 'Seguir sin cuenta';

  @override
  String get loginArriving => 'Trayendo el cielo…';

  @override
  String loginHello(String name) {
    return 'Hola, $name';
  }

  @override
  String get loginReady => 'El cielo ya llegó.';

  @override
  String get loginStillArriving =>
      'El cielo sigue llegando: va a ir apareciendo.';

  @override
  String get loginNoCloud =>
      'La cuenta entró, pero la nube no respondió. Se puede reintentar en Perfil → Ajustes → Cuenta.';

  @override
  String get movieSortPopular => 'Más populares';

  @override
  String get movieSortNewest => 'Más recientes';

  @override
  String get movieEraUpcoming => 'Próximos estrenos';

  @override
  String get filterRating => 'Nota';

  @override
  String ratingAtLeast(int n) {
    return '$n o más';
  }

  @override
  String get filterStreaming => 'Dónde verla';

  @override
  String get streamersFailed => 'No pudimos traer las plataformas de tu país';

  @override
  String get movieStoring => 'Almacenando Solen';

  @override
  String get seasonsTitle => 'Temporadas';

  @override
  String seasonShort(int n) {
    return 'T$n';
  }

  @override
  String episodeFallback(int n) {
    return 'Episodio $n';
  }

  @override
  String get episodeMarkUpTo => 'Marcar visto hasta aquí';

  @override
  String get episodeUnmark => 'Desmarcar desde aquí';

  @override
  String get seasonsFailed =>
      'No se pudieron traer los episodios. Toca para reintentar.';

  @override
  String episodeShort(int n) {
    return 'E$n';
  }

  @override
  String get filtersTitle => 'Filtros';

  @override
  String get filtersShow => 'Ver resultados';

  @override
  String filtersShowExact(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ver $nString resultados',
      one: 'Ver 1 resultado',
      zero: 'Sin resultados',
    );
    return '$_temp0';
  }

  @override
  String filtersShowAbout(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return 'Ver unos $nString resultados';
  }

  @override
  String get searchSeveral => 'Varias';

  @override
  String filtersOn(int n) {
    return 'Filtros, $n activos';
  }

  @override
  String filterRemove(String name) {
    return 'Quitar $name';
  }

  @override
  String get movieFiltersHint => 'Género, época, nota, dónde verla';

  @override
  String get gameFiltersHint => 'Plataforma, género, época, orden';

  @override
  String get hidingOwned => 'Sin los míos';

  @override
  String get trailerOpenYoutube => 'Abrir en YouTube';

  @override
  String get trailerLoading => 'Cargando el tráiler';

  @override
  String get searchHistoryTitle => 'Historial';

  @override
  String get searchHistoryOpened => 'Lo que abriste';

  @override
  String get searchHistoryQueries => 'Búsquedas';

  @override
  String get searchHistoryClear => 'Borrar historial';

  @override
  String get searchHistoryEmpty => 'Aquí aparecerá lo que abras y busques.';

  @override
  String get searchOwn => 'En tu biblioteca';

  @override
  String searchInWorld(String world) {
    return 'Buscarlo en $world';
  }

  @override
  String get searchAsPerson => 'Buscar entre personas';

  @override
  String get searchAsTitle => 'Buscar entre películas y series';

  @override
  String get searchInAll => 'Buscar en todo';

  @override
  String get addOneHour => 'Sumar 1 hora';

  @override
  String get takeOneHour => 'Quitar la hora que sumaste';

  @override
  String get notesSaved => 'Guardado';

  @override
  String get progressCardHint => 'Toca para cambiar horas y avance';

  @override
  String shelfWaitingSince(String title, String when) {
    return '«$title» espera desde $when';
  }

  @override
  String get tonightNight => 'Para esta noche';

  @override
  String get tonightAfternoon => 'Para esta tarde';

  @override
  String get tonightMorning => 'Para hoy';

  @override
  String tonightNextEpisode(int n) {
    return 'Sigue con el cap. $n';
  }

  @override
  String tonightFits(String time) {
    return 'Cabe esta noche · $time';
  }

  @override
  String tonightGenre(String genre) {
    return 'De lo tuyo: $genre';
  }

  @override
  String tonightWaiting(String when) {
    return 'Espera desde $when';
  }

  @override
  String tonightStart(String time) {
    return 'Para empezar · $time';
  }

  @override
  String tonightProgress(int percent) {
    return 'Vas en $percent %';
  }

  @override
  String tonightHours(String hours) {
    return 'Llevas $hours';
  }

  @override
  String get tonightStarted => 'Ya empezaste';

  @override
  String get tonightOwned => 'Ya lo tienes';

  @override
  String get statusArcMore => 'Más';

  @override
  String get statusArcHint => 'Desliza a un estado y suelta';

  @override
  String movieEpisodesShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caps.',
      one: '1 cap.',
    );
    return '$_temp0';
  }

  @override
  String movieEpisodesOf(int seen, int total) {
    return 'Cap. $seen de $total';
  }

  @override
  String get libraryLayoutSection => 'Vista';

  @override
  String get libraryLayoutCovers => 'Carátulas';

  @override
  String get libraryLayoutList => 'Lista';

  @override
  String get libraryLayoutSpines => 'Lomos';

  @override
  String get libraryGroupByStatus => 'Agrupar por estado';

  @override
  String personInLibrary(String titles) {
    return 'En tu biblioteca: $titles';
  }

  @override
  String get sunSky => 'El cielo de Sunny';

  @override
  String sunEmbers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brasas',
      one: '1 brasa',
    );
    return '$_temp0';
  }

  @override
  String sunOrbits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count órbitas',
      one: '1 órbita',
    );
    return '$_temp0';
  }

  @override
  String sunOrbitOf(String genre) {
    return 'ÓRBITA DE $genre';
  }

  @override
  String get sunWandering => 'BRASA ERRANTE';

  @override
  String get sunNoGenre => 'Sin género';

  @override
  String get sunDark =>
      'El sol aún no tiene brasas. Cada película o serie que veas encenderá una a su alrededor.';

  @override
  String get sunTapHint => 'Toca una brasa para ver su título';

  @override
  String get sunSeeAll => 'Ver todo el cielo';

  @override
  String get sunKeySeen => 'Vista';

  @override
  String get sunKeyLoved => 'Favorita';

  @override
  String get sunKeyAsh => 'Abandonada';

  @override
  String get sunAshLine =>
      'La dejaste a medias: aquí queda su ceniza, por si vuelves.';

  @override
  String sunSeenOn(String date) {
    return 'Vista el $date';
  }

  @override
  String sunCardBody(String embers, String orbits) {
    return '$embers en $orbits';
  }

  @override
  String get priorityAction => 'Ordenar';

  @override
  String get priorityTitle => 'Ordena por prioridad';

  @override
  String get priorityHint =>
      'Arrastra desde la manija: arriba lo que más te importa.';

  @override
  String get priorityHandle => 'Arrastrar para ordenar';

  @override
  String shelfMovedTo(String title, String shelf) {
    return '«$title» pasó a $shelf';
  }

  @override
  String get filterOwnedOnly => 'Solo los que tengo';

  @override
  String get motionSection => 'Movimiento';

  @override
  String get animationsTitle => 'Animaciones';

  @override
  String get animationsBody =>
      'El cielo que se abre, el eclipse y las portadas que vuelan. Apágalas si prefieres todo quieto.';

  @override
  String get skyMoodTitle => 'Cielo';

  @override
  String get skyMoodFull => 'Completo';

  @override
  String get skyMoodCalm => 'Tranquilo';

  @override
  String get skyMoodStill => 'Quieto';

  @override
  String get skyMoodFullBody =>
      'Todo encendido. Se calma solo cuando el teléfono ahorra batería.';

  @override
  String get skyMoodCalmBody =>
      'Más discreto y sin estrellas fugaces: gasta menos batería.';

  @override
  String get skyMoodStillBody =>
      'Las estrellas, la luna y el sol no se mueven. El resto de la app sí.';

  @override
  String get bridgeInSunny => 'En Sunny';

  @override
  String get bridgeFromTsuki => 'Viene de Tsuki';

  @override
  String get bridgeWorldFinished =>
      'Terminaste este mundo. Su historia sigue en Sunny.';

  @override
  String get bridgeMovieSeen =>
      'Ya la viste. El mundo donde nació te espera en Tsuki.';

  @override
  String searchCorrected(String title) {
    return 'Resultados para «$title»';
  }

  @override
  String get searchCorrectedUse => 'Toca para buscarlo así';

  @override
  String get yearTitle => 'Tu año en Constelar';

  @override
  String yearCardOpen(int year) {
    return 'Recorre tu $year';
  }

  @override
  String yearSoFar(int year) {
    return '$year, hasta hoy';
  }

  @override
  String get yearSwipe => 'Desliza para recorrerlo';

  @override
  String yearTsukiStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mundos se volvieron estrella',
      one: 'mundo se volvió estrella',
    );
    return '$_temp0';
  }

  @override
  String get yearTsukiHours => 'horas cruzando mundos';

  @override
  String yearGenre(String genre) {
    return 'Tu constelación: $genre';
  }

  @override
  String yearPlatform(String platform) {
    return 'Casi siempre en $platform';
  }

  @override
  String get yearBestWorld => 'Tu mundo del año';

  @override
  String yearSunnySeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'películas vistas',
      one: 'película vista',
    );
    return '$_temp0';
  }

  @override
  String yearSeriesFinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count series terminadas',
      one: 'y 1 serie terminada',
    );
    return '$_temp0';
  }

  @override
  String yearSeriesOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'series terminadas',
      one: 'serie terminada',
    );
    return '$_temp0';
  }

  @override
  String get yearScreenTime => 'horas frente a la pantalla';

  @override
  String yearScreenDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Más de $count días enteros, sin parar.',
      one: 'Más de un día entero, sin parar.',
    );
    return '$_temp0';
  }

  @override
  String yearPeakMonth(String month) {
    return 'Tu mes: $month';
  }

  @override
  String yearDirector(String name, int count) {
    return 'Volviste $count veces a $name';
  }

  @override
  String get yearBestWork => 'Lo mejor que viste';

  @override
  String get yearStreak => 'días seguidos: tu racha más larga del año';

  @override
  String yearActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días con luz en el año',
      one: '1 día con luz en el año',
    );
    return '$_temp0';
  }

  @override
  String get yearGathered => 'Lo que juntaste';

  @override
  String yearSkyTitle(int year) {
    return 'Tu cielo $year';
  }

  @override
  String get yearSkyLegend =>
      'Cada luz es un mundo terminado o algo que viste, en su día del año.';

  @override
  String get yearStarsLabel => 'estrellas';

  @override
  String get yearSeenLabel => 'vistas';

  @override
  String get yearDaysLabel => 'días con luz';

  @override
  String get yearShare => 'Compartir';

  @override
  String yearShareText(int year) {
    return 'Mi $year en Constelar';
  }

  @override
  String get yearShareFailed => 'No se pudo compartir la imagen';

  @override
  String get shareSky => 'Compartir mi cielo';

  @override
  String get shareSkyText => 'Mi cielo en Constelar';

  @override
  String get yearCardSky => 'Mi cielo';

  @override
  String get yearCardSummary => 'Mi resumen';

  @override
  String get yearCardWorld => 'Mundo del año';

  @override
  String get yearCardMovie => 'Película del año';

  @override
  String get yearCardSeries => 'Serie del año';

  @override
  String get yearCardPlayed => 'horas jugadas';

  @override
  String get yearCardWatched => 'horas vistas';

  @override
  String get yearCardStreak => 'días de racha';

  @override
  String get shareCard => 'Compartir una tarjeta';

  @override
  String get shareWithReview => 'Con mi reseña';

  @override
  String shareCardText(String title) {
    return '$title en Constelar';
  }

  @override
  String get yearEmpty =>
      'Tu año recién empieza a brillar. Vuelve cuando haya más luz.';

  @override
  String get steamTitle => 'Desde Steam';

  @override
  String get steamBody => 'Tus juegos, con sus horas.';

  @override
  String get steamHint => 'Tu perfil: enlace, nombre o número';

  @override
  String get steamPublic =>
      'Los detalles de tus juegos deben ser públicos: en Steam, Editar perfil, Privacidad.';

  @override
  String get steamFind => 'Buscar mis juegos';

  @override
  String get steamReading => 'Mirando tu biblioteca de Steam';

  @override
  String get steamSaving => 'Trayendo tus juegos';

  @override
  String get steamMissing =>
      'No hay un perfil así en Steam. Prueba con el enlace completo de tu perfil.';

  @override
  String get steamPrivate =>
      'Ese perfil no muestra sus juegos. En Steam, Editar perfil, Privacidad, pon «Detalles de los juegos» en público y vuelve a intentarlo.';

  @override
  String get steamOffline =>
      'No pudimos preguntarle a Steam. Intenta de nuevo en un momento.';

  @override
  String steamFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count juegos en Steam',
      one: '1 juego en Steam',
      zero: 'Sin juegos en Steam',
    );
    return '$_temp0';
  }

  @override
  String steamFresh(int fresh, int played) {
    String _temp0 = intl.Intl.pluralLogic(
      fresh,
      locale: localeName,
      other: '$fresh nuevos',
      one: '1 nuevo',
      zero: 'Ninguno nuevo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      played,
      locale: localeName,
      other: '$played jugados',
      one: '1 jugado',
      zero: 'ninguno jugado',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String steamBetter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que ya tienes se completan',
      one: '1 que ya tienes se completa',
    );
    return '$_temp0';
  }

  @override
  String get steamNothingNew => 'Ya está todo en tu biblioteca';

  @override
  String get steamStatusNote =>
      'Los que jugaste este último mes llegan En curso; el resto, Pendiente con sus horas. Steam no dice cuáles terminaste: eso lo marcas tú.';

  @override
  String steamBringPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Traer los $count que jugué',
      one: 'Traer el que jugué',
    );
    return '$_temp0';
  }

  @override
  String steamBringAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Traer los $count nuevos',
      one: 'Traer el nuevo',
    );
    return '$_temp0';
  }

  @override
  String get steamUpdate => 'Actualizar mis horas';

  @override
  String get steamOther => 'Otro perfil';

  @override
  String steamDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Llegaron $count juegos',
      one: 'Llegó 1 juego',
      zero: 'No llegó nada nuevo',
    );
    return '$_temp0';
  }

  @override
  String get steamMissingHint => 'Puedes buscarlos a mano en Tsuki.';

  @override
  String get steamAgain => 'Volver a mirar Steam';

  @override
  String get importSection => 'Traer tu historial';

  @override
  String get importTitle => 'Desde Letterboxd o IMDb';

  @override
  String get importBody =>
      'Lo que has visto, con sus fechas, notas y reseñas, y tu lista de pendientes.';

  @override
  String get importHowLetterboxd =>
      'En su web: Ajustes, Datos, Exportar. Elige aquí el ZIP que te llega.';

  @override
  String get importHowImdb =>
      'En su web: tus calificaciones o tu lista de seguimiento, y Exportar. Elige aquí el CSV; si tienes los dos, primero uno y después el otro.';

  @override
  String get importChoose => 'Elegir archivo';

  @override
  String get importRunning => 'Trayendo tu historial';

  @override
  String importProgress(int looked, int total, int added) {
    return '$looked de $total · nuevos: $added';
  }

  @override
  String get importKeepUsing => 'Puedes seguir usando la app mientras llegan.';

  @override
  String get importStop => 'Detener';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Llegaron $count títulos',
      one: 'Llegó 1 título',
      zero: 'No llegó nada nuevo',
    );
    return '$_temp0';
  }

  @override
  String importUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que ya tenías quedaron más completos',
      one: '1 que ya tenías quedó más completo',
    );
    return '$_temp0';
  }

  @override
  String importMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no se encontraron',
      one: '1 no se encontró',
    );
    return '$_temp0';
  }

  @override
  String get importMissingHint => 'Puedes buscarlos a mano en Sunny.';

  @override
  String get importAgain => 'Importar otro archivo';

  @override
  String get importEmpty =>
      'Ahí no hay películas ni series. Elige la exportación de Letterboxd (el ZIP o uno de sus CSV) o un CSV de IMDb.';

  @override
  String get importOffline =>
      'Se perdió la conexión. Lo que alcanzó a llegar quedó guardado: vuelve a intentarlo y seguirá desde ahí.';

  @override
  String get importRetry => 'Reintentar';

  @override
  String get seasonMarkWhole => 'Marcar temporada';

  @override
  String get seasonSeenWhole => 'Temporada vista';

  @override
  String get seriesKeptWatching => 'Guardada en Viendo';

  @override
  String get widgetLit => 'Hoy ya cuenta';

  @override
  String get widgetAtRisk => 'Enciéndela hoy';

  @override
  String get widgetOut => 'Empieza hoy';

  @override
  String widgetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'días de racha',
      one: 'día de racha',
    );
    return '$_temp0';
  }

  @override
  String get widgetNothing =>
      'Nada en curso. Lo que estés viendo o cruzando aparece aquí.';

  @override
  String get moonNew => 'Luna nueva';

  @override
  String get moonWaxingCrescent => 'Luna creciente';

  @override
  String get moonFirstQuarter => 'Cuarto creciente';

  @override
  String get moonWaxingGibbous => 'Gibosa creciente';

  @override
  String get moonFull => 'Luna llena';

  @override
  String get moonWaningGibbous => 'Gibosa menguante';

  @override
  String get moonLastQuarter => 'Cuarto menguante';

  @override
  String get moonWaningCrescent => 'Luna menguante';

  @override
  String get spoilerTap => 'Toca para ver';

  @override
  String get spoilerNotSeen => 'Aún no lo ves';

  @override
  String get spoilerEnding => 'Puede contar el final';

  @override
  String get spoilersSection => 'Spoilers';

  @override
  String get spoilersTitle => 'Proteger de spoilers';

  @override
  String get spoilersBody =>
      'Tapa los episodios que vienen después del que te toca. Un toque los muestra.';

  @override
  String get myStreamersTitle => 'Mis plataformas';

  @override
  String get myStreamersPick => 'Elige tus plataformas';

  @override
  String get myStreamersBody =>
      'Marca las que tienes: cada título te dirá si lo puedes ver en ellas, y Buscar puede mirar solo ahí.';

  @override
  String watchOnMine(String names) {
    return 'Lo tienes en $names';
  }

  @override
  String get watchNotMine => 'No está en tus plataformas';

  @override
  String streamersMore(String name, int count) {
    return '$name +$count';
  }

  @override
  String get searchOffline => 'Sin conexión';

  @override
  String get searchOfflineBody =>
      'Conéctate a internet y vuelve a intentarlo. Al volver a la app lo intentamos solos.';

  @override
  String get searchSlow => 'La búsqueda tardó demasiado';

  @override
  String get searchSlowBody =>
      'A veces despierta lenta tras un rato quieta. Intenta de nuevo.';

  @override
  String get searchServerBody =>
      'El problema es de nuestro lado. Intenta de nuevo en un rato.';

  @override
  String get searchWaking => 'Un momento, a veces tarda unos segundos…';

  @override
  String sunsA11y(String stars) {
    return '$stars de 5 soles';
  }

  @override
  String llegadaTitle(String service) {
    return 'Llegó a $service';
  }

  @override
  String llegadaBody(String title) {
    return '$title, que tenías por ver, ya está ahí.';
  }

  @override
  String llegadasManyTitle(int count) {
    return '$count de tus títulos por ver llegaron a tus plataformas';
  }

  @override
  String get llegadasManyBody => 'Toca para verlos en tu cine.';

  @override
  String get llegadaChannel => 'Llegadas a tus plataformas';

  @override
  String get llegadaChannelBody =>
      'Cuando algo que tienes por ver llega a uno de tus servicios.';

  @override
  String get respaldoSection => 'Respaldo';

  @override
  String get respaldoTitle => 'Tu biblioteca en un archivo';

  @override
  String get respaldoBody =>
      'Guarda todo (mundos, cine, Seron, Usurpadores, Bóvedas, Travesías) donde quieras y tráelo de vuelta en este u otro teléfono, con o sin cuenta.';

  @override
  String get respaldoSave => 'Guardar respaldo';

  @override
  String get respaldoBring => 'Recuperar';

  @override
  String get respaldoBringTitle => '¿Recuperar este respaldo?';

  @override
  String get respaldoBringBody =>
      'Se suma a lo que ya tienes: de cada cosa queda la versión más reciente. No se borra nada.';

  @override
  String get respaldoBrought => 'Respaldo recuperado';

  @override
  String respaldoBroughtDetail(int worlds, int titles) {
    return '$worlds mundos y $titles títulos en el archivo';
  }

  @override
  String get respaldoNotOne => 'Ese archivo no es un respaldo de Constelar';

  @override
  String get respaldoSaveFailed => 'No se pudo guardar el respaldo';

  @override
  String get respaldoBringFailed => 'No se pudo recuperar el respaldo';

  @override
  String get movieNameMovie => 'Nombre de la película';

  @override
  String get movieNameSeries => 'Nombre de la serie';

  @override
  String cineWeekSolen(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString Solen';
  }

  @override
  String get cineWeekQuiet => 'Ve algo y se enciende el día';

  @override
  String get tsukiEpithet => 'La luna de los mundos';

  @override
  String homeWeekSeron(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString Seron';
  }

  @override
  String get tsukiWeekQuiet => 'Avanza en un mundo y se enciende el día';

  @override
  String get navExplore => 'Explorar';

  @override
  String get exploreMoviesNow => 'Películas del momento';

  @override
  String get exploreSeriesNow => 'Series del momento';

  @override
  String get exploreUpcomingMovies => 'Próximos estrenos';

  @override
  String exploreOn(String name) {
    return 'En $name';
  }

  @override
  String get exploreDecadeBest => 'Lo mejor de esta década';

  @override
  String get exploreClassics => 'Clásicos';

  @override
  String get exploreCartoons => 'Animadas: Disney, Pixar y más';

  @override
  String get exploreCartoonsBest => 'Las mejores animadas de siempre';

  @override
  String get movieFilterCartoons => 'Disney, Pixar y más';

  @override
  String exploreTopWeek(int count) {
    return 'Top $count de la semana';
  }

  @override
  String exploreTopYear(int count) {
    return 'Top $count de este año';
  }

  @override
  String exploreRank(int n) {
    return 'Número $n';
  }

  @override
  String get exploreBecauseShort => 'Porque te gustó';

  @override
  String get exploreRenewFailed =>
      'No pude traer cosas nuevas. Revisa tu conexión.';

  @override
  String get surpriseTitle => 'Sorpréndeme';

  @override
  String get surpriseTitles => 'Una película o serie elegida para ti';

  @override
  String get surpriseWorlds => 'Un mundo elegido para ti';

  @override
  String get surpriseLuck => 'De lo mejor valorado';

  @override
  String get surpriseAgain => 'Otra';

  @override
  String get surpriseAgainWorld => 'Otro';

  @override
  String get surpriseNothing => 'Esta vez no encontré nada que no tengas.';

  @override
  String get surpriseFailed =>
      'La estrella se perdió en el camino. Revisa tu conexión.';

  @override
  String exploreTonightMovies(String time) {
    return 'Películas de hasta $time';
  }

  @override
  String exploreTonightSeries(int minutes) {
    return 'Con capítulos de $minutes minutos o menos';
  }

  @override
  String exploreTonightWorlds(int hours) {
    return 'Se terminan en $hours horas o menos';
  }

  @override
  String get exploreOnMine => 'en tus plataformas';

  @override
  String get filterShort => 'Para una noche';

  @override
  String get exploreCartoonsKind => 'Animadas';

  @override
  String get exploreCartoonSeries => 'Series animadas';

  @override
  String get exploreCartoonSeriesBest => 'Las mejores series animadas';

  @override
  String get exploreTensBest => 'Lo mejor de los 2010';

  @override
  String exploreTopOn(int count, String name) {
    return 'Top $count en $name';
  }

  @override
  String get surpriseMovie => 'Una película elegida para ti';

  @override
  String get surpriseSeries => 'Una serie elegida para ti';

  @override
  String get surpriseCartoon => 'Algo animado elegido para ti';

  @override
  String surpriseWorldOn(String name) {
    return 'Un mundo de $name elegido para ti';
  }

  @override
  String get asideAction => 'No me interesa';

  @override
  String get asideDone => 'No te lo mostraré más';

  @override
  String get asideTitle => 'Lo que no te interesa';

  @override
  String get asideBody =>
      'No aparece en Explorar ni en Sorpréndeme. Tócalo para que vuelva a aparecer.';

  @override
  String asideBring(String title) {
    return 'Volver a mostrar $title';
  }

  @override
  String get asideNone => 'No hay nada aquí. Todo puede volver a aparecer.';

  @override
  String get exploreUpcomingWorlds => 'Próximos lanzamientos';

  @override
  String episodesEarlier(int count) {
    return 'Ver $count anteriores';
  }

  @override
  String episodesMore(int count) {
    return 'Ver $count más';
  }

  @override
  String get weekTitle => 'Tu semana';

  @override
  String weekSpan(String from, String to) {
    return 'Del $from al $to';
  }

  @override
  String weekDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'terminados',
      one: 'terminado',
    );
    return '$_temp0';
  }

  @override
  String weekSeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vistas',
      one: 'vista',
    );
    return '$_temp0';
  }

  @override
  String get weekHours => 'horas';

  @override
  String get weekHighlight => 'La luz de la semana';

  @override
  String weekMore(String hours) {
    return '$hours más que la semana pasada';
  }

  @override
  String weekLess(String hours) {
    return '$hours menos que la semana pasada';
  }

  @override
  String get weekSame => 'Igual que la semana pasada';

  @override
  String weekDaysLit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de 7 días con luz',
      one: '1 de 7 días con luz',
    );
    return '$_temp0';
  }

  @override
  String get weekWorlds => 'Mundos que cruzaste';

  @override
  String get weekStars => 'Mundos terminados';

  @override
  String get weekWatched => 'Lo que viste';

  @override
  String get weekNoticeTitle => 'Aviso de Tu semana';

  @override
  String get weekNoticeBody =>
      'El domingo en la tarde, un aviso con lo que encendiste de lunes a domingo.';

  @override
  String get weekNotice => 'Tu semana está lista';

  @override
  String get weekNoticeText => 'Mira lo que encendiste de lunes a domingo.';

  @override
  String get weekChannel => 'Tu semana';

  @override
  String get weekChannelBody =>
      'El resumen de la semana, el domingo en la tarde.';

  @override
  String exploreBecause(String title) {
    return 'Porque te gustó $title';
  }

  @override
  String exploreBestOf(String genre) {
    return 'Lo mejor de $genre';
  }

  @override
  String hoursAhead(String hours) {
    return 'quedan ~$hours';
  }

  @override
  String hoursAheadExtras(String hours) {
    return 'quedan ~$hours con secundarias';
  }

  @override
  String storyLength(String hours) {
    return '~$hours de historia';
  }

  @override
  String sagaTitle(String name) {
    return 'Saga $name';
  }

  @override
  String get sagaHere => 'Este mundo';

  @override
  String get studioWorks => 'Sus mundos';

  @override
  String get studioLabel => 'Estudio';

  @override
  String get studioNoWorlds => 'Todavía no hay mundos de este estudio';

  @override
  String get storesTitle => 'Dónde conseguirlo';

  @override
  String storesYours(String platform) {
    return 'Para tu $platform';
  }

  @override
  String get sessionStart => 'Encender este mundo';

  @override
  String get sessionStartHint => 'Cuenta las horas mientras lo vives';

  @override
  String sessionElsewhere(String title) {
    return 'Apaga $title y enciende este';
  }

  @override
  String get sessionLit => 'Encendido';

  @override
  String get sessionEnd => 'Apagar';

  @override
  String sessionAdded(String hours, String title) {
    return '+$hours a $title';
  }

  @override
  String get sessionTooShort => 'Solo unos minutos: no se sumó nada';

  @override
  String sessionLongTitle(String hours) {
    return '¿$hours encendido?';
  }

  @override
  String get sessionLongBody =>
      'Quedó encendido mucho rato. ¿Sumamos ese tiempo igual?';

  @override
  String get sessionLongAdd => 'Sumar';

  @override
  String get sessionLongDrop => 'No sumar';

  @override
  String get sessionLongDropped => 'Apagado, sin sumar horas';

  @override
  String get statsFavorite => 'Tu mundo favorito';

  @override
  String get statsAheadTitle => 'Lo que te espera';

  @override
  String statsAheadBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las historias de tus $count mundos en curso y pendientes',
      one: 'La historia del mundo en curso o pendiente',
    );
    return '$_temp0';
  }

  @override
  String get statsAheadShortest => 'El más corto que te espera';

  @override
  String get sessionNote => 'Anotar';

  @override
  String get sessionLog => 'Anotar una sesión';

  @override
  String get sessionEdit => 'Editar sesión';

  @override
  String get sessionNoteHint => 'Qué pasó, dónde quedaste… (opcional)';

  @override
  String get sessionDelete => 'Borrar sesión';

  @override
  String sessionDeleted(String hours) {
    return 'Sesión borrada: −$hours';
  }

  @override
  String get sessionLess => 'Menos tiempo';

  @override
  String get sessionMore => 'Más tiempo';

  @override
  String get dayYesterday => 'Ayer';

  @override
  String get dayBefore => 'Un día antes';

  @override
  String get dayAfter => 'Un día después';

  @override
  String historySession(String hours) {
    return 'Sesión de $hours';
  }

  @override
  String get sessionChannel => 'Mundo encendido';

  @override
  String get sessionChannelBody => 'El reloj del mundo que tienes encendido';

  @override
  String get sessionNoticeBody => 'Encendido · el tiempo va a sus horas';

  @override
  String get aboutTitle => 'Acerca de Constelar';

  @override
  String get aboutCard => 'Privacidad, créditos y versión';

  @override
  String aboutVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get aboutTagline => 'Tu universo de videojuegos y películas';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get privacyPolicyHint => 'Qué se guarda, dónde y cómo borrarlo';

  @override
  String get aboutDelete => 'Borrar tu cuenta';

  @override
  String get aboutDeleteHint => 'Desde la app o por la web';

  @override
  String get aboutPrivacy => 'Privacidad';

  @override
  String get aboutCredits => 'Créditos';

  @override
  String get aboutLicenses => 'Licencias de código abierto';

  @override
  String get aboutLicensesHint => 'Lo que Constelar usa de otros';

  @override
  String get creditGames => 'Juegos';

  @override
  String get creditGamesBody =>
      'Datos e imágenes de IGDB.com. Los resúmenes en tu idioma los traduce Google.';

  @override
  String get creditMovies => 'Películas y series';

  @override
  String get creditTrailers => 'Tráilers';

  @override
  String get creditTrailersBody => 'YouTube.';

  @override
  String get creditSky => 'La luna y el sol';

  @override
  String get linkFailed => 'No se pudo abrir el enlace';

  @override
  String get constelacionOrion => 'Orión';

  @override
  String get constelacionOsaMayor => 'Osa Mayor';

  @override
  String get constelacionCasiopea => 'Casiopea';

  @override
  String get constelacionCruzDelSur => 'Cruz del Sur';

  @override
  String get constelacionEscorpio => 'Escorpio';

  @override
  String get constelacionLira => 'Lira';

  @override
  String get festivityChristmas => 'Navidad';

  @override
  String get festivityNewYear => 'Año Nuevo';

  @override
  String get festivityValentine => 'San Valentín';

  @override
  String get festivityHalloween => 'Halloween';

  @override
  String get greetingChristmas => 'Feliz Navidad';

  @override
  String get greetingNewYear => 'Feliz Año Nuevo';

  @override
  String get greetingValentine => 'Feliz San Valentín';

  @override
  String get greetingHalloween => 'Feliz Halloween';

  @override
  String get filterFestivity => 'Fiestas';

  @override
  String get seasonTouches => 'Toques de temporada';

  @override
  String get seasonTouchesBody =>
      'Nieve en Navidad, fuegos artificiales en Año Nuevo y otras sorpresas en sus días.';

  @override
  String explorePlayOn(String festivity) {
    return 'Para jugar en $festivity';
  }

  @override
  String exploreWatchOn(String festivity) {
    return 'Para ver en $festivity';
  }

  @override
  String searchUnderstood(String what) {
    return 'Te muestro $what';
  }

  @override
  String searchAsTyped(String query) {
    return 'Buscar «$query» como título';
  }

  @override
  String searchMaybe(String what) {
    return '¿Buscas $what? Ver todo';
  }

  @override
  String searchElsewhere(String what, String world) {
    return '¿Buscas $what? Está en $world';
  }

  @override
  String get travTitleFilmsWeek => 'Cartelera de la semana';

  @override
  String get travTitleFilmsMonth => 'Maratón del mes';

  @override
  String get travTitleLightWeek => 'Semana de sol';

  @override
  String get travTitleLightMonth => 'El mes de Sunny';

  @override
  String get travTitleSunnyDays => 'Que no se ponga el sol';

  @override
  String get travTitleSeries => 'Hasta el último capítulo';

  @override
  String travTitleSunnyGenre(String genre) {
    return 'Luz de $genre';
  }

  @override
  String get travTitleKept => 'La que esperaba';

  @override
  String get travTitleClassic => 'Luz antigua';

  @override
  String travDescFilms(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ve $count películas $when',
      one: 'Ve una película $when',
    );
    return '$_temp0';
  }

  @override
  String travDescLight(int count, String when) {
    return 'Suma $count horas de películas y series $when';
  }

  @override
  String travDescSunnyDays(int count, String when) {
    return 'Ve algo en $count días distintos $when';
  }

  @override
  String travDescSeries(String when) {
    return 'Termina una serie $when';
  }

  @override
  String travDescSunnyGenre(String genre, String when) {
    return '$genre: ve una película o termina una serie $when';
  }

  @override
  String travDescKept(String when) {
    return 'Ve o empieza algo que ya tenías por ver $when';
  }

  @override
  String travDescClassic(String when) {
    return 'Ve una película de antes de 1990 $when';
  }

  @override
  String get travesiasIntroSunny =>
      'Cada semana y cada mes, Sunny enciende un camino. Quien lo recorre entero se lleva su Solen.';

  @override
  String travesiaNoticeSolen(String title, String amount) {
    return 'Travesía cumplida · $title · +$amount Solen';
  }

  @override
  String get firstStepsSkip => 'Saltar';

  @override
  String get firstStepsNext => 'Seguir';

  @override
  String get firstStepsLook => 'Mirar primero';

  @override
  String firstStepsPage(int page, int count) {
    return 'Página $page de $count';
  }

  @override
  String get firstStepsTsukiTitle => 'Tsuki guarda tus juegos';

  @override
  String get firstStepsTsukiBody =>
      'Anota lo que juegas, lo que terminas y lo que tienes pendiente. Cada hora le da Seron, la energía de la luna.';

  @override
  String firstStepsPerHour(int count) {
    return '+$count Seron por hora jugada';
  }

  @override
  String firstStepsPerGame(int count) {
    return '+$count al terminar un juego';
  }

  @override
  String get firstStepsSunnyTitle => 'Sunny guarda tu cine y tus series';

  @override
  String get firstStepsSunnyBody =>
      'Marca lo que ves, ponle estrellas y sigue tus series episodio a episodio. Todo lo que miras le da Solen, su luz.';

  @override
  String get firstStepsPerMinute => '+1 Solen por minuto visto';

  @override
  String firstStepsPerMovie(int count) {
    return '+$count por cada película';
  }

  @override
  String get firstStepsUsurpadores => 'Usurpadores';

  @override
  String get firstStepsUsurpadoresTitle => 'Alguien viene por el Seron';

  @override
  String firstStepsUsurpadoresBody(String name) {
    return 'Son los Usurpadores. Unos se revelan con los juegos que terminas y otros con lo que miras, y cada uno trae su historia. $name llega con tu primer juego terminado.';
  }

  @override
  String firstStepsToReveal(int count) {
    return '$count por revelar';
  }

  @override
  String get firstStepsBeginTitle => '¿Por dónde empiezas?';

  @override
  String get firstStepsBeginBody =>
      'Cambias de mundo cuando quieras, en Inicio.';

  @override
  String get firstStepsSunnyChoice => 'Con una película o serie';

  @override
  String get firstStepsSunnyChoiceBody =>
      'Busca una que hayas visto y guárdala en Sunny.';

  @override
  String get firstStepsTsukiChoice => 'Con un juego';

  @override
  String get firstStepsTsukiChoiceBody =>
      'Busca uno que hayas jugado y guárdalo en Tsuki.';

  @override
  String get firstStepsImport => 'Traer mi historial de otras apps';

  @override
  String get firstStepsAgain => 'Ver la bienvenida';

  @override
  String get firstStepsAgainHint => 'Qué son Tsuki, Sunny y los Usurpadores';

  @override
  String get travWhenChristmas => 'por Navidad';

  @override
  String get travWhenNewYear => 'por Año Nuevo';

  @override
  String get travWhenValentine => 'por San Valentín';

  @override
  String get travWhenHalloween => 'por Halloween';

  @override
  String get travChristmasTsuki => 'Vacaciones en la luna';

  @override
  String get travChristmasSunny => 'Cine en familia';

  @override
  String get travNewYearTsuki => 'Cerrar el año';

  @override
  String get travNewYearSunny => 'Maratón de fin de año';

  @override
  String get travValentineTsuki => 'Cita con tus mundos';

  @override
  String get travValentineSunny => 'Función para dos';

  @override
  String get travHalloweenTsuki => 'Noches en el Vacío';

  @override
  String get travHalloweenSunny => 'Función de medianoche';

  @override
  String travDescSunnyGenreMany(String genre, int count, String when) {
    return '$genre: ve $count películas (o series completas) $when';
  }

  @override
  String get wordsUnsaved => 'Lo que escribiste y no guardaste';

  @override
  String get wordsDiscard => 'Descartar';

  @override
  String get logrosTitle => 'Logros';

  @override
  String logrosOf(int n, int total) {
    return '$n de $total';
  }

  @override
  String logrosHave(int n, int total) {
    return '$n de $total logros';
  }

  @override
  String get logrosHere => 'Lo que puedes sacar por aquí';

  @override
  String logrosAll(int n) {
    return 'Ver los $n';
  }

  @override
  String get logrosVeiled => 'Secreto por ahora';

  @override
  String get logrosVeiledBody =>
      'Puede contarte algo de la historia. Toca para verlo igual.';

  @override
  String get logrosMissable => 'Se puede perder';

  @override
  String get logrosShowAll => 'Todos';

  @override
  String get logrosShowLeft => 'Me faltan';

  @override
  String get logrosShowStory => 'Historia';

  @override
  String logrosHours(String hours) {
    return 'Sacarlos todos: unas $hours';
  }

  @override
  String logrosRuns(int n) {
    return '$n vueltas';
  }

  @override
  String get logrosWhole => 'Ponerlo en 100 %';

  @override
  String get logrosTrophies => 'Trofeos';

  @override
  String logrosHaveTrophies(int n, int total) {
    return '$n de $total trofeos';
  }

  @override
  String get logrosWhere => '¿Dónde lo juegas?';

  @override
  String logrosNone(String platform) {
    return 'En $platform no hay logros.';
  }

  @override
  String logrosBorrowed(String from, String platform) {
    return 'Es la lista de $from: en $platform puede cambiar alguno.';
  }

  @override
  String logrosRare(String percent) {
    return 'Raro: lo tiene el $percent';
  }

  @override
  String get logrosPlatino => 'Platino';

  @override
  String get logrosOro => 'Oro';

  @override
  String get logrosPlata => 'Plata';

  @override
  String get logrosBronce => 'Bronce';

  @override
  String get caminoOffer => 'Este mundo trae su camino';

  @override
  String caminoOfferBody(String title) {
    return '$title. Solo verás los lugares a los que vayas llegando.';
  }

  @override
  String get caminoStory => 'El camino de la historia';

  @override
  String caminoStarts(int n, String stop) {
    return '$n paradas, parte en $stop';
  }

  @override
  String get caminoOfferGo => 'Partir con este';

  @override
  String get caminoOfferMine => 'Prefiero escribir el mío';

  @override
  String get caminoUse => 'Este mundo trae su camino';

  @override
  String get caminoUseBody => 'Úsalo y tus paradas toman sus nombres';

  @override
  String get caminoNames => 'Ver los nombres que vienen';

  @override
  String get caminoNamesHide => 'Tapar los nombres que vienen';

  @override
  String get caminoNamesBody => 'Si ya vas más adelante, búscalo y tócalo';

  @override
  String get hallazgosTitle => 'Por descubrir';

  @override
  String get hallazgosItems => 'Coleccionables';

  @override
  String get hallazgosBosses => 'Jefes';

  @override
  String get hallazgosEnds => 'Finales';

  @override
  String get hallazgosBossVeiled => 'Jefe por descubrir';

  @override
  String get hallazgosEndVeiled => 'Final por descubrir';

  @override
  String get hallazgosVeiledBody => 'Toca para ver su nombre';

  @override
  String get hallazgosOneMore => 'Uno más';

  @override
  String get hallazgosOneLess => 'Uno menos';

  @override
  String get hallazgosAll => 'Ver todo';

  @override
  String get hallazgosSaves => 'Guardado manual';

  @override
  String get hallazgosAgain => 'Nueva partida+';

  @override
  String get lastTimeTitle => 'La última vez';

  @override
  String lastTimeAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'hace $_temp0';
  }

  @override
  String lastTimeHours(String hours) {
    return 'Jugaste $hours';
  }

  @override
  String lastTimeLogros(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sacaste $count logros',
      one: 'Sacaste 1 logro',
    );
    return '$_temp0';
  }

  @override
  String hallazgosMore(int n) {
    return '$n más por descubrir';
  }

  @override
  String lastTimeTrophies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sacaste $count trofeos',
      one: 'Sacaste 1 trofeo',
    );
    return '$_temp0';
  }

  @override
  String get rangoTitle => 'Tu rango';

  @override
  String get rangoSeasonsTitle => 'Tu temporada';

  @override
  String get rangoInvite => 'Anota cómo vas: cada cambio enciende una estrella';

  @override
  String get rangoInviteSeasons =>
      'Anota cómo vas: cada temporada enciende una estrella';

  @override
  String rangoSeason(int n) {
    return 'Temporada $n';
  }

  @override
  String rangoSeasons(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n temporadas',
      one: '1 temporada',
    );
    return '$_temp0';
  }

  @override
  String rangoTier(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'rookie': 'Novato',
      'iron': 'Hierro',
      'copper': 'Cobre',
      'bronze': 'Bronce',
      'silver': 'Plata',
      'gold': 'Oro',
      'platinum': 'Platino',
      'emerald': 'Esmeralda',
      'diamond': 'Diamante',
      'ascendant': 'Ascendente',
      'immortal': 'Inmortal',
      'radiant': 'Radiante',
      'master': 'Maestro',
      'grandmaster': 'Gran Maestro',
      'champion': 'Campeón',
      'grandChampion': 'Gran Campeón',
      'supersonic': 'Leyenda Supersónica',
      'challenger': 'Retador',
      'predator': 'Depredador Ápex',
      'other': '$key',
    });
    return '$_temp0';
  }

  @override
  String rangoPlace(String place) {
    return '$place lugar';
  }

  @override
  String get rangoYourBest => 'Tu mejor';

  @override
  String rangoBest(String rank, String day) {
    return 'Tu mejor: $rank, el $day';
  }

  @override
  String get rangoBestNow => 'Es tu mejor hasta ahora';

  @override
  String rangoWon(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ganados',
      one: '1 ganado',
    );
    return '$_temp0';
  }

  @override
  String rangoDrawn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n empates',
      one: '1 empate',
    );
    return '$_temp0';
  }

  @override
  String rangoLost(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n perdidos',
      one: '1 perdido',
    );
    return '$_temp0';
  }

  @override
  String rangoRaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n carreras ganadas',
      one: '1 carrera ganada',
    );
    return '$_temp0';
  }

  @override
  String get rangoChanged => 'Cambió mi rango';

  @override
  String get rangoTell => 'Anotar cómo voy';

  @override
  String get rangoWhich => '¿En qué rango vas?';

  @override
  String get rangoHow => '¿Cómo va la temporada?';

  @override
  String get rangoLevel => 'Nivel';

  @override
  String get rangoPractice => '¿Qué quieres practicar? (opcional)';

  @override
  String get rangoMissing => '¿Qué te falta? (opcional)';

  @override
  String get rangoNewSeason => 'Empezó otra temporada';

  @override
  String rangoSameSeason(int n) {
    return 'Sigue la temporada $n';
  }

  @override
  String get rangoSeasonNumber => 'Temporada';

  @override
  String get rangoOthers => 'Son otros rangos';

  @override
  String get rangoNames => 'Sus rangos, del más bajo al más alto';

  @override
  String get rangoNamesHint => 'Sepáralos con comas';

  @override
  String get rangoLevels => 'Niveles en cada uno';

  @override
  String get rangoNone => 'Ninguno';

  @override
  String get rangoOneTop => 'El 1 es el más alto';

  @override
  String get rangoOk => 'Listo';

  @override
  String get rangoYourPlace => 'Tu lugar';

  @override
  String get rangoTeams => 'De cuántos';

  @override
  String get rangoWins => 'Ganados';

  @override
  String get rangoDraws => 'Empates';

  @override
  String get rangoLosses => 'Perdidos';

  @override
  String get rangoRaceWins => 'Carreras ganadas';

  @override
  String get rangoByStops => 'Prefiero anotar capítulos';

  @override
  String get rangoByRank => 'Anotar por rango';

  @override
  String get rangoBySeasons => 'Anotar por temporada';

  @override
  String rangoStill(String rank) {
    return '¿Sigues en $rank?';
  }

  @override
  String get rangoMoved => 'Cambió';

  @override
  String get rangoNote => 'Nota';

  @override
  String rangoSaved(String what) {
    return 'Anotado: $what';
  }

  @override
  String get rangoRemove => 'Quitar';

  @override
  String get rangoRemoved => 'Estrella quitada';

  @override
  String get rangoClear => 'Borrar todo';

  @override
  String get rangoCleared => 'Borrado';

  @override
  String get rangoStars => 'Estrellas';

  @override
  String get rangoLadder => 'Los rangos de este juego';
}
