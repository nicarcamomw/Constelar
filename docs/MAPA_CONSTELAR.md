---
tags: [constelar, roadmap]
actualizado: 2026-12-07
---

# Constelar · Mapa completo

> Una app, dos mundos: **Tsuki** (月, juegos, Seron) y **Sunny** (陽, películas y series, Solen).
> Este documento tiene lo que hay hoy, lo que falta, lo que hay que mejorar y las ideas para que sea mejor que las otras apps.

---

## 1. Lo que tiene hoy

### 1.1 Compartido (los dos mundos)
- **Menú inferior:** Inicio · Biblioteca · Buscar · Perfil. Cambia de contenido según el ambiente.
  - Una luz que se desliza a la pestaña elegida, con el color del ambiente.
  - Íconos propios de cada mundo: la Luna o el Sol en Inicio.
  - Tocar la pestaña en la que estás vuelve arriba. En Buscar, además, abre el teclado en el campo de búsqueda.
  - Mantener presionado Inicio cambia entre Tsuki y Sunny.
  - Se esconde al bajar o al escribir, y vuelve al subir o al llegar al final.
  - El "atrás" de Android vuelve a Inicio antes de salir de la app.
  - Vibración suave al cambiar de pestaña.
  - En tablet o con el teléfono de lado (720 px o más de ancho), la barra pasa a ser una columna a la izquierda; el contenido empieza a su lado.
  - Con 1000 px o más de ancho (tablet de lado), Inicio y Perfil van en dos columnas.
  - El gesto de volver de Android muestra la página a la que vuelve mientras lo haces (gesto predictivo).
  - Mantener presionado el ícono de la app ofrece "Seguir jugando" (el mundo encendido, o el primero de los que juegas), "¿Qué veo hoy?" (abre el sorteo en Sunny) y "Buscar".
- **Inicio** abre con lo que estás jugando o viendo bajo la luna o el sol, con "Encender" o "+1 episodio" ahí mismo. Si hay más de uno, se pasan de lado (`widgets/home/under_way.dart`): hasta seis, y con más aparece "Ver los N". La tarjeta que miras sigue a la vista aunque cambie el orden; el mundo recién encendido pasa a la vista.
  - Sin nada en curso, ese lugar es de "¿Qué veo hoy?" en Sunny y del mundo por despertar en Tsuki (si esa tarjeta no está apagada en Inicio a tu gusto).
  - Debajo: los números y la semana, "Tu año" junto a "Metas" (si están seguidas y la letra no es muy grande), y las Travesías en una sola tarjeta, la de la festividad primero.
  - La barra de abajo se achica al deslizar sin reconstruir nada: solo se acomoda (`widgets/drawn_in.dart`).
- **Fichas con el color de su portada:** botones, brillos y barras toman el tono de la portada, aclarado hasta que se lea bien sobre el fondo. Notas y estados conservan sus colores.
- **Tarjeta para compartir:** desde cada ficha guardada, una imagen vertical para historias con la portada, el estado, la nota en lunas o soles y la reseña (se puede quitar).
  - Perfil muestra tu avatar con su marco, y un puntito cuando hay algo nuevo (Usurpador, capítulo de la Crónica, Trascendencia). Se apaga al abrir Perfil.
  - Biblioteca muestra un puntito cuando sale algo que esperabas: en Tsuki, un juego pendiente que se estrenó; en Sunny, un episodio nuevo de una serie que ves o que terminaste. Se apaga al abrir Biblioteca.
- **Estrenos**
  - Avisos en el teléfono el día que sale un juego que esperas o el próximo episodio de tus series, y a las 21:00 si tu racha está por apagarse (se apagan en Perfil → Ajustes).
  - Al abrir la app (cada 12 horas como máximo) pregunta a IGDB cuándo salen tus juegos pendientes y a TMDB qué episodios salieron de tus series y cuándo se estrenan las películas que tienes por ver.
  - Arriba de Biblioteca, "Recién salido": juegos estrenados en los últimos 14 días y episodios de los últimos 7, con fecha y número de episodio.
  - "Próximos estrenos" (`/calendario`, desde Biblioteca): juegos, películas y episodios que esperas, por fecha. Lo más próximo va en grande arriba. Debajo, una tarjeta por día: primero los próximos 7 días, después mes a mes, y al final de cada año lo que solo tiene año.
  - Los juegos pendientes que aún no salen muestran "Sale el ..." en su tarjeta.
  - Lo que aún no sale no se propone para hoy: queda fuera de "Para esta noche", de "¿Qué veo hoy?", del mundo por despertar de Inicio y del género o el pendiente que pide una Travesía (`notOutYetProvider`). Vuelve a contar el día de su estreno.
  - El detalle de una serie muestra la fecha del próximo episodio, y el total de episodios se actualiza solo.
  - Barra en su propia capa de dibujo: esconderla o animarla no repinta la pantalla.
- **Encabezado de Inicio:** el saludo cambia a las 5, 12 y 20 aunque la app quede abierta; el avatar con su marco lleva a Perfil. Su aro de luz se llena con el Seron que falta para el próximo nivel, empieza vacío al subir y tiene una chispa donde termina; el lector de pantalla dice "Perfil, Nv. 1, 60 para Nv. 2".
- **Lo que sigue, a un toque en Inicio:** el mundo en curso se enciende, la serie suma un episodio y la película se marca con "La vi". Los dos últimos se pueden deshacer.
- **Tu camino** (`entities/camino.dart`, `/juego/:id/camino`): en la ficha de un juego en curso marcas por dónde vas (capítulo, misión o lugar) y cada parada enciende una estrella de su constelación, que es propia de cada juego.
  - Si dices cuántas paradas tiene, el porcentaje sube solo al avanzar; uno puesto a mano que vaya más adelante se respeta.
  - Inicio dice "Vas en ...". Al apagar un mundo con camino, una hoja pregunta hasta dónde llegaste; cerrarla sin responder no cambia nada.
  - La página del camino muestra cada parada con su fecha, el tiempo que te tomó y tu nota, y cuánto falta a tu ritmo. Se puede corregir, quitar o borrar, con Deshacer.
  - Si el servidor conoce el juego, el camino ya viene hecho ("Este mundo trae su camino"): se elige cuál si hay más de uno (Leon o Claire) y avanzar es un toque. El nombre oficial va arriba y su traducción debajo. Lo que viene no se cuenta, salvo que se pida.
  - Va en la nube y en el respaldo (campo `camino` del juego, esquema 18).
- **Logros** (`entities/game_guide.dart`, `logic/logros.dart`, `/juego/:id/logros`): en la ficha de un juego en curso o terminado, cuántos llevas y los que puedes sacar por ahora; en su página, todos. Un toque lo marca con su día. Los de la historia que aún no alcanzas van tapados.
  - **Cada plataforma tiene su lista** (`LogrosList`): PlayStation, trofeos con platino; PC y Steam Deck, los logros de Steam, con su nombre en español y qué tan raros son; Xbox, los mismos sin platino ni metales. En Switch dice que no hay logros. Cuando la lista es prestada de otra plataforma, lo avisa.
  - Lo marcado se guarda por el nombre en inglés del logro, así pasa de una plataforma a otra. Campo `logros` del juego, esquema 19, en la nube y en el respaldo; dos teléfonos marcando a la vez se juntan.
  - Los datos los da el servidor (`GET /igdb/guide`, `functions/src/guide.ts` y `steam_feats.ts`): las guías vienen cifradas en `functions/guias.enc` (ver `docs/FIREBASE.md`) y la lista de Steam se pide a Steam en el momento. El teléfono guarda solo la del juego que se abre.
- **Nada escrito se pierde al cerrar una hoja** (`widgets/kept_words.dart`): una reseña, una cápsula, la nota de una sesión o de una vista y los textos de una Bóveda que se cierran sin guardar siguen ahí al volver a abrirlas, con la opción de descartarlos. Se guardan en el teléfono mientras se escribe, así que tampoco se pierden si Android cierra la app.
- **Biblioteca en memoria** (`data/repositories/kept_rows.dart`): juegos, películas, diario y registro se leen enteros una vez, y después solo lo que cambió. Las pantallas y la nube comparten la misma copia.
- **Interruptor Tsuki / Sunny** en Inicio. Cambia los colores, el fondo y lo que muestra cada pestaña.
- **Racha compartida**. Un día cuenta si avanzaste en un juego o viste algo. Paga Seron a los 3, 7, 14, 30, 60 y 100 días. Cada premio se paga una vez por racha. Los días viajan con la cuenta (campo `steps` de cada documento de `seron`): un teléfono nuevo conserva la racha, no solo el total. Cambia de día a medianoche aunque la app siga abierta (`todayProvider`), igual que las Travesías.
- **Perfil**
  - Controlador: retrato, rango y el nivel de cada mundo (Seron y Solen) en una sola tarjeta. Primero va siempre el mundo en que estás, aquí y en lo de abajo.
  - Tu año y Metas, lado a lado.
  - Vitrina de Usurpadores.
  - Crónica: Tsuki, La pared blanca y Trascendencia en una tarjeta, cada línea abre lo suyo.
  - Cielo.
  - Estadísticas: mundos y cine en números, lado a lado.
  - Registro "De dónde viene tu luz": lo último, y "Ver más".
  - Marcos y sol de Sunny.
  - **Ajustes** (el engranaje de arriba, `/inicio/perfil/ajustes`): cuenta; General (idioma, Inicio a tu gusto); Avisos; Movimiento; Buscar y ver (spoilers, consolas, ocultar lo que ya tengo, logos, mis plataformas); Traer y respaldar (Steam, Letterboxd o IMDb, respaldo) y Acerca de. Lo que tiene más que un interruptor va plegado y se abre con un toque; una importación en marcha se abre sola.
  - **Cielo** (en Ajustes, `widgets/sky/sky_mood.dart`): Completo; Tranquilo (la mitad de los cuadros y sin estrellas fugaces) o Quieto (nada del cielo se mueve solo; el resto de la app sí). En Android, con el ahorro de batería encendido, Completo pasa solo a Tranquilo mientras dure. Queda en el teléfono, no en la cuenta.
- **Cuenta con Google** y **sincronización con Firestore**. La app funciona sin cuenta y sin internet: los datos se guardan primero en el teléfono y después se mezclan con la nube.
  - **Otra cuenta en el mismo teléfono** empieza limpia: búsquedas, servicios de streaming, retrato, cielo y niveles ya avisados son de cada Controlador (`CloudSync.ownPrefs`). El idioma y los ajustes del teléfono se quedan.
  - **Login:** la primera vez que se abre la app (con la nube disponible y sin nadie conectado) abre en una pantalla propia: un solo astro partido por una línea de luz, Sunny arriba y Tsuki abajo, con **Ingresar con Google** o **Seguir sin cuenta**. Al abrir, la luna y el sol llegan orbitando con su polvo en estela, se tocan y se funden; la explosión arranca de la luna las piedras que después la rodean. Al ingresar, la línea brilla cada vez más mientras llega el cielo guardado (máximo 6 segundos de espera; el resto sigue llegando adentro) y la pantalla se abre por la línea hacia Inicio. Sale una sola vez; después se entra desde Perfil → Ajustes → Cuenta. Quien ya tiene sesión no la ve.
  - Si entrar falla, dice por qué en pocas palabras (el código de Google o de Firebase, como `network_error`), en el login y en Ajustes, para poder distinguir un fallo de otro.
  - Verificado: la huella SHA-1 de la llave que firma el APK de CI (`d71a1a86…`) es la registrada en Firebase para `com.metaworks.constelar`, y el cliente web de `google-services.json` es el que pide la app.
