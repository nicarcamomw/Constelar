# Constelar · Dos ambientes: Tsuki y Sunny

> Constelar deja de ser solo videojuegos. Se divide en dos ambientes que viven
> en la misma app:
>
> - **Tsuki**, la luna brillante: los **videojuegos**. Todo lo que ya existe.
> - **Sunny**, el planeta solar: las **películas**, con datos de IMDb.
>
> Misma cuenta, mismo diseño glass, mismo cuidado de batería. Cambia la luz,
> el catálogo y lo que se mide.

## La idea en una pantalla

- Un **interruptor de ambiente** arriba en Inicio (la luna ↔ el sol). Tocarlo
  hace la transición: el cielo nocturno de Tsuki se aclara al cielo cálido de
  Sunny, y la app entera cambia de catálogo.
- El menú inferior queda igual (**Inicio · Biblioteca · Buscar · Perfil**),
  pero cada pestaña muestra lo del ambiente activo: juegos en Tsuki,
  películas en Sunny.
- El ambiente activo se guarda: la app abre donde la dejaste.
- Nada de Tsuki se rompe ni cambia de lugar. Sunny se suma al lado.

## Decisiones (con mi recomendación)

1. **Una app con dos ambientes, no dos apps.** *(Recomendado.)* Comparten
   cuenta, nube, diseño, Bóvedas y Perfil; un solo APK y una sola ficha en
   Play Store. Dos apps duplican CI, login y mantenimiento.
2. **De dónde salen las películas.** IMDb no tiene API gratuita: su API
   oficial es de pago (AWS Data Exchange), sus datasets descargables no
   traen pósters y son solo para uso no comercial, y raspar (scraping) su web
   va contra sus términos y se rompe a cada rato. Propuesta:
   - **TMDB** como catálogo (gratis, pósters, fondos, reparto, director,
     duración, géneros, películas similares y recomendaciones). Cada película
     de TMDB trae su **ID de IMDb** (`tt0133093`), así que guardamos ambos.
   - **Nota de IMDb** (el 8.7 que todos conocen) desde el **archivo oficial
     de IMDb** (`title.ratings.tsv.gz`, gratis, sin llave, se renueva cada
     día). OMDb queda como respaldo opcional para lo que el archivo no tenga.
   - Botón **"Ver en IMDb"** en la ficha (abre `imdb.com/title/tt…`).
   - Las llaves viven en Secret Manager, como las de Twitch: nunca en la app.
   - TMDB pide mostrar su logo y "This product uses the TMDB API but is not
     endorsed or certified by TMDB" (va en Perfil → Ajustes → Acerca de).
3. **Películas y series.** (hecho) *(Decidido.)* Se buscan juntas (o filtradas);
   las series llevan temporadas, episodios y cuántos llevas vistos.
4. **El progreso.** (hecho) *(Decidido: separado.)* Cada mundo tiene **su propio
   nivel**: Seron sube a Tsuki (jugar) y **Solen** sube a Sunny (ver). Uno
   nunca cuenta para el otro. Los dos comparten la curva, y el Nv. 100 de
   cada uno es casi imposible. Para trascender hacen falta los dos en 100.
5. **El lore de Sunny** (propuesta, el canon lo decides tú): ver abajo.

## Diseño y rendimiento (reglas para todo Sunny)

Lo más bonito posible, sin gastar más batería que Tsuki. Esto vale para cada
fase de aquí en adelante.

### Diseño
- **Sunny es un ocaso, no un cielo blanco.** Fondo casi negro con un respiro
  de brasa, rayos de sol y polvo dorado. Así el texto (Luna) se lee igual,
  el cristal sigue funcionando y en pantallas OLED el negro casi no gasta.
- **Cada ambiente tiene su luz:** Seron (azul) y astral en Tsuki; Sol
  (dorado) y Alba (rosa) en Sunny. Todo sale de `tokens.dart`
  (`SunnyColors`, `SunnyGlass`) y de `AmbientPalette`: ningún color suelto.
