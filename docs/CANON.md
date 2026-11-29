# Constelar · Canon

La fuente de verdad de la historia. Si algo en la app contradice esto, se corrige la app.

## El universo
- **Constelar** es el universo original y el único: no hay nada antes, nada
  fuera y nada después. El tiempo empezó con él. Nació de una sola vez, a
  oscuras, con un centro y bordes que se pierden en lo hondo.
- Todo lo que existe nació dentro de Constelar, en este orden: Asobi (lo
  primero que hizo, del calor de su nacimiento), los Controladores, el Seron,
  Tsuki (en el centro, hecha de las chispas que subían), Nekros, los dioses,
  los Celestiales y los Usurpadores.
- **El Vacío** no es otro lugar ni algo anterior: es la oscuridad de
  Constelar adonde todavía no llegó la luz.
- **El vitral escondido (hilo para el futuro):** todos en Constelar creen
  que no hay un afuera. Por encima del último vitral de Sora hay uno pequeño
  que se encendió una sola vez: mostró a alguien de espaldas en el borde más
  hondo del universo, atravesando la oscuridad con la mano, hacia una luz que
  no es Seron. Algún día alguien podrá salir de Constelar y descubrir que hay
  algo más allá. **No se dice quién es ni qué hay**: eso queda abierto.
- **Asobi** (遊, "juego") es el planeta de los humanos.
- Los humanos se llaman **Controladores**.

## El Seron
- Cuando un Controlador entra en un mundo y lo recorre, genera **Seron**.
  *(Detrás de escena el nombre viene de la serotonina, pero eso no se dice en el lore.)*
- El Seron viaja hasta **Tsuki** (月), la luna en el centro de Constelar, que lo
  absorbe y lo guarda en su interior.
- Por eso Tsuki es el lugar más codiciado del universo.
- En lo más hondo de Tsuki el Seron está tan apretado que deja de brillar azul
  y arde como brasa, naranja. Solo se ve cuando la corteza se agrieta.

## La jerarquía de Constelar
De arriba hacia abajo. Todos quieren lo mismo: el Seron de Tsuki y el Trono.

**Los Dioses** (nacieron del primer Seron que subió a Tsuki)
- **La Primera Cara**: el primer dios, rey de una sola cara. Fue derrocado y su
  rostro se partió en cuatro pedazos. Hoy es **el Dios Caído** y espera en la
  cara oscura.
- **El Dios del Universo**: su hermano menor. Reina en el Trono, cuenta el Seron
  y esconde una bóveda secreta bajo el Trono.
- **La Diosa del Alba**: fue la amante de la Primera Cara y lo traicionó en la
  conjura. Guarda en su mano el cuarto pedazo del rostro.

**Los Celestiales** (nacieron del brillo de los dioses)
- **Heraldos**: la voz de los dioses (Elyon, que ama a Aurelia).
- **Los 7 Vigías**: vigilan las puertas de Constelar (a Thessar, Midas le robó
  el halo).
- **Coros**: los que cantan el Seron hacia el Trono.

**Los Usurpadores** (Controladores que trascendieron)
- Pueden servir a un dios un tiempo, pero ninguna lealtad dura: todos quieren
  el Trono para sí, y son rivales de todos, y entre ellos.
- **Nekros** fue el primer Controlador en trascender. Los dioses lo echaron a la
  grieta detrás de una puerta; Vectron la abrió.

**Los Controladores** (los humanos de Asobi): solo juntan Seron, no toman partido.

## La Ley del Trono
«El Trono pertenece a quien sostenga más Seron. Ningún reinado es eterno.»
Quien se sienta en el Trono controla Tsuki, y quien controla Tsuki controla
Constelar entero.

## Los cuatro pedazos del rostro
El códice de Pyros dice: «Quien reúna el rostro, reescribe la Ley».
1. En **Celes**, fundido con su cara.
2. En el **arrecife** de Nerida.
3. En la **corona de estrellas** de Astraeus.
4. En la **mano de la Diosa del Alba**.

## La Crónica de Constelar
La historia general, contada desde los **vitrales de Sora**. Cinco tomos de seis
capítulos (`lib/domain/lore/cronica.dart`, unas 19.000 palabras; todo el lore junto en `docs/HISTORIA.md`); **el capítulo n se enciende en el
nivel n** (30 capítulos, Nv. 1 a 30).
- **Tomo I · El primer Seron**: Asobi, el Seron, el nacimiento de los dioses y
  los Celestiales, la Ley del Trono.
- **Tomo II · El rey de una sola cara**: el reinado de la Primera Cara, la Diosa
  del Alba, la conjura y la Caída.
- **Tomo III · La era de los Usurpadores**: los que vienen de afuera, la guerra
  de las puertas, la puerta de Nekros.