- **Idiomas:** español, inglés y japonés.
- **Trascendencia** (`/trascender`)
  - Pide Nv. 100 en Tsuki **y** en Sunny.
  - Se elige si el poder se roba en Tsuki o se orbita a Sunny.
  - La solicitud se copia y se envía al contacto definido en `TRANSCEND_CONTACT`.
- **Avisos dentro de la app:** subir de nivel, rango nuevo, trofeo ganado, Travesía cumplida y nivel máximo. Varios niveles seguidos se dicen en un solo aviso, con el último y el capítulo que se encendió.

### 1.1.b Explorar
- **Animadas (Sunny):** dos filas de películas de Disney, Pixar, DreamWorks, Illumination y los demás grandes estudios: las del momento y las mejores de siempre. «Ver todo» las abre en Buscar con su filtro, que se puede quitar. El servidor le pregunta a TMDB quién es cada estudio por su nombre (`functions/src/studios.ts`); si no los encuentra, muestra las animadas de cualquiera.
- **Sin esperas:** sus filas (y «Porque te gustó», y las plataformas) quedan guardadas en el teléfono. Una copia de menos de 3 horas se muestra sin pedir nada; una más vieja se muestra igual y se renueva para la próxima vez; una vacía no se guarda como buena. Además Explorar pide sus filas sin que se vea, unos segundos después de abrir la app y solo si nadie está tocando la pantalla, así al entrar ya están (`keptAnswer` en `data/local/page_store.dart`, `ExploreAwake` en `widgets/explore/explore_parts.dart`).
- **Solo lo que no tienes:** las filas y las tarjetas grandes dejan fuera lo que ya está en la biblioteca. Si casi toda una página es tuya, la fila pide hasta dos más. Lo que guardas desde una fila se queda ahí, con su marca, hasta que sales de Explorar.
- **Ninguno repetido:** cada título aparece una sola vez en toda la página, aunque varias filas lo encuentren. El ranking va siempre completo (con los tuyos y su marca) y las demás filas ceden; una fila a la que le quedan menos de tres no se muestra (`domain/logic/once_each.dart`).
- **Botones de arriba:** en Sunny, Todo, Películas, Series y Animadas; en Tsuki, Todo y tus consolas (las mismas que tienen fila). Cambian toda la página con un fundido: el ranking ("Top 10 en Switch"), las tarjetas grandes, cada fila, su «Ver todo» y Sorpréndeme. Animadas junta películas y series animadas, sin ranking. Al cerrar la app vuelve a Todo (`SunnyLens` y `tsukiLensProvider` en `state/explore_providers.dart`).
- **No me interesa:** al mantener apretado un título que no tienes (y en Sorpréndeme). Sale al momento, las demás de la fila se corren a su lugar, y el aviso trae «Deshacer». No vuelve a salir en Explorar ni en Sorpréndeme; en Buscar sí se encuentra. En el ranking los demás conservan su número. Al final de Explorar, «Lo que no te interesa» los lista para volver a mostrarlos. Se guarda por mundo (hasta 400) y se sincroniza, juntando lo de los dos teléfonos (`domain/logic/set_aside.dart`, `widgets/explore/aside_list.dart`).
- **Sorpréndeme** (`widgets/explore/surprise.dart`): bajo el título. Cae una estrella fugaz y, donde aterriza, aparece algo que no tienes, de un género que te gusta (cuentan tus notas, lo que terminaste y, en contra, lo que abandonaste; `domain/logic/surprise.dart`). Dice por qué, y deja abrir su ficha, guardarlo en por ver o pendiente, o pedir otro sin repetir. Con las animaciones reducidas aparece sin la caída.
- **Tirar hacia abajo** trae cosas nuevas: cada fila sigue por otra página de lo que encuentra y «Porque te gustó» parte de otro título; el ranking no cambia. Lo anterior sigue a la vista mientras llega y, sin conexión, se queda.
- **Formas:** «Top 10» (de la semana en Sunny, del año en Tsuki) con su número grande detrás; los próximos en tarjetas anchas con su día y cuánto falta, del más cercano al más lejano (si solo se sabe el trimestre o el año, dice eso); «Porque te gustó» bajo un cartel con la imagen del título del que parte, que abre su ficha (`widgets/explore/explore_shapes.dart`).
- **Tarjetas grandes:** mantener apretado abre el arco de estados, como en las chicas; en Sunny el póster vuela a su ficha. Al deslizarlas tienen profundidad: la imagen de fondo va más lento que la tarjeta y el póster y el nombre un poco adelantados. El cielo detrás toma el color de la imagen de la que está al frente (el tono que más hay en ella, `core/theme/picture_tone.dart`), pasa de uno a otro al deslizar y se apaga en su sitio al bajar; una imagen en blanco y negro o que no llega lo deja como es (`widgets/explore/hero_sky.dart`). Con las animaciones reducidas nada se desplaza y el color cambia de una vez.
- **Para esta noche** (o «esta tarde», o «hoy», según la hora): bajo el ranking, algo que se termina en una sentada. En Sunny, películas de hasta 100 minutos con 6 o más de nota, en tus plataformas si elegiste alguna; en Series, las de capítulos de hasta 30 minutos. En Tsuki, juegos cuya historia toma 5 horas o menos, con cuántas toma cada uno. «Ver todo» lo abre en Buscar con el filtro «Para una noche», que se puede quitar. En el servidor es `length=short` en los dos `/browse` (los tiempos de los juegos salen de IGDB, pedidos una vez al día); la respuesta lo repite y, si no viene, la fila no aparece.
- **Consolas (Tsuki):** solo las tuyas, según tu biblioteca, de la más usada a la menos (hasta cuatro). Sin ninguna todavía: Nintendo, PlayStation, Xbox y PC.
- **Plataformas (Sunny):** sus tres filas tienen su lugar desde el principio, así lo que está debajo no se mueve cuando llegan.
- **Porque te gustó:** cada día parte de otro de tus mejor valorados (4,5 o más; si son menos de tres, desde 4).

### 1.1.c Festividades (`lib/domain/logic/festivity.dart`)
- **Cuáles y cuándo:** Navidad (1 al 26 de diciembre), Año Nuevo (27 de diciembre al 2 de enero), San Valentín (7 al 14 de febrero) y Halloween (17 de octubre al 1 de noviembre). Mandan la fecha del teléfono y el cambio de día.
- **Explorar:** mientras dura, la primera fila es la suya ("Para jugar en Navidad", "Para ver en Halloween"), con "Ver todo" hacia Buscar.
- **Buscar:** un acceso directo antes de escribir, y "Fiestas" como un filtro más durante todo el año. En el servidor es el parámetro `occasion` de los dos `/browse` (`functions/src/occasion.ts`): se convierte en palabras clave de IGDB y de TMDB, pedidas por nombre. La respuesta repite la festividad; si no viene, la app no muestra nada en vez de mostrar cualquier cosa.
- **Frases:** "juegos de terror para PC" o "series de comedia en Netflix" se entienden (español, inglés y japonés, `search_intent.dart`) y se muestran como filtros, con la opción de buscarlas como título. Una palabra que puede ser un título ("Halloween", "terror") se busca igual y lo demás solo se ofrece. "Películas de navidad" escrito en Tsuki ofrece pasar a Sunny, y al revés.
- **Toques de temporada:** nieve (solo el 25 de diciembre), fuegos artificiales (31 y 1: siete al abrir la app y ya está), pétalos (13 y 14 de febrero) y murciélagos (desde el 24 de octubre) detrás de las pestañas, y el saludo del día. Se apagan en Ajustes y no se ven con las animaciones reducidas.
- **Travesías de temporada** (`lib/domain/travesias/season_travesias.dart`): además de las de la semana y el mes, una por mundo mientras dura la festividad, mejor pagada. Navidad: 10 horas / 2 familiares. Año Nuevo: terminar un mundo / 3 películas. San Valentín: 3 días / un romance. Halloween: terminar uno de terror (u 8 horas) / 3 de terror. En Inicio hasta cumplirla, y arriba en `/travesias`. Cuenta lo hecho desde el primer día de la festividad.

### 1.1.1 Fluidez entre pestañas y mundos
- **Los dos mundos quedan armados** en Biblioteca, Buscar y Explorar (`PorAmbiente`): cambiar de mundo solo muestra el otro lado, no rehace nada. Mientras la app abre, bajo la cubierta de inicio, se arma y se dibuja una vez cada pestaña en ambos mundos (`LaunchCover`, `TabCarousel`).
- **Nada se arma en plena animación:** lo que llega de internet mientras se deslizan las pestañas o se abre un mundo espera a que termine (`BigMoves` en `navigation/hands_off.dart`), y lo pesado de fondo espera a que nadie toque la pantalla (`QuietJob`).
- **Las fotos de las tarjetas** (`Still`) también esperan: lo dibujado bajo la cubierta queda listo para fotografiarse, y hacerlo al aparecer caía justo en la onda o en el deslizamiento. Perfil se arma y se dibuja una vez bajo la cubierta (`WarmUnderCover`), igual que los brillos de la luz de la barra en cada largo al que se estira (`GlideLight`).
- **La esfera que entra se apaga y se enciende sola** (`BodyFade`): el desvanecido de la rueda va dentro de su propio dibujo. Desde afuera necesitaba una capa aparte que cambiaba de tamaño en cada cuadro, hasta 1200 píxeles por lado. Además espera ya dibujada desde la cubierta de inicio, y la entrada de Inicio no se repite en el primer cambio de mundo.
- **El cambio de mundo se ensaya** (`WorldRehearsal`): bajo la cubierta de inicio, la app cambia de verdad al otro mundo y vuelve, en unos diez cuadros: la foto de la pantalla, la onda, la rueda y los colores de todo. Así el primer cambio que se ve ya no es el primero para el teléfono. Al volver de otra app, que se lleva la memoria de la GPU, se repite más corto, tapado por una foto de la pantalla; un dedo lo corta. El mundo guardado no se toca (`ambienteProvider`), solo el que se muestra (`shownAmbienteProvider`).
- **Abrir no espera a nadie de más** (`LaunchCover`): solo se esperan las portadas que se ven en Inicio, y poco (`NetImage.awaited`, 400 ms); las de otras pestañas llegan después. Mientras solo se ve el logo de Android, que se mueve solo, los trabajos van de a varios por cuadro. Y lo que se le dice al teléfono (reprogramar los avisos, el widget, los accesos del ícono) espera a que la app esté abierta y quieta (`LaunchCover.calm`), porque lo atiende el mismo hilo que arma Inicio. El widget se dibuja en un hilo aparte. Tampoco se espera a la nube (`startCloud`): solo la primera vez, para saber si toca mostrar el inicio de sesión; después la app abre sin ella, la toma cuando está lista y sincroniza una vez abierta. Si Google no contesta, la app abre igual. Las casillas de texto preguntan una sola vez, y en otro hilo, qué apps del teléfono ofrecen algo para un texto elegido (`TextActionsMessenger`): Flutter lo pregunta por cada casilla en el hilo que dibuja, y Buscar detenía la apertura unos 300 ms. El APK de medición anota cada trabajo, lo que tarda en contestar el teléfono y cuándo el hilo quedó ocupado.
- **La onda y la rueda no saltan** (`SteadyController`): un cuadro que llega tarde cuenta como uno normal, hasta un cuarto de segundo en total. Si el teléfono se atrasa, el movimiento sigue desde donde iba en vez de aparecer más adelante.
  - **Mientras carga una portada** (`widgets/loading_block.dart`): un vidrio del color del mundo, con una luna (o un sol) tenue que respira. Por detrás de todos pasean cuatro luces, cada una a su ritmo y sin repetirse: cada vidrio es una ventana a ellas, y su borde brilla donde pasa una. Un solo reloj para todos. Sin desenfoque ni capas: los degradados se hacen una vez por tamaño y se comparten. Tiene las mismas esquinas que la portada que llega, y las portadas de una lista toman el lugar de las de carga sin un hueco entre medio. Se mueven con el mismo pulso que el cielo (`SkyClock.follow`), así que no piden ni un cuadro de más.