- **Lo que vive en los dos ambientes** (barra, Inicio, Perfil, cristal) lee
  `AmbientPalette.of(context)`. Las pantallas solo de Tsuki siguen con
  `AppColors`; las de películas nacen con la paleta de Sunny.
- **El cambio de ambiente se siente:** el cielo nuevo se abre en un círculo
  desde el botón que tocaste, con un borde de luz; el contenido se funde;
  el teléfono da un toque suave. Con "reducir movimiento" el cambio es
  instantáneo.

### Rendimiento
1. **Un reloj por cielo** (`SkyClock`) a ~30 fps. Se detiene en segundo
   plano y con "reducir movimiento".
2. **Nada se crea mientras algo se mueve.** En cada frame no se crean
   pinceles, degradados ni trazos: solo cambian números en buffers que ya
   existen (`GlowBatch`).
3. **Las partículas se dibujan en una sola llamada** (`drawRawAtlas`) con un
   punto de luz horneado una vez para toda la app (`GlowSprite`).
4. **Lo caro se hace una vez.** Los desenfoques se rasterizan a imágenes (el
   cuerpo y la granulación del sol); las formas se graban como `Picture`.
   Después, cada frame solo las gira o escala.
5. **Capas separadas** (`RepaintBoundary`): el fondo quieto se pinta una
   vez y lo animado va en su propia capa.
6. **Al terminar la transición, el cielo viejo se desmonta** y deja de
   costar. Mientras el círculo crece solo se vuelve a recortar; no se
   reconstruye nada.
7. **Desenfoque real solo donde se nota** (barra, hojas, diálogos). En las
   listas, cristal pintado.
8. **Pósters (fases S3–S4):** caché en disco, decodificados al tamaño en que
   se muestran (`memCacheWidth`) y listas perezosas.
9. **Medir en cada fase:** perfilar en un teléfono de gama media (modo
   profile + DevTools). Meta: 60 fps estables y ningún frame trabado.

### La luna y el sol en la GPU (hecho)
- **Por qué shaders y no Rive, Lottie o GSAP:** Rive brilla con personajes
  que dibuja un diseñador (necesita su arte); Lottie es más pesado y se traba
  en gama baja; el "GSAP" de Flutter (`flutter_animate`) ya se usa para las
  entradas de la interfaz. Para un sol y una luna generados por código, un
  fragment shader corre entero en la GPU, no necesita archivos de arte y
  casi no toca la CPU.
- `shaders/tsuki.frag`: **la Luna real, quieta.** El mapa de color (LRO) y el
  de relieve (LOLA) del CGI Moon Kit de NASA (Scientific Visualization
  Studio), con su cara visible hacia nosotros: no gira sola, pero un
  arrastre horizontal la gira bajo el dedo (su luz se queda donde está) y
  ella queda donde la dejaste. El relieve inclina la luz, así que los cráteres y montañas
  proyectan sombra en el terminador. Usa luz de Lommel-Seeliger (como refleja
  la Luna de verdad), un sol que se mueve despacio (el terminador "respira")
  y luz cenicienta azulada en el lado de noche.
  - **Rocas espaciales:** 11 rocas en órbitas inclinadas, todas hacia el
    mismo lado y cada una a su ritmo. Pasan por detrás y por delante de la
    Luna. Tienen contorno irregular, giran sobre sí mismas, tienen hoyos en
    la superficie y las ilumina el mismo sol que a la Luna. Un toque las
    empuja un poco hacia afuera. Se dibujan en el mismo shader, sin llamadas
    extra.
  - **Al tocarla:** una onda de Seron cruza su cara desde donde la tocaste,
    ese punto brilla, salen anillos (un frente que ondula, un eco fino y un
    choque suave) y una ráfaga de chispas de Seron.
  - `TsukiLook.magica` (por defecto): además su Seron, un aliento azul en el
    borde y destellos que titilan en su lado de noche.
  - `TsukiLook.realista`: solo la Luna.
