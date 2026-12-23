# Constelar · Plan de trabajo

> Tsuki Tunes deja de existir como app. Es **donante de piezas**: de ahí salen las
> máscaras, su arte, el lore de los clanes y lo que aprendimos (tokens de diseño,
> cuidado de batería, arquitectura). Todo lo demás se escribe de nuevo, mejor.
> El repo de Tsuki solo se lee; nunca se modifica.

## Principios

1. **Lo más bonito y glass posible, sin trabarse.** Desenfoque real solo donde se nota
   (barra de navegación, hojas, diálogos). En las listas, cristal "pintado": relleno
   translúcido, borde de luz y brillo. El cielo se dibuja en su propia capa
   (`RepaintBoundary`) con un solo ticker que se pausa en segundo plano.
2. **Primero local, después nube.** La app funciona sin cuenta ni internet (base de datos
   local). La cuenta solo sincroniza.
3. **Un solo sistema de diseño.** Ningún color, radio o tamaño suelto: todo sale de
   `lib/core/theme/`.
4. **Juegos en Tsuki, películas en Sunny.** Dos ambientes en la misma app;
   nada de música. Ver [Dos ambientes](DOS_AMBIENTES.md).

## Stack

| Pieza | Elección | Por qué |
|---|---|---|
| Framework | Flutter 3.47 / Dart 3.13 | El que ya usas |
| Estado | Riverpod 3 | Lo conoces de Tsuki; hace también de inyección (sin get_it/injectable) |
| Navegación | go_router | Rutas con shell para la barra glass |
| Base local | drift (SQLite) | Biblioteca offline y consultas rápidas |
| Nube | Firebase: Auth (Google), Firestore, Functions, Crashlytics | dev y prod, como en Tsuki |
| Datos de juegos | IGDB (Twitch) vía Cloud Function | Las credenciales nunca viven en la app |
| Idiomas | es / en / ja (ARB) | Igual que Tsuki |
| ID | `com.metaworks.constelar` | Bajo METAWORKS |

## Fases

### Fase 0 · Cimientos (hecho)
- CI como en Tsuki: APK de prueba en cada push a `main`, Release Please con tags `vX.Y.Z`.
- Proyecto Flutter, estructura por capas (`core / data / domain / presentation`).
- Tokens: paleta Vacío → Luna, tipografía, radios, movimiento, espaciado.
- Componentes glass: `GlassPanel` (desenfoque real), `GlassCard` (cristal pintado),
  `GlassButton`, `SeronChip`, barra de navegación glass.
- El cielo: fondo estelar animado con Tsuki al centro.
- Pantalla de inicio de muestra con datos de ejemplo.
- Menú inferior: **Inicio · Biblioteca · Buscar · Perfil**. Las máscaras y el cielo viven dentro de Perfil.
- Documento del canon (`docs/CANON.md`).

### Fase 1 · Biblioteca (hecho)
- Modelo `Game` y estados: **jugando, terminado, 100 %, pendiente, abandonado**.
- Base drift, repositorio y providers.
- Pantallas: biblioteca con filtros, ficha del juego, cambiar estado, horas y nota.
- Alta manual de juegos (mientras llega IGDB).
- Seron calculado desde la biblioteca (`lib/domain/logic/seron.dart`); desde la Fase 3 lo guarda un registro que nunca baja.
- Botón "Probar con ejemplos" en la biblioteca vacía: **quitar en la Fase 9**.

### Fase 2 · IGDB (hecho) *(falta conectar el proyecto: docs/FIREBASE.md)*
- Proyecto Firebase dev/prod. *(Tú: crear proyecto + cuenta de desarrollador Twitch; te guío.)*
- Cloud Function `searchGames` / `gameDetails` con token de Twitch cacheado.
- Pestaña **Buscar**: portadas, géneros, plataformas y año. Caché local.

### Fase 3 · Seron y Usurpadores (trofeos) *(en curso)*
- Hecho:
  - Vitrina de trofeos en Perfil, página de cada Usurpador (cuerpo completo +
    historia por capítulos), Celes (antes Getsumen) como el primero, y
    `tool/import_usurpador.dart` para sumar arte desde "Usurpadores Constelar".
  - **Registro de Seron que nunca baja** (`seron_entries`, esquema v2): la
    biblioteca dice cuánto vale cada mundo y el registro guarda lo más alto que
    llegó. Borrar, abandonar o bajar horas no quita Seron, y volver a añadir el
    mismo mundo no paga dos veces (se reconoce por IGDB o por título).
    Perfil muestra las últimas líneas del registro.
  - **Condiciones de desbloqueo variadas** (`lib/domain/usurpadores/requirement.dart`):
    Seron, juegos terminados, 100 %, terminados de un género, horas totales y
    horas en un mismo juego. Un Usurpador pide todas a la vez.
    Celes: 8.000 Seron + un juego al 100 % ("nunca dejaba uno a medias").
  - **Trofeos que se quedan** (`trophies`): ganado una vez, ganado para siempre,
    con su fecha. El avatar de Inicio es el último ganado.
  - **Animación de "trofeo ganado"**: aparece sobre cualquier pantalla en cuanto
    se gana; silueta, estallido de luz y revelación. Toque para saltarla.