- **La luz de Explorar es del cielo**, no de la página (`HeroLightLayer`): se queda quieta y aparece o se apaga según cuánto de Explorar se ve.

### 1.2 Tsuki · juegos
- **Biblioteca:** estados, filtros, orden, búsqueda y agregar a mano.
  - Filtro **Comprados** (aparece si tienes alguno): se suma al estado, por ejemplo "Pendientes que ya tengo". Cada juego comprado lleva una bolsita junto a su estado. Comprado tiene su propio color (verde lima).
- **Buscar, en los dos mundos:**
  - **El campo no se va:** al bajar queda arriba con los filtros y el historial al lado, y un velo detrás (`widgets/search/stuck_field.dart`). Al buscar otra cosa desde ahí, la lista vuelve a los primeros resultados.
  - **Historial:** las últimas búsquedas y lo que se abrió, en el reloj junto al campo. Tocar el campo no despliega nada. Apretar Enter guarda la búsqueda, se abra algo o no.
  - **Lo tuyo primero:** desde dos letras, lo que ya está en la biblioteca sale en «En tu biblioteca», sobre los resultados, a cada letra y sin esperar a internet (o sin señal). Perdona errores de tipeo y, en Sunny, respeta el tipo elegido y encuentra también por quien la dirigió. No sale con filtros ni con «Ocultar los míos» (`domain/logic/own_first.dart`, `widgets/search/own_found.dart`).
  - **El que se buscaba, en grande:** si el primer resultado se llama como lo escrito, sale en una tarjeta ancha con imagen, año y nota, y el resto sigue en la grilla. Si ya es tuyo y está arriba en «En tu biblioteca», no se repite en grande (`lead` en `PagedGrid`; las tarjetas son las de Explorar: `movie_hero_card.dart` y `game_hero_card.dart`).
  - **Sin nada escrito:** la recomendación de la fecha, si hay una («Para ver en Año Nuevo»), y debajo la lista del año o de la semana, a la que también llega el «Ver todo» del ranking de Explorar. Atrás quita lo buscado antes de salir (`widgets/search/show_list.dart`, `state/search_page_providers.dart`).
  - **Qué buscar, en Filtros:** género (primero los que más tienes, cada uno con el color que tiene en su cielo), época y consolas en Tsuki o dónde verla en Sunny salen como tarjetas de color; las primeras ocho y el resto en «Ver todo». La elegida se enciende y lleva un visto. Orden, nota, fiestas y ocultar los míos siguen como pastillas (`widgets/search/pick_grid.dart`).
  - **Barra de consolas (Tsuki):** Todo y las del Controlador, como la de tipos en Sunny. Una sola consola no cuenta como filtro ni sale como pastilla; con varias dice «Varias».
  - **Cuántos hay:** el botón de los filtros dice cuántos quedan, exacto si ya llegaron todos y redondeado («Ver unos 1.200 resultados») si no. En Tsuki lo cuenta `/count`; en Sunny viene como `total` en las respuestas.
  - **Sin resultados hay por dónde seguir:** quitar los filtros, buscar lo mismo en el otro mundo y, en Sunny, en todo o entre personas (`widgets/search/nothing_found.dart`).
  - **Personas en Todo (Sunny):** quien se llama como lo escrito sale en una fila sobre los títulos, solo si tiene foto (`peopleNamed` en `domain/sunny/people_search.dart`). «Ver todo» pasa a Personas.
- **Buscar (IGDB):** portadas, géneros, plataformas, año y lanzamientos por consola.
  - **Filtros** bajo el campo, todos a la vista: **Plataforma** (PlayStation, Xbox, Switch, PC, Móvil, Retro; varias a la vez), **Género** (los del catálogo, con su ícono), **Época** (Próximos lanzamientos, años 2020, 2010, 2000, 90, Clásicos), **Orden** (Relevancia con palabras, Más jugados, Mejor valorados, Más nuevos), **Ocultar los míos** (se recuerda) y **Limpiar filtros**. Los filtros sirven con o sin palabras: sin escribir nada se explora ("RPG de PlayStation de los 2010, mejor valorados"). Los filtros quedan puestos mientras la app está abierta.
  - **Scroll infinito:** la función `/browse` da páginas de unas 30 y dice dónde empieza la siguiente; la grilla la pide al acercarse al final. Al terminar ofrece agregarlo a mano. Si los filtros no dejan nada, lo dice y ofrece limpiarlos.
  - **Consolas bajo la portada:** junto al año, íconos por familia (PlayStation, Xbox, Switch, PC, Steam Deck, Móvil, Retro), máximo 4 y luego "+2". PS4 y PS5 son un solo ícono. PlayStation, Xbox y Steam usan sus marcas (Font Awesome, CC BY 4.0); Switch es un dibujo propio porque no hay marca libre. Se apagan en Perfil → Buscar.
  - En la ficha, cada etiqueta de consola lleva su ícono.
  - Escribir solo reconstruye el campo; la grilla cambia cuando paras de escribir (280 ms) o con Enter. Mientras llegan los resultados nuevos, los anteriores quedan atenuados con una línea de carga.
  - Las búsquedas y "Brillando este año" quedan en memoria mientras la app está abierta: volver a una búsqueda (borrar letras) es instantáneo y no gasta pedidos.
  - "Brillando este año" también queda guardado en el teléfono entre aperturas: Buscar abre al instante con la lista de la vez anterior (si tiene menos de 3 días) mientras llega la nueva por detrás; sin internet muestra la última que tenga.
  - Más columnas en pantallas anchas.
- **Ficha del juego** (`/juego/:id`)
  - Estado, horas, nota, reseñas (diario) y fecha de salida por plataforma.
  - **Botón de estado:** relleno con el color del estado, su ícono y su nombre (letra oscura o clara según cuál se lea mejor). Tocarlo abre la hoja del estado: los estados, debajo **Comprado** ("Ya es tuyo, en físico o digital"; se prende o apaga aparte del estado y se sincroniza), y luego las **horas** (−1 / +1, o tocar el número para escribirlo) y el **progreso**. Todo se guarda al tocarlo y "Listo" la cierra. El botón muestra debajo del estado "12 h · 40 %" y, si está comprado, una etiqueta "Comprado". La nota del juego ya no tiene tarjeta propia: son las estrellas de tu reseña más reciente (desde la hoja del estado, "Escribir reseña" o al editar la última).
  - Al final de la hoja, **Añadir reseña** (opcional, se despliega): estrellas y una caja "¿Qué te pareció?". Se guarda al cerrar la hoja, con el estado recién elegido. Si escribes algo queda como reseña; si solo pones estrellas, queda "Le pusiste 4 estrellas". Las estrellas pasan a ser tu nota. Si no pones nada, no se guarda nada.
  - Los cambios rápidos (dos "+1 h" seguidos, o Comprado y luego horas) se aplican uno tras otro sobre lo guardado, así ninguno pisa al otro. Al lado, un cuadrado con ⋮: Añadir a una bóveda, Editar y Retirar de "<estado>".
  - Bajo el título, los **géneros**, cada uno con su ícono (dragón para RPG, hoguera para Soulslike, fantasma para Terror, etc.) y el color de su constelación. En Sunny, igual, con el color de su órbita.
  - Debajo de tus tarjetas, **Tráilers e imágenes**: un carrusel que se desliza de lado. Los tráilers (YouTube, primero los que se llaman "Trailer") se ven dentro de la app (`widgets/trailer_player.dart`): el reproductor de YouTube embebido, en el idioma de la app, sobre la pantalla oscurecida, con su botón de pantalla completa y un "Abrir en YouTube" por si acaso; mientras carga se ve la miniatura; las capturas y artes abren una galería a pantalla completa donde se pasa de una a otra y se hace zoom.
  - Luego el **Resumen**, en el idioma de la app: IGDB lo da en inglés y la función lo traduce (Cloud Translation, ver docs/FIREBASE.md §10), guardando cada traducción una vez. Empieza en 5 líneas con "Leer más" y dice "Traducido automáticamente del inglés" o, si no se pudo, "Por ahora solo está en inglés". La hoja de un resultado de búsqueda también usa el resumen traducido, y sus géneros llevan íconos.
  - Después, **Desarrolladora** y **Distribuidora** (de IGDB, con su ícono; en plural si son varias).
  - Y la **Historia**: lo que cuenta el juego (el "storyline" de IGDB), aparte del resumen, que dice qué es el juego. También se traduce y avisa igual. No todos los juegos la tienen.
  - Luego la **Duración estimada** (lo que reportan los jugadores en IGDB): Historia principal, Principal y secundarias, y 100 % completado, redondeado a la media hora, con "Según 412 jugadores" y los modos de juego (Un jugador, Multijugador, Cooperativo...). Si ya jugaste, dice "Llevas 12 h de unas 27 h de historia principal".
  - Si el juego es **solo en línea** (IGDB conoce sus modos y ninguno es un jugador, como un battle royale), no muestra duraciones: dice "Solo en línea · No tiene una historia que terminar". Si no hay datos de ninguna de las dos cosas, la tarjeta no aparece.
  - Después de la duración, las **Reseñas**: cada una con el estado en que la escribiste, la fecha y sus estrellas; las que no tienen texto dicen solo la nota que pusiste ("Le pusiste 3 estrellas").
  - Luego **DLC y complementos** (de IGDB): expansiones, DLC, expansiones independientes, remakes y remasterizaciones, de la más antigua a la más nueva, como una fila de portadas con su tipo y año. Tocar una abre su hoja para agregarla; las que ya tienes llevan un check del color de su estado. Si el juego no tiene, no aparece.
  - Y por último **Juegos similares**: los que IGDB considera parecidos, en portadas (tocar una abre su hoja), con "Explorar" para entrar a la Madriguera. Sin IGDB o sin similares queda solo el acceso a la Madriguera.
  - Luego **Guardar en bóveda** (dice "En 2 bóvedas" si ya está en alguna; ahí mismo se crea una nueva).
  - Las imágenes nunca se recortan: cada portada (de juegos, películas y series) y cada captura del carrusel se ve entera dentro de su marco, y el espacio que sobra (una portada de Switch es más angosta, una de PlayStation más ancha) se rellena con la misma imagen difuminada. Las capturas de IGDB se piden en un tamaño que no viene recortado (t_720p y t_1080p, no t_screenshot_big). Los tráilers sí llenan su marco, para quitar las franjas negras de YouTube.
  - Bóvedas.
  - Madriguera.