- `shaders/sunny.frag`: **el Sol real en movimiento**, un time-lapse del
  Solar Dynamics Observatory de NASA (cortesía de NASA/SDO y el equipo
  científico de AIA). Son 16 fotos reales del 5 de diciembre de 2026, una
  cada 20 minutos (unas 5 horas de Sol). El shader funde cada foto con la
  siguiente (1,2 s por foto), así que los bucles de plasma se mueven de
  verdad. El bucle va hacia adelante y luego hacia atrás, para que nunca
  salte.
  - **El magma se mueve por dentro:** corrientes en remolino arrastran
    el plasma (advección por flow map: dos copias se deslizan medio ciclo
    desfasadas y se turnan, así fluye para siempre sin estirarse). El borde
    queda quieto. Además hierve en celdas que se encienden y se apagan, y
    tiene un temblor de calor. Encima van la corona que titila y las
    protuberancias.
  - **Es un globo:** la foto de SDO solo ve una cara, así que va envuelta en
    la esfera por cuatro lados (cada uno espejado a su modo) que se funden
    donde se juntan. Gira solo sobre su eje, una vuelta cada dos minutos, y La
    Mancha pasa por detrás y vuelve.
  - **Girarlo:** un arrastre horizontal lo gira sobre su eje bajo el dedo y
    sigue girando un poco al soltar.
  - **Al tocarlo:** una onda de luz cruza su cara desde donde lo tocaste,
    ese punto destella, salen tres anillos de fuego (un frente irregular, un
    eco fino y un choque suave), la corona y las protuberancias se
    encienden y salta una ráfaga de chispas. Las chispas son una sola
    llamada de atlas y solo existen mientras dura la onda.
  - `SunnyLook.dorado` (por defecto): AIA 171 Å, bucles dorados.
  - `SunnyLook.plasma`: AIA 304 Å, la cromosfera en rojo vivo. Se carga
    solo si se pide.
  - `SunnyLook.visible`: el sol en luz visible hecho por la GPU, con
    granulación, fáculas, manchas pequeñas en sus cinturones y el borde más
    oscuro.
  - **Calidad:** fotos de 2048 px del SDO, bajadas a 1024 px con Lanczos,
    con el disco centrado y la exposición igualada entre fotos (sin
    parpadeo). Pesan unos 3,3 MB en WebP (1,4 MB el dorado, 1,9 MB el
    plasma).
  - **Memoria (`SolarLoop`):** cada foto ocupa 4 MB en la GPU, así que solo
    quedan decodificadas 4 a la vez. La siguiente se decodifica fuera del
    hilo de la interfaz mientras se ven las actuales. Así son unos 16 MB y
    no 64.
- **Librerías de animación:** las lunas y soles de Lottie y Rive son
  dibujos planos, de caricatura. Para que se vean reales, lo mejor son las
  fotos de NASA en un shader.
- **Se tocan:** un toque lanza una onda de luz (Tsuki) o un destello
  (Sunny), con vibración suave; arrastrar de lado los gira, y siguen girando
  por inercia hasta frenar (`CelestialMotion`). En el mapa del cielo no
  reciben toques, para no pelear con el zoom.
- **Respaldo:** si un teléfono no puede correr los shaders, aparecen las
  versiones dibujadas en canvas. Los shaders se cargan al abrir la app, en
  paralelo con lo demás.
- Por frame: nueve números al shader, un rectángulo y una llamada para las
  partículas. Las fotos se atan al shader y no se vuelven a subir.

### Optimización y arreglos (hecho)
- **Estrellas del cielo de Tsuki** (detrás de casi todas las pantallas): 46
  desenfoques por frame pasaron a una sola llamada con el punto de luz
  horneado.
