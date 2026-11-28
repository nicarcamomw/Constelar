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
4. **Solo videojuegos.** Nada de música ni cine.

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

### Fase 0 · Cimientos ✅
- CI como en Tsuki: APK de prueba en cada push a `main`, Release Please con tags `vX.Y.Z`.
- Proyecto Flutter, estructura por capas (`core / data / domain / presentation`).
- Tokens: paleta Vacío → Luna, tipografía, radios, movimiento, espaciado.
- Componentes glass: `GlassPanel` (desenfoque real), `GlassCard` (cristal pintado),
  `GlassButton`, `SeronChip`, barra de navegación glass.
- El cielo: fondo estelar animado con Tsuki al centro.
- Pantalla de inicio de muestra con datos de ejemplo.
- Menú inferior: **Inicio · Biblioteca · Buscar · Perfil**. Las máscaras y el cielo viven dentro de Perfil.
- Documento del canon (`docs/CANON.md`).

### Fase 1 · Biblioteca ✅
- Modelo `Game` y estados: **jugando, terminado, 100 %, pendiente, abandonado**.
- Base drift, repositorio y providers.
- Pantallas: biblioteca con filtros, ficha del juego, cambiar estado, horas y nota.
- Alta manual de juegos (mientras llega IGDB).
- Seron provisional calculado desde la biblioteca (`lib/domain/logic/seron.dart`); la Fase 3 lo cambia por un registro de eventos para que nunca baje.
- Botón "Probar con ejemplos" en la biblioteca vacía: **quitar en la Fase 9**.

### Fase 2 · IGDB ✅ *(falta conectar el proyecto: docs/FIREBASE.md)*
- Proyecto Firebase dev/prod. *(Tú: crear proyecto + cuenta de desarrollador Twitch; te guío.)*
- Cloud Function `searchGames` / `gameDetails` con token de Twitch cacheado.
- Pestaña **Buscar**: portadas, géneros, plataformas y año. Caché local.

### Fase 3 · Seron y Usurpadores (trofeos)
- Ya existe: vitrina de trofeos en Perfil, página de cada Usurpador (cuerpo
  completo + historia por capítulos), Getsumen como el primero, y
  `tool/import_usurpador.dart` para sumar arte desde "Usurpadores Constelar".
- Falta: registro de Seron que nunca baja, condiciones de desbloqueo variadas,
  la animación de "trofeo ganado", y decidir qué pasa con las máscaras de Tsuki.
- Pasar el arte a WebP en la Fase 9 (hoy PNG: ~2 MB por personaje).
- Reglas de Seron (terminar, 100 %, horas, rachas, Travesías). Solo se acumula.
- Niveles y rangos de Controlador.
- Migrar las máscaras de Tsuki: catálogo, arte, rarezas (R/SR/SSR/UL/Dios),
  tintes, marcos, secretas con acertijo, divinas y la Elegida.
- Reescribir cada condición de desbloqueo para juegos (propuesta → la corriges).
- Desbloqueos de app por Seron: temas de cielo, estadísticas, marcos, capítulos.

### Fase 4 · El cielo de Asobi
- Cada juego terminado es una estrella; cada género, una constelación.
- Tocar una estrella abre su juego. Zoom y paneo suaves.
- Temas de cielo desbloqueables (nebulosa violeta, aurora, eclipse).

### Fase 5 · Travesías
- Retos semanales y mensuales generados a partir de tu biblioteca.
- Recompensas en Seron y máscaras semanales.

### Fase 6 · Cuenta y nube
- Login con Google, sincronización Firestore, reglas de seguridad.
- Español, inglés y japonés.

### Fase 7 · Lore
- Capítulos de Constelar (Asobi, los Controladores, el Seron, los Usurpadores).
- La guerra en Tsuki: clanes, Ultras y las 9 Caras, traídos del lore actual.
- Se desbloquean con Seron.

### Fase 8 · Compartir
- Tarjeta de tu cielo para compartir.
- Resumen del año (tu "Wrapped" de juegos).

### Fase 9 · Lanzamiento
- Rendimiento (perfilado en gama media), tests, CI, Crashlytics.
- Ficha de Play Store, política de privacidad, release.

## Pendientes que decides tú
- [ ] Ikai y el Silencio: propuesta = sacarlos **por completo** (la máscara `ikai`
      y el capítulo `silencio` no pasan). Se aplica así salvo que digas lo contrario.
- [ ] Confirmar derechos de uso de las ilustraciones de máscaras en otra app.
- [ ] Nombres finales de los rangos.