- **Seron:** un registro que nunca baja. Cada juego aporta según sus horas, estrella y 100 %.
- **Niveles** con curva hasta Nv. 100. **Rangos** con marcos de avatar.
- **Usurpadores** (`/usurpadores`, `/usurpador/:id`): los 21 de Tsuki se ganan con Seron y juegos, los 19 de Sunny con Solen y lo que se mira. Quien ya ganó a uno lo conserva
  - 40 personajes: 14 R, 12 SR, 9 SSR y 5 UL.
  - Condiciones de desbloqueo variadas.
  - Animación de revelación.
  - Se pueden usar como avatar.
- **Lazos** entre Usurpadores (`/lazo/:id`).
- **Mapa de lazos** (`/lazos`): los 39 como una constelación, los de Sunny arriba y los de Tsuki abajo, unidos por líneas del color de lo que los ata. Una línea se enciende al tener a los dos. Se puede filtrar por tipo, y tocar a uno muestra todo lo que lo une al resto. En la misma pantalla están los **Duelos** (`/duelo/:id`, por qué pelean, cómo fue y quién ganó, si alguien ganó) y las **Hermandades** (`/hermandad/:id`, grupos que se abren al tenerlos a todos). Lo que adelanta la Crónica espera su capítulo. Se entra desde la Crónica, la vitrina y cada ficha, que además dice si pertenece a Tsuki o a Sunny.
- **Crónica de Constelar** (`/cronica`): 10 tomos. Cada nivel enciende un capítulo. «Seguir leyendo» lleva al capítulo que sigue al último leído hasta el final (va con la cuenta).
- **La pared blanca** (`/pared`): la Crónica de Sunny, 5 tomos y 30 capítulos que ilumina el nivel de Sunny. La pared recuerda por dónde ibas, la fila de piedras se va llenando y la luz se puede bajar para leer de noche.
- **Clase, poder y linaje** en la ficha de cada Usurpador ganado.
- **Cielo de Asobi** (`/cielo`)
  - Cada juego terminado es una estrella; cada género, una constelación.
  - Zoom.
  - Elegir un género, en este cielo y en el de Sunny: con su ficha abajo, o tocándolo en el cielo. La vista vuela hasta él, el resto se atenúa y una tarjeta dice cuántos hay, las horas, la nota promedio y lleva a la Biblioteca filtrada.
  - Los títulos se preparan a medida que la pantalla se acerca a ellos, y lo que queda fuera de la pantalla no se dibuja (`widgets/sky/sky_camera.dart`, compartido por los dos cielos).
  - Temas de cielo que se compran con Seron.
- **Madriguera** (`/madriguera`): árbol de juegos similares que se va abriendo. En Sunny, de películas y series, con las recomendaciones de TMDB: se entra con «Explorar» junto a «Si te gustó, mira», al final de la ficha. Es la misma pantalla; de dónde salen los títulos está en `madriguera/burrow.dart`. Cada título es su portada; al abrirse, la cámara se aleja hasta que entra toda la familia, y al tocar uno lo sigue mientras salen los suyos (de a dos por cuadro, para no trabarse). Cuántos hay y a qué profundidad, bajo el título.
- **Travesías** (`/travesias`): tres metas por semana y tres por mes. La dificultad se adapta. Arriba, cuánto Seron o Solen queda por ganar y cuántas van; debajo, un camino por periodo (el que cierra antes, primero) con un anillo de avance en cada meta.
- **Bóvedas** (`/bovedas`): colecciones propias, en cuadrícula con su portada y dos más; el «+» de arriba crea una. Son privadas. Hacerlas públicas y el explorador de las de otros están escondidos hasta que se puedan reportar (`publicBovedasOpenProvider`; `--dart-define=BOVEDAS_PUBLICAS=true` los muestra). Tsuki tiene las de juegos y Sunny las de películas y series: cada mundo muestra solo las suyas. Se entra desde la Biblioteca de cada uno, y se guarda desde la ficha con «Guardar en bóveda», o desde adentro con «Añadir»: toda la biblioteca para marcar y desmarcar, con buscador. Cada una lleva nombre, descripción, portada (el fondo de su página y la primera en las listas) y el orden que el Controlador le dé, desde su menú ⋯; las públicas se ven igual. De una bóveda pública solo se cargan portadas de IGDB y TMDB. Una de Sunny se reconoce por su id (`sunny…`), sin columna nueva.
- **Estadísticas** (`/estadisticas`). Se abren con 2.000 Seron.

### 1.3 Sunny · películas y series
- **Sol con shader** e imágenes reales de NASA/SDO. **La Mancha** al tocar el sol.
- **Ciclos solares:** looks del sol que se abren subiendo el nivel de Sunny.
- **Solen:** energía y nivel propios de Sunny, con la misma curva que Tsuki.
  - Agregar una obra: 10.
  - Ver una película: 100 + 1 por minuto.
  - Volver a verla: 40, hasta 3 veces.
  - Reseña: 30.
  - Episodios: 1 por minuto.
  - Terminar una serie: 300.
- **Travesías de Sunny** (`lib/domain/travesias/sunny_travesias.dart`): tres por semana y tres por mes, pagadas en Solen, en Inicio y en `/travesias` cuando Sunny está en pantalla. Se planean cuando hay algo en su biblioteca.
  - Semana: ver películas (u horas, si solo guardas series), ver algo en días distintos, y ver algo que ya tenías por ver.
  - Mes: horas, terminar una serie (si a una le quedan 30 episodios o menos) o ver una película de antes de 1990, y una de un género que tengas pendiente.
  - Una película marcada como vista al agregarla cuenta; una serie agregada ya terminada, no. Los episodios de un día suman 8 horas como máximo.
- **Buscar (TMDB):** películas, series y personas, con filtro Todo / Películas / Series / Personas.
  - El filtro se pide al servidor, así que "Series" trae series de verdad y no solo las que salían mezcladas.
  - **Ver más sin fin:** la lista pide la página siguiente sola cuando te acercas al final (hasta 50 páginas). Si falla, "Reintentar" al final; cuando no hay más, "Eso es todo". Lo repetido entre páginas sale una sola vez.
  - **Filtros** bajo Todo / Películas / Series, todos a la vista: **Género**, **Época** (Próximos estrenos, años 2020, 2010, 2000, 90, Clásicos), **Orden** (Relevancia con palabras, Más populares, Mejor valoradas, Más recientes), **Nota** (6, 7 u 8 o más en TMDB) y **Dónde verla** (las plataformas de tu país con su logo, la más grande primero; vienen de TMDB vía `/streamers`). "Limpiar filtros" cuando hay más de uno. Quedan puestos mientras la app está abierta.
    - Sin palabras usan el discover de TMDB, que entiende todos los filtros (función `/browse` en `functions/src/tmdb_browse.ts`). Con palabras, TMDB no filtra búsquedas: la función busca 2 páginas por cada página de la app, deja fuera lo que no calza (género, año, nota y, si eliges plataforma, dónde se ve cada título, recordado un día) y ordena lo que queda.
    - Si los filtros no dejan nada, lo dice y ofrece limpiarlos.
    - Un género elegido ahora también filtra lo que escribes ("terror" + "it").
  - **Explorar por género** (sin texto escrito): fila de géneros que trae lo más popular de cada uno, respetando el filtro. En Series solo salen los géneros que TMDB tiene para series. "Quitar género" vuelve a "Esta semana".
  - **Personas:** escribir "Nolan" o "Zendaya" muestra personas con su foto como póster, lo que hacen (Actuación, Dirección...) y por qué se conocen. Sin texto salen las personas populares.
  - En **Todo**, sobre los títulos sale una fila de personas que coinciden con lo escrito (fotos redondas): un toque abre su pantalla.
  - **Pantalla de persona** (`/persona/:id`): foto, oficio, cuántos títulos y sus películas y series, de la más vista a la menos, con su papel en cada una ("2021 · Chani", "Dirección"). Filtro Todo / Películas / Series si tiene de ambas. También se llega tocando a alguien del reparto, o al director o creador ("Dirigida por", "Creada por"), en la ficha y en la hoja rápida.
  - **Sagas en la ficha** (entre Reparto y «Si te gustó, mira»): una fila por saga con todas sus películas en orden, el año, cuántas vio el Controlador («2 de 3 vistas») y la de esta ficha marcada. Los Spider-Man de Tobey Maguire, Andrew Garfield y Tom Holland van separados; el de Holland sale además dentro de la Saga del Infinito, con su fase. Lo que TMDB agrupa bien se usa tal cual (Rápidos y Furiosos); lo que mezcla o no tiene se arma en `functions/src/sagas.ts` (39 sagas: Marvel, X-Men, Superman, Batman, DC, Star Wars, 007 por actor…). Cada película de esa lista se comprueba con TMDB por título y año antes de mostrarse. Si una saga no agrega nada, no sale.
  - **Dónde verla en el póster:** hasta 3 logos oficiales de las plataformas (suscripción primero, luego gratis) en tu país. Los logos vienen de TMDB/JustWatch, así que se mantienen al día solos. Se piden en lotes de 24 y el servidor los recuerda un día.
  - Perfil → **Ajustes** → "Buscar y ver": Ocultar lo que ya tengo (apagado de inicio; muestra cuántos quedaron ocultos) y Dónde verla en los pósters (encendido).
  - Mientras escribes, los resultados anteriores quedan (atenuados) con una línea de carga; la primera vez aparecen tarjetas de carga. Más columnas en pantallas anchas.
  - Cada póster muestra año y nota de TMDB.
  - Mantener presionado un póster abre un menú junto al dedo: Por ver, La vi (o Viendo y Terminada en series) y Ver ficha. Si ya está guardado, permite moverlo de estado (incluye Abandonada). Al guardar sale "Deshacer".
  - Cambiar el filtro con el mismo texto busca al instante (la pausa de 280 ms es solo mientras escribes; Enter también busca al tiro), y la pantalla no se reconstruye con cada letra.
  - "Agregar a mano" junto a los resultados y "¿No está? Agrégala a mano" al final de la lista.
  - Las páginas ya vistas quedan guardadas mientras la app está abierta: volver a una es instantáneo.
  - **Abre al instante:** "Esta semana" (Todo, Películas y Series) y la primera página de cada género explorado quedan guardados en el teléfono (`lib/data/local/page_store.dart`, en la carpeta de caché). Al abrir Buscar sale la lista de la vez anterior (si tiene menos de 3 días) mientras la nueva llega por detrás y queda lista para la próxima vez. Sin internet muestra la última que tenga.
  - **Despertador** (`functions/src/waker.ts`): una función programada que cada 15 minutos pide las tendencias a `igdb` y `tmdb`, para que casi nunca estén dormidas cuando alguien busca. Gratis (1 tarea de Cloud Scheduler). Encendido (Cloud Scheduler ya habilitado); se apaga con la variable `DEPLOY_WAKER=false` (docs/FIREBASE.md, paso 11).
  - **Fichas guardadas en el teléfono:** el detalle de cada juego (IGDB, una semana) y de cada película o serie (TMDB, 3 días) queda guardado entre aperturas. La ficha abre al instante con resumen, imágenes y duraciones, y por detrás se pide la versión nueva para la próxima vez. Máximo 400 respuestas guardadas; las más viejas se borran solas.
  - **Precalentado:** apenas abre la app (después del primer cuadro) pide las tendencias de Sunny (las 3) y de Tsuki. Así las funciones, que se duermen tras un rato sin uso, ya están despiertas cuando buscas, y abrir cualquiera de los dos Buscar es instantáneo.