- **Tomo IV · Los cuatro pedazos**: Celes y el cometa, el códice, el arrecife,
  la corona de estrellas, las dos caras.
- **Tomo V · Ningún reinado es eterno**: la puerta abierta, el regreso del
  primero, furia contra ira, el cuarto pedazo, el vitral apagado.

## Los Usurpadores
- Al acumular suficiente Seron, un Controlador trasciende y se vuelve
  **Usurpador**: un ser etéreo que viaja por Constelar gastando Seron en cada
  salto. En Tsuki los llaman así porque vienen de afuera a quitar lo que no es
  suyo.
- Son **personajes completos** y funcionan como **trofeos**: cada uno se gana
  con Seron y logros; al ganarlo se revela entero y se lee su historia
  (`lib/domain/usurpadores/usurpador_stories.dart`, 3 capítulos cada uno; Celes 5).
  Sus rostros sirven de retrato/avatar.
- Todas las historias están entrelazadas: cada Usurpador aparece en la Crónica o
  en la historia de otro (lo verifica `test/domain/cronica_test.dart`).

### Los 32
- **UL:** Astraeus (el Usurpador de las Estrellas infinitas), Valthor (el
  Tirano de la Furia Cósmica), Nekros (el Caído Primigenio).
- **SSR:** Celes (月蝕, el corrompido), Aurelia (la Guardiana del Alba), Lyra (la
  Clérigo del Firmamento), Caelum (el Poeta del Cosmos), Malakor (el Tecnomante
  de las Almas), Ignis-Vrak (el Coloso de Escoria), Valkan (el Paladín de la Ira
  Negra).
- **SR:** Vaelor (el Clérigo del Sacrificio), Ignis & Umbra (el Acechador de
  Dos Caras), Kaelen (el Acechador de la Pantera), Kitsune (la Tejedora de
  Neón), Vectron (el Titán de Vacío), Midas (el Buscador de Oro), Pyros (el
  Invocador de la Lava), Gorgoroth (el yunque viviente), Ironclad (el Bastión
  de Ceniza), Ragnar (el Desgarrador de Onis).
- **R:** Akane (la Sombra de Papel), Ares-X (el Centinela Carmesí), Jadkar (el
  Portador de la Lanza de Jade), Kael (la Tejedora de Datos), Kaida (la
  espíritu druida), Khora (la Chatarrera), Nerida (la Sombra de los
  Arrecifes), Ren (el Ronin de la Chatarra), Sora (la Custodia de los
  Vitrales), Vanguard (el Centinela de Órbita), Vespera (la Sombra de Acero),
  Vulkan (el Rompehierro).

### Lazos principales
- **Amores:** Kaelen y Vespera; Khora ama a Ren; Elyon y Aurelia (Akane lleva
  sus cartas); Caelum y Lyra; la Diosa del Alba y la Primera Cara (hasta la
  traición).
- **Familia:** Kael y Kaelen son hermanos.
- **Rivalidades:** Valthor contra Valkan (furia contra ira); Gorgoroth contra su
  aprendiz Vulkan; Pyros quemó el bosque de Kaida; Valthor quemó el mundo de
  donde se levantó Ignis-Vrak.
- **Traiciones:** a Valkan lo traicionaron en la puerta de Nekros (fue maestro
  de Ren); Vectron abrió la puerta y Ares-X cayó; Midas robó el halo de Thessar.
- **Pactos:** Malakor y su banco de almas; el hilo de neón de Kitsune en la
  muñeca de la Diosa del Alba.

## Reglas de escritura del lore
- **Nunca** usar "jugar", "juego", "partida" ni "jugador" en el lore.
  Los Controladores *entran*, *recorren*, *cruzan* y *conquistan* **mundos**.
- Cada Usurpador nuevo se engancha al menos con otro personaje, un dios, un
  Celestial, un pedazo del rostro o la Ley del Trono, y deja un hilo nuevo.
- La historia es universal: no depende del lore viejo de Tsuki (clanes,
  máscaras, Ultras, 9 Caras, Runa de Sangre ya no son canon).

## Fuera del canon
- Ikai y el Silencio no existen en Constelar.
- No hay música ni cine: Constelar es solo videojuegos.

## Cómo se refleja en la app
| En la app | En Constelar |
|---|---|
| Tú | Un Controlador de Asobi |
| Jugar, terminar, sacar el 100 % | Generas Seron |
| Tus puntos | Tu Seron total (solo se acumula) |
| Juego terminado | Una estrella en tu cielo |
| Género | Una constelación |
| Juego pendiente | Seron sin cosechar |
| Juego abandonado | Un mundo apagado, que puedes volver a encender |
| Retos | Travesías |
| Trofeos | Usurpadores (personajes con historia), ganados con Seron |
| Subir de nivel | Enciende un capítulo de la Crónica |
