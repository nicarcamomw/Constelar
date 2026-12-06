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
   - **Nota de IMDb** (la ★ 8.7 que todos conocen) desde **OMDb** con ese ID,
     cacheada 7 días. Opcional: si no hay llave, la ficha no muestra la nota.
   - Botón **"Ver en IMDb"** en la ficha (abre `imdb.com/title/tt…`).
   - Las llaves viven en Secret Manager, como las de Twitch: nunca en la app.
   - TMDB pide mostrar su logo y "This product uses the TMDB API but is not
     endorsed or certified by TMDB" (va en Perfil → Acerca de).
3. **Solo películas al principio.** Series después (TMDB también las tiene,
   pero piden temporadas y episodios: otra fase).
4. **El progreso.** *(Recomendado.)* Un solo Controlador, un solo nivel, una
   sola racha y una sola Crónica. Cada ambiente junta **su propia energía**:
   Seron (Tsuki) por jugar y una energía solar (Sunny) por ver. El nivel sale
   de la suma. Los Usurpadores siguen siendo de Tsuki; Sunny tendrá su propia
   vitrina más adelante.
   *Alternativa:* todo separado (dos niveles, dos rachas). Más simple de
   programar, pero se siente como dos apps pegadas.
5. **El lore de Sunny** (propuesta, el canon lo decides tú): ver abajo.

## Qué cambia de Tsuki a Sunny

| | Tsuki (juegos) | Sunny (películas) |
|---|---|---|
| Catálogo | IGDB vía Cloud Function `igdb` | TMDB (+ OMDb) vía Cloud Function `tmdb` |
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
  - Bóvedas: columna `ambiente` (las existentes quedan en Tsuki). Una bóveda
    es de juegos o de películas, no mezcla.
  - Registro de energía: claves con prefijo (`sunny:vista:tmdb:603`) y una
    columna `ambiente`; lo de Tsuki no cambia.
  - Rachas: un día cuenta si avanzaste en cualquiera de los dos.
- **Backend**: `functions/src/tmdb.ts` + `tmdb_handler.ts`, con el mismo
  patrón que IGDB (caché TTL, límite por IP, respuestas recortadas):
  - `GET /search?q=` → `{ results: MovieResult[] }`
  - `GET /movie?id=` → `{ movie: MovieDetails }` (con `imdbId` y, si hay OMDb, `imdbRating`)
  - `GET /similar?id=` → `{ results }` (similares + recomendaciones, sin repetidos)
  - `GET /trending` → `{ results }` (tendencias de la semana)
  - Secretos: `TMDB_READ_TOKEN`, `OMDB_API_KEY` (opcional).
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
  Opcional: llave de OMDb (gratis hasta 1.000 consultas al día).
- Guardarlas en Secret Manager (te guío, como con Twitch en `docs/FIREBASE.md`).

### Fase S1 · Cimientos del ambiente
- `Ambiente` + provider + guardado en prefs.
- Paleta de Sunny en los tokens y tema por ambiente.
- Cielo de Sunny con el sol al centro y la transición luna ↔ sol.
- Interruptor en Inicio. En Sunny, cada pestaña muestra por ahora un estado
  vacío bonito ("Sunny está despertando").
- `PLAN.md`: el principio 4 ("Solo videojuegos") pasa a "Juegos en Tsuki,
  películas en Sunny". Descripción de la app y README al día.
- Tests: el interruptor cambia el tema y se recuerda al reabrir.

### Fase S2 · Catálogo de películas (backend)
- Cloud Function `tmdb` con `/search`, `/movie`, `/similar`, `/trending`.
- Nota y enlace de IMDb vía OMDb, con caché.
- Tests del handler con respuestas falsas (como `igdb`).

### Fase S3 · Biblioteca de películas
- Entidades, tabla `movies` + `movie_viewings` (esquema 9) y repositorios.
- Biblioteca de Sunny con filtros por estado, género, década y director.
- Ficha de la película: póster y fondo, botón grande de estado + ⋮,
  "La vi otra vez" (suma un visionado con fecha), nota 1–5 y reseña,
  nota de IMDb y "Ver en IMDb".
- Alta manual (por si no está en TMDB).

### Fase S4 · Buscar películas
- Buscar en Sunny: pósters, año, director, géneros. Tendencias cuando la
  caja está vacía. Caché local. Errores visibles (no carga para siempre).

### Fase S5 · Energía solar y progreso
- Créditos de Sunny: entrar a la biblioteca, verla (según duración),
  volver a verla (con tope), reseñarla. Registro que nunca baja, como el Seron.
- Nivel único con la suma de ambas energías (o separado, según la decisión 4).
- Racha compartida. Perfil muestra las dos energías.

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
- Opcional: "Dónde verla" por país.

### Fase S8 · Nube y Bóvedas
- Sincronizar películas y visionados.
- Bóvedas de películas (privadas y públicas) y explorar las de otros
  filtrando por ambiente.

### Fase S9 · Lore y trofeos de Sunny
- Escribir a Sunny en `CANON.md` y decidir su vitrina de trofeos.
- Traducciones (es / en / ja) de todo lo nuevo.

## Lore de Sunny (propuesta para el canon)

> Esto es solo una idea para que la mires; nada entra al canon sin tu ok.

- **Sunny** (陽, "sol") es el planeta solar de Constelar: un mundo que arde
  con luz propia, del lado opuesto a Tsuki.
- Tsuki guarda el Seron de los **mundos que se cruzan** (los juegos). Sunny
  guarda la luz de los **mundos que se miran** (las películas): historias que
  un Controlador no recorre, sino que presencia.
- Esa luz es la energía de Sunny. Nombre por decidir (ideas: **Lumen**,
  **Hikari** 光, **Solen**).
- Tsuki brilla porque refleja; Sunny brilla porque arde. Hilo para el futuro:
  ¿qué pasa en un eclipse, cuando Tsuki tapa a Sunny?

## Pendientes que decides tú
- [ ] Una app con dos ambientes (recomendado) o dos apps.
- [ ] TMDB + ID y nota de IMDb vía OMDb (recomendado).
- [ ] Progreso compartido (recomendado) o separado.
- [ ] Solo películas por ahora, series después.
- [ ] Nombre de la energía de Sunny y su lugar en el canon.