- **Ficha** (`/pelicula/:id`)
  - Bajo los estados, **Tráilers e imágenes** (tráilers y teasers de YouTube en el idioma de la app primero, luego en inglés; fotogramas de TMDB) y luego el **Resumen** con su frase, que ya viene en el idioma de la app desde TMDB.
  - Estado: Por ver, Viendo (series), Vista o Terminada, Abandonada.
  - Nota en soles y reseña.
  - Episodios: +1, −1 o escribir el número.
  - Nota de IMDb.
  - **Dónde verla** en Chile (JustWatch): bajo el resumen si aún no la ves; más abajo, tras lo tuyo, si ya la viste. Se decide al abrir la ficha, así nada se mueve al marcarla.
  - Recomendadas.
- **Biblioteca:** filtros por tipo, estado y género, orden (también «Lo más corto primero»: lo que te falta por ver) y agregar a mano. Tres por fila en un teléfono y más en una tablet, en los dos mundos.
  - Todos los filtros van dentro de su botón, con las mismas tarjetas de color de Buscar (`library_filters.dart`, `movie_library_filters.dart`); los géneros que más tienes, primero. La página solo muestra los que están puestos, para quitarlos.
  - Ordenada de arriba abajo: el título con el botón de añadir, las cifras en una tarjeta (con "Lo tuyo" y "Ver estadísticas" en una sola línea), Recién salido, y justo encima de la grilla todo lo que elige qué se ve.
  - Lo que filtra se arma como en Buscar: el buscador con el cuadrito de filtros al lado (orden y género, en una hoja; marca cuántos hay activos), Todo / Películas / Series en la barra que se desliza, los filtros activos como pastillas con su X, y una sola fila de estados.
- **¿Qué veo hoy?:** elige algo al azar de "Por ver" sin repetir, según el ánimo si se elige uno.
- **Tu cine en números** (`/cine`)
  - Horas, géneros, directores, décadas y mes a mes.
  - Solen por fuente.
  - Favorita y la más larga.

### 1.4 Backend e infraestructura
- **Cloud Functions:** `igdb` y `tmdb`, con caché, límite de pedidos y notas de IMDb desde su archivo de datos.
- **Firestore** con reglas: cada usuario lee y escribe solo lo suyo. Las bóvedas públicas están cerradas por ahora: solo las lee quien las hizo.
- **CI en GitHub Actions**
  - Tests.
  - Despliegue de funciones.
  - APK en `apk-latest` en cada push a main.
  - AAB.
  - Release Please.
- **274 tests** en la app y **89** en las funciones.
- **Fluidez**
  - En Android la app pide la tasa de refresco más alta de la pantalla (90 o 120 Hz): muchos teléfonos dejan las apps en 60 si no la piden (`flutter_displaymode`).
  - Todas las listas se deslizan igual (`SmoothScroll` en `main.dart`): un deslizamiento sigue y frena suave, y el borde cede un poco y vuelve.
  - La barra de pestañas: la luz de la pestaña elegida viaja como una gota (el borde de adelante salta, el de atrás la alcanza, se estira y se junta). Es un solo rectángulo pintado; las pestañas son capas aparte (no se repintan al moverse la luz) y las etiquetas solo cambian de color (nunca se vuelven a medir). Cada pestaña responde al dedo como los botones.
  - La nota con soles o estrellas: cada ícono se enciende con su propio resorte, uno tras otro desde el dedo; el contorno se funde en el ícono encendido; mientras se mantiene apretado, una elevación sigue al dedo de forma continua; al soltar saltan chispas de cada ícono encendido.
  - **Cada mundo llega con su propia onda** (`widgets/ambiente/ambient_tide.dart`): hacia Sunny amanece (la noche se entibia delante del borde y la luz entra en rayos); hacia Tsuki anochece (una sombra va delante). En los dos sentidos el borde levanta polvo espacial: 2.400 granos finos en vetas, en un solo dibujo, preparados poco después de abrir la app.
  - **La luz de la hora no traba nada** (`widgets/sky/sky_turns.dart`): cada cuarto de hora el cielo quieto se pinta de nuevo con la luz que toca. Se hace solo cuando nadie toca la pantalla ni se mueve nada, y una vez para todas las páginas.
  - El fondo: en Tsuki, todas las estrellas que titilan (núcleo y halo) se dibujan en una sola llamada, y las más brillantes muestran cuatro destellos al encenderse (una llamada más); titilan con dos ondas a la vez, así ninguna titila igual. El cielo entero gira de verdad alrededor de la luna de Inicio (`sky_wheel.dart`): una vuelta al día, en el sentido de cada hemisferio, y con cada estación cambia. Nunca se mueve a la vista: queda quieto mientras la app está abierta, y al volver después de 10 minutos o más aparece un poco más allá. La estrella fugaz tiene cabeza brillante y cola que se afina, y va más lenta para que se pueda seguir. Mientras la onda abre Sunny, los rayos de su cielo esperan bajo la luz del amanecer y salen al final (`SunnySky.raysOut`). El cielo de Sunny tiene su propia luz a cada hora (`SunnyHour`): rosado al amanecer, dorado de día, coral y violeta al ponerse el sol y, de noche, el polvo encendido como brasas. El sol sale y se pone según la estación y el hemisferio, y su polvo gira con las horas como las estrellas de Tsuki, nunca a la vista. En Sunny, el polvo dorado tiene dos profundidades: chispas finas lejos y unas pocas motas grandes desenfocadas (bokeh) cerca. Las figuras (estrella con destellos, bokeh) se hornean una vez.