- **Mapa del cielo** (`/cielo`): un desenfoque por juego terminado y por
  frame pasó a una sola llamada; la lista de estrellas se arma una vez por
  mapa, no en cada frame.
- **Arranque:** fechas, shaders y Firebase se cargan a la vez y no uno tras
  otro.
- **Login:** el botón de Google ya no abre dos ventanas si se toca dos veces
  ("Abriendo Google…"), y si Google no manda el token el error es claro.
- **Sincronización:** "Sincronizar ahora" tocado dos veces ya no deja dos
  sincronizaciones corriendo; una sincronización vieja (cerraste sesión o
  cambiaste de cuenta a medias) se detiene en vez de terminar encima de la
  nueva; un cambio que la nube rechaza no se pierde (vuelve a la cola, sale
  con el siguiente) y la cuenta muestra el error.
- **Pendiente de probar en un teléfono real:** perfilar los shaders en gama
  media y baja (modo profile + DevTools). Si alguno cuesta mucho, se baja la
  cantidad de ruido del shader.

### Los Ciclos del sol (hecho)
Así como la luna tiene sus fases, el sol tiene sus **Ciclos**: las etapas de
la colección de Sunny. Cada uno muestra una capa más honda de su fuego, de
afuera hacia adentro de lo que el ojo no ve:

| Ciclo | Nombre | Look | Se abre en |
|---|---|---|---|
| I | Fotosfera | El sol a simple vista (granulación, manchas, La Mancha) | Nv. 1 |
| II | Cromosfera | Foto real NASA/SDO a 304 Å, roja y viva | Nv. 5 |
| III | Corona | Foto real NASA/SDO a 171 Å, lazos dorados de plasma | Nv. 12 |

- Se abren con el nivel del Controlador (uno solo para los dos ambientes;
  cuando Sunny tenga su energía, suma al mismo nivel). Una vez abierto, un
  Ciclo queda abierto y se puede elegir cualquiera de los abiertos.
- En Inicio de Sunny, bajo el sol: tres chips (el elegido brilla con su
  color; los cerrados llevan candado y su nivel), una línea sobre el Ciclo y
  una barra hacia el siguiente ("Ciclo III en Nv. 12 · faltan … Seron").
- Tocar un Ciclo cerrado abre un adelanto: su sol velado, con candado y el
  nivel en que se abre.
- Al abrirse un Ciclo sale una vez la tarjeta "Se abrió un Ciclo" con
  *Después* y *Verlo*. Cambiar de Ciclo funde un sol en otro y el nuevo
  llega con un destello.
- Cada Ciclo trae sus partículas de su color (blanco tibio, rojo plasma,
  oro), y Biblioteca y Buscar muestran el sol del Ciclo elegido.
- La Mancha se ve en los tres, también sin GPU (el dibujo de respaldo la
  pinta), y un lector de pantalla la anuncia como botón.
- Código: `lib/domain/sunny/ciclo.dart`, `state/ciclo_providers.dart`,
  `screens/sunny/ciclo_picker.dart`; prueba `test/presentation/ciclo_test.dart`.

## Qué cambia de Tsuki a Sunny

| | Tsuki (juegos) | Sunny (películas) |
|---|---|---|
| Catálogo | IGDB vía Cloud Function `igdb` | TMDB (+ notas de IMDb) vía Cloud Function `tmdb` |
| Estados | jugando, terminado, 100 %, pendiente, abandonado | **vista**, **por ver**, **a medias**, **abandonada** |
| Lo que se mide | horas jugadas, progreso % | duración (min), **veces vista**, fecha de cada vez |
| Ficha | plataformas, lanzamientos por consola | director, reparto, año, duración, nota IMDb, dónde verla* |
| Diario | historial y reseñas | **diario de visionados**: cada vez con su fecha, nota y reseña |
| Energía | Seron (azul) | energía solar (dorado/ámbar) |
| Cielo | estrellas y constelaciones por género alrededor de Tsuki | películas vistas orbitando a Sunny, una órbita por género |
| Madriguera | `similar_games` de IGDB | `similar` + `recommendations` de TMDB |
| Trofeos | Usurpadores | por definir (fase S9) |
| Paleta | Vacío → Luna, frío | Alba → Sol, cálido |