- En pausa (los personajes se rehacen desde cero):
  - Decidir qué pasa con las máscaras de Tsuki.
  - Más Usurpadores (arte + historia) que usen las condiciones nuevas.
- Hecho después: **rachas** (días seguidos avanzando en algún mundo; pagan
  Seron a los 3, 7, 14, 30, 60 y 100 días, una vez por racha; la brasa de
  Inicio abre los hitos), **elegir avatar** desde la página de cada Usurpador
  y **estadísticas** (`/estadisticas`, se abren con 2.000 Seron).
  Travesías (hecho) (Fase 5).
- Hecho también: **niveles con curva** (cada nivel cuesta 100 Seron más que el
  anterior: Nv. 5 a 1.000, Nv. 10 a 4.500, Nv. 20 a 19.000) con barra hacia el
  siguiente en Perfil, y **marcos de avatar**: cada rango abre uno (Luz, Órbita,
  Brújula, Archivo, Constelación, Heraldo, Brasa) y se elige en Perfil. Subir
  de nivel avisa en una línea; un rango nuevo muestra su marco para ponérselo.
- **Los 39 Usurpadores en la app** (esquema 5): arte y retrato en WebP sin
  pérdida, rareza según su carpeta (14 R, 12 SR, 9 SSR, 4 UL), kanji, pista y
  condiciones que crecen con la rareza. Celes reemplaza a Getsumen (quien lo
  tenía, lo conserva). Falta escribir sus historias (salvo Celes).
- En pausa con los personajes:
  - Migrar las máscaras de Tsuki: catálogo, arte, rarezas (R/SR/SSR/UL/Dios),
    tintes, marcos, secretas con acertijo, divinas y la Elegida.
- Arte de la app en WebP sin pérdida (mismos píxeles que el PNG, −35 %);
  `tool/import_usurpador.dart` ya lo genera así (necesita `cwebp`).
- Los capítulos de la Crónica se encienden con el nivel (Fase 7).

### Fase 4 · El cielo de Asobi (hecho)
- Pantalla `/cielo` (desde Perfil): Tsuki al centro y cada juego terminado como
  estrella; cada género, una constelación con líneas que unen sus estrellas.
  Los abandonados quedan como mundos apagados que se pueden volver a encender.
- Posiciones fijas por género (espiral alrededor de Tsuki): una estrella nueva
  nunca mueve a las demás (`lib/domain/sky/sky_map.dart`).
- Zoom y paneo; nombres de constelaciones siempre legibles y títulos de los
  juegos al acercarse. Tocar una estrella abre su ficha.
- **Madriguera de juegos similares** (`/madriguera`), traída de Tsuki Tunes
  (`rabbit_hole_screen`): un juego al centro y, al tocarlo, los que IGDB
  llama similares (`similar_games`) brotan alrededor; cada toque baja un nivel.
  Misma física, precarga del siguiente nivel, rastro, migas, "Empezar aquí",
  arrastrar con pulsación larga y tope de 120. Se abre desde la ficha del
  juego, desde una estrella del cielo y desde Buscar. Los juegos de tu
  biblioteca llevan su estado como insignia.
  Backend: `/similar?id=` en la Cloud Function (desplegada).
- Temas de cielo por Seron: Vacío, Nebulosa violeta (5.000), Aurora (15.000) y
  Eclipse (30.000). Se aplican al fondo de toda la app y se guardan (esquema v3).

### Fase 5 · Travesías (hecho) *(las máscaras semanales esperan a los personajes nuevos)*
- Tres por semana (lunes a lunes) y tres por mes, guardadas al empezar cada
  periodo (esquema v4): horas, días distintos, terminar, 100 % y terminar un
  juego del género que estás jugando o tienes pendiente.
- Se miden solas con el registro de Seron (cada hora, estrella y 100 % tiene
  fecha). Lo que un juego trae al añadirlo no cuenta: solo lo que avanzas después.
- Dificultad que se adapta: si cumples las horas, la siguiente pide más; si no,
  menos.
- Al cumplirse pagan su Seron una sola vez (línea propia en el registro) y
  avisan "Travesía cumplida" desde cualquier pantalla.
- Inicio muestra las de la semana; `/travesias` tiene semana, mes y las pasadas.