- **Cada ambiente con sus colores:** los controles compartidos (el selector Todo/Películas/Series, filtros, chips, campo de búsqueda, barras de progreso, diálogos de confirmación, avisos, carrusel y resumen) toman el vidrio y el acento del ambiente en que estás. Antes varios traían el vidrio azul de Tsuki también en Sunny.
- **Abrir una pantalla** (ficha, persona, crónica, ajustes): sube un poco y se asienta mientras aparece, en vez de un fundido plano; al cerrar hace lo mismo, más rápido. El cielo y la pantalla de Trofeos tienen su propia entrada. Mientras se mueve, esa pantalla y la de abajo son dos fotos (`PageStill`), y lo único que se dibuja es la portada que vuela; al llegar vuelven a estar vivas. Lo que tarda en armarse la ficha no se descuenta de su entrada (`SteadyController`), así que ya no parte de un salto. Con el dedo (gesto de volver) sigue siendo la tarjeta de siempre.
- **Al abrir la app:** el eclipse llega. El sol sale de la cuna de la luna, ella gira a su lugar, las estrellas se abren y se encienden, brilla la punta de la luna y una luz le recorre el borde. Desde ahí titila y respira. Todo eso lo dibuja el propio Android (12 o más), con un vector animado de 12 s (`splash_eclipse.xml`, que arma `tool/splash_eclipse.py`), aparte de la app: por eso no se traba mientras Inicio se prepara debajo. Android deja su pantalla puesta hasta que la app le avisa (`PhoneLaunch`, `MainActivity`); la app sabe hace cuánto partió y dónde está, dibuja el mismo eclipse en el mismo instante (`EclipseMark`; `launch_mark_test.dart` compara los dos píxel a píxel) y recién entonces la de Android se va: el relevo no se ve. Al final el logo se convierte en lo que hay en Inicio (`LaunchLanding`): en Tsuki la luna crece hasta ser la luna de esta noche; en Sunny, el sol. Si la app abre en otra página, solo se desvanece. En Android 11 o menos esa primera pantalla es fija, y lo que se mueve es lo de la app.
- **Botones que responden** (`widgets/pressable.dart`): todo lo que se aprieta (los botones de vidrio, chips, filtros, pósters, el switch de ambiente, la racha, los enlaces "ver todo", las filas de menús y de episodios, la fila de estado de la ficha, los chips de la Madriguera) se hunde apenas cae el dedo, sale una luz del color del ambiente desde el punto tocado, al soltar vuelve con un pequeño rebote de resorte y da un clic suave. Si el dedo se mueve (un scroll), se suelta sin tocar. El hundimiento es un objeto de render que solo repinta: no reconstruye nada en cada cuadro.
- **Rendimiento del cielo**
  - Un solo reloj para todo el cielo, a 30 cuadros reales por segundo: despierta con un pulso compartido, dibuja un cuadro y se duerme. Se detiene en segundo plano, en pestañas ocultas y con "reducir movimiento".
  - Bajo una hoja o un diálogo, el cielo de atrás se queda quieto (solo se ve oscurecido y desenfocado, y desenfocar un cielo en movimiento es lo más caro para la GPU). Un cielo dentro de la hoja misma sigue moviéndose.
  - Lo que no se mueve (degradado, brillos, estrellas tenues, aurora, rayos del sol) se dibuja una vez en una imagen y luego solo se copia.
  - Los rayos de Sunny se pintan una sola vez y los comparten todos sus cielos, aunque midan un poco distinto. Antes, con dos cielos en pantalla (al abrir o cerrar una página), se volvían a pintar en cada cuadro: de 30 a 2 ms por cuadro.
  - Con dos cielos en pantalla solo se mueve el de arriba: el de abajo descansa bajo una hoja, bajo una página desde que entra hasta que se va, y bajo una que deja ver lo de atrás (revelación, imagen a pantalla completa, tráiler). Abrir una página desde Inicio baja de 7 (Tsuki) y 12 (Sunny) a unos 2 ms por cuadro, medido sin tarjeta gráfica.
  - En los cielos que se alejan, el sol y la luna se dibujan con los puntos con que se ven (`SkyDetail`): el cielo de Sunny pasa de 26 a 8 ms por cuadro.
  - La luz que rodea al sol y a la luna se dibuja a la mitad de puntos (no se distingue): el cuadro más caro de Inicio baja de 58 a 25 ms en Sunny, medido sin tarjeta gráfica.
  - Las rocas de la luna se calculan en el teléfono una vez por cuadro, no en cada píxel del shader; los shaders cortan antes en las esquinas vacías. Su aspecto se toma diez veces por segundo en una sola imagen y en cada cuadro solo se ponen en su lugar, todas en una llamada.
  - **El vidrio en un solo dibujo** (`shaders/glass.frag`): velo, relleno, brillo y borde de cada tarjeta; si el teléfono no puede, vuelve a los degradados. Las sombras de color van horneadas (`GlowDecoration`).
  - **Fotosfera precalculada** (`shaders/sunny_grain.frag`): el ruido y los gránulos del sol se dibujan una vez en dos imágenes en vez de calcularse en cada píxel.
  - **Lo que no se ve no se mueve ni se arma bajo el dedo:** los bloques de carga de una pestaña oculta no piden cuadros, y las pestañas ocultas se arman o cambian de mundo solo cuando nadie toca la pantalla (`HandsOff`). Lo cuidan `rest_cost_test.dart` y `hands_off_test.dart`.
  - Medido en web (perfil): la GPU trabaja menos de la mitad por segundo que antes en Inicio y Biblioteca, y en reposo no queda ningún ticker corriendo.
  - También se dibujan una vez y se guardan como imagen: la miniatura del cielo en Perfil (cientos de estrellas y líneas con brillo), los pedestales de los trofeos y los fondos de las fichas (la portada desenfocada del juego, la foto de la película o de la persona, con su degradado). Antes el fondo del juego aplicaba un desenfoque enorme en cada cuadro. El desenfoque y el degradado se calculan en otro hilo (`compute`), así abrir una ficha no se traba.
  - Los marcos del avatar no se hornean: medido, no ahorraba nada y frenaba el scroll de Perfil.
  - La estrella fugaz tiene su propio reloj: duerme entre estrella y estrella, y mientras cruza se dibuja en cada cuadro de la pantalla (90 o 120 Hz), en una capa aparte. El resto del cielo sigue a 30.
  - La superficie del sol visible: un grano fino de celdas (granos brillantes y surcos oscuros, cada uno con su pulso) que deriva despacio, más manchas de luz grandes que se mueven y cambian; el grano solo se nota cerca del centro y se apaga hacia el borde. Antes se veían cuadrados y después puntos sueltos.
  - Los shaders del sol y la luna se compilan al abrir la app (un dibujo de 8 px de cada uno), no la primera vez que aparecen: así cambiar de ambiente no se traba en el primer cuadro.
  - La barra de pestañas es vidrio esmerilado pintado (`GlassPanel(frosted: true)`): un velo casi opaco del color del ambiente con el mismo brillo y borde de luz, sin desenfoque en vivo. Va encima de cada scroll, y desenfocar lo de atrás en cada cuadro era de lo más caro de la app; ahora lo de atrás solo se adivina como una sombra tenue.
  - El brillo bajo las portadas de Buscar y de la Biblioteca (Tsuki y Sunny) se hornea una vez en blanco y se dibuja del color de cada portada; lo comparten todas las del mismo tamaño (`CoverGlow`), en vez de una sombra desenfocada por portada que se recalculaba en cada cuadro mientras entraba la grilla. Medido en web: el peor cuadro al abrir Buscar en Tsuki bajó de 119 a 78 ms.
  - Perfil: solo los primeros ocho bloques entran animados (los de más abajo ya están quietos cuando se llega a ellos), las siluetas de trofeos bloqueados se pintan con el color del dibujo y no con una capa de filtro aparte, y los pedestales iguales comparten una sola imagen. El peor cuadro al desplazar Perfil bajó de 135 a 100 ms, y la segunda pasada queda bajo 30.
  - **Sincronización:** cada cambio trae la biblioteca y el historial completos; ahora solo se vuelve a convertir a JSON lo que cambió (juegos y eventos se comparan campo por campo).
  - **Borrar no se deshace solo:** un juego, película o Bóveda borrada queda anotada en el teléfono (`cloud_unsent_deletions`) hasta que la nube la recibe. Antes, si se cerraba la app en los 2 segundos tras borrar, o no había internet, el aviso se perdía y la nube lo devolvía al abrir. Un "Deshacer" rápido quita la nota. Al cambiar de cuenta se borran las notas.
  - **Revelación de un Usurpador:** los rayos se hornean una vez en blanco y solo giran (antes se desenfocaban catorce cuñas en cada cuadro), y girarlos ya no reconstruye la pantalla entera con sus textos y botones: cuando terminan de entrar, nada se reconstruye. Raster de 120 a 28 ms por cuadro, build de 4 a 1,5 ms.
  - **Ver los otros en la vitrina:** ya no deja otra revelación escondida debajo de la vitrina (la lista de pendientes podía no saber todavía que se marcaron como vistos).
  - **Entradas de las listas** (`widgets/arrive.dart`): en la Biblioteca (Tsuki y Sunny), Buscar y las grillas de Sunny solo la primera pantallada (o una búsqueda nueva) entra con su fundido. Antes cada tarjeta lo repetía al aparecer con el scroll y otra vez al volver hacia arriba: hasta 32 animaciones vivas mientras se deslizaba. En la Biblioteca de Sunny el mismo scroll pasó de 35 a 46 cuadros y el raster p90 de 72 a 46 ms.
  - **Pósters de Sunny:** se decodifican una sola vez. Antes cada póster se decodificaba dos veces (una copia borrosa de fondo para rellenar bordes que un póster 2:3 en un marco 2:3 nunca deja ver).
  - **Brillos de íconos y textos horneados** (`widgets/glow.dart`): en Android la app dibuja con Impeller, que no guarda nada de un cuadro al siguiente; como el cielo se mueve a 30 cuadros por segundo, cada sombra de un ícono o de un texto era un desenfoque de verdad, repetido en cada cuadro. Ahora `GlowIcon` y `GlowText` pintan el brillo una vez (en blanco, compartido por ícono y tamaño) y solo lo dibujan del color que toque: las estrellas de la nota en cada fila de la Biblioteca (hasta 30 desenfoques por cuadro al deslizar), los íconos de la barra de pestañas, la racha, los estrenos, los episodios vistos, el número de Seron de Inicio, las cifras de la Biblioteca de Sunny y el marco del avatar (arriba en Inicio y en la pestaña Perfil). Las sombras de cajas y círculos se quedan: Impeller las dibuja sin desenfoque real.
  - **Sombra de la barra de pestañas horneada** (`CoverGlow` con desplazamiento): la sombra de 40 px que va bajo la barra ya no se calcula en cada cuadro.
  - **Sin desenfoque en vivo** en la tarjeta del título de un Usurpador (dentro de un scroll) ni en la tarjeta del mundo enfocado de la Madriguera (sobre la constelación que no para de moverse): vidrio esmerilado pintado, como la barra de pestañas.
  - **Abandonados sin capas extra:** el póster de una película abandonada se apaga en la pintura de la imagen misma (sin una capa de opacidad alrededor), y la portada de un juego abandonado usa una sola capa (opacidad y desaturado en la misma matriz) en vez de dos. En la Biblioteca de Sunny el mismo scroll pasó de 47 a 68 cuadros.
  - **Caché de portadas** (`data/remote/cover_cache.dart`): el teléfono guarda hasta 3000 portadas, pósters y fotos por 60 días (antes 200 y 30). Con una biblioteca grande más lo de Buscar y las fichas se pasaba de 200, y las portadas más viejas se borraban y se volvían a bajar cada vez que el scroll volvía a ellas. Usa la misma carpeta de antes: no se pierde lo guardado. En memoria caben 200 MB de imágenes (antes 100), y el teléfono la vacía igual si se queda sin memoria.
  - **El sol y la luna al cambiar de mundo:** el que llega viene girando todo el camino (antes llegaba como una foto y recién quieto empezaba a girar), frena justo en su lugar sin pasarse, y sigue desde donde se quedó la última vez que se vio: su tiempo no corre mientras está oculto. Lo mismo tras un scroll: la cara se detiene mientras la lista se mueve y retoma desde ahí, sin salto.
  - **Profundidad del cielo:** las capas suben más lento que la página al bajar, en todas las pestañas; cada una recuerda la suya.
  - **El sol y la luna giran fluidos al soltarlos** (`widgets/sky/celestial.dart`): el reloj del cielo late 30 veces por segundo, suficiente para el giro lento de siempre, pero el giro que sigue a un arrastre (hasta que se detiene) y la onda de un toque se dibujan en cada cuadro de la pantalla mientras duran, igual que durante el arrastre. Después vuelven a descansar en el reloj del cielo. Lo que gira solo (Sunny, y los dos astros del login) avanza con `SkyPace`, al doble de ese reloj y al mismo paso, así que gira igual de suave sin que nadie lo toque; tras un minuto sin toques baja a 30.
  - **Astros en partes** (`CelestialShaderPainter`): la cara se dibuja directo en la pantalla, nítida y solo dentro de su disco; la luz que la rodea, que es suave y ocupa cuatro veces más, se guarda como imagen de pocos píxeles y se rehace 30 veces por segundo; las piedras de Tsuki se dibujan solo donde están. Cuando el login muestra medio astro, solo se calcula esa mitad. En el celular de prueba, el login en reposo pasó de 28 cuadros disparejos a 60 (versión de desarrollo). Con dos astros en pantalla, sus luces se rehacen en cuadros alternados, nunca en el mismo.
  - **El relieve de Tsuki se calcula una vez** (`CelestialShaders._groundOf`, parte 3 de `tsuki.frag`): cuánto se inclina su suelo queda en una imagen al abrir la app, y cada pixel la lee una vez por cuadro en lugar de ocho.
  - **La entrada del login a 60**: lo que se dibuja una sola vez (los dos cielos, el destello, los pedazos) se prepara en el primer cuadro, bajo la oscuridad, y no en el golpe. Medido en el celular de prueba con la versión optimizada: el momento más pesado pasó de 44 a 59 o 60 cuadros por segundo, y el cuadro más lento de 49 a 19 ms.
  - **Bajo una hoja no se dibuja la página** (`GlassSnapshot.scope`): mientras la hoja sube, la foto que ya se sacaba para el vidrio ocupa el lugar de la pantalla entera. Si la hoja no puede cambiar nada de lo que hay debajo (`still`, como la racha), la foto se queda hasta que se cierra. Abrir la racha pasó de 18 a 8 ms por cuadro en el celular de prueba.
  - Para medir en un teléfono: `flutter build apk --profile` se instala como "Constelar Dev" (`.dev`), al lado de la app publicada.
  - **Luna sin píxeles** (`shaders/tsuki.frag`): los mapas de la NASA se leían punto por punto; ahora se mezclan con sus vecinos, y bajo lo que el mapa alcanza a mostrar se agrega su propio relieve en chico. Las piedras son sólidos de verdad, con lados rotos, hoyos y sombra propia.
  - **Entrar y volver de una ficha:** la transición es más corta (340 ms al entrar, 260 al volver). El póster o la portada que vuela entre la lista y la ficha es la copia de la lista, ya cargada, escalada (antes volaba la de la ficha, que a veces aún se estaba cargando). Los pósters se decodifican en anchos de 128 px, así la lista y la ficha comparten la misma imagen. El fondo de la ficha se prepara cuando la página ya llegó, no mientras entra. Las secciones de la ficha de un juego ya no entran una por una (la última terminaba más de un segundo después): llegan con la página.
  - **Ficha de película más arriba:** empieza justo bajo el botón de volver, como la de un juego, con el póster grande y centrado y el título debajo.
  - **Imágenes que llegan sin tirones** (`widgets/net_image.dart`): pósters, portadas, fotos del reparto, el carrusel, los logos y la Madriguera aparecen sobre su bloque gris de carga con un fundido que es la propia imagen haciéndose opaca, no una capa aparte; el bloque gris se va apenas termina. Antes cada imagen se fundía en una capa propia mientras su bloque gris se desvanecía en otra durante un segundo entero: con una grilla de pósters llegando juntos eran decenas de capas en cada cuadro. Una imagen que ya estaba en memoria (volver a una lista) aparece sin fundido.
  - **Lo pesado de una ficha espera a que la página termine de abrir** (`AfterArrival` en `widgets/arrive.dart`): el carrusel de tráilers e imágenes y el reparto de una película, y lo que trae IGDB de un juego (carrusel, resumen, desarrolladores, historia, duraciones), muestran su forma en gris mientras la página entra y se arman cuando ya llegó. Lo de IGDB entra con un solo fundido para todo, no uno por tarjeta.
  - **Ver el fondo de una película:** un toque al póster de la ficha muestra un ojo sutil en su esquina superior derecha (se va solo a los pocos segundos). El ojo aparta el póster y queda solo el fondo que la ficha ya tiene detrás, que se enciende a toda su fuerza (sin ninguna copia de la imagen en el lugar del póster); el ojo tachado (o un toque ahí) trae el póster de vuelta y el fondo se vuelve a apagar.
  - **Hojas y diálogos de vidrio real, sin desenfocar en cada cuadro** (`widgets/glass/glass_snapshot.dart`): al abrir una hoja de vidrio (estado de un juego, estrellas del cielo, filtros, bienvenida, subida de rango...), un diálogo de confirmación, el de borrar la cuenta o el menú rápido de un póster, se saca una foto de la pantalla, se desenfoca una sola vez (a media resolución, que con un desenfoque tan ancho no se nota) y esa foto se dibuja detrás del vidrio, calzada con la pantalla, con el velo oscuro entrando junto con la hoja. Se ve igual que el desenfoque en vivo, pero mientras la hoja sube, se arrastra o se hace scroll adentro no se desenfoca nada de nuevo. La foto se suelta al cerrarse. Si no se pudo sacar (aún no se dibujó nada), el vidrio vuelve a desenfocar en vivo como antes.
  - **Teclado sin reconstruir pantallas:** las pantallas que leían todo `MediaQuery` (Bóvedas, estadísticas, crónica, Usurpadores, travesías, Madriguera, hojas de vidrio) ahora piden solo lo que usan (márgenes, tamaño). Antes cada cuadro de la animación del teclado las reconstruía enteras.
  - **Galería:** la foto a pantalla completa se decodifica al tamaño de la pantalla (hasta el doble para el zoom), no a la resolución original.
  - Para medir: `flutter build web --profile --dart-define=PERF_LOG=true` imprime líneas `PERF` con tiempos de cuadro cada 2 s, y llena la biblioteca con 40 juegos y 40 películas de prueba antes de abrir (`lib/dev/perf_seed.dart`), para medir las pantallas llenas.