\* "Dónde verla" (Netflix, Max, etc.) sale de TMDB por país: opcional, fase S7.

## Arquitectura

- **`Ambiente`** (`lib/domain/ambiente/ambiente.dart`): `enum Ambiente { tsuki, sunny }`.
  Un provider `ambienteProvider` lo guarda en prefs. Cada pantalla de la
  barra pregunta por él y elige su versión.
- **Tema por ambiente**: `lib/core/theme/tokens.dart` hoy es solo Tsuki.
  Se agrega `SunnyColors` y un `AmbientePalette` (fondo, superficies, acento,
  texto, cristal) que `app_theme.dart` arma para cada ambiente. Regla de
  siempre: ningún color suelto, todo sale de los tokens.
- **Cielo**: `asobi_sky.dart` + `tsuki_moon.dart` para Tsuki;
  `sunny_sky.dart` + `sunny_sun.dart` (sol con corona animada, mismo ticker
  único que se pausa en segundo plano, en su `RepaintBoundary`).
- **Películas como entidad propia**, no un `Game` disfrazado:
  `Movie`, `MovieStatus`, `Viewing` (cada visionado) y `MovieResult`.
  Tabla `movies` y `movie_viewings` en drift (**esquema 9**), su repositorio
  (`drift_movie_repository.dart` + versión en memoria para tests) y sus
  providers. Así ningún test de juegos se toca.
- **Lo compartido se vuelve consciente del ambiente**:
  - Bóvedas: una bóveda es de juegos o de películas, no mezcla. Las de Sunny
    llevan un id que empieza con `sunny` (hecho así, sin columna nueva).
  - Registro de energía: claves con prefijo (`sunny:vista:tmdb:603`) y una
    columna `ambiente`; lo de Tsuki no cambia.
  - Rachas: un día cuenta si avanzaste en cualquiera de los dos.
- **Backend**: `functions/src/tmdb.ts` + `tmdb_handler.ts`, con el mismo
  patrón que IGDB (caché TTL, límite por IP, respuestas recortadas):
  - `GET /search?q=` → `{ results: MovieResult[] }`
  - `GET /movie?id=` → `{ movie: MovieDetails }` (con `imdbId`, `imdbRating` y `watch`: dónde verla)
  - `GET /find?id=tt…` → `{ results }` (el título con ese id de IMDb, para importar)
  - `GET /similar?id=` → `{ results }` (similares + recomendaciones, sin repetidos)
  - `GET /saga?id=` → `{ results }` (las películas de una saga, en orden; ver `functions/src/sagas.ts`)
  - `GET /trending` → `{ results }` (tendencias de la semana)
  - Secretos: `TMDB_API_KEY`, `OMDB_API_KEY` (opcional: `-` para no usarlo).
  - El workflow `functions.yml` la despliega junto a `igdb`.
- **Idioma**: TMDB responde en `es-CL`, `en-US` o `ja-JP` según el idioma de
  la app (títulos y sinopsis traducidos de verdad).
- **Nube**: `users/{uid}/movies`, `users/{uid}/viewings`; mismas reglas de
  mezcla que los juegos (gana el más reciente, los borrados dejan marca,
  visionados se juntan). `bovedasPublicas` guarda el `ambiente`.

## Fases

### Fase S0 · Decisiones y llaves *(tú)*
- Confirmar las decisiones de arriba.
- Crear cuenta en TMDB y pedir la llave de API (gratis, sale al momento).
  OMDb ya no hace falta (la nota de IMDb sale del archivo oficial de IMDb).
- Guardarlas en Secret Manager y encender `DEPLOY_TMDB` y `TMDB_PROXY_URL`:
  paso a paso en `docs/FIREBASE.md`, sección 8.