### Fase 6 · Cuenta y nube
- (hecho) Login con Google (Perfil → Cuenta) y copia en Firestore (`users/{uid}/…`,
  base en southamerica-west1). Local primero: la app funciona sin cuenta y
  sin internet; al entrar se mezcla con la nube y después cada cambio se sube
  solo (`lib/data/cloud/cloud_sync.dart`).
  Juegos: gana el más reciente, los borrados dejan marca. Historial y
  reseñas: se juntan. Seron: el mayor por clave. Usurpadores: se juntan sin
  revelarse de nuevo. Avatar, marco, idioma y cielo: la nube rellena.
- (hecho) Reglas (`firestore.rules`): cada uno solo lee y escribe lo suyo. Las
  publica el workflow Functions junto con las funciones.
- (hecho) Las Travesías se sincronizan (colección `travesias`).
- (hecho) Se lee solo lo nuevo de la nube, y dos teléfonos que cambian lo mismo
  se juntan campo por campo (`lib/data/cloud/cloud_mirror.dart`).
- (hecho) Español, inglés y japonés (`lib/l10n/`, ARB con el español como plantilla).
  Selector en Perfil (Sistema / Español / English / 日本語), guardado en prefs.
  El dominio no tiene idioma: estados, rangos, requisitos, Travesías, géneros,
  temas y líneas del registro se traducen al mostrarse (`lib/l10n/l10n.dart`).
  Números y fechas siguen el idioma.
  Pendiente: la historia y el epíteto de cada Usurpador siguen solo en español
  (se traducen cuando estén los personajes nuevos).

### Fase 7 · Lore (hecho)
- [x] La Crónica de Constelar: 5 tomos × 6 capítulos, historia universal
      (dioses → Celestiales → Usurpadores → Controladores). Ver `docs/CANON.md`.
- [x] Cada nivel enciende un capítulo (Nv. 1–30); aviso al subir de nivel y
      tarjeta en Perfil.
- [x] Historia de los 39 Usurpadores, entrelazadas entre sí y con la Crónica.
- [x] Crónica hasta el Nv. 100 (10 tomos), Lazos entre Usurpadores y
      Trascendencia en el Nv. 100 (solicitud de un Usurpador propio).
- [x] Trascendencia: pide Nv. 100 en Tsuki **y** en Sunny (casi imposible a
      propósito), avisa al llegar y deja elegir de dónde se toma el poder
      (robar en Tsuki u orbitar a Sunny). Es un regalo del creador: la
      solicitud se copia y se envía al contacto de `TRANSCEND_CONTACT`.
- [ ] Definir ese contacto (y verificar las solicitudes con la cuenta).
- [ ] Traducir la Crónica y las historias (por ahora solo en español; la app
      lo avisa en inglés y japonés).

### Fase 8 · Compartir
- Tarjeta de tu cielo para compartir.
- Resumen del año (tu "Wrapped" de juegos).

### Fase 9 · Lanzamiento
- Rendimiento (perfilado en gama media), tests, CI, Crashlytics.
- Ficha de Play Store, política de privacidad, release.

## Pendientes que decides tú
- [x] Ikai y el Silencio: fuera **por completo** (ya no quedaba nada en el código).
- [x] Las máscaras ahora son personajes; las ilustraciones son del creador y le
      pertenecen.
- [x] Rangos de los personajes: **R, SR, SSR y UL**. Más adelante, etiquetas de
      categoría para los personajes especiales.
- [ ] Nombres de los rangos del Controlador (Viajero, Cartógrafo, Archivista,
      Astrónomo, Heraldo, Usurpador): siguen como propuesta.

## Bóvedas (hecho)
- Colecciones propias: "una habitación donde el tiempo se detiene". Un mundo
  puede estar en varias. Se crean desde la ficha (⋮ → Añadir a una bóveda) o
  desde Biblioteca → Bóvedas. Se guardan en el teléfono (esquema 7) y se
  sincronizan con la cuenta (colección `bovedas`, gana el cambio más nuevo).
- La ficha de un mundo: el estado es el botón grande (color Seron) y al lado
  un botón ⋮ con Retirar de "estado", Editar y Añadir a una bóveda.
- Xbox Series X y Xbox Series S van por separado (catálogo, búsqueda y
  lanzamientos por consola).
- **Bóvedas públicas:** una bóveda nace privada hasta que se haga pública
  (⋮ o el chip Pública/Privada). Con la cuenta iniciada, de las públicas se publica una copia
  en `bovedasPublicas/{uid}_{id}` (nombre, dueño y su avatar, títulos y
  portadas, hasta 60 mundos). Cualquiera puede leerla; solo su dueño la
  escribe (`firestore.rules`). Biblioteca → Bóvedas → Explorar bóvedas
  públicas; tocar un mundo abre su ficha de IGDB para traerlo a la biblioteca.