---

## 2. Apartados que debería tener (y no tiene)

### 2.1 Obligatorio para Google Play
- [x] **Borrar cuenta desde la app**, más un link web para pedirlo. Google lo exige a toda app que crea cuentas.
  - App: Perfil → Ajustes → Cuenta → **Borrar cuenta**. Google pide la cuenta otra vez, se borran la copia en la nube, las Bóvedas públicas y la cuenta, y opcionalmente lo del teléfono.
  - Web: `https://us-central1-constelar-mw.cloudfunctions.net/cuenta`. Explica los dos caminos; el correo sale de la variable `SUPPORT_EMAIL`.
- [x] **Política de privacidad** publicada en `/cuenta/privacidad` (Firebase, login de Google, datos guardados).
- [ ] **Formulario de Seguridad de datos** en Play Console.
- [x] **Pantalla "Acerca de / Créditos"** (Perfil → Ajustes → Acerca de Constelar) con TMDB, IGDB, JustWatch, IMDb, NASA, licencias de código abierto y versión.

### 2.2 Sunny (para que esté a la altura de Tsuki)
- [x] **Bóvedas / listas de películas y series** (hecho): cada mundo tiene las suyas en `/bovedas`.
- [x] **Madriguera de películas**, con las recomendaciones de TMDB. Hecha sobre la misma pantalla.
- [x] **Mapa propio de Sunny** (hecho): **El cielo de Sunny** (`/cielo-sunny`, desde Perfil). Cada género es una órbita alrededor del sol y cada título visto, una brasa.
- [x] **Travesías de Sunny** (hecho): ver 1.3.
- [x] **Personajes de Sunny**: los 19 se ganan viendo películas y series. El último, **Afelio**, vive en la Mancha: al tocarla en el sol se llega a él.
- [x] **Episodios por temporada** (hecho): en la ficha, por temporada, tocando un episodio se marca hasta ahí.
- [x] **Volver a ver** (hecho): en lo ya visto, «Quiero volver a verla». Se apaga sola al verla otra vez.
  - Cada visionado lleva su día y un comentario propio; las series terminadas también. El día es siempre el que se marca (la racha no se arregla hacia atrás).
  - Lo marcado se filtra en Vistas y en los filtros, y aparece entre lo propuesto para hoy.

### 2.3 Generales
- [x] **Avisos en el teléfono de estrenos** (hecho)
  - El día que sale un juego pendiente (10:00) y el día del próximo episodio de una serie que ves o terminaste (12:00).
  - Quedan programados en el teléfono: llegan con la app cerrada y vuelven después de reiniciar.
  - Tocar el aviso abre el juego o la serie. Se pide permiso una vez, cuando hay algo que avisar.
  - Interruptor en Perfil → Ajustes, sección "Avisos".
  - Límite: las fechas se actualizan al abrir la app o al volver a ella (cada 12 horas como máximo). Si no la abres en semanas, los avisos ya programados igual llegan, pero no se suman fechas nuevas.
- [x] **Aviso de racha por apagarse** (hecho)
  - A las 21:00 (Android puede atrasarlo hasta una hora), solo si la racha es de 2 días o más y ese día todavía no cuenta. Al avanzar se corre al día siguiente; si nadie lo toca, se borra a las 2 horas, antes de medianoche.
  - Mismo interruptor en Perfil → Ajustes; en los ajustes de Android tiene su propia categoría ("Racha"), para silenciarlo aparte.
  - Límite: si avanzaste en otro teléfono y no has abierto la app en este, este avisa igual.
- [x] **Aviso de Travesía por vencer** (hecho): a las 11:00 de su último día, solo si un día alcanza para cumplirla (hasta 4 horas, un día o una película). Si varias terminan juntas, avisa por la más avanzada. Tiene su propia categoría en Android.
- [x] **Bienvenida** (`screens/welcome/first_steps_screen.dart`): cuatro páginas la primera vez (Tsuki y el Seron, Sunny y el Solen, los Usurpadores, por dónde empezar).
  - Sale del mismo portal del login, o sola si no hay login. Solo si nunca se vio y no hay nada en ninguna de las dos bibliotecas; con cuenta, espera a saber qué hay en la nube.
  - Un solo cielo para las cuatro: la línea del login lo recorre con el dedo, Sunny de un lado y Tsuki del otro.
  - La última lleva a Buscar en el mundo elegido, o abre la importación de Letterboxd e IMDb. Se vuelve a ver desde Acerca de.
- [x] **Importar desde Letterboxd** (hecho): Ajustes, con el ZIP de la exportación o sus CSV.
- [x] **Importar desde IMDb** (hecho): en la misma tarjeta, con el CSV de tus calificaciones o de tu lista de seguimiento.
  - Trae películas y series. Lo calificado entra como visto el día en que se calificó (IMDb no dice otro), y lo demás, como por ver. Los episodios sueltos y los juegos quedan fuera.
  - Cada título se busca por su id de IMDb (`GET /find`), no por nombre; si TMDB no lo conoce, por nombre y año.
  - Una serie que ya estás viendo sigue en Viendo: solo gana su nota.
- [x] **Importar desde Steam** (hecho; falta encenderlo con la llave: `docs/FIREBASE.md`, sección 15): los juegos con sus horas, todos o solo los jugados, cruzados con IGDB por el número de Steam. Los de este último mes llegan En curso; el resto, Pendiente, porque Steam no dice qué se terminó. Repetirlo actualiza las horas.
- [ ] **Importar** desde Backloggd (aún no ofrece un archivo oficial). TV Time cerró el 15 de julio de 2026: solo serviría a quien guardó su archivo antes.
- [x] **Exportar / respaldo** (hecho): Ajustes, un archivo con todo, que se puede volver a traer.
- [x] **Widget** de pantalla de inicio (Android): la racha, la Luna de esta noche y lo que sigue.
- [x] **Calendario de estrenos** unificado: juegos, películas y episodios en una sola vista.

---

## 3. Lo que falta terminar (pendientes concretos)
- [ ] **TRANSCEND_CONTACT**: definir el contacto y verificar las solicitudes con la cuenta (que no se puedan falsificar).
- [ ] **Nombres de los rangos del Controlador** (Viajero, Cartógrafo, Archivista, Astrónomo, Heraldo, Usurpador). Siguen como propuesta.
- [ ] **Personajes nuevos** (las máscaras pasan a ser personajes): catálogo, arte, rarezas, etiquetas de categoría para los especiales, tintes, secretos con acertijo.
- [x] **La Crónica de Sunny** en la app (`/pared`), con un capítulo de su casa para cada uno de los 18.
- [x] **Historias de los Usurpadores** en inglés y japonés, con los lazos, los duelos, las hermandades y la Mancha.
- [x] **Las dos Crónicas** en inglés y japonés (`tool/lore/en`, `tool/lore/ja` → `assets/lore`).
- [x] **Sincronizar las Travesías** con la nube (y en el respaldo): la misma en dos teléfonos cuenta como cumplida si lo está en cualquiera.
- [ ] **Probar en un teléfono real de gama media:** rendimiento de los shaders, del cielo y de la madriguera.
- [x] **Fase 8 · Compartir:** tarjeta del cielo (Tsuki y Sunny, desde cada cielo) y resumen del año (al final de «Tu año», junto a su cielo).
- [ ] **Fase 9 · Lanzamiento:** ficha de Play Store, release firmado.

---