### Fase S1 · Cimientos del ambiente (hecho)
- `Ambiente` (`lib/domain/ambiente/`), `ambienteProvider` guardado en prefs:
  la app abre donde la dejaste.
- Paleta de Sunny en los tokens (`SunnyColors`, `SunnyGlass`),
  `AmbientPalette` + `AmbientScope`, y tema de Material por ambiente.
- Cielo de Sunny (`sunny_sky.dart`): ocaso, dos abanicos de rayos que se
  mecen uno contra otro y polvo dorado que sube. Va detrás de todas las
  pantallas cuando estás en Sunny.
- El sol (`sunny_sun.dart`): corona que gira en dos capas, granulación lenta,
  protuberancias en el borde y la luz que llega en espiral.
- Interruptor **Tsuki (luna) | (sol) Sunny** en Inicio y transición circular desde el
  botón (`ambient_backdrop.dart`).
- El cristal y la barra de navegación toman la luz del ambiente.
- En Sunny, Biblioteca y Buscar muestran "Sunny está despertando", con el
  interruptor y "Volver a Tsuki".
- Textos en es / en / ja. Tests: `test/presentation/ambiente_test.dart`.
- De paso: Biblioteca y Buscar creaban su buscador de forma perezosa y
  podían fallar al cerrarse sin haberlo usado (ahora pasa al cambiar de
  ambiente). Ahora se crea al abrir.
- Pendiente: perfilar en un teléfono real de gama media.

### Fase S2 · Catálogo de películas (backend) (hecho)
- Cloud Function `tmdb` (`functions/src/tmdb.ts`, `tmdb_handler.ts`) con
  `/search`, `/movie`, `/similar` (recomendaciones de TMDB) y `/trending`
  (la semana), en el idioma de la app (es-MX, en-US, ja-JP).
- `/movie` trae dirección, reparto, duración, eslogan e ID de IMDb, y la nota
  y los votos de IMDb desde el **archivo oficial de IMDb**
  (`functions/src/imdb_ratings.ts`): se baja una vez al día (~8 MB), vive en
  memoria en arreglos tipados (~16 MB) y se busca por búsqueda binaria. Sin
  llave y sin cuota. OMDb es un respaldo opcional para lo que falte; si todo
  falla, la película llega igual, sin nota.
- **Dónde verla**: `/movie?region=CL` trae en qué servicios está (suscripción,
  gratis, arriendo, compra) en el país del teléfono, con datos de JustWatch
  vía TMDB.
- Acepta el token de lectura v4 de TMDB o la llave v3. Caché por instancia y
  límite por IP, como `igdb`.
- Los géneros viajan como claves estables (`accion`, `cienciaFiccion`…) y la
  app los nombra en cada idioma.
- Tests: `functions/test/tmdb.test.ts` (respuestas falsas, sin red).
- Despliegue: el workflow solo sube `tmdb` cuando la variable `DEPLOY_TMDB`
  es `true` (las llaves tienen que existir antes). Pasos en
  `docs/FIREBASE.md`, sección 8.

### Fase S3 · Biblioteca de películas (hecho)
- `Movie` y `MovieStatus` (Por ver, Vista, Abandonada) en
  `lib/domain/sunny/`, tabla `movies` (esquema 9) con los visionados como
  lista de fechas, y repositorios SQLite y en memoria.
- Biblioteca de Sunny: cifras (vistas, por ver, horas, tu género), búsqueda
  (con o sin tildes, por título, título original, director o año), filtros
  por estado y por género, orden (recientes, título, año, tu nota). Solo
  se guardan títulos que vienen de TMDB: no se agregan a mano.
