import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('ja'),
  ];

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navLibrary.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get navLibrary;

  /// No description provided for @navSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get navSearch;

  /// No description provided for @navProfile.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get navProfile;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @settingsGeneral.
  ///
  /// In es, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsBrowse.
  ///
  /// In es, this message translates to:
  /// **'Buscar y ver'**
  String get settingsBrowse;

  /// No description provided for @settingsData.
  ///
  /// In es, this message translates to:
  /// **'Traer y respaldar'**
  String get settingsData;

  /// No description provided for @back.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get back;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @done.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get done;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @undo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get undo;

  /// No description provided for @change.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get change;

  /// No description provided for @notChosen.
  ///
  /// In es, this message translates to:
  /// **'Sin elegir'**
  String get notChosen;

  /// No description provided for @later.
  ///
  /// In es, this message translates to:
  /// **'Después'**
  String get later;

  /// No description provided for @add.
  ///
  /// In es, this message translates to:
  /// **'Añadir'**
  String get add;

  /// No description provided for @seeSimilar.
  ///
  /// In es, this message translates to:
  /// **'Ver mundos similares'**
  String get seeSimilar;

  /// No description provided for @similarGames.
  ///
  /// In es, this message translates to:
  /// **'Mundos similares'**
  String get similarGames;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get languageSystem;

  /// No description provided for @statusPlaying.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get statusPlaying;

  /// No description provided for @statusFinished.
  ///
  /// In es, this message translates to:
  /// **'Terminado'**
  String get statusFinished;

  /// No description provided for @statusComplete.
  ///
  /// In es, this message translates to:
  /// **'100 %'**
  String get statusComplete;

  /// No description provided for @statusPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get statusPending;

  /// No description provided for @statusAbandoned.
  ///
  /// In es, this message translates to:
  /// **'Abandonado'**
  String get statusAbandoned;

  /// No description provided for @pluralPlaying.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get pluralPlaying;

  /// No description provided for @pluralFinished.
  ///
  /// In es, this message translates to:
  /// **'Terminados'**
  String get pluralFinished;

  /// No description provided for @pluralComplete.
  ///
  /// In es, this message translates to:
  /// **'100 %'**
  String get pluralComplete;

  /// No description provided for @pluralPending.
  ///
  /// In es, this message translates to:
  /// **'Pendientes'**
  String get pluralPending;

  /// No description provided for @pluralAbandoned.
  ///
  /// In es, this message translates to:
  /// **'Abandonados'**
  String get pluralAbandoned;

  /// No description provided for @lorePlaying.
  ///
  /// In es, this message translates to:
  /// **'Generando Seron'**
  String get lorePlaying;

  /// No description provided for @loreFinished.
  ///
  /// In es, this message translates to:
  /// **'Una estrella más en el cielo'**
  String get loreFinished;

  /// No description provided for @loreComplete.
  ///
  /// In es, this message translates to:
  /// **'Una estrella que brilla entera'**
  String get loreComplete;

  /// No description provided for @lorePending.
  ///
  /// In es, this message translates to:
  /// **'Seron sin cosechar'**
  String get lorePending;

  /// No description provided for @loreAbandoned.
  ///
  /// In es, this message translates to:
  /// **'Un mundo apagado'**
  String get loreAbandoned;

  /// No description provided for @sortRecent.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get sortRecent;

  /// No description provided for @sortTitle.
  ///
  /// In es, this message translates to:
  /// **'A–Z'**
  String get sortTitle;

  /// No description provided for @sortHours.
  ///
  /// In es, this message translates to:
  /// **'Más horas'**
  String get sortHours;

  /// No description provided for @sortRating.
  ///
  /// In es, this message translates to:
  /// **'Mejor valorados'**
  String get sortRating;

  /// No description provided for @sortShortest.
  ///
  /// In es, this message translates to:
  /// **'Lo más corto primero'**
  String get sortShortest;

  /// No description provided for @rankControlador.
  ///
  /// In es, this message translates to:
  /// **'Controlador'**
  String get rankControlador;

  /// No description provided for @rankViajero.
  ///
  /// In es, this message translates to:
  /// **'Viajero'**
  String get rankViajero;

  /// No description provided for @rankCartografo.
  ///
  /// In es, this message translates to:
  /// **'Cartógrafo'**
  String get rankCartografo;

  /// No description provided for @rankArchivista.
  ///
  /// In es, this message translates to:
  /// **'Archivista'**
  String get rankArchivista;

  /// No description provided for @rankAstronomo.
  ///
  /// In es, this message translates to:
  /// **'Astrónomo'**
  String get rankAstronomo;

  /// No description provided for @rankHeraldo.
  ///
  /// In es, this message translates to:
  /// **'Heraldo'**
  String get rankHeraldo;

  /// No description provided for @rankUsurpador.
  ///
  /// In es, this message translates to:
  /// **'Usurpador'**
  String get rankUsurpador;

  /// No description provided for @rarityR.
  ///
  /// In es, this message translates to:
  /// **'Raro'**
  String get rarityR;

  /// No description provided for @raritySr.
  ///
  /// In es, this message translates to:
  /// **'Súper raro'**
  String get raritySr;

  /// No description provided for @raritySsr.
  ///
  /// In es, this message translates to:
  /// **'Súper súper raro'**
  String get raritySsr;

  /// No description provided for @rarityUl.
  ///
  /// In es, this message translates to:
  /// **'Ultra'**
  String get rarityUl;

  /// No description provided for @rarityDios.
  ///
  /// In es, this message translates to:
  /// **'Divino'**
  String get rarityDios;

  /// No description provided for @rarityCodeDios.
  ///
  /// In es, this message translates to:
  /// **'DIOS'**
  String get rarityCodeDios;

  /// No description provided for @themeVacio.
  ///
  /// In es, this message translates to:
  /// **'Vacío'**
  String get themeVacio;

  /// No description provided for @themeVacioDesc.
  ///
  /// In es, this message translates to:
  /// **'El cielo de siempre: azul hondo y nebulosas tranquilas.'**
  String get themeVacioDesc;

  /// No description provided for @themeNebulosa.
  ///
  /// In es, this message translates to:
  /// **'Nebulosa violeta'**
  String get themeNebulosa;

  /// No description provided for @themeNebulosaDesc.
  ///
  /// In es, this message translates to:
  /// **'Una nube violeta se abre detrás de Tsuki.'**
  String get themeNebulosaDesc;

  /// No description provided for @themeAurora.
  ///
  /// In es, this message translates to:
  /// **'Aurora'**
  String get themeAurora;

  /// No description provided for @themeAuroraDesc.
  ///
  /// In es, this message translates to:
  /// **'Cortinas verdes y azules ondean sobre Asobi.'**
  String get themeAuroraDesc;

  /// No description provided for @themeEclipse.
  ///
  /// In es, this message translates to:
  /// **'Eclipse'**
  String get themeEclipse;

  /// No description provided for @themeEclipseDesc.
  ///
  /// In es, this message translates to:
  /// **'La luz se apaga y solo arde el borde de las cosas.'**
  String get themeEclipseDesc;

  /// No description provided for @genreAccion.
  ///
  /// In es, this message translates to:
  /// **'Acción'**
  String get genreAccion;

  /// No description provided for @genreAventura.
  ///
  /// In es, this message translates to:
  /// **'Aventura'**
  String get genreAventura;

  /// No description provided for @genreRpg.
  ///
  /// In es, this message translates to:
  /// **'RPG'**
  String get genreRpg;

  /// No description provided for @genreMetroidvania.
  ///
  /// In es, this message translates to:
  /// **'Metroidvania'**
  String get genreMetroidvania;

  /// No description provided for @genreSoulslike.
  ///
  /// In es, this message translates to:
  /// **'Soulslike'**
  String get genreSoulslike;

  /// No description provided for @genrePlataformas.
  ///
  /// In es, this message translates to:
  /// **'Plataformas'**
  String get genrePlataformas;

  /// No description provided for @genreShooter.
  ///
  /// In es, this message translates to:
  /// **'Shooter'**
  String get genreShooter;

  /// No description provided for @genreTerror.
  ///
  /// In es, this message translates to:
  /// **'Terror'**
  String get genreTerror;

  /// No description provided for @genreRoguelike.
  ///
  /// In es, this message translates to:
  /// **'Roguelike'**
  String get genreRoguelike;

  /// No description provided for @genreEstrategia.
  ///
  /// In es, this message translates to:
  /// **'Estrategia'**
  String get genreEstrategia;

  /// No description provided for @genrePuzzle.
  ///
  /// In es, this message translates to:
  /// **'Puzzle'**
  String get genrePuzzle;

  /// No description provided for @genreLucha.
  ///
  /// In es, this message translates to:
  /// **'Lucha'**
  String get genreLucha;

  /// No description provided for @genreCarreras.
  ///
  /// In es, this message translates to:
  /// **'Carreras'**
  String get genreCarreras;

  /// No description provided for @genreDeportes.
  ///
  /// In es, this message translates to:
  /// **'Deportes'**
  String get genreDeportes;

  /// No description provided for @genreSimulacion.
  ///
  /// In es, this message translates to:
  /// **'Simulación'**
  String get genreSimulacion;

  /// No description provided for @genreMundoAbierto.
  ///
  /// In es, this message translates to:
  /// **'Mundo abierto'**
  String get genreMundoAbierto;

  /// No description provided for @genreNarrativo.
  ///
  /// In es, this message translates to:
  /// **'Narrativo'**
  String get genreNarrativo;

  /// No description provided for @genreSandbox.
  ///
  /// In es, this message translates to:
  /// **'Sandbox'**
  String get genreSandbox;

  /// No description provided for @genreIndie.
  ///
  /// In es, this message translates to:
  /// **'Indie'**
  String get genreIndie;

  /// No description provided for @genreMultijugador.
  ///
  /// In es, this message translates to:
  /// **'Multijugador'**
  String get genreMultijugador;

  /// No description provided for @genreErrantes.
  ///
  /// In es, this message translates to:
  /// **'Errantes'**
  String get genreErrantes;

  /// No description provided for @platformMovil.
  ///
  /// In es, this message translates to:
  /// **'Móvil'**
  String get platformMovil;

  /// No description provided for @platformRetro.
  ///
  /// In es, this message translates to:
  /// **'Retro'**
  String get platformRetro;

  /// No description provided for @platformOtra.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get platformOtra;

  /// No description provided for @reqSeron.
  ///
  /// In es, this message translates to:
  /// **'Junta {amount} Seron'**
  String reqSeron(String amount);

  /// No description provided for @reqStars.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Termina un mundo} other{Termina {count} mundos}}'**
  String reqStars(int count);

  /// No description provided for @reqComplete.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Saca el 100 % de un mundo} other{Saca el 100 % de {count} mundos}}'**
  String reqComplete(int count);

  /// No description provided for @reqGenre.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Termina un mundo de {genre}} other{Termina {count} mundos de {genre}}}'**
  String reqGenre(int count, String genre);

  /// No description provided for @reqHours.
  ///
  /// In es, this message translates to:
  /// **'Suma {count} horas en tu biblioteca'**
  String reqHours(int count);

  /// No description provided for @reqHoursOne.
  ///
  /// In es, this message translates to:
  /// **'Pasa {count} horas en un mismo mundo'**
  String reqHoursOne(int count);

  /// No description provided for @travTitleHoursWeek.
  ///
  /// In es, this message translates to:
  /// **'La semana larga'**
  String get travTitleHoursWeek;

  /// No description provided for @travTitleHoursMonth.
  ///
  /// In es, this message translates to:
  /// **'El mes del Controlador'**
  String get travTitleHoursMonth;

  /// No description provided for @travTitleDays.
  ///
  /// In es, this message translates to:
  /// **'Constancia'**
  String get travTitleDays;

  /// No description provided for @travTitleFinishOne.
  ///
  /// In es, this message translates to:
  /// **'Una estrella más'**
  String get travTitleFinishOne;

  /// No description provided for @travTitleFinishMany.
  ///
  /// In es, this message translates to:
  /// **'Constelación en marcha'**
  String get travTitleFinishMany;

  /// No description provided for @travTitleComplete.
  ///
  /// In es, this message translates to:
  /// **'Brillo entero'**
  String get travTitleComplete;

  /// No description provided for @travTitleGenre.
  ///
  /// In es, this message translates to:
  /// **'Cielo de {genre}'**
  String travTitleGenre(String genre);

  /// No description provided for @travWhenWeek.
  ///
  /// In es, this message translates to:
  /// **'esta semana'**
  String get travWhenWeek;

  /// No description provided for @travWhenMonth.
  ///
  /// In es, this message translates to:
  /// **'este mes'**
  String get travWhenMonth;

  /// No description provided for @travDescHours.
  ///
  /// In es, this message translates to:
  /// **'Suma {count} horas {when}'**
  String travDescHours(int count, String when);

  /// No description provided for @travDescDays.
  ///
  /// In es, this message translates to:
  /// **'Avanza en tus mundos {count} días distintos {when}'**
  String travDescDays(int count, String when);

  /// No description provided for @travDescFinish.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Termina un mundo {when}} other{Termina {count} mundos {when}}}'**
  String travDescFinish(int count, String when);

  /// No description provided for @travDescComplete.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Saca el 100 % de un mundo {when}} other{Saca el 100 % de {count} mundos {when}}}'**
  String travDescComplete(int count, String when);

  /// No description provided for @travDescGenre.
  ///
  /// In es, this message translates to:
  /// **'Termina un mundo de {genre} {when}'**
  String travDescGenre(String genre, String when);

  /// No description provided for @ledgerWorld.
  ///
  /// In es, this message translates to:
  /// **'{title} entró a tu biblioteca'**
  String ledgerWorld(String title);

  /// No description provided for @ledgerHours.
  ///
  /// In es, this message translates to:
  /// **'Horas en {title}'**
  String ledgerHours(String title);

  /// No description provided for @ledgerStar.
  ///
  /// In es, this message translates to:
  /// **'{title} se volvió estrella'**
  String ledgerStar(String title);

  /// No description provided for @ledgerWhole.
  ///
  /// In es, this message translates to:
  /// **'{title} brilla entero'**
  String ledgerWhole(String title);

  /// No description provided for @ledgerTravesia.
  ///
  /// In es, this message translates to:
  /// **'Travesía cumplida: {title}'**
  String ledgerTravesia(String title);

  /// No description provided for @ledgerTravesiaAny.
  ///
  /// In es, this message translates to:
  /// **'Travesía cumplida'**
  String get ledgerTravesiaAny;

  /// No description provided for @ledgerSolenStreak.
  ///
  /// In es, this message translates to:
  /// **'Racha de {count} días en Sunny'**
  String ledgerSolenStreak(int count);

  /// No description provided for @ledgerStreak.
  ///
  /// In es, this message translates to:
  /// **'Racha de {count} días en Tsuki'**
  String ledgerStreak(int count);

  /// No description provided for @homeNowPlaying.
  ///
  /// In es, this message translates to:
  /// **'Recorriendo'**
  String get homeNowPlaying;

  /// No description provided for @solenGathered.
  ///
  /// In es, this message translates to:
  /// **'SOLEN ACUMULADO'**
  String get solenGathered;

  /// No description provided for @homeNowWatching.
  ///
  /// In es, this message translates to:
  /// **'Viendo ahora'**
  String get homeNowWatching;

  /// No description provided for @homeLight.
  ///
  /// In es, this message translates to:
  /// **'Encender'**
  String get homeLight;

  /// No description provided for @homeEpisode.
  ///
  /// In es, this message translates to:
  /// **'episodio'**
  String get homeEpisode;

  /// No description provided for @homeSeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver los {count}'**
  String homeSeeAll(int count);

  /// No description provided for @statHours.
  ///
  /// In es, this message translates to:
  /// **'Horas'**
  String get statHours;

  /// No description provided for @homeUnharvested.
  ///
  /// In es, this message translates to:
  /// **'Seron sin cosechar'**
  String get homeUnharvested;

  /// No description provided for @streakActive.
  ///
  /// In es, this message translates to:
  /// **'Racha de {count, plural, =1{1 día} other{{count} días}}'**
  String streakActive(int count);

  /// No description provided for @greetingMorning.
  ///
  /// In es, this message translates to:
  /// **'Buenos días'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In es, this message translates to:
  /// **'Buenas tardes'**
  String get greetingAfternoon;

  /// No description provided for @greetingNight.
  ///
  /// In es, this message translates to:
  /// **'Buenas noches'**
  String get greetingNight;

  /// No description provided for @greetingLateNight.
  ///
  /// In es, this message translates to:
  /// **'Trasnochando'**
  String get greetingLateNight;

  /// No description provided for @greetingEclipseDay.
  ///
  /// In es, this message translates to:
  /// **'Día de eclipse'**
  String get greetingEclipseDay;

  /// No description provided for @greetingEclipseNight.
  ///
  /// In es, this message translates to:
  /// **'Noche de eclipse'**
  String get greetingEclipseNight;

  /// No description provided for @greetingMeteors.
  ///
  /// In es, this message translates to:
  /// **'Llueven estrellas'**
  String get greetingMeteors;

  /// No description provided for @greetingAnniversary.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Un año en Constelar} other{{count} años en Constelar}}'**
  String greetingAnniversary(int count);

  /// No description provided for @greetingLine.
  ///
  /// In es, this message translates to:
  /// **'{greeting}, Controlador'**
  String greetingLine(String greeting);

  /// No description provided for @greetingLineUsurpador.
  ///
  /// In es, this message translates to:
  /// **'{greeting}, Usurpador'**
  String greetingLineUsurpador(String greeting);

  /// No description provided for @seronTrueName.
  ///
  /// In es, this message translates to:
  /// **'El nombre verdadero, escrito en las letras del Seron: nadie puede leerlo'**
  String get seronTrueName;

  /// No description provided for @seronGathered.
  ///
  /// In es, this message translates to:
  /// **'SERON ACUMULADO'**
  String get seronGathered;

  /// No description provided for @levelShort.
  ///
  /// In es, this message translates to:
  /// **'Nv. {count}'**
  String levelShort(int count);

  /// No description provided for @toNextRank.
  ///
  /// In es, this message translates to:
  /// **'{amount} para {rank}'**
  String toNextRank(String amount, String rank);

  /// No description provided for @firstWorldTitle.
  ///
  /// In es, this message translates to:
  /// **'Enciende tu primer mundo'**
  String get firstWorldTitle;

  /// No description provided for @firstWorldBody.
  ///
  /// In es, this message translates to:
  /// **'Cada mundo que añades empieza a generar Seron.'**
  String get firstWorldBody;

  /// No description provided for @wakeTitle.
  ///
  /// In es, this message translates to:
  /// **'Despierta {title}'**
  String wakeTitle(String title);

  /// No description provided for @wakeOnly.
  ///
  /// In es, this message translates to:
  /// **'Es tu único mundo dormido.'**
  String get wakeOnly;

  /// No description provided for @wakeLongest.
  ///
  /// In es, this message translates to:
  /// **'Lleva más tiempo esperando de tus {count} mundos dormidos.'**
  String wakeLongest(int count);

  /// No description provided for @statStars.
  ///
  /// In es, this message translates to:
  /// **'Estrellas'**
  String get statStars;

  /// No description provided for @statComplete.
  ///
  /// In es, this message translates to:
  /// **'100 %'**
  String get statComplete;

  /// No description provided for @searchHere.
  ///
  /// In es, this message translates to:
  /// **'Buscar aquí'**
  String get searchHere;

  /// No description provided for @librarySearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar en tu biblioteca'**
  String get librarySearchHint;

  /// No description provided for @worldsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 mundo} other{{count} mundos}}'**
  String worldsCount(int count);

  /// No description provided for @starsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 estrella} other{{count} estrellas}}'**
  String starsCount(int count);

  /// No description provided for @constellationsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 constelación} other{{count} constelaciones}}'**
  String constellationsCount(int count);

  /// No description provided for @darkCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 apagado} other{{count} apagados}}'**
  String darkCount(int count);

  /// No description provided for @filterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get filterAll;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'El cielo está a oscuras'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Añade los mundos que estás recorriendo, los que terminaste y los que esperan. Cada videojuego es un mundo de Asobi.'**
  String get libraryEmptyBody;

  /// No description provided for @addFirstGame.
  ///
  /// In es, this message translates to:
  /// **'Añadir mi primer mundo'**
  String get addFirstGame;

  /// No description provided for @noWorldsHere.
  ///
  /// In es, this message translates to:
  /// **'Ningún mundo por aquí'**
  String get noWorldsHere;

  /// No description provided for @gameName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del mundo'**
  String get gameName;

  /// No description provided for @hoursPlayed.
  ///
  /// In es, this message translates to:
  /// **'Horas recorridas'**
  String get hoursPlayed;

  /// No description provided for @fieldPlatform.
  ///
  /// In es, this message translates to:
  /// **'Plataforma'**
  String get fieldPlatform;

  /// No description provided for @fieldGenres.
  ///
  /// In es, this message translates to:
  /// **'Géneros'**
  String get fieldGenres;

  /// No description provided for @searchResults.
  ///
  /// In es, this message translates to:
  /// **'Resultados'**
  String get searchResults;

  /// No description provided for @searchTrending.
  ///
  /// In es, this message translates to:
  /// **'Brillando este año'**
  String get searchTrending;

  /// No description provided for @noWorldNamed.
  ///
  /// In es, this message translates to:
  /// **'Ningún mundo se llama \"{query}\"'**
  String noWorldNamed(String query);

  /// No description provided for @searchNotConnected.
  ///
  /// In es, this message translates to:
  /// **'La búsqueda todavía no está conectada'**
  String get searchNotConnected;

  /// No description provided for @searchUnreachable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos llegar a Asobi'**
  String get searchUnreachable;

  /// No description provided for @searchNotConnectedBody.
  ///
  /// In es, this message translates to:
  /// **'Mientras tanto, puedes añadir tus mundos a mano.'**
  String get searchNotConnectedBody;

  /// No description provided for @igdbCredit.
  ///
  /// In es, this message translates to:
  /// **'Datos de IGDB.com'**
  String get igdbCredit;

  /// No description provided for @remove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get remove;

  /// No description provided for @removedSnack.
  ///
  /// In es, this message translates to:
  /// **'«{title}» salió de tu biblioteca'**
  String removedSnack(String title);

  /// No description provided for @hoursLabel.
  ///
  /// In es, this message translates to:
  /// **'Horas'**
  String get hoursLabel;

  /// No description provided for @progressLabel.
  ///
  /// In es, this message translates to:
  /// **'Progreso'**
  String get progressLabel;

  /// Under the hours in a game's progress ring, when no progress is set: the story's estimated length.
  ///
  /// In es, this message translates to:
  /// **'De unas {main}'**
  String progressAbout(String main);

  /// No description provided for @notesLabel.
  ///
  /// In es, this message translates to:
  /// **'Apuntes'**
  String get notesLabel;

  /// No description provided for @notesHint.
  ///
  /// In es, this message translates to:
  /// **'Qué te pareció, dónde quedaste, qué te falta…'**
  String get notesHint;

  /// No description provided for @controllerOfAsobi.
  ///
  /// In es, this message translates to:
  /// **'Controlador de Asobi'**
  String get controllerOfAsobi;

  /// No description provided for @usurpadoresTrophies.
  ///
  /// In es, this message translates to:
  /// **'Usurpadores · Trofeos'**
  String get usurpadoresTrophies;

  /// No description provided for @usurpadoresTitle.
  ///
  /// In es, this message translates to:
  /// **'Usurpadores'**
  String get usurpadoresTitle;

  /// No description provided for @skyOfAsobi.
  ///
  /// In es, this message translates to:
  /// **'El cielo de Asobi'**
  String get skyOfAsobi;

  /// No description provided for @revealedPct.
  ///
  /// In es, this message translates to:
  /// **'Revelado al {count} %'**
  String revealedPct(int count);

  /// No description provided for @vitrinaNearest.
  ///
  /// In es, this message translates to:
  /// **'El más cerca de revelarse'**
  String get vitrinaNearest;

  /// No description provided for @skyCardDark.
  ///
  /// In es, this message translates to:
  /// **'Al terminar un mundo se enciende la primera estrella.'**
  String get skyCardDark;

  /// No description provided for @starsInConstellations.
  ///
  /// In es, this message translates to:
  /// **'{stars} en {constellations}'**
  String starsInConstellations(String stars, String constellations);

  /// No description provided for @moreUsurpadores.
  ///
  /// In es, this message translates to:
  /// **'Más Usurpadores vienen en camino'**
  String get moreUsurpadores;

  /// No description provided for @skyThemes.
  ///
  /// In es, this message translates to:
  /// **'Temas del cielo'**
  String get skyThemes;

  /// No description provided for @skyThemesBody.
  ///
  /// In es, this message translates to:
  /// **'Se abren con Seron y se ven en todo Constelar.'**
  String get skyThemesBody;

  /// No description provided for @skyDark.
  ///
  /// In es, this message translates to:
  /// **'El cielo está a oscuras. Al terminar un mundo se enciende la primera estrella.'**
  String get skyDark;

  /// No description provided for @skyTapHint.
  ///
  /// In es, this message translates to:
  /// **'Toca una estrella para visitar su mundo'**
  String get skyTapHint;

  /// No description provided for @skySeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo el cielo'**
  String get skySeeAll;

  /// No description provided for @wanderingStar.
  ///
  /// In es, this message translates to:
  /// **'ESTRELLA ERRANTE'**
  String get wanderingStar;

  /// No description provided for @constellationOf.
  ///
  /// In es, this message translates to:
  /// **'CONSTELACIÓN DE {genre}'**
  String constellationOf(String genre);

  /// No description provided for @darkWorldLine.
  ///
  /// In es, this message translates to:
  /// **'Un mundo apagado. Termínalo y volverá a brillar.'**
  String get darkWorldLine;

  /// No description provided for @litOn.
  ///
  /// In es, this message translates to:
  /// **'Encendida el {date}'**
  String litOn(String date);

  /// No description provided for @visitWorld.
  ///
  /// In es, this message translates to:
  /// **'Visitar este mundo'**
  String get visitWorld;

  /// No description provided for @seronNeeded.
  ///
  /// In es, this message translates to:
  /// **'{amount}\nSeron'**
  String seronNeeded(String amount);

  /// No description provided for @unknownUsurpador.
  ///
  /// In es, this message translates to:
  /// **'Usurpador desconocido'**
  String get unknownUsurpador;

  /// No description provided for @trophyEarnedOn.
  ///
  /// In es, this message translates to:
  /// **'Trofeo ganado el {date}'**
  String trophyEarnedOn(String date);

  /// No description provided for @trophyToReveal.
  ///
  /// In es, this message translates to:
  /// **'Trofeo por revelar'**
  String get trophyToReveal;

  /// No description provided for @toRevealIt.
  ///
  /// In es, this message translates to:
  /// **'Para revelarlo'**
  String get toRevealIt;

  /// No description provided for @chaptersWaiting.
  ///
  /// In es, this message translates to:
  /// **'{count} capítulos esperan ser leídos'**
  String chaptersWaiting(int count);

  /// No description provided for @newUsurpador.
  ///
  /// In es, this message translates to:
  /// **'NUEVO USURPADOR'**
  String get newUsurpador;

  /// No description provided for @somethingCrosses.
  ///
  /// In es, this message translates to:
  /// **'ALGO CRUZA EL CIELO'**
  String get somethingCrosses;

  /// No description provided for @readStory.
  ///
  /// In es, this message translates to:
  /// **'Leer su historia'**
  String get readStory;

  /// No description provided for @travesiasTitle.
  ///
  /// In es, this message translates to:
  /// **'Travesías'**
  String get travesiasTitle;

  /// No description provided for @travesiasIntro.
  ///
  /// In es, this message translates to:
  /// **'Cada semana y cada mes, Tsuki abre un camino. Quien lo recorre entero se lleva su Seron.'**
  String get travesiasIntro;

  /// No description provided for @travesiasAllDone.
  ///
  /// In es, this message translates to:
  /// **'Todas cumplidas'**
  String get travesiasAllDone;

  /// No description provided for @travesiasToWin.
  ///
  /// In es, this message translates to:
  /// **'Por ganar'**
  String get travesiasToWin;

  /// No description provided for @travesiasDoneOf.
  ///
  /// In es, this message translates to:
  /// **'{done} de {total} cumplidas'**
  String travesiasDoneOf(int done, int total);

  /// No description provided for @thisWeek.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get thisWeek;

  /// No description provided for @thisMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get thisMonth;

  /// No description provided for @pastTravesias.
  ///
  /// In es, this message translates to:
  /// **'Travesías pasadas'**
  String get pastTravesias;

  /// No description provided for @wentOut.
  ///
  /// In es, this message translates to:
  /// **'Se apagó'**
  String get wentOut;

  /// No description provided for @completedLabel.
  ///
  /// In es, this message translates to:
  /// **'Cumplida'**
  String get completedLabel;

  /// No description provided for @lastDay.
  ///
  /// In es, this message translates to:
  /// **'Último día'**
  String get lastDay;

  /// No description provided for @daysLeft.
  ///
  /// In es, this message translates to:
  /// **'Quedan {count} días'**
  String daysLeft(int count);

  /// No description provided for @travesiaNotice.
  ///
  /// In es, this message translates to:
  /// **'Travesía cumplida · {title} · +{amount} Seron'**
  String travesiaNotice(String title, String amount);

  /// No description provided for @madTitle.
  ///
  /// In es, this message translates to:
  /// **'Madriguera'**
  String get madTitle;

  /// No description provided for @madFull.
  ///
  /// In es, this message translates to:
  /// **'La madriguera está llena. Empieza de nuevo desde un mundo para seguir.'**
  String get madFull;

  /// No description provided for @startHere.
  ///
  /// In es, this message translates to:
  /// **'Empezar aquí'**
  String get startHere;

  /// No description provided for @madHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un mundo para abrir sus similares. Mantén presionado para moverlo.'**
  String get madHint;

  /// No description provided for @madSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando {title} en IGDB…'**
  String madSearching(String title);

  /// No description provided for @madFullSunny.
  ///
  /// In es, this message translates to:
  /// **'La madriguera está llena. Empieza de nuevo desde un título para seguir.'**
  String get madFullSunny;

  /// No description provided for @madHintSunny.
  ///
  /// In es, this message translates to:
  /// **'Toca un título para abrir sus similares. Mantén presionado para moverlo.'**
  String get madHintSunny;

  /// No description provided for @madSearchingSunny.
  ///
  /// In es, this message translates to:
  /// **'Buscando {title} en TMDB…'**
  String madSearchingSunny(String title);

  /// No description provided for @madOfflineBodySunny.
  ///
  /// In es, this message translates to:
  /// **'No se pudo llegar a TMDB. Revisa tu internet e inténtalo de nuevo.'**
  String get madOfflineBodySunny;

  /// No description provided for @madNotConnectedBodySunny.
  ///
  /// In es, this message translates to:
  /// **'Cuando Constelar se conecte a TMDB, aquí aparecerán las películas y series similares.'**
  String get madNotConnectedBodySunny;

  /// No description provided for @madNotFoundTitleSunny.
  ///
  /// In es, this message translates to:
  /// **'No encontramos este título en TMDB'**
  String get madNotFoundTitleSunny;

  /// No description provided for @madNotFoundBodySunny.
  ///
  /// In es, this message translates to:
  /// **'Prueba con su nombre exacto, o búscalo desde la pestaña Buscar.'**
  String get madNotFoundBodySunny;

  /// No description provided for @madEmptyTitleSunny.
  ///
  /// In es, this message translates to:
  /// **'Sin títulos similares'**
  String get madEmptyTitleSunny;

  /// No description provided for @madEmptyBodySunny.
  ///
  /// In es, this message translates to:
  /// **'TMDB no conoce películas o series parecidas todavía.'**
  String get madEmptyBodySunny;

  /// No description provided for @titlesCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 título} other{{count} títulos}}'**
  String titlesCount(int count);

  /// No description provided for @madLoadingSunny.
  ///
  /// In es, this message translates to:
  /// **'Buscando similares…'**
  String get madLoadingSunny;

  /// No description provided for @madDeadEndSunny.
  ///
  /// In es, this message translates to:
  /// **'Sin similares'**
  String get madDeadEndSunny;

  /// No description provided for @madIdleSunny.
  ///
  /// In es, this message translates to:
  /// **'Toca para ver similares'**
  String get madIdleSunny;

  /// No description provided for @yourTitle.
  ///
  /// In es, this message translates to:
  /// **'Ir a tu título'**
  String get yourTitle;

  /// No description provided for @seeTitle.
  ///
  /// In es, this message translates to:
  /// **'Ver y añadir'**
  String get seeTitle;

  /// No description provided for @madSeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver toda la madriguera'**
  String get madSeeAll;

  /// No description provided for @madCenter.
  ///
  /// In es, this message translates to:
  /// **'Centrar en el elegido'**
  String get madCenter;

  /// No description provided for @madOfflineTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get madOfflineTitle;

  /// No description provided for @madOfflineBody.
  ///
  /// In es, this message translates to:
  /// **'No se pudo llegar a IGDB. Revisa tu internet e inténtalo de nuevo.'**
  String get madOfflineBody;

  /// No description provided for @madNotConnectedBody.
  ///
  /// In es, this message translates to:
  /// **'Cuando Constelar se conecte a IGDB, aquí aparecerán los mundos similares.'**
  String get madNotConnectedBody;

  /// No description provided for @madNotFoundTitle.
  ///
  /// In es, this message translates to:
  /// **'No encontramos este mundo en IGDB'**
  String get madNotFoundTitle;

  /// No description provided for @madNotFoundBody.
  ///
  /// In es, this message translates to:
  /// **'Prueba con su nombre exacto, o búscalo desde la pestaña Buscar.'**
  String get madNotFoundBody;

  /// No description provided for @madEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin mundos similares'**
  String get madEmptyTitle;

  /// No description provided for @madEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'IGDB no conoce mundos parecidos a este todavía.'**
  String get madEmptyBody;

  /// No description provided for @gamesCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 mundo} other{{count} mundos}}'**
  String gamesCount(int count);

  /// No description provided for @depthLabel.
  ///
  /// In es, this message translates to:
  /// **'Profundidad {count}'**
  String depthLabel(int count);

  /// No description provided for @madLoading.
  ///
  /// In es, this message translates to:
  /// **'Buscando similares…'**
  String get madLoading;

  /// No description provided for @madSimilarCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 similar} other{{count} similares}}'**
  String madSimilarCount(int count);

  /// No description provided for @madDeadEnd.
  ///
  /// In es, this message translates to:
  /// **'Sin similares'**
  String get madDeadEnd;

  /// No description provided for @madError.
  ///
  /// In es, this message translates to:
  /// **'No cargó · Toca para reintentar'**
  String get madError;

  /// No description provided for @madIdle.
  ///
  /// In es, this message translates to:
  /// **'Toca para ver similares'**
  String get madIdle;

  /// No description provided for @yourWorld.
  ///
  /// In es, this message translates to:
  /// **'Ir a tu mundo'**
  String get yourWorld;

  /// No description provided for @seeGame.
  ///
  /// In es, this message translates to:
  /// **'Ver y añadir'**
  String get seeGame;

  /// No description provided for @statsTitle.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get statsTitle;

  /// No description provided for @statsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tus mundos, en números'**
  String get statsSubtitle;

  /// No description provided for @statsStarsByMonth.
  ///
  /// In es, this message translates to:
  /// **'Estrellas por mes'**
  String get statsStarsByMonth;

  /// No description provided for @statsHoursByConstellation.
  ///
  /// In es, this message translates to:
  /// **'Horas por constelación'**
  String get statsHoursByConstellation;

  /// No description provided for @statsHoursNote.
  ///
  /// In es, this message translates to:
  /// **'Un mundo suma en cada uno de sus géneros.'**
  String get statsHoursNote;

  /// No description provided for @statsHoursByGenreA11y.
  ///
  /// In es, this message translates to:
  /// **'Horas por género'**
  String get statsHoursByGenreA11y;

  /// No description provided for @statsByStatus.
  ///
  /// In es, this message translates to:
  /// **'Tus mundos por estado'**
  String get statsByStatus;

  /// No description provided for @statsByStatusA11y.
  ///
  /// In es, this message translates to:
  /// **'Mundos por estado'**
  String get statsByStatusA11y;

  /// No description provided for @statsPlatforms.
  ///
  /// In es, this message translates to:
  /// **'Dónde los cruzas'**
  String get statsPlatforms;

  /// No description provided for @statsPlatformsA11y.
  ///
  /// In es, this message translates to:
  /// **'Mundos por plataforma'**
  String get statsPlatformsA11y;

  /// No description provided for @statsSeronSources.
  ///
  /// In es, this message translates to:
  /// **'De dónde viene tu Seron'**
  String get statsSeronSources;

  /// No description provided for @statsSeronSourcesA11y.
  ///
  /// In es, this message translates to:
  /// **'Seron por fuente'**
  String get statsSeronSourcesA11y;

  /// No description provided for @statsWorldsLabel.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{mundo} other{mundos}}'**
  String statsWorldsLabel(int count);

  /// No description provided for @statsStarsLabel.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{estrella} other{estrellas}}'**
  String statsStarsLabel(int count);

  /// No description provided for @statsInTotal.
  ///
  /// In es, this message translates to:
  /// **'en total'**
  String get statsInTotal;

  /// No description provided for @statsFinishRate.
  ///
  /// In es, this message translates to:
  /// **'de lo que empiezas, lo terminas'**
  String get statsFinishRate;

  /// No description provided for @statsLongest.
  ///
  /// In es, this message translates to:
  /// **'El mundo más largo'**
  String get statsLongest;

  /// No description provided for @statsAverageRating.
  ///
  /// In es, this message translates to:
  /// **'Tu nota promedio'**
  String get statsAverageRating;

  /// No description provided for @yourSeron.
  ///
  /// In es, this message translates to:
  /// **'Tu Seron'**
  String get yourSeron;

  /// No description provided for @statsNoneInYear.
  ///
  /// In es, this message translates to:
  /// **'Ninguna en los últimos 12 meses'**
  String get statsNoneInYear;

  /// No description provided for @statsByMonthA11y.
  ///
  /// In es, this message translates to:
  /// **'Por mes, últimos 12 meses. {detail}'**
  String statsByMonthA11y(String detail);

  /// No description provided for @statsOthers.
  ///
  /// In es, this message translates to:
  /// **'Otros'**
  String get statsOthers;

  /// No description provided for @statsNoPlatform.
  ///
  /// In es, this message translates to:
  /// **'Sin plataforma'**
  String get statsNoPlatform;

  /// No description provided for @seronSourceMundo.
  ///
  /// In es, this message translates to:
  /// **'Mundos añadidos'**
  String get seronSourceMundo;

  /// No description provided for @seronSourceHoras.
  ///
  /// In es, this message translates to:
  /// **'Horas'**
  String get seronSourceHoras;

  /// No description provided for @seronSourceEstrella.
  ///
  /// In es, this message translates to:
  /// **'Estrellas'**
  String get seronSourceEstrella;

  /// No description provided for @seronSourceCompleto.
  ///
  /// In es, this message translates to:
  /// **'100 %'**
  String get seronSourceCompleto;

  /// No description provided for @seronSourceTravesia.
  ///
  /// In es, this message translates to:
  /// **'Travesías'**
  String get seronSourceTravesia;

  /// No description provided for @seronSourceRacha.
  ///
  /// In es, this message translates to:
  /// **'Rachas'**
  String get seronSourceRacha;

  /// No description provided for @statsCardOpen.
  ///
  /// In es, this message translates to:
  /// **'Tus mundos en números'**
  String get statsCardOpen;

  /// No description provided for @statsOpensWith.
  ///
  /// In es, this message translates to:
  /// **'Completas con {amount} Seron'**
  String statsOpensWith(String amount);

  /// No description provided for @statsCardGlimpse.
  ///
  /// In es, this message translates to:
  /// **'{hours} · terminas el {count} % de lo que empiezas'**
  String statsCardGlimpse(String hours, int count);

  /// No description provided for @statsCardLocked.
  ///
  /// In es, this message translates to:
  /// **'Horas por constelación, estrellas por mes y de dónde viene tu Seron.'**
  String get statsCardLocked;

  /// No description provided for @avatarWearing.
  ///
  /// In es, this message translates to:
  /// **'Es tu retrato'**
  String get avatarWearing;

  /// No description provided for @avatarUse.
  ///
  /// In es, this message translates to:
  /// **'Usar su rostro como retrato'**
  String get avatarUse;

  /// No description provided for @revealWear.
  ///
  /// In es, this message translates to:
  /// **'Usar como retrato'**
  String get revealWear;

  /// No description provided for @avatarNoFace.
  ///
  /// In es, this message translates to:
  /// **'Sin rostro aún: el primer Usurpador ganado le dará el suyo.'**
  String get avatarNoFace;

  /// No description provided for @avatarSkyWorlds.
  ///
  /// In es, this message translates to:
  /// **'Constelación de {month}: {count, plural, =1{1 mundo terminado} other{{count} mundos terminados}}'**
  String avatarSkyWorlds(String month, int count);

  /// No description provided for @avatarSkySeen.
  ///
  /// In es, this message translates to:
  /// **'Constelación de {month}: {count, plural, =1{1 obra vista} other{{count} obras vistas}}'**
  String avatarSkySeen(String month, int count);

  /// No description provided for @rachaDaysInARow.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día seguido} other{{count} días seguidos}}'**
  String rachaDaysInARow(int count);

  /// No description provided for @rachaTodayCounts.
  ///
  /// In es, this message translates to:
  /// **'Hoy ya cuenta. Mañana, otro paso, y no se apaga.'**
  String get rachaTodayCounts;

  /// No description provided for @rachaRelight.
  ///
  /// In es, this message translates to:
  /// **'Un avance en cualquier mundo, o algo visto bajo Sunny, la vuelve a encender.'**
  String get rachaRelight;

  /// No description provided for @rachaUntilMidnight.
  ///
  /// In es, this message translates to:
  /// **'Hoy todavía no cuenta: queda hasta medianoche.'**
  String get rachaUntilMidnight;

  /// No description provided for @rachaLore.
  ///
  /// In es, this message translates to:
  /// **'Cada día que un Controlador avanza en un mundo, o mira algo bajo Sunny, la luz sube sin cortarse. Tsuki y Sunny guardan la misma llama: mientras más días seguidos, más hondo arde.'**
  String get rachaLore;

  /// No description provided for @rachaBest.
  ///
  /// In es, this message translates to:
  /// **'Mejor racha: {count, plural, =1{1 día} other{{count} días}}'**
  String rachaBest(int count);

  /// No description provided for @rachaDaysLeft.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{falta 1 día} other{faltan {count} días}}'**
  String rachaDaysLeft(int count);

  /// No description provided for @rachaWeek.
  ///
  /// In es, this message translates to:
  /// **'Últimos 7 días'**
  String get rachaWeek;

  /// No description provided for @rachaMilestones.
  ///
  /// In es, this message translates to:
  /// **'Hitos'**
  String get rachaMilestones;

  /// No description provided for @rachaAtRisk.
  ///
  /// In es, this message translates to:
  /// **'Racha de {count, plural, =1{1 día} other{{count} días}}: hoy todavía no cuenta'**
  String rachaAtRisk(int count);

  /// No description provided for @rachaMilestoneDays.
  ///
  /// In es, this message translates to:
  /// **'{count} días'**
  String rachaMilestoneDays(int count);

  /// No description provided for @rachaSparksTitle.
  ///
  /// In es, this message translates to:
  /// **'Hoy la encendió'**
  String get rachaSparksTitle;

  /// No description provided for @rachaSparkHours.
  ///
  /// In es, this message translates to:
  /// **'+{hours}'**
  String rachaSparkHours(String hours);

  /// No description provided for @rachaSparkStar.
  ///
  /// In es, this message translates to:
  /// **'Estrella'**
  String get rachaSparkStar;

  /// No description provided for @rachaSparkFull.
  ///
  /// In es, this message translates to:
  /// **'100 %'**
  String get rachaSparkFull;

  /// No description provided for @rachaSparkSeen.
  ///
  /// In es, this message translates to:
  /// **'Vista'**
  String get rachaSparkSeen;

  /// No description provided for @rachaSparkAgain.
  ///
  /// In es, this message translates to:
  /// **'Otra vez'**
  String get rachaSparkAgain;

  /// No description provided for @rachaSparkEpisodes.
  ///
  /// In es, this message translates to:
  /// **'Episodios'**
  String get rachaSparkEpisodes;

  /// No description provided for @rachaSparksMore.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{y 1 más} other{y {count} más}}'**
  String rachaSparksMore(int count);

  /// No description provided for @rachaDayLit.
  ///
  /// In es, this message translates to:
  /// **'{day}: con avance'**
  String rachaDayLit(String day);

  /// No description provided for @rachaDayDark.
  ///
  /// In es, this message translates to:
  /// **'{day}: sin avance'**
  String rachaDayDark(String day);

  /// No description provided for @rachaKindleTitle.
  ///
  /// In es, this message translates to:
  /// **'Para encenderla hoy'**
  String get rachaKindleTitle;

  /// No description provided for @rachaKindleHour.
  ///
  /// In es, this message translates to:
  /// **'+1 h'**
  String get rachaKindleHour;

  /// No description provided for @toNextLevel.
  ///
  /// In es, this message translates to:
  /// **'{amount} para Nv. {count}'**
  String toNextLevel(String amount, int count);

  /// No description provided for @levelUp.
  ///
  /// In es, this message translates to:
  /// **'Subiste a Nv. {count}'**
  String levelUp(int count);

  /// No description provided for @rankUpTitle.
  ///
  /// In es, this message translates to:
  /// **'NUEVO RANGO'**
  String get rankUpTitle;

  /// No description provided for @rankUpFrame.
  ///
  /// In es, this message translates to:
  /// **'Tu rango abrió el marco «{frame}».'**
  String rankUpFrame(String frame);

  /// No description provided for @wearFrame.
  ///
  /// In es, this message translates to:
  /// **'Ponérmelo'**
  String get wearFrame;

  /// No description provided for @frameLabel.
  ///
  /// In es, this message translates to:
  /// **'Marco'**
  String get frameLabel;

  /// No description provided for @frameLuz.
  ///
  /// In es, this message translates to:
  /// **'Luz'**
  String get frameLuz;

  /// No description provided for @frameOrbita.
  ///
  /// In es, this message translates to:
  /// **'Órbita'**
  String get frameOrbita;

  /// No description provided for @frameBrujula.
  ///
  /// In es, this message translates to:
  /// **'Brújula'**
  String get frameBrujula;

  /// No description provided for @frameArchivo.
  ///
  /// In es, this message translates to:
  /// **'Archivo'**
  String get frameArchivo;

  /// No description provided for @frameConstelacion.
  ///
  /// In es, this message translates to:
  /// **'Constelación'**
  String get frameConstelacion;

  /// No description provided for @frameHeraldo.
  ///
  /// In es, this message translates to:
  /// **'Heraldo'**
  String get frameHeraldo;

  /// No description provided for @frameBrasa.
  ///
  /// In es, this message translates to:
  /// **'Brasa'**
  String get frameBrasa;

  /// No description provided for @storyComing.
  ///
  /// In es, this message translates to:
  /// **'Su historia todavía se está escribiendo.'**
  String get storyComing;

  /// No description provided for @seeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get seeAll;

  /// No description provided for @seeMore.
  ///
  /// In es, this message translates to:
  /// **'Ver más'**
  String get seeMore;

  /// No description provided for @reqSolen.
  ///
  /// In es, this message translates to:
  /// **'Junta {amount} Solen'**
  String reqSolen(String amount);

  /// No description provided for @reqSeen.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Mira una película o serie hasta el final} other{Mira {count} películas o series hasta el final}}'**
  String reqSeen(int count);

  /// No description provided for @reqSeenGenre.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Mira una película o serie de {genre}} other{Mira {count} películas o series de {genre}}}'**
  String reqSeenGenre(int count, String genre);

  /// No description provided for @reqSeries.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Termina una serie} other{Termina {count} series}}'**
  String reqSeries(int count);

  /// No description provided for @reqWatched.
  ///
  /// In es, this message translates to:
  /// **'Suma {count} horas de películas y series'**
  String reqWatched(int count);

  /// No description provided for @vitrinaIntro.
  ///
  /// In es, this message translates to:
  /// **'Los de Tsuki se revelan con Seron; los de Sunny, con Solen. Los más raros piden algo más.'**
  String get vitrinaIntro;

  /// No description provided for @revealSeeOthers.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Ver el otro en la vitrina} other{Ver los otros {count} en la vitrina}}'**
  String revealSeeOthers(int count);

  /// No description provided for @cronicaTitle.
  ///
  /// In es, this message translates to:
  /// **'Crónica de Constelar'**
  String get cronicaTitle;

  /// No description provided for @cronicaIntro.
  ///
  /// In es, this message translates to:
  /// **'Los vitrales de Sora: cada nivel enciende un capítulo.'**
  String get cronicaIntro;

  /// No description provided for @cronicaProgress.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total} capítulos encendidos'**
  String cronicaProgress(int count, int total);

  /// No description provided for @cronicaNext.
  ///
  /// In es, this message translates to:
  /// **'El capítulo {number} se enciende en el Nv. {level}: te faltan {seron} Seron'**
  String cronicaNext(int number, int level, String seron);

  /// No description provided for @tomoLabel.
  ///
  /// In es, this message translates to:
  /// **'Tomo {numeral}'**
  String tomoLabel(String numeral);

  /// No description provided for @chapterLabel.
  ///
  /// In es, this message translates to:
  /// **'Capítulo {count}'**
  String chapterLabel(int count);

  /// No description provided for @chapterLocked.
  ///
  /// In es, this message translates to:
  /// **'Se enciende en Nv. {count}'**
  String chapterLocked(int count);

  /// No description provided for @storySealed.
  ///
  /// In es, this message translates to:
  /// **'Lo que la historia le debe se lee cuando se encienda el capítulo {number} de la Crónica, en el Nv. {level}.'**
  String storySealed(int number, int level);

  /// No description provided for @storyFromCronica.
  ///
  /// In es, this message translates to:
  /// **'Capítulo {number} de la Crónica'**
  String storyFromCronica(int number);

  /// No description provided for @storySealedPared.
  ///
  /// In es, this message translates to:
  /// **'Lo que vivió en Sunny se lee cuando se ilumine el capítulo {number} de la pared blanca, en el Nv. {level} de Sunny.'**
  String storySealedPared(int number, int level);

  /// No description provided for @storyFromPared.
  ///
  /// In es, this message translates to:
  /// **'Capítulo {number} de la pared blanca'**
  String storyFromPared(int number);

  /// No description provided for @claseLabel.
  ///
  /// In es, this message translates to:
  /// **'Clase'**
  String get claseLabel;

  /// No description provided for @poderLabel.
  ///
  /// In es, this message translates to:
  /// **'Poder'**
  String get poderLabel;

  /// No description provided for @linajeLabel.
  ///
  /// In es, this message translates to:
  /// **'Linaje'**
  String get linajeLabel;

  /// No description provided for @claseOf.
  ///
  /// In es, this message translates to:
  /// **'{id, select, nekros{Primigenio} valthor{Caballero infernal} astraeus{Archimago} thanatos{Segador} celes{Hechicero} aurelia{Paladina del alba} lyra{Clériga astral} caelum{Bardo} malakor{Nigromante} kargoth{Señor de la guerra} ignis_vrak{Coloso} lilith{Bruja} valkan{Paladín caído} vaelor{Clérigo de sangre} ignis_umbra{Asesino doble} kaelen{Asesino} kitsune{Ilusionista} vectron{Centinela} midas{Buscador} kurogane{Monje de puño} pyros{Brujo} gorgoroth{Herrero de guerra} anselmo{Bruto} ironclad{Guardián} ragnar{Bárbaro} akane{Danzarina del abanico} ares_x{Centinela} jadkar{Lancero} kael{Tecnomaga} kaida{Druida} khora{Artificiera} nerida{Bruja del mar} ren{Ronin} sora{Mística} vanguard{Tirador} vespera{Asesina} vulkan{Bárbaro} amaya{Mística guardiana} tatsu{Artista marcial} afelio{El que mira} other{}}'**
  String claseOf(String id);

  /// No description provided for @poderName.
  ///
  /// In es, this message translates to:
  /// **'{poder, select, cosmico{Cósmico} infernal{Infernal} necromancia{Necromancia} abismo{Abismo} sangre{Sangre} sagrado{Sagrado} sombra{Sombra} tecnomancia{Tecnomancia} naturaleza{Naturaleza} bestial{Bestial} ilusion{Ilusión} forja{Forja} memoria{Memoria} jade{Jade} inframundo{Inframundo} fin{Fin} reliquia{Reliquia} trueque{Trueque} calcinacion{Calcinación} other{}}'**
  String poderName(String poder);

  /// No description provided for @linajeName.
  ///
  /// In es, this message translates to:
  /// **'{linaje, select, humano{Humano} astral{Astral} cornudo{Cornudo} escamado{Escamado} driade{Dríade} bestial{Bestial} forjado{Forjado} draconido{Dracónido} cristalino{Cristalino} infernal{Infernal} alado{Alado} noMuerto{No muerto} sombrio{Sombrío} dual{Dual} sangriento{Sangriento} oni{Medio oni} chispa{Chispa} other{}}'**
  String linajeName(String linaje);

  /// No description provided for @cronicaGoOn.
  ///
  /// In es, this message translates to:
  /// **'Seguir leyendo'**
  String get cronicaGoOn;

  /// No description provided for @cronicaGoesOn.
  ///
  /// In es, this message translates to:
  /// **'Su historia sigue aquí'**
  String get cronicaGoesOn;

  /// No description provided for @nextChapter.
  ///
  /// In es, this message translates to:
  /// **'Siguiente capítulo'**
  String get nextChapter;

  /// No description provided for @previousChapter.
  ///
  /// In es, this message translates to:
  /// **'Anterior'**
  String get previousChapter;

  /// No description provided for @levelGiftStar.
  ///
  /// In es, this message translates to:
  /// **'Tu anillo ganó una estrella'**
  String get levelGiftStar;

  /// No description provided for @levelGiftChapter.
  ///
  /// In es, this message translates to:
  /// **'Se encendió un capítulo de la Crónica'**
  String get levelGiftChapter;

  /// No description provided for @paredTitle.
  ///
  /// In es, this message translates to:
  /// **'La pared blanca'**
  String get paredTitle;

  /// No description provided for @paredIntro.
  ///
  /// In es, this message translates to:
  /// **'La Crónica de Sunny, contada por quienes se sentaron a mirar. Cada nivel de Sunny ilumina un poco más.'**
  String get paredIntro;

  /// No description provided for @paredProgress.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total} capítulos iluminados'**
  String paredProgress(int count, int total);

  /// No description provided for @paredNext.
  ///
  /// In es, this message translates to:
  /// **'El capítulo {number} se ilumina en el Nv. {level} de Sunny: te faltan {solen} Solen'**
  String paredNext(int number, int level, String solen);

  /// No description provided for @paredLocked.
  ///
  /// In es, this message translates to:
  /// **'Se ilumina en el Nv. {count} de Sunny'**
  String paredLocked(int count);

  /// No description provided for @paredSit.
  ///
  /// In es, this message translates to:
  /// **'Sentarse a mirar'**
  String get paredSit;

  /// No description provided for @paredGoOn.
  ///
  /// In es, this message translates to:
  /// **'Seguir mirando'**
  String get paredGoOn;

  /// No description provided for @paredAgain.
  ///
  /// In es, this message translates to:
  /// **'Volver a mirar'**
  String get paredAgain;

  /// No description provided for @paredLightDown.
  ///
  /// In es, this message translates to:
  /// **'Bajar la luz'**
  String get paredLightDown;

  /// No description provided for @paredLightUp.
  ///
  /// In es, this message translates to:
  /// **'Subir la luz'**
  String get paredLightUp;

  /// No description provided for @paredToCronica.
  ///
  /// In es, this message translates to:
  /// **'La otra mitad se cuenta en los vitrales de Tsuki'**
  String get paredToCronica;

  /// No description provided for @paredReadLast.
  ///
  /// In es, this message translates to:
  /// **'Leer «La piedra del medio»'**
  String get paredReadLast;

  /// No description provided for @cronicaToPared.
  ///
  /// In es, this message translates to:
  /// **'La otra mitad se cuenta en la pared blanca de Sunny'**
  String get cronicaToPared;

  /// No description provided for @chapterUnread.
  ///
  /// In es, this message translates to:
  /// **'Sin leer'**
  String get chapterUnread;

  /// No description provided for @levelGiftPared.
  ///
  /// In es, this message translates to:
  /// **'Se iluminó un capítulo en la pared blanca'**
  String get levelGiftPared;

  /// No description provided for @lazosTitle.
  ///
  /// In es, this message translates to:
  /// **'Lazos'**
  String get lazosTitle;

  /// No description provided for @lazosIntro.
  ///
  /// In es, this message translates to:
  /// **'Historias entre dos Usurpadores, fuera de la Crónica. Se abren al tener a los dos.'**
  String get lazosIntro;

  /// No description provided for @lazosProgress.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total} lazos abiertos'**
  String lazosProgress(int count, int total);

  /// No description provided for @lazoBetween.
  ///
  /// In es, this message translates to:
  /// **'{a} y {b}'**
  String lazoBetween(String a, String b);

  /// No description provided for @lazoLockedRarity.
  ///
  /// In es, this message translates to:
  /// **'Se abre al ganar a un Usurpador {rarity}'**
  String lazoLockedRarity(String rarity);

  /// No description provided for @lazoLockedBoth.
  ///
  /// In es, this message translates to:
  /// **'Se abre al tener a los dos Usurpadores'**
  String get lazoLockedBoth;

  /// No description provided for @lazoAmor.
  ///
  /// In es, this message translates to:
  /// **'Amor'**
  String get lazoAmor;

  /// No description provided for @lazoFamilia.
  ///
  /// In es, this message translates to:
  /// **'Familia'**
  String get lazoFamilia;

  /// No description provided for @lazoRivalidad.
  ///
  /// In es, this message translates to:
  /// **'Rivalidad'**
  String get lazoRivalidad;

  /// No description provided for @lazoMaestro.
  ///
  /// In es, this message translates to:
  /// **'Maestro y discípulo'**
  String get lazoMaestro;

  /// No description provided for @lazoDeuda.
  ///
  /// In es, this message translates to:
  /// **'Deuda'**
  String get lazoDeuda;

  /// No description provided for @lazoPacto.
  ///
  /// In es, this message translates to:
  /// **'Pacto'**
  String get lazoPacto;

  /// No description provided for @lazosMap.
  ///
  /// In es, this message translates to:
  /// **'Mapa de lazos'**
  String get lazosMap;

  /// No description provided for @lazosMapTab.
  ///
  /// In es, this message translates to:
  /// **'Mapa'**
  String get lazosMapTab;

  /// No description provided for @lazosMapIntro.
  ///
  /// In es, this message translates to:
  /// **'Quién es quién para los demás. Toca a uno para ver lo que lo une al resto. Una línea se enciende al tener a los dos.'**
  String get lazosMapIntro;

  /// No description provided for @lazosSeeOne.
  ///
  /// In es, this message translates to:
  /// **'Ver su historia'**
  String get lazosSeeOne;

  /// No description provided for @lazoLockedTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin abrir'**
  String get lazoLockedTitle;

  /// No description provided for @duelosTitle.
  ///
  /// In es, this message translates to:
  /// **'Duelos'**
  String get duelosTitle;

  /// No description provided for @duelosIntro.
  ///
  /// In es, this message translates to:
  /// **'Dos frente a frente: por qué pelean y cómo terminó. En un duelo nadie muere.'**
  String get duelosIntro;

  /// No description provided for @dueloNoWinner.
  ///
  /// In es, this message translates to:
  /// **'Sin ganador'**
  String get dueloNoWinner;

  /// No description provided for @hermandadesTitle.
  ///
  /// In es, this message translates to:
  /// **'Hermandades'**
  String get hermandadesTitle;

  /// No description provided for @hermandadesIntro.
  ///
  /// In es, this message translates to:
  /// **'Grupos con una historia propia. Se abre al tenerlos a todos.'**
  String get hermandadesIntro;

  /// No description provided for @lazosMapSunny.
  ///
  /// In es, this message translates to:
  /// **'Los de Sunny'**
  String get lazosMapSunny;

  /// No description provided for @lazosMapTsuki.
  ///
  /// In es, this message translates to:
  /// **'Los de Tsuki'**
  String get lazosMapTsuki;

  /// No description provided for @casaTsuki.
  ///
  /// In es, this message translates to:
  /// **'Pertenece a Tsuki'**
  String get casaTsuki;

  /// No description provided for @casaSunny.
  ///
  /// In es, this message translates to:
  /// **'Pertenece a Sunny'**
  String get casaSunny;

  /// No description provided for @duelosProgress.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total} duelos reunidos'**
  String duelosProgress(int count, int total);

  /// No description provided for @hermandadesProgress.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total} hermandades completas'**
  String hermandadesProgress(int count, int total);

  /// No description provided for @dueloWinner.
  ///
  /// In es, this message translates to:
  /// **'Ganó {name}'**
  String dueloWinner(String name);

  /// No description provided for @hermandadMissing.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Falta 1 Usurpador} other{Faltan {count} Usurpadores}}'**
  String hermandadMissing(int count);

  /// No description provided for @loreSealed.
  ///
  /// In es, this message translates to:
  /// **'Se lee cuando se encienda el capítulo {number} de la Crónica, en el Nv. {level}.'**
  String loreSealed(int number, int level);

  /// No description provided for @transcendTitle.
  ///
  /// In es, this message translates to:
  /// **'Trascendencia'**
  String get transcendTitle;

  /// No description provided for @transcendCardLocked.
  ///
  /// In es, this message translates to:
  /// **'Nv. 1000 en Tsuki y en Sunny · el plano etéreo.'**
  String get transcendCardLocked;

  /// No description provided for @transcendCardOpen.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al nivel máximo en los dos mundos. Puedes trascender.'**
  String get transcendCardOpen;

  /// No description provided for @transcendIntro.
  ///
  /// In es, this message translates to:
  /// **'Casi nadie llega. Para trascender, un Controlador tiene que llevar Tsuki y Sunny al Nv. 1000: cientos de mundos cruzados y miles de mundos mirados. Quien lo logra sube al plano etéreo y se vuelve Usurpador, y elige de dónde tomará su poder. Este es un regalo para quienes se comprometen de verdad: a quien lo solicite se le creará un Usurpador propio, con su forma, su clase, su poder y su linaje.'**
  String get transcendIntro;

  /// No description provided for @transcendLocked.
  ///
  /// In es, this message translates to:
  /// **'Tsuki va en el Nv. {tsuki} y Sunny en el Nv. {sunny}. Los dos tienen que llegar al 1000.'**
  String transcendLocked(int tsuki, int sunny);

  /// No description provided for @transcendRequest.
  ///
  /// In es, this message translates to:
  /// **'Solicitar mi transformación'**
  String get transcendRequest;

  /// No description provided for @transcendCopied.
  ///
  /// In es, this message translates to:
  /// **'Solicitud copiada. Envíala para que creemos tu Usurpador.'**
  String get transcendCopied;

  /// No description provided for @transcendSendTo.
  ///
  /// In es, this message translates to:
  /// **'Envíala a {contact}'**
  String transcendSendTo(String contact);

  /// No description provided for @transcendRequestBody.
  ///
  /// In es, this message translates to:
  /// **'Solicitud de trascendencia · Tsuki Nv. {level} · {seron} Seron · {stars} estrellas · Sunny Nv. {sunnyLevel} · {solen} Solen · Poder: {source} · {date}'**
  String transcendRequestBody(
    String level,
    String seron,
    String stars,
    String sunnyLevel,
    String solen,
    String source,
    String date,
  );

  /// No description provided for @transcendReadChapter.
  ///
  /// In es, this message translates to:
  /// **'Leer «Trascender»'**
  String get transcendReadChapter;

  /// No description provided for @historyTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get historyTitle;

  /// No description provided for @historyAdded.
  ///
  /// In es, this message translates to:
  /// **'Entró a tu biblioteca · {status}'**
  String historyAdded(String status);

  /// No description provided for @historyArrived.
  ///
  /// In es, this message translates to:
  /// **'Entró a tu biblioteca'**
  String get historyArrived;

  /// No description provided for @historyStatus.
  ///
  /// In es, this message translates to:
  /// **'Pasó a {status}'**
  String historyStatus(String status);

  /// No description provided for @timelineSpanUnderDay.
  ///
  /// In es, this message translates to:
  /// **'Menos de un día'**
  String get timelineSpanUnderDay;

  /// No description provided for @timelineSpanDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día} other{{count} días}}'**
  String timelineSpanDays(int count);

  /// No description provided for @timelineSpanWeeks.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 semana} other{{count} semanas}}'**
  String timelineSpanWeeks(int count);

  /// No description provided for @timelineSpanMonths.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 mes} other{{count} meses}}'**
  String timelineSpanMonths(int count);

  /// No description provided for @timelineSpanYears.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 año} other{{count} años}}'**
  String timelineSpanYears(int count);

  /// No description provided for @timelineToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get timelineToday;

  /// No description provided for @timelineUnknown.
  ///
  /// In es, this message translates to:
  /// **'Antes del historial'**
  String get timelineUnknown;

  /// No description provided for @timelineSemantics.
  ///
  /// In es, this message translates to:
  /// **'Línea de tiempo: {spans}'**
  String timelineSemantics(String spans);

  /// No description provided for @historyReview.
  ///
  /// In es, this message translates to:
  /// **'Escribiste una reseña'**
  String get historyReview;

  /// No description provided for @historyShowAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo ({count})'**
  String historyShowAll(int count);

  /// No description provided for @historyShowLess.
  ///
  /// In es, this message translates to:
  /// **'Ver menos'**
  String get historyShowLess;

  /// No description provided for @reviewsTitle.
  ///
  /// In es, this message translates to:
  /// **'Reseñas'**
  String get reviewsTitle;

  /// No description provided for @reviewsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no escribiste ninguna reseña de este mundo.'**
  String get reviewsEmpty;

  /// No description provided for @writeReview.
  ///
  /// In es, this message translates to:
  /// **'Escribir reseña'**
  String get writeReview;

  /// No description provided for @editReview.
  ///
  /// In es, this message translates to:
  /// **'Editar reseña'**
  String get editReview;

  /// No description provided for @reviewHint.
  ///
  /// In es, this message translates to:
  /// **'¿Qué te pareció? (opcional)'**
  String get reviewHint;

  /// No description provided for @reviewWhile.
  ///
  /// In es, this message translates to:
  /// **'{date} · {status}'**
  String reviewWhile(String date, String status);

  /// No description provided for @reviewDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar reseña'**
  String get reviewDelete;

  /// No description provided for @reviewDeleted.
  ///
  /// In es, this message translates to:
  /// **'Reseña borrada'**
  String get reviewDeleted;

  /// No description provided for @releaseUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Sale el {date}'**
  String releaseUpcoming(String date);

  /// No description provided for @releasesTitle.
  ///
  /// In es, this message translates to:
  /// **'Lanzamiento'**
  String get releasesTitle;

  /// No description provided for @releasesBody.
  ///
  /// In es, this message translates to:
  /// **'Cuándo salió en cada plataforma.'**
  String get releasesBody;

  /// No description provided for @releaseUnknown.
  ///
  /// In es, this message translates to:
  /// **'Sin fecha'**
  String get releaseUnknown;

  /// No description provided for @accountTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get accountTitle;

  /// No description provided for @accountPitch.
  ///
  /// In es, this message translates to:
  /// **'Guarda tu biblioteca en la nube y recupérala en cualquier teléfono.'**
  String get accountPitch;

  /// No description provided for @signInGoogle.
  ///
  /// In es, this message translates to:
  /// **'Ingresar con Google'**
  String get signInGoogle;

  /// No description provided for @signOut.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get signOut;

  /// No description provided for @syncing.
  ///
  /// In es, this message translates to:
  /// **'Guardando en la nube…'**
  String get syncing;

  /// No description provided for @synced.
  ///
  /// In es, this message translates to:
  /// **'Todo guardado en la nube'**
  String get synced;

  /// No description provided for @syncFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo sincronizar. Toca para reintentar.'**
  String get syncFailed;

  /// No description provided for @syncNow.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar ahora'**
  String get syncNow;

  /// No description provided for @signInFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo ingresar con Google'**
  String get signInFailed;

  /// No description provided for @moreOptions.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get moreOptions;

  /// No description provided for @retireFrom.
  ///
  /// In es, this message translates to:
  /// **'Quitar de {status}'**
  String retireFrom(String status);

  /// No description provided for @addToBoveda.
  ///
  /// In es, this message translates to:
  /// **'Añadir a una bóveda'**
  String get addToBoveda;

  /// No description provided for @addToBovedaHint.
  ///
  /// In es, this message translates to:
  /// **'Una habitación donde el tiempo se detiene'**
  String get addToBovedaHint;

  /// No description provided for @bovedasTitle.
  ///
  /// In es, this message translates to:
  /// **'Bóvedas'**
  String get bovedasTitle;

  /// No description provided for @bovedasIntro.
  ///
  /// In es, this message translates to:
  /// **'Una bóveda es una habitación donde el tiempo se detiene. Guarda en ellas los mundos que quieres volver a contemplar.'**
  String get bovedasIntro;

  /// No description provided for @bovedasEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes bóvedas.'**
  String get bovedasEmpty;

  /// No description provided for @bovedaNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva bóveda'**
  String get bovedaNew;

  /// No description provided for @bovedaNameHint.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la bóveda'**
  String get bovedaNameHint;

  /// No description provided for @bovedaCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear'**
  String get bovedaCreate;

  /// No description provided for @bovedaEmpty.
  ///
  /// In es, this message translates to:
  /// **'Esta bóveda está vacía. Toca «Añadir» y elige qué mundos guarda.'**
  String get bovedaEmpty;

  /// No description provided for @bovedaWorlds.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Vacía} =1{1 mundo} other{{count} mundos}}'**
  String bovedaWorlds(int count);

  /// No description provided for @bovedaTitles.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Vacía} =1{1 título} other{{count} títulos}}'**
  String bovedaTitles(int count);

  /// No description provided for @bovedasIntroSunny.
  ///
  /// In es, this message translates to:
  /// **'Una bóveda es una habitación donde el tiempo se detiene. Guarda en ellas las películas y series que quieres volver a contemplar.'**
  String get bovedasIntroSunny;

  /// No description provided for @bovedaEmptySunny.
  ///
  /// In es, this message translates to:
  /// **'Esta bóveda está vacía. Toca «Añadir» y elige qué películas y series guarda.'**
  String get bovedaEmptySunny;

  /// No description provided for @bovedaPickEmpty.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca todavía está vacía. Lo que añadas a ella podrás guardarlo aquí.'**
  String get bovedaPickEmpty;

  /// No description provided for @bovedaPickNone.
  ///
  /// In es, this message translates to:
  /// **'No hay nada con ese nombre en tu biblioteca.'**
  String get bovedaPickNone;

  /// No description provided for @bovedaWords.
  ///
  /// In es, this message translates to:
  /// **'Nombre y descripción'**
  String get bovedaWords;

  /// No description provided for @bovedaNoteHint.
  ///
  /// In es, this message translates to:
  /// **'De qué se trata (opcional)'**
  String get bovedaNoteHint;

  /// No description provided for @bovedaNoteAdd.
  ///
  /// In es, this message translates to:
  /// **'Añadir descripción'**
  String get bovedaNoteAdd;

  /// No description provided for @bovedaCoverChoose.
  ///
  /// In es, this message translates to:
  /// **'Elegir portada'**
  String get bovedaCoverChoose;

  /// No description provided for @bovedaCoverFirst.
  ///
  /// In es, this message translates to:
  /// **'Siempre la primera'**
  String get bovedaCoverFirst;

  /// No description provided for @bovedaOrder.
  ///
  /// In es, this message translates to:
  /// **'Ordenar'**
  String get bovedaOrder;

  /// No description provided for @bovedaOrderHint.
  ///
  /// In es, this message translates to:
  /// **'Arrastra desde la manija. Lo nuevo que guardes entra arriba.'**
  String get bovedaOrderHint;

  /// No description provided for @skySeeInLibrary.
  ///
  /// In es, this message translates to:
  /// **'Ver en Biblioteca'**
  String get skySeeInLibrary;

  /// No description provided for @bovedaDeleteBodySunny.
  ///
  /// In es, this message translates to:
  /// **'Lo que guarda sigue en tu biblioteca.'**
  String get bovedaDeleteBodySunny;

  /// No description provided for @bovedaDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar bóveda'**
  String get bovedaDelete;

  /// No description provided for @bovedaDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar {name}?'**
  String bovedaDeleteTitle(String name);

  /// No description provided for @bovedaDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Los mundos siguen en tu biblioteca.'**
  String get bovedaDeleteBody;

  /// No description provided for @bovedaDeleted.
  ///
  /// In es, this message translates to:
  /// **'Se borró «{name}»'**
  String bovedaDeleted(String name);

  /// No description provided for @bovedasOpen.
  ///
  /// In es, this message translates to:
  /// **'Tus bóvedas'**
  String get bovedasOpen;

  /// No description provided for @bovedasPublicTitle.
  ///
  /// In es, this message translates to:
  /// **'Bóvedas públicas'**
  String get bovedasPublicTitle;

  /// No description provided for @bovedasPublicIntro.
  ///
  /// In es, this message translates to:
  /// **'Las bóvedas que otros Controladores dejaron abiertas. Entra y mira lo que guardan.'**
  String get bovedasPublicIntro;

  /// No description provided for @bovedasPublicEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay bóvedas públicas.'**
  String get bovedasPublicEmpty;

  /// No description provided for @bovedasPublicError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar. Toca para reintentar.'**
  String get bovedasPublicError;

  /// No description provided for @bovedasExplore.
  ///
  /// In es, this message translates to:
  /// **'Explorar bóvedas públicas'**
  String get bovedasExplore;

  /// No description provided for @bovedasExploreHint.
  ///
  /// In es, this message translates to:
  /// **'Lo que otros Controladores guardan'**
  String get bovedasExploreHint;

  /// No description provided for @bovedaPublic.
  ///
  /// In es, this message translates to:
  /// **'Pública'**
  String get bovedaPublic;

  /// No description provided for @bovedaPrivate.
  ///
  /// In es, this message translates to:
  /// **'Privada'**
  String get bovedaPrivate;

  /// No description provided for @bovedaMakePrivate.
  ///
  /// In es, this message translates to:
  /// **'Hacer privada'**
  String get bovedaMakePrivate;

  /// No description provided for @bovedaMakePublic.
  ///
  /// In es, this message translates to:
  /// **'Hacer pública'**
  String get bovedaMakePublic;

  /// No description provided for @bovedaPublicHint.
  ///
  /// In es, this message translates to:
  /// **'Cualquiera puede verla'**
  String get bovedaPublicHint;

  /// No description provided for @bovedaPrivateHint.
  ///
  /// In es, this message translates to:
  /// **'Solo tú la ves'**
  String get bovedaPrivateHint;

  /// No description provided for @bovedasPublicNote.
  ///
  /// In es, this message translates to:
  /// **'Una bóveda nueva es privada: solo tú la ves. Puedes hacerla pública desde su menú ⋯.'**
  String get bovedasPublicNote;

  /// No description provided for @bovedaNeedsAccount.
  ///
  /// In es, this message translates to:
  /// **'Para que otros vean tus bóvedas públicas, entra con Google en Perfil → Ajustes → Cuenta.'**
  String get bovedaNeedsAccount;

  /// No description provided for @bovedaBy.
  ///
  /// In es, this message translates to:
  /// **'de {name}'**
  String bovedaBy(String name);

  /// No description provided for @someController.
  ///
  /// In es, this message translates to:
  /// **'Un Controlador'**
  String get someController;

  /// No description provided for @ambienteTsuki.
  ///
  /// In es, this message translates to:
  /// **'Tsuki'**
  String get ambienteTsuki;

  /// No description provided for @ambienteSunny.
  ///
  /// In es, this message translates to:
  /// **'Sunny'**
  String get ambienteSunny;

  /// No description provided for @ambienteTsukiHint.
  ///
  /// In es, this message translates to:
  /// **'videojuegos'**
  String get ambienteTsukiHint;

  /// No description provided for @ambienteSunnyHint.
  ///
  /// In es, this message translates to:
  /// **'películas y series'**
  String get ambienteSunnyHint;

  /// No description provided for @ambienteNews.
  ///
  /// In es, this message translates to:
  /// **'hay novedades ahí'**
  String get ambienteNews;

  /// No description provided for @sunnyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sunny'**
  String get sunnyTitle;

  /// No description provided for @sunnyEpithet.
  ///
  /// In es, this message translates to:
  /// **'La estrella primigenia'**
  String get sunnyEpithet;

  /// No description provided for @sunnyWakingBody.
  ///
  /// In es, this message translates to:
  /// **'Aquí vivirán las películas y series: se buscan, se marcan como vistas y encienden el sol.'**
  String get sunnyWakingBody;

  /// No description provided for @signingIn.
  ///
  /// In es, this message translates to:
  /// **'Abriendo Google…'**
  String get signingIn;

  /// No description provided for @celestialCredits.
  ///
  /// In es, this message translates to:
  /// **'La luna: NASA Scientific Visualization Studio. El sol: cortesía de NASA/SDO y el equipo científico de AIA.'**
  String get celestialCredits;

  /// No description provided for @manchaHere.
  ///
  /// In es, this message translates to:
  /// **'Aquí vive'**
  String get manchaHere;

  /// No description provided for @manchaName.
  ///
  /// In es, this message translates to:
  /// **'La Mancha'**
  String get manchaName;

  /// No description provided for @manchaLoreLight.
  ///
  /// In es, this message translates to:
  /// **'En la cara de Sunny hay un lugar donde la luz no vuelve: la Mancha. Todo lo que arde en Sunny pasa cerca tarde o temprano, y lo que cae ahí se apaga. Pero nada desaparece: se transforma. La luz que muere en la Mancha baja hasta su fondo y se vuelve brasa.'**
  String get manchaLoreLight;

  /// No description provided for @manchaLoreDweller.
  ///
  /// In es, this message translates to:
  /// **'Ahí vive Afelio. Nadie lo ha visto entero, solo su respiración: una brasa roja que se enciende y se apaga en lo más hondo. Celes es 月蝕, el eclipse de la luna; Afelio es 日蝕, el del sol. Dicen que el día en que Tsuki tape a Sunny, los dos van a abrir los ojos a la vez.'**
  String get manchaLoreDweller;

  /// No description provided for @manchaWake.
  ///
  /// In es, this message translates to:
  /// **'Qué pide para despertar'**
  String get manchaWake;

  /// No description provided for @manchaVisit.
  ///
  /// In es, this message translates to:
  /// **'Ir con Afelio'**
  String get manchaVisit;

  /// No description provided for @manchaSemantics.
  ///
  /// In es, this message translates to:
  /// **'La Mancha, la zona muerta de Sunny'**
  String get manchaSemantics;

  /// No description provided for @cicloLabel.
  ///
  /// In es, this message translates to:
  /// **'Ciclo {numeral}'**
  String cicloLabel(String numeral);

  /// No description provided for @cicloFotosfera.
  ///
  /// In es, this message translates to:
  /// **'Fotosfera'**
  String get cicloFotosfera;

  /// No description provided for @cicloCromosfera.
  ///
  /// In es, this message translates to:
  /// **'Cromosfera'**
  String get cicloCromosfera;

  /// No description provided for @cicloCorona.
  ///
  /// In es, this message translates to:
  /// **'Corona'**
  String get cicloCorona;

  /// No description provided for @cicloFotosferaBody.
  ///
  /// In es, this message translates to:
  /// **'El sol que ven los ojos de Asobi: granulación que hierve y, en su cara, La Mancha.'**
  String get cicloFotosferaBody;

  /// No description provided for @cicloCromosferaBody.
  ///
  /// In es, this message translates to:
  /// **'Su piel de plasma, vista por la NASA a 304 Å: roja, viva, inquieta.'**
  String get cicloCromosferaBody;

  /// No description provided for @cicloCoronaBody.
  ///
  /// In es, this message translates to:
  /// **'Su corona, vista por la NASA a 171 Å: bucles de plasma dorado atados a su campo magnético.'**
  String get cicloCoronaBody;

  /// No description provided for @cicloOpensAt.
  ///
  /// In es, this message translates to:
  /// **'Se abre en el nivel {level}'**
  String cicloOpensAt(int level);

  /// No description provided for @cicloLevel.
  ///
  /// In es, this message translates to:
  /// **'Nv. {level}'**
  String cicloLevel(int level);

  /// No description provided for @cicloNext.
  ///
  /// In es, this message translates to:
  /// **'Ciclo {numeral} en Nv. {level} de Sunny · faltan {seron} Solen'**
  String cicloNext(String numeral, int level, String seron);

  /// No description provided for @cicloSection.
  ///
  /// In es, this message translates to:
  /// **'Sol de Sunny'**
  String get cicloSection;

  /// No description provided for @cicloNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Sunny entró en un nuevo ciclo'**
  String get cicloNewTitle;

  /// No description provided for @cicloNewSee.
  ///
  /// In es, this message translates to:
  /// **'Verlo'**
  String get cicloNewSee;

  /// No description provided for @cicloNewLater.
  ///
  /// In es, this message translates to:
  /// **'Después'**
  String get cicloNewLater;

  /// No description provided for @cicloPeek.
  ///
  /// In es, this message translates to:
  /// **'Un adelanto: así arde este ciclo. Llega al cielo al subir de nivel.'**
  String get cicloPeek;

  /// No description provided for @movieName.
  ///
  /// In es, this message translates to:
  /// **'Película o serie'**
  String get movieName;

  /// No description provided for @movieNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Nada se llama «{query}»'**
  String movieNoMatch(String query);

  /// No description provided for @movieTrending.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get movieTrending;

  /// No description provided for @movieSearchUnreachable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos llegar a Sunny'**
  String get movieSearchUnreachable;

  /// No description provided for @movieSearchNotConnectedBody.
  ///
  /// In es, this message translates to:
  /// **'Mientras tanto, puedes agregar tus películas y series a mano.'**
  String get movieSearchNotConnectedBody;

  /// No description provided for @movieShelfSeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get movieShelfSeeAll;

  /// No description provided for @movieViewShelves.
  ///
  /// In es, this message translates to:
  /// **'Ver por estados'**
  String get movieViewShelves;

  /// No description provided for @movieViewGrid.
  ///
  /// In es, this message translates to:
  /// **'Ver todo junto'**
  String get movieViewGrid;

  /// No description provided for @movieShelfPorVer.
  ///
  /// In es, this message translates to:
  /// **'Por ver'**
  String get movieShelfPorVer;

  /// No description provided for @movieShelfViendo.
  ///
  /// In es, this message translates to:
  /// **'Viendo'**
  String get movieShelfViendo;

  /// No description provided for @movieShelfVistas.
  ///
  /// In es, this message translates to:
  /// **'Vistas'**
  String get movieShelfVistas;

  /// No description provided for @movieShelfAbandonadas.
  ///
  /// In es, this message translates to:
  /// **'Abandonadas'**
  String get movieShelfAbandonadas;

  /// No description provided for @movieStatusPorVer.
  ///
  /// In es, this message translates to:
  /// **'Por ver'**
  String get movieStatusPorVer;

  /// No description provided for @movieStatusVista.
  ///
  /// In es, this message translates to:
  /// **'Vista'**
  String get movieStatusVista;

  /// No description provided for @movieStatusAbandonada.
  ///
  /// In es, this message translates to:
  /// **'Abandonada'**
  String get movieStatusAbandonada;

  /// No description provided for @movieMarkSeen.
  ///
  /// In es, this message translates to:
  /// **'La vi'**
  String get movieMarkSeen;

  /// No description provided for @movieOpen.
  ///
  /// In es, this message translates to:
  /// **'Ver ficha'**
  String get movieOpen;

  /// No description provided for @movieInLibrary.
  ///
  /// In es, this message translates to:
  /// **'En tu cine'**
  String get movieInLibrary;

  /// No description provided for @movieDirectedBy.
  ///
  /// In es, this message translates to:
  /// **'Dirigida por {names}'**
  String movieDirectedBy(String names);

  /// No description provided for @movieRuntimeShort.
  ///
  /// In es, this message translates to:
  /// **'{hours}h {minutes}m'**
  String movieRuntimeShort(int hours, int minutes);

  /// No description provided for @movieHoursShort.
  ///
  /// In es, this message translates to:
  /// **'{hours}h'**
  String movieHoursShort(int hours);

  /// No description provided for @movieMinutesShort.
  ///
  /// In es, this message translates to:
  /// **'{minutes}m'**
  String movieMinutesShort(int minutes);

  /// No description provided for @movieSeasonsShort.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 temp.} other{{count} temp.}}'**
  String movieSeasonsShort(int count);

  /// No description provided for @movieHoursMinutes.
  ///
  /// In es, this message translates to:
  /// **'{hours} h {minutes} min'**
  String movieHoursMinutes(int hours, int minutes);

  /// No description provided for @movieMinutes.
  ///
  /// In es, this message translates to:
  /// **'{minutes} min'**
  String movieMinutes(int minutes);

  /// No description provided for @movieImdbOpen.
  ///
  /// In es, this message translates to:
  /// **'Ver en IMDb'**
  String get movieImdbOpen;

  /// No description provided for @movieImdbVotes.
  ///
  /// In es, this message translates to:
  /// **'{votes} votos'**
  String movieImdbVotes(String votes);

  /// No description provided for @movieRecommended.
  ///
  /// In es, this message translates to:
  /// **'Si te gustó, mira'**
  String get movieRecommended;

  /// No description provided for @movieSagaHere.
  ///
  /// In es, this message translates to:
  /// **'Esta película'**
  String get movieSagaHere;

  /// No description provided for @movieSagaPhase.
  ///
  /// In es, this message translates to:
  /// **'Fase {number}'**
  String movieSagaPhase(int number);

  /// No description provided for @movieSagaSeen.
  ///
  /// In es, this message translates to:
  /// **'{seen} de {total} vistas'**
  String movieSagaSeen(int seen, int total);

  /// No description provided for @movieCast.
  ///
  /// In es, this message translates to:
  /// **'Reparto'**
  String get movieCast;

  /// No description provided for @movieViewings.
  ///
  /// In es, this message translates to:
  /// **'Visionados'**
  String get movieViewings;

  /// No description provided for @movieSeenAgain.
  ///
  /// In es, this message translates to:
  /// **'La vi otra vez'**
  String get movieSeenAgain;

  /// No description provided for @movieViewingsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Aún sin ver} =1{La viste una vez} other{La viste {count} veces}}'**
  String movieViewingsCount(int count);

  /// No description provided for @homeLayoutTitle.
  ///
  /// In es, this message translates to:
  /// **'Inicio a tu gusto'**
  String get homeLayoutTitle;

  /// No description provided for @homeLayoutHint.
  ///
  /// In es, this message translates to:
  /// **'Arrastra para ordenar y apaga lo que no quieras ver. Tsuki y Sunny tienen cada uno el suyo.'**
  String get homeLayoutHint;

  /// No description provided for @homeLayoutBody.
  ///
  /// In es, this message translates to:
  /// **'Qué tarjetas aparecen y en qué orden'**
  String get homeLayoutBody;

  /// No description provided for @homeLayoutReset.
  ///
  /// In es, this message translates to:
  /// **'Restablecer'**
  String get homeLayoutReset;

  /// No description provided for @homeCardWorlds.
  ///
  /// In es, this message translates to:
  /// **'Tus mundos de un vistazo'**
  String get homeCardWorlds;

  /// No description provided for @homeCardCine.
  ///
  /// In es, this message translates to:
  /// **'Tu cine de un vistazo'**
  String get homeCardCine;

  /// No description provided for @homeCardLiked.
  ///
  /// In es, this message translates to:
  /// **'Parecidos a tu favorito'**
  String get homeCardLiked;

  /// No description provided for @homeCardGlanceBody.
  ///
  /// In es, this message translates to:
  /// **'Números y la semana'**
  String get homeCardGlanceBody;

  /// No description provided for @homeCardYearBody.
  ///
  /// In es, this message translates to:
  /// **'Aparece en diciembre y enero'**
  String get homeCardYearBody;

  /// No description provided for @homeCardWeekBody.
  ///
  /// In es, this message translates to:
  /// **'Aparece los domingos'**
  String get homeCardWeekBody;

  /// No description provided for @homeCardMemoryBody.
  ///
  /// In es, this message translates to:
  /// **'Aparece si esta fecha tiene recuerdos'**
  String get homeCardMemoryBody;

  /// No description provided for @capsuleTitle.
  ///
  /// In es, this message translates to:
  /// **'Cápsula del tiempo'**
  String get capsuleTitle;

  /// No description provided for @capsuleInvite.
  ///
  /// In es, this message translates to:
  /// **'Escribe qué esperas. Se abre cuando llegues al final.'**
  String get capsuleInvite;

  /// No description provided for @capsuleSealed.
  ///
  /// In es, this message translates to:
  /// **'Cápsula sellada'**
  String get capsuleSealed;

  /// No description provided for @capsuleSealedBody.
  ///
  /// In es, this message translates to:
  /// **'Del {date}. Se abre cuando llegues al final.'**
  String capsuleSealedBody(String date);

  /// No description provided for @capsuleOpened.
  ///
  /// In es, this message translates to:
  /// **'Lo que esperabas'**
  String get capsuleOpened;

  /// No description provided for @capsuleWritten.
  ///
  /// In es, this message translates to:
  /// **'Lo escribiste el {date}'**
  String capsuleWritten(String date);

  /// No description provided for @capsuleHint.
  ///
  /// In es, this message translates to:
  /// **'¿Qué esperas? ¿Por qué quieres empezar?'**
  String get capsuleHint;

  /// No description provided for @capsuleSeal.
  ///
  /// In es, this message translates to:
  /// **'Sellar'**
  String get capsuleSeal;

  /// No description provided for @capsuleDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar cápsula'**
  String get capsuleDelete;

  /// No description provided for @capsuleDeleted.
  ///
  /// In es, this message translates to:
  /// **'Cápsula borrada'**
  String get capsuleDeleted;

  /// No description provided for @capsuleOpenedNotice.
  ///
  /// In es, this message translates to:
  /// **'Se abrió tu cápsula de {title}'**
  String capsuleOpenedNotice(String title);

  /// No description provided for @capsuleRead.
  ///
  /// In es, this message translates to:
  /// **'Leer'**
  String get capsuleRead;

  /// No description provided for @caminoTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu camino'**
  String get caminoTitle;

  /// No description provided for @caminoInvite.
  ///
  /// In es, this message translates to:
  /// **'Marca dónde vas: cada parada enciende una estrella'**
  String get caminoInvite;

  /// No description provided for @caminoOf.
  ///
  /// In es, this message translates to:
  /// **'{n} de {total}'**
  String caminoOf(int n, int total);

  /// No description provided for @caminoStops.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 parada} other{{n} paradas}}'**
  String caminoStops(int n);

  /// No description provided for @caminoStop.
  ///
  /// In es, this message translates to:
  /// **'Parada {n}'**
  String caminoStop(int n);

  /// No description provided for @caminoHere.
  ///
  /// In es, this message translates to:
  /// **'Vas en'**
  String get caminoHere;

  /// No description provided for @caminoHereNow.
  ///
  /// In es, this message translates to:
  /// **'Vas aquí'**
  String get caminoHereNow;

  /// No description provided for @caminoAt.
  ///
  /// In es, this message translates to:
  /// **'Vas en {stop}'**
  String caminoAt(String stop);

  /// No description provided for @caminoWhole.
  ///
  /// In es, this message translates to:
  /// **'Camino completo'**
  String get caminoWhole;

  /// No description provided for @caminoNext.
  ///
  /// In es, this message translates to:
  /// **'Llegué a la siguiente'**
  String get caminoNext;

  /// No description provided for @caminoEnd.
  ///
  /// In es, this message translates to:
  /// **'Lo terminé'**
  String get caminoEnd;

  /// No description provided for @caminoEndBody.
  ///
  /// In es, this message translates to:
  /// **'Se enciende la constelación completa'**
  String get caminoEndBody;

  /// No description provided for @caminoWhere.
  ///
  /// In es, this message translates to:
  /// **'¿Por dónde vas?'**
  String get caminoWhere;

  /// No description provided for @caminoArrived.
  ///
  /// In es, this message translates to:
  /// **'¿Dónde llegaste?'**
  String get caminoArrived;

  /// No description provided for @caminoHowFar.
  ///
  /// In es, this message translates to:
  /// **'¿Hasta dónde llegaste?'**
  String get caminoHowFar;

  /// No description provided for @caminoStay.
  ///
  /// In es, this message translates to:
  /// **'Sigo en {stop}'**
  String caminoStay(String stop);

  /// No description provided for @caminoStayBody.
  ///
  /// In es, this message translates to:
  /// **'Donde estabas'**
  String get caminoStayBody;

  /// No description provided for @caminoNextStop.
  ///
  /// In es, this message translates to:
  /// **'Llegué a la siguiente parada'**
  String get caminoNextStop;

  /// No description provided for @caminoNextBody.
  ///
  /// In es, this message translates to:
  /// **'Enciende otra estrella'**
  String get caminoNextBody;

  /// No description provided for @caminoFurther.
  ///
  /// In es, this message translates to:
  /// **'Más adelante'**
  String get caminoFurther;

  /// No description provided for @caminoFurtherBody.
  ///
  /// In es, this message translates to:
  /// **'Elegir en el camino'**
  String get caminoFurtherBody;

  /// No description provided for @caminoNameHint.
  ///
  /// In es, this message translates to:
  /// **'Capítulo, misión o lugar'**
  String get caminoNameHint;

  /// No description provided for @caminoNoteHint.
  ///
  /// In es, this message translates to:
  /// **'¿Qué estabas por hacer? (opcional)'**
  String get caminoNoteHint;

  /// No description provided for @caminoNumber.
  ///
  /// In es, this message translates to:
  /// **'Es la número'**
  String get caminoNumber;

  /// No description provided for @caminoTotal.
  ///
  /// In es, this message translates to:
  /// **'Paradas en total'**
  String get caminoTotal;

  /// No description provided for @caminoUnknown.
  ///
  /// In es, this message translates to:
  /// **'No sé'**
  String get caminoUnknown;

  /// No description provided for @caminoReached.
  ///
  /// In es, this message translates to:
  /// **'Llegaste a {stop}'**
  String caminoReached(String stop);

  /// No description provided for @caminoRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar parada'**
  String get caminoRemove;

  /// No description provided for @caminoRemoved.
  ///
  /// In es, this message translates to:
  /// **'Parada quitada'**
  String get caminoRemoved;

  /// No description provided for @caminoClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar el camino'**
  String get caminoClear;

  /// No description provided for @caminoCleared.
  ///
  /// In es, this message translates to:
  /// **'Camino borrado'**
  String get caminoCleared;

  /// No description provided for @caminoTap.
  ///
  /// In es, this message translates to:
  /// **'Tócala cuando llegues'**
  String get caminoTap;

  /// No description provided for @caminoMore.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 parada más} other{{n} paradas más}}'**
  String caminoMore(int n);

  /// No description provided for @caminoLast.
  ///
  /// In es, this message translates to:
  /// **'El final'**
  String get caminoLast;

  /// No description provided for @caminoDone.
  ///
  /// In es, this message translates to:
  /// **'recorrido'**
  String get caminoDone;

  /// No description provided for @caminoPlayed.
  ///
  /// In es, this message translates to:
  /// **'jugadas'**
  String get caminoPlayed;

  /// No description provided for @caminoPace.
  ///
  /// In es, this message translates to:
  /// **'a tu ritmo'**
  String get caminoPace;

  /// No description provided for @memoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Un día como hoy'**
  String get memoryTitle;

  /// No description provided for @memoryYears.
  ///
  /// In es, this message translates to:
  /// **'{years, plural, =1{Hace un año} other{Hace {years} años}}'**
  String memoryYears(int years);

  /// No description provided for @memoryFinished.
  ///
  /// In es, this message translates to:
  /// **'Terminaste {title}'**
  String memoryFinished(String title);

  /// No description provided for @memorySeen.
  ///
  /// In es, this message translates to:
  /// **'Viste {title}'**
  String memorySeen(String title);

  /// No description provided for @homeCardMetasBody.
  ///
  /// In es, this message translates to:
  /// **'Cómo van las de este año'**
  String get homeCardMetasBody;

  /// No description provided for @homeCardTravesiasBody.
  ///
  /// In es, this message translates to:
  /// **'Cuentan aunque no se vean'**
  String get homeCardTravesiasBody;

  /// No description provided for @homeCardSleepingBody.
  ///
  /// In es, this message translates to:
  /// **'El pendiente que más ha esperado'**
  String get homeCardSleepingBody;

  /// No description provided for @homeCardLikedBody.
  ///
  /// In es, this message translates to:
  /// **'Mundos que aún no tienes'**
  String get homeCardLikedBody;

  /// No description provided for @searchOutside.
  ///
  /// In es, this message translates to:
  /// **'Buscar en todo el catálogo'**
  String get searchOutside;

  /// No description provided for @nothingHere.
  ///
  /// In es, this message translates to:
  /// **'Nada por aquí'**
  String get nothingHere;

  /// No description provided for @bovedasPublicFirst.
  ///
  /// In es, this message translates to:
  /// **'Abre la primera: en el menú ⋯ de una de tus bóvedas.'**
  String get bovedasPublicFirst;

  /// No description provided for @travesiasEmpty.
  ///
  /// In es, this message translates to:
  /// **'Los caminos se abren cuando guardas algo.'**
  String get travesiasEmpty;

  /// No description provided for @statsUnlockTitle.
  ///
  /// In es, this message translates to:
  /// **'Se abren con {amount} Seron'**
  String statsUnlockTitle(String amount);

  /// No description provided for @statsUnlockLeft.
  ///
  /// In es, this message translates to:
  /// **'Te faltan {amount} Seron: unas {hours} de juego'**
  String statsUnlockLeft(String amount, String hours);

  /// No description provided for @moodAsk.
  ///
  /// In es, this message translates to:
  /// **'¿De qué ánimo estás?'**
  String get moodAsk;

  /// No description provided for @moodShort.
  ///
  /// In es, this message translates to:
  /// **'Algo corto'**
  String get moodShort;

  /// No description provided for @moodLight.
  ///
  /// In es, this message translates to:
  /// **'Algo liviano'**
  String get moodLight;

  /// No description provided for @moodTears.
  ///
  /// In es, this message translates to:
  /// **'Para llorar'**
  String get moodTears;

  /// No description provided for @moodTense.
  ///
  /// In es, this message translates to:
  /// **'Con tensión'**
  String get moodTense;

  /// No description provided for @moodFriends.
  ///
  /// In es, this message translates to:
  /// **'Con amigos'**
  String get moodFriends;

  /// No description provided for @moodElsewhere.
  ///
  /// In es, this message translates to:
  /// **'Otro mundo'**
  String get moodElsewhere;

  /// No description provided for @metasTitle.
  ///
  /// In es, this message translates to:
  /// **'Metas'**
  String get metasTitle;

  /// No description provided for @metasOf.
  ///
  /// In es, this message translates to:
  /// **'Metas de {year}'**
  String metasOf(String year);

  /// No description provided for @metasIntro.
  ///
  /// In es, this message translates to:
  /// **'Lo que quieres lograr en el año. El avance se cuenta solo, con lo que vas marcando.'**
  String get metasIntro;

  /// No description provided for @metaMundos.
  ///
  /// In es, this message translates to:
  /// **'Mundos terminados'**
  String get metaMundos;

  /// No description provided for @metaHoras.
  ///
  /// In es, this message translates to:
  /// **'Horas de juego'**
  String get metaHoras;

  /// No description provided for @metaPeliculas.
  ///
  /// In es, this message translates to:
  /// **'Películas vistas'**
  String get metaPeliculas;

  /// No description provided for @metaSeries.
  ///
  /// In es, this message translates to:
  /// **'Series terminadas'**
  String get metaSeries;

  /// No description provided for @metaHorasSunny.
  ///
  /// In es, this message translates to:
  /// **'Horas de cine y series'**
  String get metaHorasSunny;

  /// No description provided for @metaNone.
  ///
  /// In es, this message translates to:
  /// **'Sin meta'**
  String get metaNone;

  /// No description provided for @metaSet.
  ///
  /// In es, this message translates to:
  /// **'Poner meta'**
  String get metaSet;

  /// No description provided for @metaRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar meta'**
  String get metaRemove;

  /// No description provided for @metaLess.
  ///
  /// In es, this message translates to:
  /// **'Menos'**
  String get metaLess;

  /// No description provided for @metaMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get metaMore;

  /// No description provided for @metaProgress.
  ///
  /// In es, this message translates to:
  /// **'{value} de {target}'**
  String metaProgress(String value, String target);

  /// No description provided for @metaDone.
  ///
  /// In es, this message translates to:
  /// **'Meta cumplida'**
  String get metaDone;

  /// No description provided for @metaDoneNotice.
  ///
  /// In es, this message translates to:
  /// **'Meta cumplida · {goal}: {target}'**
  String metaDoneNotice(String goal, String target);

  /// No description provided for @metaStarts.
  ///
  /// In es, this message translates to:
  /// **'Empieza el 1 de enero'**
  String get metaStarts;

  /// No description provided for @metaEnded.
  ///
  /// In es, this message translates to:
  /// **'Hasta ahí llegaste'**
  String get metaEnded;

  /// No description provided for @metaOnPace.
  ///
  /// In es, this message translates to:
  /// **'Vas al día'**
  String get metaOnPace;

  /// No description provided for @metaPaceBoth.
  ///
  /// In es, this message translates to:
  /// **'{pace} · {rate}'**
  String metaPaceBoth(String pace, String rate);

  /// No description provided for @metaToGetThere.
  ///
  /// In es, this message translates to:
  /// **'Para llegar: {rate}'**
  String metaToGetThere(String rate);

  /// No description provided for @metaPerDay.
  ///
  /// In es, this message translates to:
  /// **'{count} al día'**
  String metaPerDay(String count);

  /// No description provided for @metaPerWeek.
  ///
  /// In es, this message translates to:
  /// **'{count} por semana'**
  String metaPerWeek(String count);

  /// No description provided for @metaPerMonth.
  ///
  /// In es, this message translates to:
  /// **'{count} al mes'**
  String metaPerMonth(String count);

  /// No description provided for @metaLeft.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{falta 1} other{faltan {count}}}'**
  String metaLeft(int count);

  /// No description provided for @metaHoursLeft.
  ///
  /// In es, this message translates to:
  /// **'faltan {count}'**
  String metaHoursLeft(String count);

  /// No description provided for @metaEveryMonths.
  ///
  /// In es, this message translates to:
  /// **'{count} cada {months} meses'**
  String metaEveryMonths(String count, int months);

  /// No description provided for @metaThatYear.
  ///
  /// In es, this message translates to:
  /// **'En {year}: {count}'**
  String metaThatYear(String year, String count);

  /// No description provided for @metasAsk.
  ///
  /// In es, this message translates to:
  /// **'¿Qué quieres lograr en {year}?'**
  String metasAsk(String year);

  /// No description provided for @metasAskBody.
  ///
  /// In es, this message translates to:
  /// **'Ponte una meta de mundos u horas y mira cómo avanza.'**
  String get metasAskBody;

  /// No description provided for @metasAskBodySunny.
  ///
  /// In es, this message translates to:
  /// **'Ponte una meta de películas, series u horas y mira cómo avanza.'**
  String get metasAskBodySunny;

  /// No description provided for @metasEmpty.
  ///
  /// In es, this message translates to:
  /// **'Ponte una meta para {year}'**
  String metasEmpty(String year);

  /// No description provided for @movieRemoveViewing.
  ///
  /// In es, this message translates to:
  /// **'Quitar este visionado'**
  String get movieRemoveViewing;

  /// No description provided for @movieViewingRemoved.
  ///
  /// In es, this message translates to:
  /// **'Visionado quitado'**
  String get movieViewingRemoved;

  /// No description provided for @movieWantAgain.
  ///
  /// In es, this message translates to:
  /// **'Quiero volver a verla'**
  String get movieWantAgain;

  /// No description provided for @movieAgain.
  ///
  /// In es, this message translates to:
  /// **'Volver a ver'**
  String get movieAgain;

  /// No description provided for @movieViewingNoteAdd.
  ///
  /// In es, this message translates to:
  /// **'Añadir comentario'**
  String get movieViewingNoteAdd;

  /// No description provided for @movieViewingNoteHint.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo fue esta vez?'**
  String get movieViewingNoteHint;

  /// No description provided for @tonightAgain.
  ///
  /// In es, this message translates to:
  /// **'Quieres volver a verla'**
  String get tonightAgain;

  /// No description provided for @movieYourRating.
  ///
  /// In es, this message translates to:
  /// **'Tu nota'**
  String get movieYourRating;

  /// No description provided for @movieReview.
  ///
  /// In es, this message translates to:
  /// **'Tu reseña'**
  String get movieReview;

  /// No description provided for @movieWriteReview.
  ///
  /// In es, this message translates to:
  /// **'Escribir reseña'**
  String get movieWriteReview;

  /// No description provided for @movieReviewHint.
  ///
  /// In es, this message translates to:
  /// **'¿Qué te dejó?'**
  String get movieReviewHint;

  /// No description provided for @movieSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get movieSave;

  /// No description provided for @movieDeleted.
  ///
  /// In es, this message translates to:
  /// **'«{title}» salió de tu cine'**
  String movieDeleted(String title);

  /// No description provided for @movieUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get movieUndo;

  /// No description provided for @movieLibraryEmpty.
  ///
  /// In es, this message translates to:
  /// **'Tu cine está vacío'**
  String get movieLibraryEmpty;

  /// No description provided for @movieLibraryEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Busca una película o una serie y márcala como vista, viendo o por ver.'**
  String get movieLibraryEmptyBody;

  /// No description provided for @movieGoSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar películas y series'**
  String get movieGoSearch;

  /// No description provided for @movieFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get movieFilterAll;

  /// No description provided for @movieSortRecent.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get movieSortRecent;

  /// No description provided for @movieSortTitle.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get movieSortTitle;

  /// No description provided for @movieSortYear.
  ///
  /// In es, this message translates to:
  /// **'Año'**
  String get movieSortYear;

  /// No description provided for @movieSortRating.
  ///
  /// In es, this message translates to:
  /// **'Mejor valoradas'**
  String get movieSortRating;

  /// No description provided for @movieStatSeen.
  ///
  /// In es, this message translates to:
  /// **'Vistas'**
  String get movieStatSeen;

  /// No description provided for @movieStatToSee.
  ///
  /// In es, this message translates to:
  /// **'Por ver'**
  String get movieStatToSee;

  /// No description provided for @movieStatHours.
  ///
  /// In es, this message translates to:
  /// **'Horas'**
  String get movieStatHours;

  /// No description provided for @movieSearchLibrary.
  ///
  /// In es, this message translates to:
  /// **'Buscar en tu cine'**
  String get movieSearchLibrary;

  /// No description provided for @movieNoneShown.
  ///
  /// In es, this message translates to:
  /// **'Nada con estos filtros'**
  String get movieNoneShown;

  /// No description provided for @movieGone.
  ///
  /// In es, this message translates to:
  /// **'Ya no está en tu cine'**
  String get movieGone;

  /// No description provided for @posterPeek.
  ///
  /// In es, this message translates to:
  /// **'Ver una escena'**
  String get posterPeek;

  /// No description provided for @posterUnpeek.
  ///
  /// In es, this message translates to:
  /// **'Volver a la portada'**
  String get posterUnpeek;

  /// No description provided for @movieTopGenre.
  ///
  /// In es, this message translates to:
  /// **'Lo tuyo: {genre}'**
  String movieTopGenre(String genre);

  /// No description provided for @movieCredits.
  ///
  /// In es, this message translates to:
  /// **'Datos de películas y series: TMDB. Este producto usa la API de TMDB, pero TMDB no lo respalda ni lo certifica (This product uses the TMDB API but is not endorsed or certified by TMDB). Notas: IMDb (información cortesía de IMDb, con permiso). Dónde verla: JustWatch.'**
  String get movieCredits;

  /// No description provided for @movieGenreAccion.
  ///
  /// In es, this message translates to:
  /// **'Acción'**
  String get movieGenreAccion;

  /// No description provided for @movieGenreAventura.
  ///
  /// In es, this message translates to:
  /// **'Aventura'**
  String get movieGenreAventura;

  /// No description provided for @movieGenreAnimacion.
  ///
  /// In es, this message translates to:
  /// **'Animación'**
  String get movieGenreAnimacion;

  /// No description provided for @movieGenreComedia.
  ///
  /// In es, this message translates to:
  /// **'Comedia'**
  String get movieGenreComedia;

  /// No description provided for @movieGenreCrimen.
  ///
  /// In es, this message translates to:
  /// **'Crimen'**
  String get movieGenreCrimen;

  /// No description provided for @movieGenreDocumental.
  ///
  /// In es, this message translates to:
  /// **'Documental'**
  String get movieGenreDocumental;

  /// No description provided for @movieGenreDrama.
  ///
  /// In es, this message translates to:
  /// **'Drama'**
  String get movieGenreDrama;

  /// No description provided for @movieGenreFamilia.
  ///
  /// In es, this message translates to:
  /// **'Familia'**
  String get movieGenreFamilia;

  /// No description provided for @movieGenreFantasia.
  ///
  /// In es, this message translates to:
  /// **'Fantasía'**
  String get movieGenreFantasia;

  /// No description provided for @movieGenreHistoria.
  ///
  /// In es, this message translates to:
  /// **'Historia'**
  String get movieGenreHistoria;

  /// No description provided for @movieGenreTerror.
  ///
  /// In es, this message translates to:
  /// **'Terror'**
  String get movieGenreTerror;

  /// No description provided for @movieGenreMusica.
  ///
  /// In es, this message translates to:
  /// **'Música'**
  String get movieGenreMusica;

  /// No description provided for @movieGenreMisterio.
  ///
  /// In es, this message translates to:
  /// **'Misterio'**
  String get movieGenreMisterio;

  /// No description provided for @movieGenreRomance.
  ///
  /// In es, this message translates to:
  /// **'Romance'**
  String get movieGenreRomance;

  /// No description provided for @movieGenreCienciaFiccion.
  ///
  /// In es, this message translates to:
  /// **'Ciencia ficción'**
  String get movieGenreCienciaFiccion;

  /// No description provided for @movieGenreSuspenso.
  ///
  /// In es, this message translates to:
  /// **'Suspenso'**
  String get movieGenreSuspenso;

  /// No description provided for @movieGenreBelica.
  ///
  /// In es, this message translates to:
  /// **'Bélica'**
  String get movieGenreBelica;

  /// No description provided for @movieGenreWestern.
  ///
  /// In es, this message translates to:
  /// **'Western'**
  String get movieGenreWestern;

  /// No description provided for @movieGenreTelefilme.
  ///
  /// In es, this message translates to:
  /// **'Telefilme'**
  String get movieGenreTelefilme;

  /// No description provided for @movieWhereToWatch.
  ///
  /// In es, this message translates to:
  /// **'Dónde verla'**
  String get movieWhereToWatch;

  /// No description provided for @movieWatchStream.
  ///
  /// In es, this message translates to:
  /// **'Suscripción'**
  String get movieWatchStream;

  /// No description provided for @movieWatchFree.
  ///
  /// In es, this message translates to:
  /// **'Gratis'**
  String get movieWatchFree;

  /// No description provided for @movieWatchRent.
  ///
  /// In es, this message translates to:
  /// **'Arriendo'**
  String get movieWatchRent;

  /// No description provided for @movieWatchBuy.
  ///
  /// In es, this message translates to:
  /// **'Compra'**
  String get movieWatchBuy;

  /// No description provided for @movieWatchCredit.
  ///
  /// In es, this message translates to:
  /// **'Dónde verla: JustWatch.'**
  String get movieWatchCredit;

  /// No description provided for @movieWatchOpen.
  ///
  /// In es, this message translates to:
  /// **'Ver opciones'**
  String get movieWatchOpen;

  /// No description provided for @homeTonightFrom.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Te espera una por ver} other{Sunny elige entre tus {count} por ver}}'**
  String homeTonightFrom(int count);

  /// No description provided for @movieTonight.
  ///
  /// In es, this message translates to:
  /// **'¿Qué veo hoy?'**
  String get movieTonight;

  /// No description provided for @movieTonightPick.
  ///
  /// In es, this message translates to:
  /// **'Sunny eligió esta'**
  String get movieTonightPick;

  /// No description provided for @movieTonightGo.
  ///
  /// In es, this message translates to:
  /// **'Vamos'**
  String get movieTonightGo;

  /// No description provided for @movieTonightAnother.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get movieTonightAnother;

  /// No description provided for @ledgerSolenObra.
  ///
  /// In es, this message translates to:
  /// **'{title} entró a Sunny'**
  String ledgerSolenObra(String title);

  /// No description provided for @ledgerSolenVista.
  ///
  /// In es, this message translates to:
  /// **'Viste {title}'**
  String ledgerSolenVista(String title);

  /// No description provided for @ledgerSolenRevista.
  ///
  /// In es, this message translates to:
  /// **'Volviste a ver {title}'**
  String ledgerSolenRevista(String title);

  /// No description provided for @ledgerSolenResena.
  ///
  /// In es, this message translates to:
  /// **'Reseñaste {title}'**
  String ledgerSolenResena(String title);

  /// No description provided for @ledgerSolenEpisodios.
  ///
  /// In es, this message translates to:
  /// **'Episodios de {title}'**
  String ledgerSolenEpisodios(String title);

  /// No description provided for @solenSourceObra.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get solenSourceObra;

  /// No description provided for @solenSourceVista.
  ///
  /// In es, this message translates to:
  /// **'Vistas'**
  String get solenSourceVista;

  /// No description provided for @solenSourceRevista.
  ///
  /// In es, this message translates to:
  /// **'Volver a ver'**
  String get solenSourceRevista;

  /// No description provided for @solenSourceResena.
  ///
  /// In es, this message translates to:
  /// **'Reseñas'**
  String get solenSourceResena;

  /// No description provided for @solenSourceEpisodios.
  ///
  /// In es, this message translates to:
  /// **'Episodios'**
  String get solenSourceEpisodios;

  /// No description provided for @movieStatusViendo.
  ///
  /// In es, this message translates to:
  /// **'Viendo'**
  String get movieStatusViendo;

  /// No description provided for @movieStatusTerminada.
  ///
  /// In es, this message translates to:
  /// **'Terminada'**
  String get movieStatusTerminada;

  /// No description provided for @movieKindAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get movieKindAll;

  /// No description provided for @movieKindMovies.
  ///
  /// In es, this message translates to:
  /// **'Películas'**
  String get movieKindMovies;

  /// No description provided for @movieKindSeries.
  ///
  /// In es, this message translates to:
  /// **'Series'**
  String get movieKindSeries;

  /// No description provided for @movieSeriesBadge.
  ///
  /// In es, this message translates to:
  /// **'Serie'**
  String get movieSeriesBadge;

  /// No description provided for @movieMovieBadge.
  ///
  /// In es, this message translates to:
  /// **'Película'**
  String get movieMovieBadge;

  /// No description provided for @movieSeasons.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 temporada} other{{count} temporadas}}'**
  String movieSeasons(int count);

  /// No description provided for @movieEpisodes.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 episodio} other{{count} episodios}}'**
  String movieEpisodes(int count);

  /// No description provided for @movieEpisodesSeen.
  ///
  /// In es, this message translates to:
  /// **'{seen} de {total} episodios'**
  String movieEpisodesSeen(int seen, int total);

  /// No description provided for @movieEpisodesSeenOpen.
  ///
  /// In es, this message translates to:
  /// **'{seen, plural, =0{Ningún episodio visto} =1{1 episodio visto} other{{seen} episodios vistos}}'**
  String movieEpisodesSeenOpen(int seen);

  /// No description provided for @movieEpisodeNext.
  ///
  /// In es, this message translates to:
  /// **'+1 episodio'**
  String get movieEpisodeNext;

  /// No description provided for @movieEpisodeBack.
  ///
  /// In es, this message translates to:
  /// **'Quitar un episodio'**
  String get movieEpisodeBack;

  /// No description provided for @movieEpisodesTitle.
  ///
  /// In es, this message translates to:
  /// **'Episodios'**
  String get movieEpisodesTitle;

  /// No description provided for @movieEpisodesSet.
  ///
  /// In es, this message translates to:
  /// **'¿Cuántos episodios llevas?'**
  String get movieEpisodesSet;

  /// No description provided for @movieCreatedBy.
  ///
  /// In es, this message translates to:
  /// **'Creada por {names}'**
  String movieCreatedBy(String names);

  /// No description provided for @solenName.
  ///
  /// In es, this message translates to:
  /// **'Solen'**
  String get solenName;

  /// No description provided for @solenLevelLine.
  ///
  /// In es, this message translates to:
  /// **'Nv. {level} · {solen} Solen'**
  String solenLevelLine(int level, String solen);

  /// No description provided for @solenToNext.
  ///
  /// In es, this message translates to:
  /// **'{count} Solen para el Nv. {level}'**
  String solenToNext(String count, int level);

  /// No description provided for @solenLevelUp.
  ///
  /// In es, this message translates to:
  /// **'Sunny subió al Nv. {level}'**
  String solenLevelUp(int level);

  /// No description provided for @transcendChoose.
  ///
  /// In es, this message translates to:
  /// **'¿De dónde tomarás tu poder?'**
  String get transcendChoose;

  /// No description provided for @transcendChooseTsuki.
  ///
  /// In es, this message translates to:
  /// **'Robar en Tsuki'**
  String get transcendChooseTsuki;

  /// No description provided for @transcendChooseTsukiBody.
  ///
  /// In es, this message translates to:
  /// **'Bajar a la luna a quitar el Seron que guarda, como los Usurpadores de siempre.'**
  String get transcendChooseTsukiBody;

  /// No description provided for @transcendChooseSunny.
  ///
  /// In es, this message translates to:
  /// **'Orbitar a Sunny'**
  String get transcendChooseSunny;

  /// No description provided for @transcendChooseSunnyBody.
  ///
  /// In es, this message translates to:
  /// **'Sunny no se deja robar: su fuego no quema, desintegra. Solo puedes orbitar su poder desde un tumulto, uno de los globos de tierra que flotan cerca de él.'**
  String get transcendChooseSunnyBody;

  /// No description provided for @transcendMaxReached.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al nivel máximo en Tsuki y en Sunny'**
  String get transcendMaxReached;

  /// No description provided for @cineStatsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu cine en números'**
  String get cineStatsTitle;

  /// No description provided for @cineStatsOpen.
  ///
  /// In es, this message translates to:
  /// **'Ver estadísticas'**
  String get cineStatsOpen;

  /// No description provided for @cineStatsMovies.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{película vista} other{películas vistas}}'**
  String cineStatsMovies(int count);

  /// No description provided for @cineStatsSeries.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{serie terminada} other{series terminadas}}'**
  String cineStatsSeries(int count);

  /// No description provided for @cineStatsEpisodes.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{episodio visto} other{episodios vistos}}'**
  String cineStatsEpisodes(int count);

  /// No description provided for @cineStatsHours.
  ///
  /// In es, this message translates to:
  /// **'frente a la pantalla'**
  String get cineStatsHours;

  /// No description provided for @cineStatsDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{un día entero de cine} other{{count} días enteros de cine}}'**
  String cineStatsDays(int count);

  /// No description provided for @cineStatsAgain.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{vista repetida} other{vistas repetidas}}'**
  String cineStatsAgain(int count);

  /// No description provided for @cineStatsByMonth.
  ///
  /// In es, this message translates to:
  /// **'Lo que viste, mes a mes'**
  String get cineStatsByMonth;

  /// No description provided for @cineStatsViewings.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 vista} other{{count} vistas}}'**
  String cineStatsViewings(int count);

  /// No description provided for @cineStatsGenres.
  ///
  /// In es, this message translates to:
  /// **'Horas por género'**
  String get cineStatsGenres;

  /// No description provided for @cineStatsGenresNote.
  ///
  /// In es, this message translates to:
  /// **'Una obra suma en cada uno de sus géneros.'**
  String get cineStatsGenresNote;

  /// No description provided for @cineStatsDirectors.
  ///
  /// In es, this message translates to:
  /// **'Quienes más te han contado historias'**
  String get cineStatsDirectors;

  /// No description provided for @cineStatsDirectorsA11y.
  ///
  /// In es, this message translates to:
  /// **'Obras vistas por director'**
  String get cineStatsDirectorsA11y;

  /// No description provided for @cineStatsDecades.
  ///
  /// In es, this message translates to:
  /// **'Por década'**
  String get cineStatsDecades;

  /// No description provided for @cineStatsDecadesA11y.
  ///
  /// In es, this message translates to:
  /// **'Obras vistas por década'**
  String get cineStatsDecadesA11y;

  /// No description provided for @cineStatsDecade.
  ///
  /// In es, this message translates to:
  /// **'Años {decade}'**
  String cineStatsDecade(String decade);

  /// No description provided for @cineStatsByStatus.
  ///
  /// In es, this message translates to:
  /// **'Tu cine por estado'**
  String get cineStatsByStatus;

  /// No description provided for @cineStatsByStatusA11y.
  ///
  /// In es, this message translates to:
  /// **'Obras por estado'**
  String get cineStatsByStatusA11y;

  /// No description provided for @cineStatsSolen.
  ///
  /// In es, this message translates to:
  /// **'De dónde viene tu Solen'**
  String get cineStatsSolen;

  /// No description provided for @cineStatsSolenA11y.
  ///
  /// In es, this message translates to:
  /// **'Solen por fuente'**
  String get cineStatsSolenA11y;

  /// No description provided for @cineStatsFavorite.
  ///
  /// In es, this message translates to:
  /// **'Tu favorita'**
  String get cineStatsFavorite;

  /// No description provided for @cineStatsLongest.
  ///
  /// In es, this message translates to:
  /// **'La más larga que viste'**
  String get cineStatsLongest;

  /// No description provided for @cineStatsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay nada que contar'**
  String get cineStatsEmpty;

  /// No description provided for @cineStatsEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Marca una película como vista, o un episodio de una serie, y aquí aparecerán tus números.'**
  String get cineStatsEmptyBody;

  /// No description provided for @movieEpisodeRuntime.
  ///
  /// In es, this message translates to:
  /// **'{minutes} min por episodio'**
  String movieEpisodeRuntime(int minutes);

  /// No description provided for @lightLedger.
  ///
  /// In es, this message translates to:
  /// **'De dónde viene tu luz'**
  String get lightLedger;

  /// No description provided for @accountDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar cuenta'**
  String get accountDelete;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar tu cuenta?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se borra para siempre tu copia en la nube (mundos, películas y series, Seron, Solen, Usurpadores, Bóvedas, Travesías y reseñas) y la cuenta misma. Google te pedirá elegir tu cuenta otra vez para confirmar. No se puede deshacer.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteClearPhone.
  ///
  /// In es, this message translates to:
  /// **'Borrar también lo guardado en este teléfono'**
  String get accountDeleteClearPhone;

  /// No description provided for @accountDeleteClearPhoneOn.
  ///
  /// In es, this message translates to:
  /// **'La app queda vacía, como recién instalada.'**
  String get accountDeleteClearPhoneOn;

  /// No description provided for @accountDeleteClearPhoneOff.
  ///
  /// In es, this message translates to:
  /// **'Lo de este teléfono se queda y puedes seguir usando la app sin cuenta.'**
  String get accountDeleteClearPhoneOff;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In es, this message translates to:
  /// **'Borrar para siempre'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleting.
  ///
  /// In es, this message translates to:
  /// **'Borrando tu cuenta…'**
  String get accountDeleting;

  /// No description provided for @accountDeleted.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta se borró'**
  String get accountDeleted;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In es, this message translates to:
  /// **'No pudimos borrar la cuenta. Revisa tu conexión e intenta de nuevo.'**
  String get accountDeleteFailed;

  /// No description provided for @accountDeleteMismatch.
  ///
  /// In es, this message translates to:
  /// **'Elige la misma cuenta de Google con la que entraste. No se borró nada.'**
  String get accountDeleteMismatch;

  /// No description provided for @navHoldToSwitch.
  ///
  /// In es, this message translates to:
  /// **'Mantén presionado para cambiar entre Tsuki y Sunny'**
  String get navHoldToSwitch;

  /// No description provided for @navProfileNew.
  ///
  /// In es, this message translates to:
  /// **'Hay algo nuevo'**
  String get navProfileNew;

  /// No description provided for @navLibraryNew.
  ///
  /// In es, this message translates to:
  /// **'Salió algo que esperabas'**
  String get navLibraryNew;

  /// No description provided for @estrenosTitle.
  ///
  /// In es, this message translates to:
  /// **'Recién salido'**
  String get estrenosTitle;

  /// No description provided for @calendarTitle.
  ///
  /// In es, this message translates to:
  /// **'Próximos estrenos'**
  String get calendarTitle;

  /// No description provided for @calendarToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get calendarToday;

  /// No description provided for @calendarTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get calendarTomorrow;

  /// No description provided for @calendarInDays.
  ///
  /// In es, this message translates to:
  /// **'En {n} días'**
  String calendarInDays(int n);

  /// No description provided for @calendarWeek.
  ///
  /// In es, this message translates to:
  /// **'En los próximos 7 días'**
  String get calendarWeek;

  /// No description provided for @calendarSometime.
  ///
  /// In es, this message translates to:
  /// **'Durante {year}'**
  String calendarSometime(int year);

  /// No description provided for @releaseQuarter.
  ///
  /// In es, this message translates to:
  /// **'{quarter, select, q1{Primer} q2{Segundo} q3{Tercer} other{Cuarto}} trimestre de {year}'**
  String releaseQuarter(String quarter, int year);

  /// No description provided for @calendarGame.
  ///
  /// In es, this message translates to:
  /// **'Mundo'**
  String get calendarGame;

  /// No description provided for @calendarFilm.
  ///
  /// In es, this message translates to:
  /// **'Película'**
  String get calendarFilm;

  /// No description provided for @calendarEpisode.
  ///
  /// In es, this message translates to:
  /// **'Episodio nuevo'**
  String get calendarEpisode;

  /// No description provided for @calendarEmpty.
  ///
  /// In es, this message translates to:
  /// **'Nada con fecha por ahora'**
  String get calendarEmpty;

  /// No description provided for @calendarEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Tus mundos pendientes, tus películas por ver y las series que sigues aparecen aquí cuando tienen fecha.'**
  String get calendarEmptyBody;

  /// No description provided for @shortcutContinue.
  ///
  /// In es, this message translates to:
  /// **'Seguir recorriendo'**
  String get shortcutContinue;

  /// No description provided for @shortcutContinueWith.
  ///
  /// In es, this message translates to:
  /// **'Seguir con {title}'**
  String shortcutContinueWith(String title);

  /// No description provided for @estrenoGameOut.
  ///
  /// In es, this message translates to:
  /// **'Ya salió · {date}'**
  String estrenoGameOut(String date);

  /// No description provided for @estrenoEpisode.
  ///
  /// In es, this message translates to:
  /// **'Episodio nuevo · T{season} E{episode} · {date}'**
  String estrenoEpisode(int season, int episode, String date);

  /// No description provided for @estrenoEpisodeDate.
  ///
  /// In es, this message translates to:
  /// **'Episodio nuevo · {date}'**
  String estrenoEpisodeDate(String date);

  /// No description provided for @estrenoComing.
  ///
  /// In es, this message translates to:
  /// **'Sale el {date}'**
  String estrenoComing(String date);

  /// No description provided for @estrenoNextEpisode.
  ///
  /// In es, this message translates to:
  /// **'Próximo episodio: {date}'**
  String estrenoNextEpisode(String date);

  /// No description provided for @avisosTitle.
  ///
  /// In es, this message translates to:
  /// **'Avisos en el teléfono'**
  String get avisosTitle;

  /// No description provided for @avisosBody.
  ///
  /// In es, this message translates to:
  /// **'Estrenos, episodios nuevos, tu racha por apagarse y Travesías por cerrar.'**
  String get avisosBody;

  /// No description provided for @avisosDenied.
  ///
  /// In es, this message translates to:
  /// **'Activa las notificaciones de Constelar en los ajustes del teléfono'**
  String get avisosDenied;

  /// No description provided for @avisosSection.
  ///
  /// In es, this message translates to:
  /// **'Avisos'**
  String get avisosSection;

  /// No description provided for @avisoRachaChannel.
  ///
  /// In es, this message translates to:
  /// **'Racha'**
  String get avisoRachaChannel;

  /// No description provided for @avisoRachaChannelBody.
  ///
  /// In es, this message translates to:
  /// **'Cuando la racha está por apagarse'**
  String get avisoRachaChannelBody;

  /// No description provided for @avisoRachaTitle.
  ///
  /// In es, this message translates to:
  /// **'La racha de {count, plural, =1{1 día} other{{count} días}} se apaga esta noche'**
  String avisoRachaTitle(int count);

  /// No description provided for @avisoRachaBody.
  ///
  /// In es, this message translates to:
  /// **'Un avance en un mundo, o algo visto bajo Sunny, la mantiene viva hasta medianoche.'**
  String get avisoRachaBody;

  /// No description provided for @avisoRachaBestTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu mejor racha, {count, plural, =1{1 día} other{{count} días}}, se apaga esta noche'**
  String avisoRachaBestTitle(int count);

  /// No description provided for @avisoRachaMilestoneTitle.
  ///
  /// In es, this message translates to:
  /// **'A un día de llegar a {milestone} días de racha'**
  String avisoRachaMilestoneTitle(int milestone);

  /// No description provided for @avisoRachaLastTitle.
  ///
  /// In es, this message translates to:
  /// **'Última hora para salvar tu racha de {count, plural, =1{1 día} other{{count} días}}'**
  String avisoRachaLastTitle(int count);

  /// No description provided for @avisoRachaBodyBoth.
  ///
  /// In es, this message translates to:
  /// **'Una hora en {world} o un episodio de {series} la mantiene viva hasta medianoche.'**
  String avisoRachaBodyBoth(String world, String series);

  /// No description provided for @avisoRachaBodyWorld.
  ///
  /// In es, this message translates to:
  /// **'Una hora en {world} la mantiene viva hasta medianoche.'**
  String avisoRachaBodyWorld(String world);

  /// No description provided for @avisoRachaBodySeries.
  ///
  /// In es, this message translates to:
  /// **'Un episodio de {series} la mantiene viva hasta medianoche.'**
  String avisoRachaBodySeries(String series);

  /// No description provided for @avisoRachaActionHour.
  ///
  /// In es, this message translates to:
  /// **'Sumar una hora'**
  String get avisoRachaActionHour;

  /// No description provided for @avisoRachaActionEpisode.
  ///
  /// In es, this message translates to:
  /// **'Un episodio más'**
  String get avisoRachaActionEpisode;

  /// No description provided for @avisoTravesiaChannelBody.
  ///
  /// In es, this message translates to:
  /// **'Cuando una está por terminar y te falta poco'**
  String get avisoTravesiaChannelBody;

  /// No description provided for @avisoTravesiaTitle.
  ///
  /// In es, this message translates to:
  /// **'{travesia} termina hoy'**
  String avisoTravesiaTitle(String travesia);

  /// No description provided for @avisoTravesiaBody.
  ///
  /// In es, this message translates to:
  /// **'Vas {progress} de {target}: {goal}'**
  String avisoTravesiaBody(int progress, int target, String goal);

  /// No description provided for @avisoChannel.
  ///
  /// In es, this message translates to:
  /// **'Estrenos'**
  String get avisoChannel;

  /// No description provided for @avisoChannelBody.
  ///
  /// In es, this message translates to:
  /// **'Mundos que esperas y episodios nuevos de tus series'**
  String get avisoChannelBody;

  /// No description provided for @avisoGameTitle.
  ///
  /// In es, this message translates to:
  /// **'{title} ya salió'**
  String avisoGameTitle(String title);

  /// No description provided for @avisoGameBody.
  ///
  /// In es, this message translates to:
  /// **'El mundo que esperabas ya está disponible.'**
  String get avisoGameBody;

  /// No description provided for @avisoEpisodeTitle.
  ///
  /// In es, this message translates to:
  /// **'Episodio nuevo de {title}'**
  String avisoEpisodeTitle(String title);

  /// No description provided for @avisoEpisodeBody.
  ///
  /// In es, this message translates to:
  /// **'Ya puedes verlo. Márcalo en Constelar cuando lo termines.'**
  String get avisoEpisodeBody;

  /// No description provided for @movieHoldToAdd.
  ///
  /// In es, this message translates to:
  /// **'Mantén presionado para elegir dónde guardarla'**
  String get movieHoldToAdd;

  /// No description provided for @movieSearchLoading.
  ///
  /// In es, this message translates to:
  /// **'Buscando…'**
  String get movieSearchLoading;

  /// No description provided for @movieKeptAs.
  ///
  /// In es, this message translates to:
  /// **'«{title}» quedó en {status}'**
  String movieKeptAs(String title, String status);

  /// No description provided for @movieKindPeople.
  ///
  /// In es, this message translates to:
  /// **'Personas'**
  String get movieKindPeople;

  /// No description provided for @moviePersonHint.
  ///
  /// In es, this message translates to:
  /// **'Actor, actriz o director'**
  String get moviePersonHint;

  /// No description provided for @movieExploreClear.
  ///
  /// In es, this message translates to:
  /// **'Quitar género'**
  String get movieExploreClear;

  /// No description provided for @moviePeoplePopular.
  ///
  /// In es, this message translates to:
  /// **'Personas populares'**
  String get moviePeoplePopular;

  /// No description provided for @movieLoadMoreFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar más'**
  String get movieLoadMoreFailed;

  /// No description provided for @movieEndOfList.
  ///
  /// In es, this message translates to:
  /// **'Eso es todo'**
  String get movieEndOfList;

  /// No description provided for @movieLoadingMore.
  ///
  /// In es, this message translates to:
  /// **'Cargando más'**
  String get movieLoadingMore;

  /// No description provided for @movieHiddenOwned.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 que ya tienes está oculta} other{{count} que ya tienes están ocultas}}'**
  String movieHiddenOwned(int count);

  /// No description provided for @movieStreamsOn.
  ///
  /// In es, this message translates to:
  /// **'En {services}'**
  String movieStreamsOn(String services);

  /// No description provided for @personNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Nadie llamado «{query}»'**
  String personNoMatch(String query);

  /// No description provided for @personWorks.
  ///
  /// In es, this message translates to:
  /// **'Sus títulos'**
  String get personWorks;

  /// No description provided for @personWorksCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 título} other{{count} títulos}}'**
  String personWorksCount(int count);

  /// No description provided for @personGone.
  ///
  /// In es, this message translates to:
  /// **'No encontramos a esta persona'**
  String get personGone;

  /// No description provided for @pageGone.
  ///
  /// In es, this message translates to:
  /// **'Esto ya no está en Constelar'**
  String get pageGone;

  /// No description provided for @personNoWorks.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay títulos suyos en TMDB'**
  String get personNoWorks;

  /// No description provided for @personDeptActing.
  ///
  /// In es, this message translates to:
  /// **'Actuación'**
  String get personDeptActing;

  /// No description provided for @personDeptDirecting.
  ///
  /// In es, this message translates to:
  /// **'Dirección'**
  String get personDeptDirecting;

  /// No description provided for @personDeptWriting.
  ///
  /// In es, this message translates to:
  /// **'Guion'**
  String get personDeptWriting;

  /// No description provided for @personDeptProduction.
  ///
  /// In es, this message translates to:
  /// **'Producción'**
  String get personDeptProduction;

  /// No description provided for @personDeptSound.
  ///
  /// In es, this message translates to:
  /// **'Música y sonido'**
  String get personDeptSound;

  /// No description provided for @personDeptCamera.
  ///
  /// In es, this message translates to:
  /// **'Fotografía'**
  String get personDeptCamera;

  /// No description provided for @personDeptEditing.
  ///
  /// In es, this message translates to:
  /// **'Montaje'**
  String get personDeptEditing;

  /// No description provided for @personDeptOther.
  ///
  /// In es, this message translates to:
  /// **'Equipo'**
  String get personDeptOther;

  /// No description provided for @personOpenHint.
  ///
  /// In es, this message translates to:
  /// **'Ver sus películas y series'**
  String get personOpenHint;

  /// No description provided for @searchSettingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get searchSettingsTitle;

  /// No description provided for @searchHideOwned.
  ///
  /// In es, this message translates to:
  /// **'Ocultar lo que ya tengo'**
  String get searchHideOwned;

  /// No description provided for @searchHideOwnedBody.
  ///
  /// In es, this message translates to:
  /// **'Buscar no muestra lo que ya está en tu biblioteca.'**
  String get searchHideOwnedBody;

  /// No description provided for @searchLogos.
  ///
  /// In es, this message translates to:
  /// **'Dónde verla en los pósters'**
  String get searchLogos;

  /// No description provided for @searchLogosBody.
  ///
  /// In es, this message translates to:
  /// **'Los logos oficiales de cada plataforma en tu país, al día.'**
  String get searchLogosBody;

  /// No description provided for @personRoleCreator.
  ///
  /// In es, this message translates to:
  /// **'Creación'**
  String get personRoleCreator;

  /// No description provided for @personRoleSelf.
  ///
  /// In es, this message translates to:
  /// **'Aparece'**
  String get personRoleSelf;

  /// No description provided for @searchConsoles.
  ///
  /// In es, this message translates to:
  /// **'Consolas bajo las portadas'**
  String get searchConsoles;

  /// No description provided for @searchConsolesBody.
  ///
  /// In es, this message translates to:
  /// **'En Tsuki, dónde vive cada mundo: PlayStation, Xbox, Switch, PC.'**
  String get searchConsolesBody;

  /// No description provided for @platformMore.
  ///
  /// In es, this message translates to:
  /// **'+{count}'**
  String platformMore(int count);

  /// No description provided for @platformsA11y.
  ///
  /// In es, this message translates to:
  /// **'En {platforms}'**
  String platformsA11y(String platforms);

  /// No description provided for @myPlatform.
  ///
  /// In es, this message translates to:
  /// **'Tu plataforma: {name}'**
  String myPlatform(String name);

  /// No description provided for @ownedOn.
  ///
  /// In es, this message translates to:
  /// **'Comprado'**
  String get ownedOn;

  /// No description provided for @filterOwned.
  ///
  /// In es, this message translates to:
  /// **'Comprados'**
  String get filterOwned;

  /// No description provided for @bovedaKeep.
  ///
  /// In es, this message translates to:
  /// **'Guardar en bóveda'**
  String get bovedaKeep;

  /// No description provided for @inBovedas.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{En 1 bóveda} other{En {count} bóvedas}}'**
  String inBovedas(int count);

  /// No description provided for @ownedLore.
  ///
  /// In es, this message translates to:
  /// **'Ya es tuyo, en físico o digital'**
  String get ownedLore;

  /// No description provided for @mediaTitle.
  ///
  /// In es, this message translates to:
  /// **'Tráilers e imágenes'**
  String get mediaTitle;

  /// No description provided for @mediaTrailer.
  ///
  /// In es, this message translates to:
  /// **'Tráiler'**
  String get mediaTrailer;

  /// No description provided for @mediaImage.
  ///
  /// In es, this message translates to:
  /// **'Imagen {n} de {total}'**
  String mediaImage(int n, int total);

  /// No description provided for @summaryTitle.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get summaryTitle;

  /// No description provided for @readMore.
  ///
  /// In es, this message translates to:
  /// **'Leer más'**
  String get readMore;

  /// No description provided for @readLess.
  ///
  /// In es, this message translates to:
  /// **'Leer menos'**
  String get readLess;

  /// No description provided for @summaryTranslated.
  ///
  /// In es, this message translates to:
  /// **'Traducido automáticamente del inglés'**
  String get summaryTranslated;

  /// No description provided for @summaryOnlyEnglish.
  ///
  /// In es, this message translates to:
  /// **'Por ahora solo está en inglés'**
  String get summaryOnlyEnglish;

  /// No description provided for @storyTitle.
  ///
  /// In es, this message translates to:
  /// **'Historia'**
  String get storyTitle;

  /// No description provided for @developers.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Desarrolladora} other{Desarrolladoras}}'**
  String developers(int count);

  /// No description provided for @publishers.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Distribuidora} other{Distribuidoras}}'**
  String publishers(int count);

  /// No description provided for @durationTitle.
  ///
  /// In es, this message translates to:
  /// **'Duración estimada'**
  String get durationTitle;

  /// No description provided for @durationMain.
  ///
  /// In es, this message translates to:
  /// **'Historia principal'**
  String get durationMain;

  /// No description provided for @durationExtras.
  ///
  /// In es, this message translates to:
  /// **'Principal y secundarias'**
  String get durationExtras;

  /// No description provided for @durationComplete.
  ///
  /// In es, this message translates to:
  /// **'100 % completado'**
  String get durationComplete;

  /// No description provided for @durationYours.
  ///
  /// In es, this message translates to:
  /// **'Llevas {yours} de unas {main} de historia principal'**
  String durationYours(String yours, String main);

  /// No description provided for @durationCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Según 1 persona} other{Según {count} personas}}'**
  String durationCount(int count);

  /// No description provided for @onlineOnlyTitle.
  ///
  /// In es, this message translates to:
  /// **'Solo en línea'**
  String get onlineOnlyTitle;

  /// No description provided for @onlineOnlyBody.
  ///
  /// In es, this message translates to:
  /// **'No tiene una historia que terminar: se recorre con otros, sin final.'**
  String get onlineOnlyBody;

  /// No description provided for @modeSingle.
  ///
  /// In es, this message translates to:
  /// **'En solitario'**
  String get modeSingle;

  /// No description provided for @modeMulti.
  ///
  /// In es, this message translates to:
  /// **'En compañía'**
  String get modeMulti;

  /// No description provided for @modeCoop.
  ///
  /// In es, this message translates to:
  /// **'Cooperativo'**
  String get modeCoop;

  /// No description provided for @modeSplit.
  ///
  /// In es, this message translates to:
  /// **'Pantalla dividida'**
  String get modeSplit;

  /// No description provided for @modeMmo.
  ///
  /// In es, this message translates to:
  /// **'MMO'**
  String get modeMmo;

  /// No description provided for @modeRoyale.
  ///
  /// In es, this message translates to:
  /// **'Battle royale'**
  String get modeRoyale;

  /// No description provided for @starsA11y.
  ///
  /// In es, this message translates to:
  /// **'{stars} de 5 lunas'**
  String starsA11y(String stars);

  /// No description provided for @reviewAdd.
  ///
  /// In es, this message translates to:
  /// **'Añadir reseña'**
  String get reviewAdd;

  /// No description provided for @reviewOptional.
  ///
  /// In es, this message translates to:
  /// **'Opcional: lunas y, si quieres, unas palabras'**
  String get reviewOptional;

  /// No description provided for @reviewStarsOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo con lunas queda tu nota; si escribes algo, queda como reseña. Se guarda al cerrar.'**
  String get reviewStarsOnly;

  /// No description provided for @reviewOnlyRating.
  ///
  /// In es, this message translates to:
  /// **'Le pusiste {stars} de 5 lunas'**
  String reviewOnlyRating(String stars);

  /// No description provided for @extrasTitle.
  ///
  /// In es, this message translates to:
  /// **'DLC y complementos'**
  String get extrasTitle;

  /// No description provided for @extraDlc.
  ///
  /// In es, this message translates to:
  /// **'DLC'**
  String get extraDlc;

  /// No description provided for @extraExpansion.
  ///
  /// In es, this message translates to:
  /// **'Expansión'**
  String get extraExpansion;

  /// No description provided for @extraStandalone.
  ///
  /// In es, this message translates to:
  /// **'Expansión independiente'**
  String get extraStandalone;

  /// No description provided for @extraRemake.
  ///
  /// In es, this message translates to:
  /// **'Remake'**
  String get extraRemake;

  /// No description provided for @extraRemaster.
  ///
  /// In es, this message translates to:
  /// **'Remasterización'**
  String get extraRemaster;

  /// No description provided for @similarExplore.
  ///
  /// In es, this message translates to:
  /// **'Explorar'**
  String get similarExplore;

  /// No description provided for @filterPlatform.
  ///
  /// In es, this message translates to:
  /// **'Plataforma'**
  String get filterPlatform;

  /// No description provided for @filterKind.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get filterKind;

  /// No description provided for @filterGenre.
  ///
  /// In es, this message translates to:
  /// **'Género'**
  String get filterGenre;

  /// No description provided for @filterEra.
  ///
  /// In es, this message translates to:
  /// **'Época'**
  String get filterEra;

  /// No description provided for @filterTimeLeft.
  ///
  /// In es, this message translates to:
  /// **'Lo que te queda'**
  String get filterTimeLeft;

  /// No description provided for @filterLength.
  ///
  /// In es, this message translates to:
  /// **'Duración'**
  String get filterLength;

  /// No description provided for @filterUpTo.
  ///
  /// In es, this message translates to:
  /// **'Hasta {time}'**
  String filterUpTo(String time);

  /// No description provided for @foundWorlds.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ningún mundo} =1{1 mundo} other{{count} mundos}}'**
  String foundWorlds(int count);

  /// No description provided for @foundTitles.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ningún título} =1{1 título} other{{count} títulos}}'**
  String foundTitles(int count);

  /// No description provided for @filterSort.
  ///
  /// In es, this message translates to:
  /// **'Orden'**
  String get filterSort;

  /// No description provided for @filterHideOwned.
  ///
  /// In es, this message translates to:
  /// **'Ocultar los míos'**
  String get filterHideOwned;

  /// No description provided for @filtersClear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar filtros'**
  String get filtersClear;

  /// No description provided for @eraUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Próximos lanzamientos'**
  String get eraUpcoming;

  /// No description provided for @era2020s.
  ///
  /// In es, this message translates to:
  /// **'Años 2020'**
  String get era2020s;

  /// No description provided for @era2010s.
  ///
  /// In es, this message translates to:
  /// **'Años 2010'**
  String get era2010s;

  /// No description provided for @era2000s.
  ///
  /// In es, this message translates to:
  /// **'Años 2000'**
  String get era2000s;

  /// No description provided for @era1990s.
  ///
  /// In es, this message translates to:
  /// **'Años 90'**
  String get era1990s;

  /// No description provided for @eraClassic.
  ///
  /// In es, this message translates to:
  /// **'Clásicos (antes de 1990)'**
  String get eraClassic;

  /// No description provided for @sortRelevance.
  ///
  /// In es, this message translates to:
  /// **'Relevancia'**
  String get sortRelevance;

  /// No description provided for @sortPopular.
  ///
  /// In es, this message translates to:
  /// **'Más populares'**
  String get sortPopular;

  /// No description provided for @sortNewest.
  ///
  /// In es, this message translates to:
  /// **'Más nuevos'**
  String get sortNewest;

  /// No description provided for @searchExploring.
  ///
  /// In es, this message translates to:
  /// **'Explorando'**
  String get searchExploring;

  /// No description provided for @searchHiddenOwned.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 oculto porque ya lo tienes} other{{count} ocultos porque ya los tienes}}'**
  String searchHiddenOwned(int count);

  /// No description provided for @searchNothingFiltered.
  ///
  /// In es, this message translates to:
  /// **'Nada con estos filtros'**
  String get searchNothingFiltered;

  /// No description provided for @welcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Un universo espera'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In es, this message translates to:
  /// **'La luna y el sol, bajo un mismo cielo.'**
  String get welcomeBody;

  /// No description provided for @welcomeSkip.
  ///
  /// In es, this message translates to:
  /// **'Seguir sin cuenta'**
  String get welcomeSkip;

  /// No description provided for @loginArriving.
  ///
  /// In es, this message translates to:
  /// **'Trayendo el cielo…'**
  String get loginArriving;

  /// No description provided for @loginHello.
  ///
  /// In es, this message translates to:
  /// **'Hola, {name}'**
  String loginHello(String name);

  /// No description provided for @loginReady.
  ///
  /// In es, this message translates to:
  /// **'El cielo ya llegó.'**
  String get loginReady;

  /// No description provided for @loginStillArriving.
  ///
  /// In es, this message translates to:
  /// **'El cielo sigue llegando: va a ir apareciendo.'**
  String get loginStillArriving;

  /// No description provided for @loginNoCloud.
  ///
  /// In es, this message translates to:
  /// **'La cuenta entró, pero la nube no respondió. Se puede reintentar en Perfil → Ajustes → Cuenta.'**
  String get loginNoCloud;

  /// No description provided for @movieSortPopular.
  ///
  /// In es, this message translates to:
  /// **'Más populares'**
  String get movieSortPopular;

  /// No description provided for @movieSortNewest.
  ///
  /// In es, this message translates to:
  /// **'Más recientes'**
  String get movieSortNewest;

  /// No description provided for @movieEraUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Próximos estrenos'**
  String get movieEraUpcoming;

  /// No description provided for @filterRating.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get filterRating;

  /// No description provided for @ratingAtLeast.
  ///
  /// In es, this message translates to:
  /// **'{n} o más'**
  String ratingAtLeast(int n);

  /// No description provided for @filterStreaming.
  ///
  /// In es, this message translates to:
  /// **'Dónde verla'**
  String get filterStreaming;

  /// No description provided for @streamersFailed.
  ///
  /// In es, this message translates to:
  /// **'No pudimos traer las plataformas de tu país'**
  String get streamersFailed;

  /// No description provided for @movieStoring.
  ///
  /// In es, this message translates to:
  /// **'Almacenando Solen'**
  String get movieStoring;

  /// No description provided for @seasonsTitle.
  ///
  /// In es, this message translates to:
  /// **'Temporadas'**
  String get seasonsTitle;

  /// No description provided for @seasonShort.
  ///
  /// In es, this message translates to:
  /// **'T{n}'**
  String seasonShort(int n);

  /// No description provided for @episodeFallback.
  ///
  /// In es, this message translates to:
  /// **'Episodio {n}'**
  String episodeFallback(int n);

  /// No description provided for @episodeMarkUpTo.
  ///
  /// In es, this message translates to:
  /// **'Marcar visto hasta aquí'**
  String get episodeMarkUpTo;

  /// No description provided for @episodeUnmark.
  ///
  /// In es, this message translates to:
  /// **'Desmarcar desde aquí'**
  String get episodeUnmark;

  /// No description provided for @seasonsFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron traer los episodios. Toca para reintentar.'**
  String get seasonsFailed;

  /// No description provided for @episodeShort.
  ///
  /// In es, this message translates to:
  /// **'E{n}'**
  String episodeShort(int n);

  /// No description provided for @filtersTitle.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get filtersTitle;

  /// No description provided for @filtersShow.
  ///
  /// In es, this message translates to:
  /// **'Ver resultados'**
  String get filtersShow;

  /// No description provided for @filtersShowExact.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{Sin resultados} =1{Ver 1 resultado} other{Ver {n} resultados}}'**
  String filtersShowExact(int n);

  /// No description provided for @filtersShowAbout.
  ///
  /// In es, this message translates to:
  /// **'Ver unos {n} resultados'**
  String filtersShowAbout(int n);

  /// No description provided for @searchSeveral.
  ///
  /// In es, this message translates to:
  /// **'Varias'**
  String get searchSeveral;

  /// No description provided for @filtersOn.
  ///
  /// In es, this message translates to:
  /// **'Filtros, {n} activos'**
  String filtersOn(int n);

  /// No description provided for @filterRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar {name}'**
  String filterRemove(String name);

  /// No description provided for @movieFiltersHint.
  ///
  /// In es, this message translates to:
  /// **'Género, época, nota, dónde verla'**
  String get movieFiltersHint;

  /// No description provided for @gameFiltersHint.
  ///
  /// In es, this message translates to:
  /// **'Plataforma, género, época, orden'**
  String get gameFiltersHint;

  /// No description provided for @hidingOwned.
  ///
  /// In es, this message translates to:
  /// **'Sin los míos'**
  String get hidingOwned;

  /// No description provided for @trailerOpenYoutube.
  ///
  /// In es, this message translates to:
  /// **'Abrir en YouTube'**
  String get trailerOpenYoutube;

  /// No description provided for @trailerLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando el tráiler'**
  String get trailerLoading;

  /// No description provided for @searchHistoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get searchHistoryTitle;

  /// No description provided for @searchHistoryOpened.
  ///
  /// In es, this message translates to:
  /// **'Lo que abriste'**
  String get searchHistoryOpened;

  /// No description provided for @searchHistoryQueries.
  ///
  /// In es, this message translates to:
  /// **'Búsquedas'**
  String get searchHistoryQueries;

  /// No description provided for @searchHistoryClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar historial'**
  String get searchHistoryClear;

  /// No description provided for @searchHistoryEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aquí aparecerá lo que abras y busques.'**
  String get searchHistoryEmpty;

  /// No description provided for @searchOwn.
  ///
  /// In es, this message translates to:
  /// **'En tu biblioteca'**
  String get searchOwn;

  /// No description provided for @searchInWorld.
  ///
  /// In es, this message translates to:
  /// **'Buscarlo en {world}'**
  String searchInWorld(String world);

  /// No description provided for @searchAsPerson.
  ///
  /// In es, this message translates to:
  /// **'Buscar entre personas'**
  String get searchAsPerson;

  /// No description provided for @searchAsTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar entre películas y series'**
  String get searchAsTitle;

  /// No description provided for @searchInAll.
  ///
  /// In es, this message translates to:
  /// **'Buscar en todo'**
  String get searchInAll;

  /// No description provided for @addOneHour.
  ///
  /// In es, this message translates to:
  /// **'Sumar 1 hora'**
  String get addOneHour;

  /// No description provided for @takeOneHour.
  ///
  /// In es, this message translates to:
  /// **'Quitar la hora que sumaste'**
  String get takeOneHour;

  /// No description provided for @notesSaved.
  ///
  /// In es, this message translates to:
  /// **'Guardado'**
  String get notesSaved;

  /// No description provided for @progressCardHint.
  ///
  /// In es, this message translates to:
  /// **'Toca para cambiar horas y avance'**
  String get progressCardHint;

  /// No description provided for @shelfWaitingSince.
  ///
  /// In es, this message translates to:
  /// **'«{title}» espera desde {when}'**
  String shelfWaitingSince(String title, String when);

  /// No description provided for @tonightNight.
  ///
  /// In es, this message translates to:
  /// **'Para esta noche'**
  String get tonightNight;

  /// No description provided for @tonightAfternoon.
  ///
  /// In es, this message translates to:
  /// **'Para esta tarde'**
  String get tonightAfternoon;

  /// No description provided for @tonightMorning.
  ///
  /// In es, this message translates to:
  /// **'Para hoy'**
  String get tonightMorning;

  /// No description provided for @tonightNextEpisode.
  ///
  /// In es, this message translates to:
  /// **'Sigue con el cap. {n}'**
  String tonightNextEpisode(int n);

  /// No description provided for @tonightFits.
  ///
  /// In es, this message translates to:
  /// **'Cabe esta noche · {time}'**
  String tonightFits(String time);

  /// No description provided for @tonightGenre.
  ///
  /// In es, this message translates to:
  /// **'De lo tuyo: {genre}'**
  String tonightGenre(String genre);

  /// No description provided for @tonightWaiting.
  ///
  /// In es, this message translates to:
  /// **'Espera desde {when}'**
  String tonightWaiting(String when);

  /// No description provided for @tonightStart.
  ///
  /// In es, this message translates to:
  /// **'Para empezar · {time}'**
  String tonightStart(String time);

  /// No description provided for @tonightProgress.
  ///
  /// In es, this message translates to:
  /// **'Vas en {percent} %'**
  String tonightProgress(int percent);

  /// No description provided for @tonightHours.
  ///
  /// In es, this message translates to:
  /// **'Llevas {hours}'**
  String tonightHours(String hours);

  /// No description provided for @tonightStarted.
  ///
  /// In es, this message translates to:
  /// **'Ya empezaste'**
  String get tonightStarted;

  /// No description provided for @tonightOwned.
  ///
  /// In es, this message translates to:
  /// **'Ya lo tienes'**
  String get tonightOwned;

  /// No description provided for @statusArcMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get statusArcMore;

  /// No description provided for @statusArcHint.
  ///
  /// In es, this message translates to:
  /// **'Desliza a un estado y suelta'**
  String get statusArcHint;

  /// Under a series poster in Buscar, short.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 cap.} other{{count} caps.}}'**
  String movieEpisodesShort(int count);

  /// No description provided for @movieEpisodesOf.
  ///
  /// In es, this message translates to:
  /// **'Cap. {seen} de {total}'**
  String movieEpisodesOf(int seen, int total);

  /// No description provided for @libraryLayoutSection.
  ///
  /// In es, this message translates to:
  /// **'Vista'**
  String get libraryLayoutSection;

  /// No description provided for @libraryLayoutCovers.
  ///
  /// In es, this message translates to:
  /// **'Carátulas'**
  String get libraryLayoutCovers;

  /// No description provided for @libraryLayoutList.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get libraryLayoutList;

  /// No description provided for @libraryLayoutSpines.
  ///
  /// In es, this message translates to:
  /// **'Lomos'**
  String get libraryLayoutSpines;

  /// No description provided for @libraryGroupByStatus.
  ///
  /// In es, this message translates to:
  /// **'Agrupar por estado'**
  String get libraryGroupByStatus;

  /// No description provided for @personInLibrary.
  ///
  /// In es, this message translates to:
  /// **'En tu biblioteca: {titles}'**
  String personInLibrary(String titles);

  /// No description provided for @sunSky.
  ///
  /// In es, this message translates to:
  /// **'El cielo de Sunny'**
  String get sunSky;

  /// No description provided for @sunEmbers.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 brasa} other{{count} brasas}}'**
  String sunEmbers(int count);

  /// No description provided for @sunOrbits.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 órbita} other{{count} órbitas}}'**
  String sunOrbits(int count);

  /// No description provided for @sunOrbitOf.
  ///
  /// In es, this message translates to:
  /// **'ÓRBITA DE {genre}'**
  String sunOrbitOf(String genre);

  /// No description provided for @sunWandering.
  ///
  /// In es, this message translates to:
  /// **'BRASA ERRANTE'**
  String get sunWandering;

  /// No description provided for @sunNoGenre.
  ///
  /// In es, this message translates to:
  /// **'Sin género'**
  String get sunNoGenre;

  /// No description provided for @sunDark.
  ///
  /// In es, this message translates to:
  /// **'El sol aún no tiene brasas. Cada película o serie que veas encenderá una a su alrededor.'**
  String get sunDark;

  /// No description provided for @sunTapHint.
  ///
  /// In es, this message translates to:
  /// **'Toca una brasa para ver su título'**
  String get sunTapHint;

  /// No description provided for @sunSeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo el cielo'**
  String get sunSeeAll;

  /// No description provided for @sunKeySeen.
  ///
  /// In es, this message translates to:
  /// **'Vista'**
  String get sunKeySeen;

  /// No description provided for @sunKeyLoved.
  ///
  /// In es, this message translates to:
  /// **'Favorita'**
  String get sunKeyLoved;

  /// No description provided for @sunKeyAsh.
  ///
  /// In es, this message translates to:
  /// **'Abandonada'**
  String get sunKeyAsh;

  /// No description provided for @sunAshLine.
  ///
  /// In es, this message translates to:
  /// **'La dejaste a medias: aquí queda su ceniza, por si vuelves.'**
  String get sunAshLine;

  /// No description provided for @sunSeenOn.
  ///
  /// In es, this message translates to:
  /// **'Vista el {date}'**
  String sunSeenOn(String date);

  /// No description provided for @sunCardBody.
  ///
  /// In es, this message translates to:
  /// **'{embers} en {orbits}'**
  String sunCardBody(String embers, String orbits);

  /// No description provided for @priorityAction.
  ///
  /// In es, this message translates to:
  /// **'Ordenar'**
  String get priorityAction;

  /// No description provided for @priorityTitle.
  ///
  /// In es, this message translates to:
  /// **'Ordena por prioridad'**
  String get priorityTitle;

  /// No description provided for @priorityHint.
  ///
  /// In es, this message translates to:
  /// **'Arrastra desde la manija: arriba lo que más te importa.'**
  String get priorityHint;

  /// No description provided for @priorityHandle.
  ///
  /// In es, this message translates to:
  /// **'Arrastrar para ordenar'**
  String get priorityHandle;

  /// No description provided for @shelfMovedTo.
  ///
  /// In es, this message translates to:
  /// **'«{title}» pasó a {shelf}'**
  String shelfMovedTo(String title, String shelf);

  /// No description provided for @filterOwnedOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo los que tengo'**
  String get filterOwnedOnly;

  /// No description provided for @motionSection.
  ///
  /// In es, this message translates to:
  /// **'Movimiento'**
  String get motionSection;

  /// No description provided for @animationsTitle.
  ///
  /// In es, this message translates to:
  /// **'Animaciones'**
  String get animationsTitle;

  /// No description provided for @animationsBody.
  ///
  /// In es, this message translates to:
  /// **'El cielo que se abre, el eclipse y las portadas que vuelan. Apágalas si prefieres todo quieto.'**
  String get animationsBody;

  /// No description provided for @skyMoodTitle.
  ///
  /// In es, this message translates to:
  /// **'Cielo'**
  String get skyMoodTitle;

  /// No description provided for @skyMoodFull.
  ///
  /// In es, this message translates to:
  /// **'Completo'**
  String get skyMoodFull;

  /// No description provided for @skyMoodCalm.
  ///
  /// In es, this message translates to:
  /// **'Tranquilo'**
  String get skyMoodCalm;

  /// No description provided for @skyMoodStill.
  ///
  /// In es, this message translates to:
  /// **'Quieto'**
  String get skyMoodStill;

  /// No description provided for @skyMoodFullBody.
  ///
  /// In es, this message translates to:
  /// **'Todo encendido. Se calma solo cuando el teléfono ahorra batería.'**
  String get skyMoodFullBody;

  /// No description provided for @skyMoodCalmBody.
  ///
  /// In es, this message translates to:
  /// **'Más discreto y sin estrellas fugaces: gasta menos batería.'**
  String get skyMoodCalmBody;

  /// No description provided for @skyMoodStillBody.
  ///
  /// In es, this message translates to:
  /// **'Las estrellas, la luna y el sol no se mueven. El resto de la app sí.'**
  String get skyMoodStillBody;

  /// No description provided for @bridgeInSunny.
  ///
  /// In es, this message translates to:
  /// **'En Sunny'**
  String get bridgeInSunny;

  /// No description provided for @bridgeFromTsuki.
  ///
  /// In es, this message translates to:
  /// **'Viene de Tsuki'**
  String get bridgeFromTsuki;

  /// No description provided for @bridgeWorldFinished.
  ///
  /// In es, this message translates to:
  /// **'Terminaste este mundo. Su historia sigue en Sunny.'**
  String get bridgeWorldFinished;

  /// No description provided for @bridgeMovieSeen.
  ///
  /// In es, this message translates to:
  /// **'Ya la viste. El mundo donde nació te espera en Tsuki.'**
  String get bridgeMovieSeen;

  /// No description provided for @searchCorrected.
  ///
  /// In es, this message translates to:
  /// **'Resultados para «{title}»'**
  String searchCorrected(String title);

  /// No description provided for @searchCorrectedUse.
  ///
  /// In es, this message translates to:
  /// **'Toca para buscarlo así'**
  String get searchCorrectedUse;

  /// No description provided for @yearTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu año en Constelar'**
  String get yearTitle;

  /// No description provided for @yearCardOpen.
  ///
  /// In es, this message translates to:
  /// **'Recorre tu {year}'**
  String yearCardOpen(int year);

  /// No description provided for @yearSoFar.
  ///
  /// In es, this message translates to:
  /// **'{year}, hasta hoy'**
  String yearSoFar(int year);

  /// No description provided for @yearSwipe.
  ///
  /// In es, this message translates to:
  /// **'Desliza para recorrerlo'**
  String get yearSwipe;

  /// No description provided for @yearTsukiStars.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{mundo se volvió estrella} other{mundos se volvieron estrella}}'**
  String yearTsukiStars(int count);

  /// No description provided for @yearTsukiHours.
  ///
  /// In es, this message translates to:
  /// **'horas cruzando mundos'**
  String get yearTsukiHours;

  /// No description provided for @yearGenre.
  ///
  /// In es, this message translates to:
  /// **'Tu constelación: {genre}'**
  String yearGenre(String genre);

  /// No description provided for @yearPlatform.
  ///
  /// In es, this message translates to:
  /// **'Casi siempre en {platform}'**
  String yearPlatform(String platform);

  /// No description provided for @yearBestWorld.
  ///
  /// In es, this message translates to:
  /// **'Tu mundo del año'**
  String get yearBestWorld;

  /// No description provided for @yearSunnySeen.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{película vista} other{películas vistas}}'**
  String yearSunnySeen(int count);

  /// No description provided for @yearSeriesFinished.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{y 1 serie terminada} other{y {count} series terminadas}}'**
  String yearSeriesFinished(int count);

  /// No description provided for @yearSeriesOnly.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{serie terminada} other{series terminadas}}'**
  String yearSeriesOnly(int count);

  /// No description provided for @yearScreenTime.
  ///
  /// In es, this message translates to:
  /// **'horas frente a la pantalla'**
  String get yearScreenTime;

  /// No description provided for @yearScreenDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Más de un día entero, sin parar.} other{Más de {count} días enteros, sin parar.}}'**
  String yearScreenDays(int count);

  /// No description provided for @yearPeakMonth.
  ///
  /// In es, this message translates to:
  /// **'Tu mes: {month}'**
  String yearPeakMonth(String month);

  /// No description provided for @yearDirector.
  ///
  /// In es, this message translates to:
  /// **'Volviste {count} veces a {name}'**
  String yearDirector(String name, int count);

  /// No description provided for @yearBestWork.
  ///
  /// In es, this message translates to:
  /// **'Lo mejor que viste'**
  String get yearBestWork;

  /// No description provided for @yearStreak.
  ///
  /// In es, this message translates to:
  /// **'días seguidos: tu racha más larga del año'**
  String get yearStreak;

  /// No description provided for @yearActiveDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día con luz en el año} other{{count} días con luz en el año}}'**
  String yearActiveDays(int count);

  /// No description provided for @yearGathered.
  ///
  /// In es, this message translates to:
  /// **'Lo que juntaste'**
  String get yearGathered;

  /// No description provided for @yearSkyTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu cielo {year}'**
  String yearSkyTitle(int year);

  /// No description provided for @yearSkyLegend.
  ///
  /// In es, this message translates to:
  /// **'Cada luz es un mundo terminado o algo que viste, en su día del año.'**
  String get yearSkyLegend;

  /// No description provided for @yearStarsLabel.
  ///
  /// In es, this message translates to:
  /// **'estrellas'**
  String get yearStarsLabel;

  /// No description provided for @yearSeenLabel.
  ///
  /// In es, this message translates to:
  /// **'vistas'**
  String get yearSeenLabel;

  /// No description provided for @yearDaysLabel.
  ///
  /// In es, this message translates to:
  /// **'días con luz'**
  String get yearDaysLabel;

  /// No description provided for @yearShare.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get yearShare;

  /// No description provided for @yearShareText.
  ///
  /// In es, this message translates to:
  /// **'Mi {year} en Constelar'**
  String yearShareText(int year);

  /// No description provided for @yearShareFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo compartir la imagen'**
  String get yearShareFailed;

  /// No description provided for @shareSky.
  ///
  /// In es, this message translates to:
  /// **'Compartir mi cielo'**
  String get shareSky;

  /// No description provided for @shareSkyText.
  ///
  /// In es, this message translates to:
  /// **'Mi cielo en Constelar'**
  String get shareSkyText;

  /// No description provided for @yearCardSky.
  ///
  /// In es, this message translates to:
  /// **'Mi cielo'**
  String get yearCardSky;

  /// No description provided for @yearCardSummary.
  ///
  /// In es, this message translates to:
  /// **'Mi resumen'**
  String get yearCardSummary;

  /// No description provided for @yearCardWorld.
  ///
  /// In es, this message translates to:
  /// **'Mundo del año'**
  String get yearCardWorld;

  /// No description provided for @yearCardMovie.
  ///
  /// In es, this message translates to:
  /// **'Película del año'**
  String get yearCardMovie;

  /// No description provided for @yearCardSeries.
  ///
  /// In es, this message translates to:
  /// **'Serie del año'**
  String get yearCardSeries;

  /// No description provided for @yearCardPlayed.
  ///
  /// In es, this message translates to:
  /// **'horas jugadas'**
  String get yearCardPlayed;

  /// No description provided for @yearCardWatched.
  ///
  /// In es, this message translates to:
  /// **'horas vistas'**
  String get yearCardWatched;

  /// No description provided for @yearCardStreak.
  ///
  /// In es, this message translates to:
  /// **'días de racha'**
  String get yearCardStreak;

  /// No description provided for @shareCard.
  ///
  /// In es, this message translates to:
  /// **'Compartir una tarjeta'**
  String get shareCard;

  /// No description provided for @shareWithReview.
  ///
  /// In es, this message translates to:
  /// **'Con mi reseña'**
  String get shareWithReview;

  /// No description provided for @shareCardText.
  ///
  /// In es, this message translates to:
  /// **'{title} en Constelar'**
  String shareCardText(String title);

  /// No description provided for @yearEmpty.
  ///
  /// In es, this message translates to:
  /// **'Tu año recién empieza a brillar. Vuelve cuando haya más luz.'**
  String get yearEmpty;

  /// No description provided for @steamTitle.
  ///
  /// In es, this message translates to:
  /// **'Desde Steam'**
  String get steamTitle;

  /// No description provided for @steamBody.
  ///
  /// In es, this message translates to:
  /// **'Tus juegos, con sus horas.'**
  String get steamBody;

  /// No description provided for @steamHint.
  ///
  /// In es, this message translates to:
  /// **'Tu perfil: enlace, nombre o número'**
  String get steamHint;

  /// No description provided for @steamPublic.
  ///
  /// In es, this message translates to:
  /// **'Los detalles de tus juegos deben ser públicos: en Steam, Editar perfil, Privacidad.'**
  String get steamPublic;

  /// No description provided for @steamFind.
  ///
  /// In es, this message translates to:
  /// **'Buscar mis juegos'**
  String get steamFind;

  /// No description provided for @steamReading.
  ///
  /// In es, this message translates to:
  /// **'Mirando tu biblioteca de Steam'**
  String get steamReading;

  /// No description provided for @steamSaving.
  ///
  /// In es, this message translates to:
  /// **'Trayendo tus juegos'**
  String get steamSaving;

  /// No description provided for @steamMissing.
  ///
  /// In es, this message translates to:
  /// **'No hay un perfil así en Steam. Prueba con el enlace completo de tu perfil.'**
  String get steamMissing;

  /// No description provided for @steamPrivate.
  ///
  /// In es, this message translates to:
  /// **'Ese perfil no muestra sus juegos. En Steam, Editar perfil, Privacidad, pon «Detalles de los juegos» en público y vuelve a intentarlo.'**
  String get steamPrivate;

  /// No description provided for @steamOffline.
  ///
  /// In es, this message translates to:
  /// **'No pudimos preguntarle a Steam. Intenta de nuevo en un momento.'**
  String get steamOffline;

  /// No description provided for @steamFound.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Sin juegos en Steam} =1{1 juego en Steam} other{{count} juegos en Steam}}'**
  String steamFound(int count);

  /// No description provided for @steamFresh.
  ///
  /// In es, this message translates to:
  /// **'{fresh, plural, =0{Ninguno nuevo} =1{1 nuevo} other{{fresh} nuevos}}, {played, plural, =0{ninguno jugado} =1{1 jugado} other{{played} jugados}}'**
  String steamFresh(int fresh, int played);

  /// No description provided for @steamBetter.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 que ya tienes se completa} other{{count} que ya tienes se completan}}'**
  String steamBetter(int count);

  /// No description provided for @steamNothingNew.
  ///
  /// In es, this message translates to:
  /// **'Ya está todo en tu biblioteca'**
  String get steamNothingNew;

  /// No description provided for @steamStatusNote.
  ///
  /// In es, this message translates to:
  /// **'Los que jugaste este último mes llegan En curso; el resto, Pendiente con sus horas. Steam no dice cuáles terminaste: eso lo marcas tú.'**
  String get steamStatusNote;

  /// No description provided for @steamBringPlayed.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Traer el que jugué} other{Traer los {count} que jugué}}'**
  String steamBringPlayed(int count);

  /// No description provided for @steamBringAll.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Traer el nuevo} other{Traer los {count} nuevos}}'**
  String steamBringAll(int count);

  /// No description provided for @steamUpdate.
  ///
  /// In es, this message translates to:
  /// **'Actualizar mis horas'**
  String get steamUpdate;

  /// No description provided for @steamOther.
  ///
  /// In es, this message translates to:
  /// **'Otro perfil'**
  String get steamOther;

  /// No description provided for @steamDone.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{No llegó nada nuevo} =1{Llegó 1 juego} other{Llegaron {count} juegos}}'**
  String steamDone(int count);

  /// No description provided for @steamMissingHint.
  ///
  /// In es, this message translates to:
  /// **'Puedes buscarlos a mano en Tsuki.'**
  String get steamMissingHint;

  /// No description provided for @steamAgain.
  ///
  /// In es, this message translates to:
  /// **'Volver a mirar Steam'**
  String get steamAgain;

  /// No description provided for @importSection.
  ///
  /// In es, this message translates to:
  /// **'Traer tu historial'**
  String get importSection;

  /// No description provided for @importTitle.
  ///
  /// In es, this message translates to:
  /// **'Desde Letterboxd o IMDb'**
  String get importTitle;

  /// No description provided for @importBody.
  ///
  /// In es, this message translates to:
  /// **'Lo que has visto, con sus fechas, notas y reseñas, y tu lista de pendientes.'**
  String get importBody;

  /// No description provided for @importHowLetterboxd.
  ///
  /// In es, this message translates to:
  /// **'En su web: Ajustes, Datos, Exportar. Elige aquí el ZIP que te llega.'**
  String get importHowLetterboxd;

  /// No description provided for @importHowImdb.
  ///
  /// In es, this message translates to:
  /// **'En su web: tus calificaciones o tu lista de seguimiento, y Exportar. Elige aquí el CSV; si tienes los dos, primero uno y después el otro.'**
  String get importHowImdb;

  /// No description provided for @importChoose.
  ///
  /// In es, this message translates to:
  /// **'Elegir archivo'**
  String get importChoose;

  /// No description provided for @importRunning.
  ///
  /// In es, this message translates to:
  /// **'Trayendo tu historial'**
  String get importRunning;

  /// No description provided for @importProgress.
  ///
  /// In es, this message translates to:
  /// **'{looked} de {total} · nuevos: {added}'**
  String importProgress(int looked, int total, int added);

  /// No description provided for @importKeepUsing.
  ///
  /// In es, this message translates to:
  /// **'Puedes seguir usando la app mientras llegan.'**
  String get importKeepUsing;

  /// No description provided for @importStop.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get importStop;

  /// No description provided for @importDone.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{No llegó nada nuevo} =1{Llegó 1 título} other{Llegaron {count} títulos}}'**
  String importDone(int count);

  /// No description provided for @importUpdated.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 que ya tenías quedó más completo} other{{count} que ya tenías quedaron más completos}}'**
  String importUpdated(int count);

  /// No description provided for @importMissing.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 no se encontró} other{{count} no se encontraron}}'**
  String importMissing(int count);

  /// No description provided for @importMissingHint.
  ///
  /// In es, this message translates to:
  /// **'Puedes buscarlos a mano en Sunny.'**
  String get importMissingHint;

  /// No description provided for @importAgain.
  ///
  /// In es, this message translates to:
  /// **'Importar otro archivo'**
  String get importAgain;

  /// No description provided for @importEmpty.
  ///
  /// In es, this message translates to:
  /// **'Ahí no hay películas ni series. Elige la exportación de Letterboxd (el ZIP o uno de sus CSV) o un CSV de IMDb.'**
  String get importEmpty;

  /// No description provided for @importOffline.
  ///
  /// In es, this message translates to:
  /// **'Se perdió la conexión. Lo que alcanzó a llegar quedó guardado: vuelve a intentarlo y seguirá desde ahí.'**
  String get importOffline;

  /// No description provided for @importRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get importRetry;

  /// No description provided for @seasonMarkWhole.
  ///
  /// In es, this message translates to:
  /// **'Marcar temporada'**
  String get seasonMarkWhole;

  /// No description provided for @seasonSeenWhole.
  ///
  /// In es, this message translates to:
  /// **'Temporada vista'**
  String get seasonSeenWhole;

  /// No description provided for @seriesKeptWatching.
  ///
  /// In es, this message translates to:
  /// **'Guardada en Viendo'**
  String get seriesKeptWatching;

  /// No description provided for @widgetLit.
  ///
  /// In es, this message translates to:
  /// **'Hoy ya cuenta'**
  String get widgetLit;

  /// No description provided for @widgetAtRisk.
  ///
  /// In es, this message translates to:
  /// **'Enciéndela hoy'**
  String get widgetAtRisk;

  /// No description provided for @widgetOut.
  ///
  /// In es, this message translates to:
  /// **'Empieza hoy'**
  String get widgetOut;

  /// No description provided for @widgetDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{día de racha} other{días de racha}}'**
  String widgetDays(int count);

  /// No description provided for @widgetNothing.
  ///
  /// In es, this message translates to:
  /// **'Nada en curso. Lo que estés viendo o cruzando aparece aquí.'**
  String get widgetNothing;

  /// No description provided for @moonNew.
  ///
  /// In es, this message translates to:
  /// **'Luna nueva'**
  String get moonNew;

  /// No description provided for @moonWaxingCrescent.
  ///
  /// In es, this message translates to:
  /// **'Luna creciente'**
  String get moonWaxingCrescent;

  /// No description provided for @moonFirstQuarter.
  ///
  /// In es, this message translates to:
  /// **'Cuarto creciente'**
  String get moonFirstQuarter;

  /// No description provided for @moonWaxingGibbous.
  ///
  /// In es, this message translates to:
  /// **'Gibosa creciente'**
  String get moonWaxingGibbous;

  /// No description provided for @moonFull.
  ///
  /// In es, this message translates to:
  /// **'Luna llena'**
  String get moonFull;

  /// No description provided for @moonWaningGibbous.
  ///
  /// In es, this message translates to:
  /// **'Gibosa menguante'**
  String get moonWaningGibbous;

  /// No description provided for @moonLastQuarter.
  ///
  /// In es, this message translates to:
  /// **'Cuarto menguante'**
  String get moonLastQuarter;

  /// No description provided for @moonWaningCrescent.
  ///
  /// In es, this message translates to:
  /// **'Luna menguante'**
  String get moonWaningCrescent;

  /// No description provided for @spoilerTap.
  ///
  /// In es, this message translates to:
  /// **'Toca para ver'**
  String get spoilerTap;

  /// No description provided for @spoilerNotSeen.
  ///
  /// In es, this message translates to:
  /// **'Aún no lo ves'**
  String get spoilerNotSeen;

  /// No description provided for @spoilerEnding.
  ///
  /// In es, this message translates to:
  /// **'Puede contar el final'**
  String get spoilerEnding;

  /// No description provided for @spoilersSection.
  ///
  /// In es, this message translates to:
  /// **'Spoilers'**
  String get spoilersSection;

  /// No description provided for @spoilersTitle.
  ///
  /// In es, this message translates to:
  /// **'Proteger de spoilers'**
  String get spoilersTitle;

  /// No description provided for @spoilersBody.
  ///
  /// In es, this message translates to:
  /// **'Tapa los episodios que vienen después del que te toca. Un toque los muestra.'**
  String get spoilersBody;

  /// No description provided for @myStreamersTitle.
  ///
  /// In es, this message translates to:
  /// **'Mis plataformas'**
  String get myStreamersTitle;

  /// No description provided for @myStreamersPick.
  ///
  /// In es, this message translates to:
  /// **'Elige tus plataformas'**
  String get myStreamersPick;

  /// No description provided for @myStreamersBody.
  ///
  /// In es, this message translates to:
  /// **'Marca las que tienes: cada título te dirá si lo puedes ver en ellas, y Buscar puede mirar solo ahí.'**
  String get myStreamersBody;

  /// No description provided for @watchOnMine.
  ///
  /// In es, this message translates to:
  /// **'Lo tienes en {names}'**
  String watchOnMine(String names);

  /// No description provided for @watchNotMine.
  ///
  /// In es, this message translates to:
  /// **'No está en tus plataformas'**
  String get watchNotMine;

  /// No description provided for @streamersMore.
  ///
  /// In es, this message translates to:
  /// **'{name} +{count}'**
  String streamersMore(String name, int count);

  /// No description provided for @searchOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get searchOffline;

  /// No description provided for @searchOfflineBody.
  ///
  /// In es, this message translates to:
  /// **'Conéctate a internet y vuelve a intentarlo. Al volver a la app lo intentamos solos.'**
  String get searchOfflineBody;

  /// No description provided for @searchSlow.
  ///
  /// In es, this message translates to:
  /// **'La búsqueda tardó demasiado'**
  String get searchSlow;

  /// No description provided for @searchSlowBody.
  ///
  /// In es, this message translates to:
  /// **'A veces despierta lenta tras un rato quieta. Intenta de nuevo.'**
  String get searchSlowBody;

  /// No description provided for @searchServerBody.
  ///
  /// In es, this message translates to:
  /// **'El problema es de nuestro lado. Intenta de nuevo en un rato.'**
  String get searchServerBody;

  /// No description provided for @searchWaking.
  ///
  /// In es, this message translates to:
  /// **'Un momento, a veces tarda unos segundos…'**
  String get searchWaking;

  /// No description provided for @sunsA11y.
  ///
  /// In es, this message translates to:
  /// **'{stars} de 5 soles'**
  String sunsA11y(String stars);

  /// No description provided for @llegadaTitle.
  ///
  /// In es, this message translates to:
  /// **'Llegó a {service}'**
  String llegadaTitle(String service);

  /// No description provided for @llegadaBody.
  ///
  /// In es, this message translates to:
  /// **'{title}, que tenías por ver, ya está ahí.'**
  String llegadaBody(String title);

  /// No description provided for @llegadasManyTitle.
  ///
  /// In es, this message translates to:
  /// **'{count} de tus títulos por ver llegaron a tus plataformas'**
  String llegadasManyTitle(int count);

  /// No description provided for @llegadasManyBody.
  ///
  /// In es, this message translates to:
  /// **'Toca para verlos en tu cine.'**
  String get llegadasManyBody;

  /// No description provided for @llegadaChannel.
  ///
  /// In es, this message translates to:
  /// **'Llegadas a tus plataformas'**
  String get llegadaChannel;

  /// No description provided for @llegadaChannelBody.
  ///
  /// In es, this message translates to:
  /// **'Cuando algo que tienes por ver llega a uno de tus servicios.'**
  String get llegadaChannelBody;

  /// No description provided for @respaldoSection.
  ///
  /// In es, this message translates to:
  /// **'Respaldo'**
  String get respaldoSection;

  /// No description provided for @respaldoTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca en un archivo'**
  String get respaldoTitle;

  /// No description provided for @respaldoBody.
  ///
  /// In es, this message translates to:
  /// **'Guarda todo (mundos, cine, Seron, Usurpadores, Bóvedas, Travesías) donde quieras y tráelo de vuelta en este u otro teléfono, con o sin cuenta.'**
  String get respaldoBody;

  /// No description provided for @respaldoSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar respaldo'**
  String get respaldoSave;

  /// No description provided for @respaldoBring.
  ///
  /// In es, this message translates to:
  /// **'Recuperar'**
  String get respaldoBring;

  /// No description provided for @respaldoBringTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Recuperar este respaldo?'**
  String get respaldoBringTitle;

  /// No description provided for @respaldoBringBody.
  ///
  /// In es, this message translates to:
  /// **'Se suma a lo que ya tienes: de cada cosa queda la versión más reciente. No se borra nada.'**
  String get respaldoBringBody;

  /// No description provided for @respaldoBrought.
  ///
  /// In es, this message translates to:
  /// **'Respaldo recuperado'**
  String get respaldoBrought;

  /// No description provided for @respaldoBroughtDetail.
  ///
  /// In es, this message translates to:
  /// **'{worlds} mundos y {titles} títulos en el archivo'**
  String respaldoBroughtDetail(int worlds, int titles);

  /// No description provided for @respaldoNotOne.
  ///
  /// In es, this message translates to:
  /// **'Ese archivo no es un respaldo de Constelar'**
  String get respaldoNotOne;

  /// No description provided for @respaldoSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el respaldo'**
  String get respaldoSaveFailed;

  /// No description provided for @respaldoBringFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo recuperar el respaldo'**
  String get respaldoBringFailed;

  /// No description provided for @movieNameMovie.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la película'**
  String get movieNameMovie;

  /// No description provided for @movieNameSeries.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la serie'**
  String get movieNameSeries;

  /// No description provided for @cineWeekSolen.
  ///
  /// In es, this message translates to:
  /// **'+{count} Solen'**
  String cineWeekSolen(int count);

  /// No description provided for @cineWeekQuiet.
  ///
  /// In es, this message translates to:
  /// **'Ve algo y se enciende el día'**
  String get cineWeekQuiet;

  /// No description provided for @tsukiEpithet.
  ///
  /// In es, this message translates to:
  /// **'La luna de los mundos'**
  String get tsukiEpithet;

  /// No description provided for @homeWeekSeron.
  ///
  /// In es, this message translates to:
  /// **'+{count} Seron'**
  String homeWeekSeron(int count);

  /// No description provided for @tsukiWeekQuiet.
  ///
  /// In es, this message translates to:
  /// **'Avanza en un mundo y se enciende el día'**
  String get tsukiWeekQuiet;

  /// No description provided for @navExplore.
  ///
  /// In es, this message translates to:
  /// **'Explorar'**
  String get navExplore;

  /// No description provided for @exploreMoviesNow.
  ///
  /// In es, this message translates to:
  /// **'Películas del momento'**
  String get exploreMoviesNow;

  /// No description provided for @exploreSeriesNow.
  ///
  /// In es, this message translates to:
  /// **'Series del momento'**
  String get exploreSeriesNow;

  /// No description provided for @exploreUpcomingMovies.
  ///
  /// In es, this message translates to:
  /// **'Próximos estrenos'**
  String get exploreUpcomingMovies;

  /// No description provided for @exploreOn.
  ///
  /// In es, this message translates to:
  /// **'En {name}'**
  String exploreOn(String name);

  /// No description provided for @exploreDecadeBest.
  ///
  /// In es, this message translates to:
  /// **'Lo mejor de esta década'**
  String get exploreDecadeBest;

  /// No description provided for @exploreClassics.
  ///
  /// In es, this message translates to:
  /// **'Clásicos'**
  String get exploreClassics;

  /// No description provided for @exploreCartoons.
  ///
  /// In es, this message translates to:
  /// **'Animadas: Disney, Pixar y más'**
  String get exploreCartoons;

  /// No description provided for @exploreCartoonsBest.
  ///
  /// In es, this message translates to:
  /// **'Las mejores animadas de siempre'**
  String get exploreCartoonsBest;

  /// No description provided for @movieFilterCartoons.
  ///
  /// In es, this message translates to:
  /// **'Disney, Pixar y más'**
  String get movieFilterCartoons;

  /// No description provided for @exploreTopWeek.
  ///
  /// In es, this message translates to:
  /// **'Top {count} de la semana'**
  String exploreTopWeek(int count);

  /// No description provided for @exploreTopYear.
  ///
  /// In es, this message translates to:
  /// **'Top {count} de este año'**
  String exploreTopYear(int count);

  /// No description provided for @exploreRank.
  ///
  /// In es, this message translates to:
  /// **'Número {n}'**
  String exploreRank(int n);

  /// No description provided for @exploreBecauseShort.
  ///
  /// In es, this message translates to:
  /// **'Porque te gustó'**
  String get exploreBecauseShort;

  /// No description provided for @exploreRenewFailed.
  ///
  /// In es, this message translates to:
  /// **'No pude traer cosas nuevas. Revisa tu conexión.'**
  String get exploreRenewFailed;

  /// No description provided for @surpriseTitle.
  ///
  /// In es, this message translates to:
  /// **'Sorpréndeme'**
  String get surpriseTitle;

  /// No description provided for @surpriseTitles.
  ///
  /// In es, this message translates to:
  /// **'Una película o serie elegida para ti'**
  String get surpriseTitles;

  /// No description provided for @surpriseWorlds.
  ///
  /// In es, this message translates to:
  /// **'Un mundo elegido para ti'**
  String get surpriseWorlds;

  /// No description provided for @surpriseLuck.
  ///
  /// In es, this message translates to:
  /// **'De lo mejor valorado'**
  String get surpriseLuck;

  /// No description provided for @surpriseAgain.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get surpriseAgain;

  /// No description provided for @surpriseAgainWorld.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get surpriseAgainWorld;

  /// No description provided for @surpriseNothing.
  ///
  /// In es, this message translates to:
  /// **'Esta vez no encontré nada que no tengas.'**
  String get surpriseNothing;

  /// No description provided for @surpriseFailed.
  ///
  /// In es, this message translates to:
  /// **'La estrella se perdió en el camino. Revisa tu conexión.'**
  String get surpriseFailed;

  /// No description provided for @exploreTonightMovies.
  ///
  /// In es, this message translates to:
  /// **'Películas de hasta {time}'**
  String exploreTonightMovies(String time);

  /// No description provided for @exploreTonightSeries.
  ///
  /// In es, this message translates to:
  /// **'Con capítulos de {minutes} minutos o menos'**
  String exploreTonightSeries(int minutes);

  /// No description provided for @exploreTonightWorlds.
  ///
  /// In es, this message translates to:
  /// **'Se terminan en {hours} horas o menos'**
  String exploreTonightWorlds(int hours);

  /// No description provided for @exploreOnMine.
  ///
  /// In es, this message translates to:
  /// **'en tus plataformas'**
  String get exploreOnMine;

  /// No description provided for @filterShort.
  ///
  /// In es, this message translates to:
  /// **'Para una noche'**
  String get filterShort;

  /// No description provided for @exploreCartoonsKind.
  ///
  /// In es, this message translates to:
  /// **'Animadas'**
  String get exploreCartoonsKind;

  /// No description provided for @exploreCartoonSeries.
  ///
  /// In es, this message translates to:
  /// **'Series animadas'**
  String get exploreCartoonSeries;

  /// No description provided for @exploreCartoonSeriesBest.
  ///
  /// In es, this message translates to:
  /// **'Las mejores series animadas'**
  String get exploreCartoonSeriesBest;

  /// No description provided for @exploreTensBest.
  ///
  /// In es, this message translates to:
  /// **'Lo mejor de los 2010'**
  String get exploreTensBest;

  /// No description provided for @exploreTopOn.
  ///
  /// In es, this message translates to:
  /// **'Top {count} en {name}'**
  String exploreTopOn(int count, String name);

  /// No description provided for @surpriseMovie.
  ///
  /// In es, this message translates to:
  /// **'Una película elegida para ti'**
  String get surpriseMovie;

  /// No description provided for @surpriseSeries.
  ///
  /// In es, this message translates to:
  /// **'Una serie elegida para ti'**
  String get surpriseSeries;

  /// No description provided for @surpriseCartoon.
  ///
  /// In es, this message translates to:
  /// **'Algo animado elegido para ti'**
  String get surpriseCartoon;

  /// No description provided for @surpriseWorldOn.
  ///
  /// In es, this message translates to:
  /// **'Un mundo de {name} elegido para ti'**
  String surpriseWorldOn(String name);

  /// No description provided for @asideAction.
  ///
  /// In es, this message translates to:
  /// **'No me interesa'**
  String get asideAction;

  /// No description provided for @asideDone.
  ///
  /// In es, this message translates to:
  /// **'No te lo mostraré más'**
  String get asideDone;

  /// No description provided for @asideTitle.
  ///
  /// In es, this message translates to:
  /// **'Lo que no te interesa'**
  String get asideTitle;

  /// No description provided for @asideBody.
  ///
  /// In es, this message translates to:
  /// **'No aparece en Explorar ni en Sorpréndeme. Tócalo para que vuelva a aparecer.'**
  String get asideBody;

  /// No description provided for @asideBring.
  ///
  /// In es, this message translates to:
  /// **'Volver a mostrar {title}'**
  String asideBring(String title);

  /// No description provided for @asideNone.
  ///
  /// In es, this message translates to:
  /// **'No hay nada aquí. Todo puede volver a aparecer.'**
  String get asideNone;

  /// No description provided for @exploreUpcomingWorlds.
  ///
  /// In es, this message translates to:
  /// **'Próximos lanzamientos'**
  String get exploreUpcomingWorlds;

  /// No description provided for @episodesEarlier.
  ///
  /// In es, this message translates to:
  /// **'Ver {count} anteriores'**
  String episodesEarlier(int count);

  /// No description provided for @episodesMore.
  ///
  /// In es, this message translates to:
  /// **'Ver {count} más'**
  String episodesMore(int count);

  /// No description provided for @weekTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu semana'**
  String get weekTitle;

  /// No description provided for @weekSpan.
  ///
  /// In es, this message translates to:
  /// **'Del {from} al {to}'**
  String weekSpan(String from, String to);

  /// No description provided for @weekDone.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{terminado} other{terminados}}'**
  String weekDone(int count);

  /// No description provided for @weekSeen.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{vista} other{vistas}}'**
  String weekSeen(int count);

  /// No description provided for @weekHours.
  ///
  /// In es, this message translates to:
  /// **'horas'**
  String get weekHours;

  /// No description provided for @weekHighlight.
  ///
  /// In es, this message translates to:
  /// **'La luz de la semana'**
  String get weekHighlight;

  /// No description provided for @weekMore.
  ///
  /// In es, this message translates to:
  /// **'{hours} más que la semana pasada'**
  String weekMore(String hours);

  /// No description provided for @weekLess.
  ///
  /// In es, this message translates to:
  /// **'{hours} menos que la semana pasada'**
  String weekLess(String hours);

  /// No description provided for @weekSame.
  ///
  /// In es, this message translates to:
  /// **'Igual que la semana pasada'**
  String get weekSame;

  /// No description provided for @weekDaysLit.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 de 7 días con luz} other{{count} de 7 días con luz}}'**
  String weekDaysLit(int count);

  /// No description provided for @weekWorlds.
  ///
  /// In es, this message translates to:
  /// **'Mundos que cruzaste'**
  String get weekWorlds;

  /// No description provided for @weekStars.
  ///
  /// In es, this message translates to:
  /// **'Mundos terminados'**
  String get weekStars;

  /// No description provided for @weekWatched.
  ///
  /// In es, this message translates to:
  /// **'Lo que viste'**
  String get weekWatched;

  /// No description provided for @weekNoticeTitle.
  ///
  /// In es, this message translates to:
  /// **'Aviso de Tu semana'**
  String get weekNoticeTitle;

  /// No description provided for @weekNoticeBody.
  ///
  /// In es, this message translates to:
  /// **'El domingo en la tarde, un aviso con lo que encendiste de lunes a domingo.'**
  String get weekNoticeBody;

  /// No description provided for @weekNotice.
  ///
  /// In es, this message translates to:
  /// **'Tu semana está lista'**
  String get weekNotice;

  /// No description provided for @weekNoticeText.
  ///
  /// In es, this message translates to:
  /// **'Mira lo que encendiste de lunes a domingo.'**
  String get weekNoticeText;

  /// No description provided for @weekChannel.
  ///
  /// In es, this message translates to:
  /// **'Tu semana'**
  String get weekChannel;

  /// No description provided for @weekChannelBody.
  ///
  /// In es, this message translates to:
  /// **'El resumen de la semana, el domingo en la tarde.'**
  String get weekChannelBody;

  /// No description provided for @exploreBecause.
  ///
  /// In es, this message translates to:
  /// **'Porque te gustó {title}'**
  String exploreBecause(String title);

  /// No description provided for @exploreBestOf.
  ///
  /// In es, this message translates to:
  /// **'Lo mejor de {genre}'**
  String exploreBestOf(String genre);

  /// No description provided for @hoursAhead.
  ///
  /// In es, this message translates to:
  /// **'quedan ~{hours}'**
  String hoursAhead(String hours);

  /// No description provided for @hoursAheadExtras.
  ///
  /// In es, this message translates to:
  /// **'quedan ~{hours} con secundarias'**
  String hoursAheadExtras(String hours);

  /// No description provided for @storyLength.
  ///
  /// In es, this message translates to:
  /// **'~{hours} de historia'**
  String storyLength(String hours);

  /// No description provided for @sagaTitle.
  ///
  /// In es, this message translates to:
  /// **'Saga {name}'**
  String sagaTitle(String name);

  /// No description provided for @sagaHere.
  ///
  /// In es, this message translates to:
  /// **'Este mundo'**
  String get sagaHere;

  /// No description provided for @studioWorks.
  ///
  /// In es, this message translates to:
  /// **'Sus mundos'**
  String get studioWorks;

  /// No description provided for @studioLabel.
  ///
  /// In es, this message translates to:
  /// **'Estudio'**
  String get studioLabel;

  /// No description provided for @studioNoWorlds.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay mundos de este estudio'**
  String get studioNoWorlds;

  /// No description provided for @storesTitle.
  ///
  /// In es, this message translates to:
  /// **'Dónde conseguirlo'**
  String get storesTitle;

  /// No description provided for @storesYours.
  ///
  /// In es, this message translates to:
  /// **'Para tu {platform}'**
  String storesYours(String platform);

  /// No description provided for @sessionStart.
  ///
  /// In es, this message translates to:
  /// **'Encender este mundo'**
  String get sessionStart;

  /// No description provided for @sessionStartHint.
  ///
  /// In es, this message translates to:
  /// **'Cuenta las horas mientras lo vives'**
  String get sessionStartHint;

  /// No description provided for @sessionElsewhere.
  ///
  /// In es, this message translates to:
  /// **'Apaga {title} y enciende este'**
  String sessionElsewhere(String title);

  /// No description provided for @sessionLit.
  ///
  /// In es, this message translates to:
  /// **'Encendido'**
  String get sessionLit;

  /// No description provided for @sessionEnd.
  ///
  /// In es, this message translates to:
  /// **'Apagar'**
  String get sessionEnd;

  /// No description provided for @sessionAdded.
  ///
  /// In es, this message translates to:
  /// **'+{hours} a {title}'**
  String sessionAdded(String hours, String title);

  /// No description provided for @sessionTooShort.
  ///
  /// In es, this message translates to:
  /// **'Solo unos minutos: no se sumó nada'**
  String get sessionTooShort;

  /// No description provided for @sessionLongTitle.
  ///
  /// In es, this message translates to:
  /// **'¿{hours} encendido?'**
  String sessionLongTitle(String hours);

  /// No description provided for @sessionLongBody.
  ///
  /// In es, this message translates to:
  /// **'Quedó encendido mucho rato. ¿Sumamos ese tiempo igual?'**
  String get sessionLongBody;

  /// No description provided for @sessionLongAdd.
  ///
  /// In es, this message translates to:
  /// **'Sumar'**
  String get sessionLongAdd;

  /// No description provided for @sessionLongDrop.
  ///
  /// In es, this message translates to:
  /// **'No sumar'**
  String get sessionLongDrop;

  /// No description provided for @sessionLongDropped.
  ///
  /// In es, this message translates to:
  /// **'Apagado, sin sumar horas'**
  String get sessionLongDropped;

  /// No description provided for @statsFavorite.
  ///
  /// In es, this message translates to:
  /// **'Tu mundo favorito'**
  String get statsFavorite;

  /// No description provided for @statsAheadTitle.
  ///
  /// In es, this message translates to:
  /// **'Lo que te espera'**
  String get statsAheadTitle;

  /// No description provided for @statsAheadBody.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{La historia del mundo en curso o pendiente} other{Las historias de tus {count} mundos en curso y pendientes}}'**
  String statsAheadBody(int count);

  /// No description provided for @statsAheadShortest.
  ///
  /// In es, this message translates to:
  /// **'El más corto que te espera'**
  String get statsAheadShortest;

  /// No description provided for @sessionNote.
  ///
  /// In es, this message translates to:
  /// **'Anotar'**
  String get sessionNote;

  /// No description provided for @sessionLog.
  ///
  /// In es, this message translates to:
  /// **'Anotar una sesión'**
  String get sessionLog;

  /// No description provided for @sessionEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar sesión'**
  String get sessionEdit;

  /// No description provided for @sessionNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Qué pasó, dónde quedaste… (opcional)'**
  String get sessionNoteHint;

  /// No description provided for @sessionDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar sesión'**
  String get sessionDelete;

  /// No description provided for @sessionDeleted.
  ///
  /// In es, this message translates to:
  /// **'Sesión borrada: −{hours}'**
  String sessionDeleted(String hours);

  /// No description provided for @sessionLess.
  ///
  /// In es, this message translates to:
  /// **'Menos tiempo'**
  String get sessionLess;

  /// No description provided for @sessionMore.
  ///
  /// In es, this message translates to:
  /// **'Más tiempo'**
  String get sessionMore;

  /// No description provided for @dayYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get dayYesterday;

  /// No description provided for @dayBefore.
  ///
  /// In es, this message translates to:
  /// **'Un día antes'**
  String get dayBefore;

  /// No description provided for @dayAfter.
  ///
  /// In es, this message translates to:
  /// **'Un día después'**
  String get dayAfter;

  /// No description provided for @historySession.
  ///
  /// In es, this message translates to:
  /// **'Sesión de {hours}'**
  String historySession(String hours);

  /// No description provided for @sessionChannel.
  ///
  /// In es, this message translates to:
  /// **'Mundo encendido'**
  String get sessionChannel;

  /// No description provided for @sessionChannelBody.
  ///
  /// In es, this message translates to:
  /// **'El reloj del mundo que tienes encendido'**
  String get sessionChannelBody;

  /// No description provided for @sessionNoticeBody.
  ///
  /// In es, this message translates to:
  /// **'Encendido · el tiempo va a sus horas'**
  String get sessionNoticeBody;

  /// No description provided for @aboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de Constelar'**
  String get aboutTitle;

  /// No description provided for @aboutCard.
  ///
  /// In es, this message translates to:
  /// **'Privacidad, créditos y versión'**
  String get aboutCard;

  /// No description provided for @aboutVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutTagline.
  ///
  /// In es, this message translates to:
  /// **'Tu universo de videojuegos y películas'**
  String get aboutTagline;

  /// No description provided for @privacyPolicy.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicyHint.
  ///
  /// In es, this message translates to:
  /// **'Qué se guarda, dónde y cómo borrarlo'**
  String get privacyPolicyHint;

  /// No description provided for @aboutDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar tu cuenta'**
  String get aboutDelete;

  /// No description provided for @aboutDeleteHint.
  ///
  /// In es, this message translates to:
  /// **'Desde la app o por la web'**
  String get aboutDeleteHint;

  /// No description provided for @aboutPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Privacidad'**
  String get aboutPrivacy;

  /// No description provided for @aboutCredits.
  ///
  /// In es, this message translates to:
  /// **'Créditos'**
  String get aboutCredits;

  /// No description provided for @aboutLicenses.
  ///
  /// In es, this message translates to:
  /// **'Licencias de código abierto'**
  String get aboutLicenses;

  /// No description provided for @aboutLicensesHint.
  ///
  /// In es, this message translates to:
  /// **'Lo que Constelar usa de otros'**
  String get aboutLicensesHint;

  /// No description provided for @creditGames.
  ///
  /// In es, this message translates to:
  /// **'Juegos'**
  String get creditGames;

  /// No description provided for @creditGamesBody.
  ///
  /// In es, this message translates to:
  /// **'Datos e imágenes de IGDB.com. Los resúmenes en tu idioma los traduce Google.'**
  String get creditGamesBody;

  /// No description provided for @creditMovies.
  ///
  /// In es, this message translates to:
  /// **'Películas y series'**
  String get creditMovies;

  /// No description provided for @creditTrailers.
  ///
  /// In es, this message translates to:
  /// **'Tráilers'**
  String get creditTrailers;

  /// No description provided for @creditTrailersBody.
  ///
  /// In es, this message translates to:
  /// **'YouTube.'**
  String get creditTrailersBody;

  /// No description provided for @creditSky.
  ///
  /// In es, this message translates to:
  /// **'La luna y el sol'**
  String get creditSky;

  /// No description provided for @linkFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el enlace'**
  String get linkFailed;

  /// No description provided for @constelacionOrion.
  ///
  /// In es, this message translates to:
  /// **'Orión'**
  String get constelacionOrion;

  /// No description provided for @constelacionOsaMayor.
  ///
  /// In es, this message translates to:
  /// **'Osa Mayor'**
  String get constelacionOsaMayor;

  /// No description provided for @constelacionCasiopea.
  ///
  /// In es, this message translates to:
  /// **'Casiopea'**
  String get constelacionCasiopea;

  /// No description provided for @constelacionCruzDelSur.
  ///
  /// In es, this message translates to:
  /// **'Cruz del Sur'**
  String get constelacionCruzDelSur;

  /// No description provided for @constelacionEscorpio.
  ///
  /// In es, this message translates to:
  /// **'Escorpio'**
  String get constelacionEscorpio;

  /// No description provided for @constelacionLira.
  ///
  /// In es, this message translates to:
  /// **'Lira'**
  String get constelacionLira;

  /// No description provided for @festivityChristmas.
  ///
  /// In es, this message translates to:
  /// **'Navidad'**
  String get festivityChristmas;

  /// No description provided for @festivityNewYear.
  ///
  /// In es, this message translates to:
  /// **'Año Nuevo'**
  String get festivityNewYear;

  /// No description provided for @festivityValentine.
  ///
  /// In es, this message translates to:
  /// **'San Valentín'**
  String get festivityValentine;

  /// No description provided for @festivityHalloween.
  ///
  /// In es, this message translates to:
  /// **'Halloween'**
  String get festivityHalloween;

  /// No description provided for @greetingChristmas.
  ///
  /// In es, this message translates to:
  /// **'Feliz Navidad'**
  String get greetingChristmas;

  /// No description provided for @greetingNewYear.
  ///
  /// In es, this message translates to:
  /// **'Feliz Año Nuevo'**
  String get greetingNewYear;

  /// No description provided for @greetingValentine.
  ///
  /// In es, this message translates to:
  /// **'Feliz San Valentín'**
  String get greetingValentine;

  /// No description provided for @greetingHalloween.
  ///
  /// In es, this message translates to:
  /// **'Feliz Halloween'**
  String get greetingHalloween;

  /// No description provided for @filterFestivity.
  ///
  /// In es, this message translates to:
  /// **'Fiestas'**
  String get filterFestivity;

  /// No description provided for @seasonTouches.
  ///
  /// In es, this message translates to:
  /// **'Toques de temporada'**
  String get seasonTouches;

  /// No description provided for @seasonTouchesBody.
  ///
  /// In es, this message translates to:
  /// **'Nieve en Navidad, fuegos artificiales en Año Nuevo y otras sorpresas en sus días.'**
  String get seasonTouchesBody;

  /// No description provided for @explorePlayOn.
  ///
  /// In es, this message translates to:
  /// **'Para jugar en {festivity}'**
  String explorePlayOn(String festivity);

  /// No description provided for @exploreWatchOn.
  ///
  /// In es, this message translates to:
  /// **'Para ver en {festivity}'**
  String exploreWatchOn(String festivity);

  /// No description provided for @searchUnderstood.
  ///
  /// In es, this message translates to:
  /// **'Te muestro {what}'**
  String searchUnderstood(String what);

  /// No description provided for @searchAsTyped.
  ///
  /// In es, this message translates to:
  /// **'Buscar «{query}» como título'**
  String searchAsTyped(String query);

  /// No description provided for @searchMaybe.
  ///
  /// In es, this message translates to:
  /// **'¿Buscas {what}? Ver todo'**
  String searchMaybe(String what);

  /// No description provided for @searchElsewhere.
  ///
  /// In es, this message translates to:
  /// **'¿Buscas {what}? Está en {world}'**
  String searchElsewhere(String what, String world);

  /// No description provided for @travTitleFilmsWeek.
  ///
  /// In es, this message translates to:
  /// **'Cartelera de la semana'**
  String get travTitleFilmsWeek;

  /// No description provided for @travTitleFilmsMonth.
  ///
  /// In es, this message translates to:
  /// **'Maratón del mes'**
  String get travTitleFilmsMonth;

  /// No description provided for @travTitleLightWeek.
  ///
  /// In es, this message translates to:
  /// **'Semana de sol'**
  String get travTitleLightWeek;

  /// No description provided for @travTitleLightMonth.
  ///
  /// In es, this message translates to:
  /// **'El mes de Sunny'**
  String get travTitleLightMonth;

  /// No description provided for @travTitleSunnyDays.
  ///
  /// In es, this message translates to:
  /// **'Que no se ponga el sol'**
  String get travTitleSunnyDays;

  /// No description provided for @travTitleSeries.
  ///
  /// In es, this message translates to:
  /// **'Hasta el último capítulo'**
  String get travTitleSeries;

  /// No description provided for @travTitleSunnyGenre.
  ///
  /// In es, this message translates to:
  /// **'Luz de {genre}'**
  String travTitleSunnyGenre(String genre);

  /// No description provided for @travTitleKept.
  ///
  /// In es, this message translates to:
  /// **'La que esperaba'**
  String get travTitleKept;

  /// No description provided for @travTitleClassic.
  ///
  /// In es, this message translates to:
  /// **'Luz antigua'**
  String get travTitleClassic;

  /// No description provided for @travDescFilms.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Ve una película {when}} other{Ve {count} películas {when}}}'**
  String travDescFilms(int count, String when);

  /// No description provided for @travDescLight.
  ///
  /// In es, this message translates to:
  /// **'Suma {count} horas de películas y series {when}'**
  String travDescLight(int count, String when);

  /// No description provided for @travDescSunnyDays.
  ///
  /// In es, this message translates to:
  /// **'Ve algo en {count} días distintos {when}'**
  String travDescSunnyDays(int count, String when);

  /// No description provided for @travDescSeries.
  ///
  /// In es, this message translates to:
  /// **'Termina una serie {when}'**
  String travDescSeries(String when);

  /// No description provided for @travDescSunnyGenre.
  ///
  /// In es, this message translates to:
  /// **'{genre}: ve una película o termina una serie {when}'**
  String travDescSunnyGenre(String genre, String when);

  /// No description provided for @travDescKept.
  ///
  /// In es, this message translates to:
  /// **'Ve o empieza algo que ya tenías por ver {when}'**
  String travDescKept(String when);

  /// No description provided for @travDescClassic.
  ///
  /// In es, this message translates to:
  /// **'Ve una película de antes de 1990 {when}'**
  String travDescClassic(String when);

  /// No description provided for @travesiasIntroSunny.
  ///
  /// In es, this message translates to:
  /// **'Cada semana y cada mes, Sunny enciende un camino. Quien lo recorre entero se lleva su Solen.'**
  String get travesiasIntroSunny;

  /// No description provided for @travesiaNoticeSolen.
  ///
  /// In es, this message translates to:
  /// **'Travesía cumplida · {title} · +{amount} Solen'**
  String travesiaNoticeSolen(String title, String amount);

  /// No description provided for @firstStepsSkip.
  ///
  /// In es, this message translates to:
  /// **'Saltar'**
  String get firstStepsSkip;

  /// No description provided for @firstStepsNext.
  ///
  /// In es, this message translates to:
  /// **'Seguir'**
  String get firstStepsNext;

  /// No description provided for @firstStepsLook.
  ///
  /// In es, this message translates to:
  /// **'Mirar primero'**
  String get firstStepsLook;

  /// No description provided for @firstStepsPage.
  ///
  /// In es, this message translates to:
  /// **'Página {page} de {count}'**
  String firstStepsPage(int page, int count);

  /// No description provided for @firstStepsTsukiTitle.
  ///
  /// In es, this message translates to:
  /// **'Tsuki guarda tus juegos'**
  String get firstStepsTsukiTitle;

  /// No description provided for @firstStepsTsukiBody.
  ///
  /// In es, this message translates to:
  /// **'Anota lo que juegas, lo que terminas y lo que tienes pendiente. Cada hora le da Seron, la energía de la luna.'**
  String get firstStepsTsukiBody;

  /// No description provided for @firstStepsPerHour.
  ///
  /// In es, this message translates to:
  /// **'+{count} Seron por hora jugada'**
  String firstStepsPerHour(int count);

  /// No description provided for @firstStepsPerGame.
  ///
  /// In es, this message translates to:
  /// **'+{count} al terminar un juego'**
  String firstStepsPerGame(int count);

  /// No description provided for @firstStepsSunnyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sunny guarda tu cine y tus series'**
  String get firstStepsSunnyTitle;

  /// No description provided for @firstStepsSunnyBody.
  ///
  /// In es, this message translates to:
  /// **'Marca lo que ves, ponle estrellas y sigue tus series episodio a episodio. Todo lo que miras le da Solen, su luz.'**
  String get firstStepsSunnyBody;

  /// No description provided for @firstStepsPerMinute.
  ///
  /// In es, this message translates to:
  /// **'+1 Solen por minuto visto'**
  String get firstStepsPerMinute;

  /// No description provided for @firstStepsPerMovie.
  ///
  /// In es, this message translates to:
  /// **'+{count} por cada película'**
  String firstStepsPerMovie(int count);

  /// No description provided for @firstStepsUsurpadores.
  ///
  /// In es, this message translates to:
  /// **'Usurpadores'**
  String get firstStepsUsurpadores;

  /// No description provided for @firstStepsUsurpadoresTitle.
  ///
  /// In es, this message translates to:
  /// **'Alguien viene por el Seron'**
  String get firstStepsUsurpadoresTitle;

  /// No description provided for @firstStepsUsurpadoresBody.
  ///
  /// In es, this message translates to:
  /// **'Son los Usurpadores. Unos se revelan con los juegos que terminas y otros con lo que miras, y cada uno trae su historia. {name} llega con tu primer juego terminado.'**
  String firstStepsUsurpadoresBody(String name);

  /// No description provided for @firstStepsToReveal.
  ///
  /// In es, this message translates to:
  /// **'{count} por revelar'**
  String firstStepsToReveal(int count);

  /// No description provided for @firstStepsBeginTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Por dónde empiezas?'**
  String get firstStepsBeginTitle;

  /// No description provided for @firstStepsBeginBody.
  ///
  /// In es, this message translates to:
  /// **'Cambias de mundo cuando quieras, en Inicio.'**
  String get firstStepsBeginBody;

  /// No description provided for @firstStepsSunnyChoice.
  ///
  /// In es, this message translates to:
  /// **'Con una película o serie'**
  String get firstStepsSunnyChoice;

  /// No description provided for @firstStepsSunnyChoiceBody.
  ///
  /// In es, this message translates to:
  /// **'Busca una que hayas visto y guárdala en Sunny.'**
  String get firstStepsSunnyChoiceBody;

  /// No description provided for @firstStepsTsukiChoice.
  ///
  /// In es, this message translates to:
  /// **'Con un juego'**
  String get firstStepsTsukiChoice;

  /// No description provided for @firstStepsTsukiChoiceBody.
  ///
  /// In es, this message translates to:
  /// **'Busca uno que hayas jugado y guárdalo en Tsuki.'**
  String get firstStepsTsukiChoiceBody;

  /// No description provided for @firstStepsImport.
  ///
  /// In es, this message translates to:
  /// **'Traer mi historial de otras apps'**
  String get firstStepsImport;

  /// No description provided for @firstStepsAgain.
  ///
  /// In es, this message translates to:
  /// **'Ver la bienvenida'**
  String get firstStepsAgain;

  /// No description provided for @firstStepsAgainHint.
  ///
  /// In es, this message translates to:
  /// **'Qué son Tsuki, Sunny y los Usurpadores'**
  String get firstStepsAgainHint;

  /// No description provided for @travWhenChristmas.
  ///
  /// In es, this message translates to:
  /// **'por Navidad'**
  String get travWhenChristmas;

  /// No description provided for @travWhenNewYear.
  ///
  /// In es, this message translates to:
  /// **'por Año Nuevo'**
  String get travWhenNewYear;

  /// No description provided for @travWhenValentine.
  ///
  /// In es, this message translates to:
  /// **'por San Valentín'**
  String get travWhenValentine;

  /// No description provided for @travWhenHalloween.
  ///
  /// In es, this message translates to:
  /// **'por Halloween'**
  String get travWhenHalloween;

  /// No description provided for @travChristmasTsuki.
  ///
  /// In es, this message translates to:
  /// **'Vacaciones en la luna'**
  String get travChristmasTsuki;

  /// No description provided for @travChristmasSunny.
  ///
  /// In es, this message translates to:
  /// **'Cine en familia'**
  String get travChristmasSunny;

  /// No description provided for @travNewYearTsuki.
  ///
  /// In es, this message translates to:
  /// **'Cerrar el año'**
  String get travNewYearTsuki;

  /// No description provided for @travNewYearSunny.
  ///
  /// In es, this message translates to:
  /// **'Maratón de fin de año'**
  String get travNewYearSunny;

  /// No description provided for @travValentineTsuki.
  ///
  /// In es, this message translates to:
  /// **'Cita con tus mundos'**
  String get travValentineTsuki;

  /// No description provided for @travValentineSunny.
  ///
  /// In es, this message translates to:
  /// **'Función para dos'**
  String get travValentineSunny;

  /// No description provided for @travHalloweenTsuki.
  ///
  /// In es, this message translates to:
  /// **'Noches en el Vacío'**
  String get travHalloweenTsuki;

  /// No description provided for @travHalloweenSunny.
  ///
  /// In es, this message translates to:
  /// **'Función de medianoche'**
  String get travHalloweenSunny;

  /// No description provided for @travDescSunnyGenreMany.
  ///
  /// In es, this message translates to:
  /// **'{genre}: ve {count} películas (o series completas) {when}'**
  String travDescSunnyGenreMany(String genre, int count, String when);

  /// No description provided for @wordsUnsaved.
  ///
  /// In es, this message translates to:
  /// **'Lo que escribiste y no guardaste'**
  String get wordsUnsaved;

  /// No description provided for @wordsDiscard.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get wordsDiscard;

  /// No description provided for @logrosTitle.
  ///
  /// In es, this message translates to:
  /// **'Logros'**
  String get logrosTitle;

  /// No description provided for @logrosOf.
  ///
  /// In es, this message translates to:
  /// **'{n} de {total}'**
  String logrosOf(int n, int total);

  /// No description provided for @logrosHave.
  ///
  /// In es, this message translates to:
  /// **'{n} de {total} logros'**
  String logrosHave(int n, int total);

  /// No description provided for @logrosHere.
  ///
  /// In es, this message translates to:
  /// **'Lo que puedes sacar por aquí'**
  String get logrosHere;

  /// No description provided for @logrosAll.
  ///
  /// In es, this message translates to:
  /// **'Ver los {n}'**
  String logrosAll(int n);

  /// No description provided for @logrosVeiled.
  ///
  /// In es, this message translates to:
  /// **'Secreto por ahora'**
  String get logrosVeiled;

  /// No description provided for @logrosVeiledBody.
  ///
  /// In es, this message translates to:
  /// **'Puede contarte algo de la historia. Toca para verlo igual.'**
  String get logrosVeiledBody;

  /// No description provided for @logrosMissable.
  ///
  /// In es, this message translates to:
  /// **'Se puede perder'**
  String get logrosMissable;

  /// No description provided for @logrosShowAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get logrosShowAll;

  /// No description provided for @logrosShowLeft.
  ///
  /// In es, this message translates to:
  /// **'Me faltan'**
  String get logrosShowLeft;

  /// No description provided for @logrosShowStory.
  ///
  /// In es, this message translates to:
  /// **'Historia'**
  String get logrosShowStory;

  /// No description provided for @logrosHours.
  ///
  /// In es, this message translates to:
  /// **'Sacarlos todos: unas {hours}'**
  String logrosHours(String hours);

  /// No description provided for @logrosRuns.
  ///
  /// In es, this message translates to:
  /// **'{n} vueltas'**
  String logrosRuns(int n);

  /// No description provided for @logrosWhole.
  ///
  /// In es, this message translates to:
  /// **'Ponerlo en 100 %'**
  String get logrosWhole;

  /// No description provided for @logrosTrophies.
  ///
  /// In es, this message translates to:
  /// **'Trofeos'**
  String get logrosTrophies;

  /// No description provided for @logrosHaveTrophies.
  ///
  /// In es, this message translates to:
  /// **'{n} de {total} trofeos'**
  String logrosHaveTrophies(int n, int total);

  /// No description provided for @logrosWhere.
  ///
  /// In es, this message translates to:
  /// **'¿Dónde lo juegas?'**
  String get logrosWhere;

  /// No description provided for @logrosNone.
  ///
  /// In es, this message translates to:
  /// **'En {platform} no hay logros.'**
  String logrosNone(String platform);

  /// No description provided for @logrosBorrowed.
  ///
  /// In es, this message translates to:
  /// **'Es la lista de {from}: en {platform} puede cambiar alguno.'**
  String logrosBorrowed(String from, String platform);

  /// No description provided for @logrosRare.
  ///
  /// In es, this message translates to:
  /// **'Raro: lo tiene el {percent}'**
  String logrosRare(String percent);

  /// No description provided for @logrosPlatino.
  ///
  /// In es, this message translates to:
  /// **'Platino'**
  String get logrosPlatino;

  /// No description provided for @logrosOro.
  ///
  /// In es, this message translates to:
  /// **'Oro'**
  String get logrosOro;

  /// No description provided for @logrosPlata.
  ///
  /// In es, this message translates to:
  /// **'Plata'**
  String get logrosPlata;

  /// No description provided for @logrosBronce.
  ///
  /// In es, this message translates to:
  /// **'Bronce'**
  String get logrosBronce;

  /// No description provided for @caminoOffer.
  ///
  /// In es, this message translates to:
  /// **'Este mundo trae su camino'**
  String get caminoOffer;

  /// No description provided for @caminoOfferBody.
  ///
  /// In es, this message translates to:
  /// **'{title}. Solo verás los lugares a los que vayas llegando.'**
  String caminoOfferBody(String title);

  /// No description provided for @caminoStory.
  ///
  /// In es, this message translates to:
  /// **'El camino de la historia'**
  String get caminoStory;

  /// No description provided for @caminoStarts.
  ///
  /// In es, this message translates to:
  /// **'{n} paradas, parte en {stop}'**
  String caminoStarts(int n, String stop);

  /// No description provided for @caminoOfferGo.
  ///
  /// In es, this message translates to:
  /// **'Partir con este'**
  String get caminoOfferGo;

  /// No description provided for @caminoOfferMine.
  ///
  /// In es, this message translates to:
  /// **'Prefiero escribir el mío'**
  String get caminoOfferMine;

  /// No description provided for @caminoUse.
  ///
  /// In es, this message translates to:
  /// **'Este mundo trae su camino'**
  String get caminoUse;

  /// No description provided for @caminoUseBody.
  ///
  /// In es, this message translates to:
  /// **'Úsalo y tus paradas toman sus nombres'**
  String get caminoUseBody;

  /// No description provided for @caminoNames.
  ///
  /// In es, this message translates to:
  /// **'Ver los nombres que vienen'**
  String get caminoNames;

  /// No description provided for @caminoNamesHide.
  ///
  /// In es, this message translates to:
  /// **'Tapar los nombres que vienen'**
  String get caminoNamesHide;

  /// No description provided for @caminoNamesBody.
  ///
  /// In es, this message translates to:
  /// **'Si ya vas más adelante, búscalo y tócalo'**
  String get caminoNamesBody;

  /// No description provided for @hallazgosTitle.
  ///
  /// In es, this message translates to:
  /// **'Por descubrir'**
  String get hallazgosTitle;

  /// No description provided for @hallazgosItems.
  ///
  /// In es, this message translates to:
  /// **'Coleccionables'**
  String get hallazgosItems;

  /// No description provided for @hallazgosBosses.
  ///
  /// In es, this message translates to:
  /// **'Jefes'**
  String get hallazgosBosses;

  /// No description provided for @hallazgosEnds.
  ///
  /// In es, this message translates to:
  /// **'Finales'**
  String get hallazgosEnds;

  /// No description provided for @hallazgosBossVeiled.
  ///
  /// In es, this message translates to:
  /// **'Jefe por descubrir'**
  String get hallazgosBossVeiled;

  /// No description provided for @hallazgosEndVeiled.
  ///
  /// In es, this message translates to:
  /// **'Final por descubrir'**
  String get hallazgosEndVeiled;

  /// No description provided for @hallazgosVeiledBody.
  ///
  /// In es, this message translates to:
  /// **'Toca para ver su nombre'**
  String get hallazgosVeiledBody;

  /// No description provided for @hallazgosOneMore.
  ///
  /// In es, this message translates to:
  /// **'Uno más'**
  String get hallazgosOneMore;

  /// No description provided for @hallazgosOneLess.
  ///
  /// In es, this message translates to:
  /// **'Uno menos'**
  String get hallazgosOneLess;

  /// No description provided for @hallazgosAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get hallazgosAll;

  /// No description provided for @hallazgosSaves.
  ///
  /// In es, this message translates to:
  /// **'Guardado manual'**
  String get hallazgosSaves;

  /// No description provided for @hallazgosAgain.
  ///
  /// In es, this message translates to:
  /// **'Nueva partida+'**
  String get hallazgosAgain;

  /// No description provided for @lastTimeTitle.
  ///
  /// In es, this message translates to:
  /// **'La última vez'**
  String get lastTimeTitle;

  /// No description provided for @lastTimeAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {count, plural, =1{1 día} other{{count} días}}'**
  String lastTimeAgo(int count);

  /// No description provided for @lastTimeHours.
  ///
  /// In es, this message translates to:
  /// **'Jugaste {hours}'**
  String lastTimeHours(String hours);

  /// No description provided for @lastTimeLogros.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Sacaste 1 logro} other{Sacaste {count} logros}}'**
  String lastTimeLogros(int count);

  /// No description provided for @hallazgosMore.
  ///
  /// In es, this message translates to:
  /// **'{n} más por descubrir'**
  String hallazgosMore(int n);

  /// No description provided for @lastTimeTrophies.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Sacaste 1 trofeo} other{Sacaste {count} trofeos}}'**
  String lastTimeTrophies(int count);

  /// No description provided for @rangoTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu rango'**
  String get rangoTitle;

  /// No description provided for @rangoSeasonsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu temporada'**
  String get rangoSeasonsTitle;

  /// No description provided for @rangoInvite.
  ///
  /// In es, this message translates to:
  /// **'Anota cómo vas: cada cambio enciende una estrella'**
  String get rangoInvite;

  /// No description provided for @rangoInviteSeasons.
  ///
  /// In es, this message translates to:
  /// **'Anota cómo vas: cada temporada enciende una estrella'**
  String get rangoInviteSeasons;

  /// No description provided for @rangoSeason.
  ///
  /// In es, this message translates to:
  /// **'Temporada {n}'**
  String rangoSeason(int n);

  /// No description provided for @rangoSeasons.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 temporada} other{{n} temporadas}}'**
  String rangoSeasons(int n);

  /// No description provided for @rangoTier.
  ///
  /// In es, this message translates to:
  /// **'{key, select, rookie{Novato} iron{Hierro} copper{Cobre} bronze{Bronce} silver{Plata} gold{Oro} platinum{Platino} emerald{Esmeralda} diamond{Diamante} ascendant{Ascendente} immortal{Inmortal} radiant{Radiante} master{Maestro} grandmaster{Gran Maestro} champion{Campeón} grandChampion{Gran Campeón} supersonic{Leyenda Supersónica} challenger{Retador} predator{Depredador Ápex} other{{key}}}'**
  String rangoTier(String key);

  /// No description provided for @rangoPlace.
  ///
  /// In es, this message translates to:
  /// **'{place} lugar'**
  String rangoPlace(String place);

  /// No description provided for @rangoYourBest.
  ///
  /// In es, this message translates to:
  /// **'Tu mejor'**
  String get rangoYourBest;

  /// No description provided for @rangoBest.
  ///
  /// In es, this message translates to:
  /// **'Tu mejor: {rank}, el {day}'**
  String rangoBest(String rank, String day);

  /// No description provided for @rangoBestNow.
  ///
  /// In es, this message translates to:
  /// **'Es tu mejor hasta ahora'**
  String get rangoBestNow;

  /// No description provided for @rangoWon.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 ganado} other{{n} ganados}}'**
  String rangoWon(int n);

  /// No description provided for @rangoDrawn.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 empate} other{{n} empates}}'**
  String rangoDrawn(int n);

  /// No description provided for @rangoLost.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 perdido} other{{n} perdidos}}'**
  String rangoLost(int n);

  /// No description provided for @rangoRaces.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 carrera ganada} other{{n} carreras ganadas}}'**
  String rangoRaces(int n);

  /// No description provided for @rangoChanged.
  ///
  /// In es, this message translates to:
  /// **'Cambió mi rango'**
  String get rangoChanged;

  /// No description provided for @rangoTell.
  ///
  /// In es, this message translates to:
  /// **'Anotar cómo voy'**
  String get rangoTell;

  /// No description provided for @rangoWhich.
  ///
  /// In es, this message translates to:
  /// **'¿En qué rango vas?'**
  String get rangoWhich;

  /// No description provided for @rangoHow.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo va la temporada?'**
  String get rangoHow;

  /// No description provided for @rangoLevel.
  ///
  /// In es, this message translates to:
  /// **'Nivel'**
  String get rangoLevel;

  /// No description provided for @rangoPractice.
  ///
  /// In es, this message translates to:
  /// **'¿Qué quieres practicar? (opcional)'**
  String get rangoPractice;

  /// No description provided for @rangoMissing.
  ///
  /// In es, this message translates to:
  /// **'¿Qué te falta? (opcional)'**
  String get rangoMissing;

  /// No description provided for @rangoNewSeason.
  ///
  /// In es, this message translates to:
  /// **'Empezó otra temporada'**
  String get rangoNewSeason;

  /// No description provided for @rangoSameSeason.
  ///
  /// In es, this message translates to:
  /// **'Sigue la temporada {n}'**
  String rangoSameSeason(int n);

  /// No description provided for @rangoSeasonNumber.
  ///
  /// In es, this message translates to:
  /// **'Temporada'**
  String get rangoSeasonNumber;

  /// No description provided for @rangoOthers.
  ///
  /// In es, this message translates to:
  /// **'Son otros rangos'**
  String get rangoOthers;

  /// No description provided for @rangoNames.
  ///
  /// In es, this message translates to:
  /// **'Sus rangos, del más bajo al más alto'**
  String get rangoNames;

  /// No description provided for @rangoNamesHint.
  ///
  /// In es, this message translates to:
  /// **'Sepáralos con comas'**
  String get rangoNamesHint;

  /// No description provided for @rangoLevels.
  ///
  /// In es, this message translates to:
  /// **'Niveles en cada uno'**
  String get rangoLevels;

  /// No description provided for @rangoNone.
  ///
  /// In es, this message translates to:
  /// **'Ninguno'**
  String get rangoNone;

  /// No description provided for @rangoOneTop.
  ///
  /// In es, this message translates to:
  /// **'El 1 es el más alto'**
  String get rangoOneTop;

  /// No description provided for @rangoOk.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get rangoOk;

  /// No description provided for @rangoYourPlace.
  ///
  /// In es, this message translates to:
  /// **'Tu lugar'**
  String get rangoYourPlace;

  /// No description provided for @rangoTeams.
  ///
  /// In es, this message translates to:
  /// **'De cuántos'**
  String get rangoTeams;

  /// No description provided for @rangoWins.
  ///
  /// In es, this message translates to:
  /// **'Ganados'**
  String get rangoWins;

  /// No description provided for @rangoDraws.
  ///
  /// In es, this message translates to:
  /// **'Empates'**
  String get rangoDraws;

  /// No description provided for @rangoLosses.
  ///
  /// In es, this message translates to:
  /// **'Perdidos'**
  String get rangoLosses;

  /// No description provided for @rangoRaceWins.
  ///
  /// In es, this message translates to:
  /// **'Carreras ganadas'**
  String get rangoRaceWins;

  /// No description provided for @rangoByStops.
  ///
  /// In es, this message translates to:
  /// **'Prefiero anotar capítulos'**
  String get rangoByStops;

  /// No description provided for @rangoByRank.
  ///
  /// In es, this message translates to:
  /// **'Anotar por rango'**
  String get rangoByRank;

  /// No description provided for @rangoBySeasons.
  ///
  /// In es, this message translates to:
  /// **'Anotar por temporada'**
  String get rangoBySeasons;

  /// No description provided for @rangoStill.
  ///
  /// In es, this message translates to:
  /// **'¿Sigues en {rank}?'**
  String rangoStill(String rank);

  /// No description provided for @rangoMoved.
  ///
  /// In es, this message translates to:
  /// **'Cambió'**
  String get rangoMoved;

  /// No description provided for @rangoNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get rangoNote;

  /// No description provided for @rangoSaved.
  ///
  /// In es, this message translates to:
  /// **'Anotado: {what}'**
  String rangoSaved(String what);

  /// No description provided for @rangoRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get rangoRemove;

  /// No description provided for @rangoRemoved.
  ///
  /// In es, this message translates to:
  /// **'Estrella quitada'**
  String get rangoRemoved;

  /// No description provided for @rangoClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar todo'**
  String get rangoClear;

  /// No description provided for @rangoCleared.
  ///
  /// In es, this message translates to:
  /// **'Borrado'**
  String get rangoCleared;

  /// No description provided for @rangoStars.
  ///
  /// In es, this message translates to:
  /// **'Estrellas'**
  String get rangoStars;

  /// No description provided for @rangoLadder.
  ///
  /// In es, this message translates to:
  /// **'Los rangos de este juego'**
  String get rangoLadder;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