## 4. Lo que hay que mejorar
- [ ] **Seguridad de las funciones:** **Firebase App Check** ya está en la app y en `igdb` y `tmdb`, pero solo observa. Falta configurarlo en la consola y pasarlo a `enforce` (`docs/FIREBASE.md`, sección 14). Hasta entonces, cualquiera con la URL podría gastar la cuota.
- [x] **Arranque en frío** de las funciones: un despertador cada 15 minutos (`functions/src/waker.ts`) y la app las despierta al abrir. Sin `minInstances` (se cobra aunque nadie use la app).
- [x] **Estadísticas de Tsuki:** antes de los 2.000 Seron ya se ven los totales y las estrellas por mes, con la lista de lo que se abre y cuánto falta, en Seron y en horas de juego.
- [x] **Estado vacío** en cada pantalla, con un botón que lleva a la acción (`test/presentation/empty_screens_test.dart`). En la Biblioteca, `NothingHere`: quitar los filtros, o buscar lo escrito en todo el catálogo.
- [ ] **Accesibilidad:** probar con TalkBack en un teléfono. (Hecho: texto grande, y contraste de 4,5 a 1 medido en las pantallas de los dos lados; el fondo de una ficha con portada muy clara se oscurece.)
- [x] **Tablets y pantallas grandes:** Inicio y Perfil en dos columnas.
- [x] **Avisos dentro de la app:** se van solos a los 3 s (5 s si tienen botón), aunque tengan acción.
- [x] **Pósters sin imagen:** sin letras. Un juego sin portada muestra la nebulosa del color de su primer género (todos los RPG comparten uno) con un control tenue; una película, el atardecer de Sunny con un ícono de película.
- [x] **Caché de imágenes:** hasta 3000 imágenes por 60 días en el teléfono, las más viejas se borran solas (`cover_cache.dart`).
- [x] **Lecturas de Firestore:** cada sincronización lee solo lo que cambió desde la anterior (`syncedAt`, el reloj de la nube) y la copia completa una vez por semana, o al tocar "Sincronizar ahora". Lo último que tenía la nube queda en el teléfono (tabla `cloud_docs`, esquema 13).
  - Cada cambio mira primero lo que hay en la nube: si otro teléfono cambió lo mismo, se junta campo por campo (cada escritura cuesta una lectura).
- [ ] **Costos de Firestore:** medir con usuarios reales antes de lanzar.

---

## 5. Para implementar además
- [ ] **Social liviano**
  - Seguir amigos, ver su cielo y sus bóvedas.
  - Comparar gustos: "% de match con tu amigo".
  - Recomendarle algo a alguien.
- [x] **Diario de sesiones** en Tsuki (hecho): horas, día y una nota corta, desde la ficha (junto a «Encender este mundo») o desde su historial. Al apagar un mundo, el aviso ofrece «Anotar».
  - Cada sesión queda en el historial; al tocarla se cambia o se borra, y las horas del mundo la siguen. En Sunny, cada episodio ya guarda su día.
- [x] **Inicio a tu gusto** (hecho): al pie de Inicio y en Ajustes, qué tarjetas aparecen y en qué orden, cada mundo por su lado. Lo que estás jugando o viendo y tu Seron o Solen siguen arriba.
  - Una tarjeta nueva (`HomeCard`, `lib/domain/ambiente/home_layout.dart`) entra tras su vecina de siempre en los Inicios ya ordenados. Va con la cuenta (`inicio_tsuki`, `inicio_sunny`).
- [x] **Metas anuales** (hecho): `/metas`, desde Inicio y Perfil. En Tsuki, mundos terminados y horas; en Sunny, películas, series y horas.
  - El avance se cuenta solo, igual que en Tu año. La marca en la barra es donde iría un año parejo; al quedar atrás se dice el ritmo que falta, sin retar.
  - Desde el 20 de diciembre hasta el 20 de enero, Inicio invita a ponerlas (se desliza para cerrarla). Al llegar se avisa una vez; no pagan Seron ni Solen.
  - Van con la cuenta (`metas`, en las preferencias sincronizadas) y se juntan entre teléfonos.
- [ ] **Precios de juegos y alertas de oferta** (revisar las condiciones de la fuente de datos).
- [x] **Ánimo en "¿Qué veo hoy?"** (hecho): algo corto, liviano, para llorar, con tensión, con amigos u otro mundo, según los géneros y la duración (`lib/domain/logic/mood.dart`). Solo salen los que tienen algo que ofrecer; «Otra» recorre todas antes de repetir.
- [x] **Búsqueda por persona:** actor o director, con su filmografía (ver 1.3). Falta: estudios, y marcar qué viste de ella.
- [ ] **iOS:** el código Flutter ya lo permite. Faltan la cuenta de Apple, la firma y la revisión.

---

## 6. Ideas pulentas (lo que nos haría mejores que las otras)

> Letterboxd, Backloggd, TV Time, Trakt y Serializd hacen **una** cosa cada una.
> Constelar junta juegos, películas y series en **un universo con historia propia**. Esa es la diferencia, y hay que exprimirla.

### 6.1 El universo que avanza contigo
- **Eventos astronómicos reales**
  - En eclipses, solsticios, lunas llenas y lluvias de meteoros pasan cosas en la app.
  - Puede aparecer un Usurpador de edición limitada, un Ciclo especial o el Seron x2 por un día.
  - Nadie más tiene esto.
- **Eclipse:** cuando el mismo día avanzas en Tsuki **y** en Sunny, el día cuenta como Eclipse y da un bonus.
- **Tumultos como clanes:** grupos de usuarios en un mismo tumulto que suman Solen juntos y desbloquean partes de la historia en comunidad.
- **Crónica viva:** capítulos nuevos que salen por temporada, como un libro por entregas.

### 6.2 Cruces entre mundos
- **Puentes juego / película**
  - Si viste *Dune*, te sugiere los juegos de Dune, y al revés.
  - Lo mismo con *The Last of Us*, *Arcane*, *Fallout*, *Castlevania*…
  - Completar los dos lados da un logro especial.
- **Usurpadores híbridos** que solo se desbloquean combinando hábitos: "terminar 3 RPG y ver 3 películas de fantasía".

### 6.3 Compartir que se vea increíble
- **"Tu órbita del año"**
  - Un Wrapped animado con el Sol y la Luna.
  - Muestra tu cielo, tu sol, tus horas, tu Usurpador del año y tu género estrella.
  - Hecho para historias de Instagram o TikTok.
- **Tarjeta de bóveda o del cielo** como imagen bonita, con un link para que el otro la abra en la app.
- **Comparación de cielos:** dos cielos superpuestos, con las constelaciones que comparten dos amigos.

### 6.4 Pequeños detalles que enamoran
- [x] **"Un día como hoy"** (hecho): en Inicio, lo que terminaste o viste en esta fecha en años anteriores, hasta tres. No cuenta lo que se agregó en masa ya terminado o visto (4 o más el mismo día).
- [x] **Cápsula del tiempo** (hecho): en la ficha de un juego, película o serie pendiente o en curso escribes qué esperas; queda sellada y se abre al terminarlo, con un aviso para leerla. Va en la nube y en el respaldo (campo `capsule`, esquema 17).
- **Sonido y vibración** cuidados: la estrella que se enciende, el sol que vibra al marcar "La vi".
- **Modo noche de cine:** varios amigos votan desde sus teléfonos qué ver y Sunny elige.

### 6.5 Recompensas justas, sin pagar por ganar
- Los Usurpadores se ganan **jugando y viendo de verdad**, nunca pagando.
- Ese es el valor de la app, y se dice claro en la ficha de Play.

---

## 7. Suscripción (Constelar+)

### 7.1 Licencias antes de cobrar
- [ ] **TMDB:** licencia comercial. Se pide a ventas; terceros reportan ~US$149 al mes si facturas menos de 1 millón al año. No está confirmado.
- [ ] Preguntarle a TMDB si su licencia incluye **"Dónde verla" (JustWatch)**. Si no, se oculta en el modo comercial.
- [ ] **IGDB:** pedir la partnership comercial y mantener el crédito visible.
- [ ] **Steam:** revisar los términos de su API antes de cobrar (hablan de uso personal).
- [ ] **IMDb:** su archivo es solo no comercial. Sacar la nota de IMDb y usar la de TMDB.
- [ ] Interruptor de **modo comercial** en el build.

### 7.2 Qué podría incluir (sin quitarle nada al que no paga)
- Temas de cielo y Ciclos solares exclusivos (cosméticos).
- Estadísticas avanzadas y "Tu órbita del año" completo.
- Bóvedas ilimitadas y bóvedas colaborativas.
- Widgets premium y notificaciones avanzadas.
- Importar y exportar sin límites.
- **Nunca:** Usurpadores, Seron o Solen pagados.

### 7.3 Técnico
- [ ] **Google Play Billing:** obligatorio en Play. Google se queda con el 15 % en suscripciones.
- [ ] Validar las compras en el servidor (Cloud Function) y guardar el estado en la cuenta.
- [ ] Hacer las cuentas: con ~US$3 al mes, se necesitan unos 60 suscriptores solo para cubrir TMDB.

---

## 8. Checklist de lanzamiento en Google Play
- [ ] Cuenta de desarrollador de Google Play (US$25, pago único).
- [ ] Llave de firma (upload key) y Play App Signing.
- [x] Borrar cuenta desde la app y por web (falta la variable `SUPPORT_EMAIL`).
- [x] Política de privacidad (URL pública: `docs/FIREBASE.md`, sección 9). Falta pegarla en Play Console.
- [ ] Formulario de Seguridad de datos.
- [ ] Clasificación de contenido (cuestionario IARC).
- [x] **Bóvedas públicas** escondidas en la primera versión. Para abrirlas hace falta poder reportar y bloquear, y aceptar unas reglas antes de publicar (`docs/FICHA_PLAY.md`).
- [x] **Juegos para adultos** fuera de Buscar, Explorar, parecidos, sagas y estudios.
- [ ] Ficha: los textos en español, inglés y japonés y las respuestas de los formularios están en `docs/FICHA_PLAY.md`.
  - Ícono 512 px e imagen destacada de 1024×500.
  - Capturas de teléfono (Tsuki y Sunny).
- [ ] Prueba cerrada: 12 testers por 14 días. Lo exige Play a las cuentas personales nuevas.
- [ ] Crashlytics activado (en el código ya está; falta habilitarlo en la consola: `docs/FIREBASE.md`, sección 13).
- [ ] Firebase App Check activado (falta la consola y `APP_CHECK=enforce`: sección 14).
- [ ] Probar en un teléfono de gama media.
- [x] Créditos visibles (Acerca de Constelar): TMDB (con su frase obligatoria), IGDB, JustWatch, NASA.

---

## 9. Decisiones que tomas tú
- [ ] Nombres de los rangos del Controlador.
- [ ] Contacto de la Trascendencia.
- [ ] Qué incluye Constelar+ y su precio.
- [ ] ¿Lanzar gratis primero y cobrar después? (Recomendado.)
- [ ] Orden de los personajes nuevos y sus etiquetas de categoría.
- [ ] ¿iOS sí o no?