- Ficha (`/pelicula/:id`): fondo de la película, póster, dirección, duración,
  nota y votos de IMDb con "Ver en IMDb", estado, tu nota en soles (1–5),
  "La vi otra vez" con fecha (cada visionado queda en la lista y se puede
  quitar), reseña, eslogan y sinopsis, reparto con fotos, "Si te gustó, mira"
  y quitar con deshacer. Lo que faltaba (duración, dirección, IMDb) se
  completa solo al abrirla.
- En Inicio de Sunny, la tarjeta del cine: tus cifras y tus últimas
  películas (o, vacía, el botón para buscar).

### Fase S4 · Buscar películas (hecho)
- Buscar en Sunny: pósters, año y si ya está en tu cine; "Esta semana"
  cuando la caja está vacía; errores visibles con reintentar.
- Hoja de la película: sinopsis, dirección, duración, IMDb y TMDB, y dos
  botones: *Por ver* y *La vi*.
- Sin la URL del backend: catálogo de ejemplo en debug y web; en release,
  "todavía no conectada".
- Tests: `test/domain/movie_test.dart`, `test/data/movie_data_test.dart`,
  `test/presentation/sunny_movies_test.dart`.

### Fase S5 · Solen y el nivel de Sunny (hecho)
- Solen (`lib/domain/sunny/solen.dart`): 10 al entrar a la biblioteca; 100
  más un Solen por minuto al verla (tope 240 minutos); 40 por volver a verla
  (hasta 3 veces); 30 por una reseña de 20 letras o más. Series: un Solen por
  minuto de cada episodio visto, y 300 al terminarla.
- Comparte el registro del Seron (que nunca baja y se sincroniza), pero por
  separado: Tsuki solo suma el Seron y Sunny solo el Solen.
- Nivel propio de Sunny, con la misma curva (Nv. 100 = 495.000 Solen, unas
  2.000 películas). Se ve en Inicio de Sunny, abre los Ciclos y avisa al subir.
- Racha compartida (hecho): un día cuenta si avanzaste en un mundo de Tsuki o si
  viste algo en Sunny (una película, un episodio, una re-vista). Agregar algo
  "por ver" no cuenta. Los hitos siguen pagando Seron.
- Perfil (hecho): el nivel de Sunny va junto al de Tsuki, y el registro ("De dónde
  viene tu luz") mezcla Seron y Solen.

### Tu cine en números (hecho)
- `lib/domain/sunny/cine_stats.dart` y la pantalla `/cine` (desde la tarjeta
  de la Biblioteca de Sunny o desde Perfil): películas vistas, horas,
  episodios, series terminadas, vistas por mes, horas por género, directores
  y creadores, décadas, estado, Solen por fuente, la favorita y la más larga.
  Abierta desde el principio (no pide Solen), con un estado vacío propio.
- Las series muestran "47 min por episodio" en vez de la duración suelta.

### Series (hecho)
- La función `tmdb` busca películas y series juntas (`/search`, con `type`
  para filtrar), trae la ficha de una serie (`/tv`: temporadas, episodios,
  creadores) y sus recomendaciones.
- En la app: filtro Todo / Películas / Series al buscar y en la biblioteca;
  estado **Viendo**; en la ficha, episodios vistos con +1 o el número directo
  (el primero la pone en Viendo; el último, en Terminada). Esquema 10.

### Fase S6 · El cielo de Sunny y su madriguera
- `/cielo` en Sunny: cada película vista orbita al sol; cada género, una
  órbita fija (una nueva nunca mueve a las demás, como `sky_map.dart`).
  Las abandonadas quedan como planetas apagados.
- Madriguera de películas con similares y recomendaciones de TMDB.

### Fase S7 · Travesías y estadísticas de cine
- Travesías de Sunny: ver N películas, una de un género que tengas
  pendiente, una de otra década, dos del mismo director, una de más de
  tres horas. Misma dificultad que se adapta.
- Estadísticas: minutos vistos, géneros, décadas, directores y actores más
  vistos, mes más cinéfilo.
- [x] "Dónde verla" por país (ya en la ficha y en la hoja de búsqueda).
- [x] "¿Qué veo hoy?": en Inicio de Sunny, Sunny elige al azar una de tus
  películas por ver (nunca la misma dos veces seguidas).

### Fase S8 · Nube y Bóvedas
- [x] Sincronizar películas (con sus visionados) en `users/{uid}/movies`:
  gana la copia más reciente y los borrados dejan marca, como los juegos.
- Bóvedas de películas (privadas y públicas) y explorar las de otros
  filtrando por ambiente.

### Fase S9 · Lore y trofeos de Sunny
- Escribir a Sunny en `CANON.md` y decidir su vitrina de trofeos.
- Traducciones (es / en / ja) de todo lo nuevo.

## Lore de Sunny (propuesta para el canon)

> Esta fue la primera idea. Lo que vale hoy está en `CANON.md` y en
> `LORE.md`: la historia de la Mancha y de Afelio ya está escrita (Crónica de
> Sunny, tomos IV y V). Aquí queda cómo se ve la Mancha en la app.

- **Sunny** (陽, "sol") es el planeta solar de Constelar: un mundo que arde
  con luz propia, del lado opuesto a Tsuki.
- Tsuki guarda el Seron de los **mundos que se cruzan** (los juegos). Sunny
  guarda la luz de los **mundos que se miran** (las películas): historias que
  un Controlador no recorre, sino que presencia.
- Esa luz es el **Solen** (hecho) (decidido; ya está en `CANON.md`, con los
  tumultos y por qué a Sunny no se le roba).
- Tsuki brilla porque refleja; Sunny brilla porque arde. Hilo para el futuro:
  ¿qué pasa en un eclipse, cuando Tsuki tapa a Sunny?
- **La Mancha (黒点), la zona muerta de Sunny.** En la cara de Sunny hay un
  lugar donde la luz no vuelve. Lo que cae ahí se apaga, pero nada
  desaparece: se transforma, y la luz que muere baja hasta su fondo y se
  vuelve brasa. La Mancha es un lugar de Sunny, así que gira con él.
  - **Ahí vive Afelio (日蝕), "el Eclipse que no termina"**, Usurpador **UL**.
    El nombre es provisorio, hasta que crees al personaje. Celes es 月蝕 (el
    eclipse de la luna) y Afelio es 日蝕 (el del sol). Hilo: el día en que
    Tsuki tape a Sunny, los dos van a abrir los ojos a la vez.
  - Pista: "Vive dentro del sol, lo más lejos de su luz que se puede estar."
  - Por ahora está **sellado**: no tiene arte, historia ni requisitos. Llegan
    con la energía de Sunny (fase S9). Por eso no está en
    `UsurpadorCatalog` (los trofeos de Tsuki), sino en
    `lib/domain/sunny/la_mancha.dart`.
  - **En la app:** el shader del sol la dibuja en los tres looks y gira con
    el Sol: en el Sol de luz (una esfera) da la vuelta alrededor del eje,
    pasa por detrás y vuelve; en las fotos de SDO gira en el plano con la
    foto. `LaMancha.at(angulo)` dice dónde se ve; la app se lo pasa al
    shader como `uZone` y mueve también la zona para tocarla y para el
    lector de pantalla.
    Tiene una umbra casi negra, una penumbra de filamentos que se arrastran
    hacia el centro y el plasma de alrededor que se la traga. En lo hondo
    respira una brasa roja. No hay otras manchas: la Mancha es el único
    lugar oscuro de Sunny. Al tocarla en Inicio de Sunny se abre la tarjeta de Afelio
    (`la_mancha_sheet.dart`).

## Pendientes que decides tú
- [x] Una app con dos ambientes.
- [x] TMDB + ID y nota de IMDb (archivo oficial de IMDb; OMDb opcional).
- [x] Progreso separado: cada mundo con su nivel.
- [x] Películas y series.
- [x] La energía de Sunny es el **Solen** (en el canon, con los tumultos).
