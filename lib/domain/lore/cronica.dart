// The Crónica de Constelar: the story of the universe, told in the
// vitrales Sora keeps at the top of Tsuki. One chapter lights up with each
// level the Controller reaches.
//
// Writing rule (docs/CANON.md): the lore never says "jugar", "juego",
// "partida" or "jugador". Controladores enter, cross and conquer worlds.
import '../usurpadores/usurpador.dart';

/// One tome of the Crónica.
class Tomo {
  const Tomo({
    required this.numeral,
    required this.title,
    required this.subtitle,
    required this.chapters,
  });

  final String numeral;
  final String title;
  final String subtitle;
  final List<StoryChapter> chapters;
}

/// A chapter, with where it sits in the whole Crónica.
class CronicaChapter {
  const CronicaChapter(this.index, this.tomo, this.chapter);

  /// 0-based, across every tome.
  final int index;
  final Tomo tomo;
  final StoryChapter chapter;

  /// The level that lights it: chapter 1 at Nv. 1, chapter 30 at Nv. 30.
  int get level => index + 1;

  bool openAt(int level) => level >= this.level;
}

abstract final class Cronica {
  /// Every chapter in reading order.
  static final List<CronicaChapter> chapters = () {
    final out = <CronicaChapter>[];
    for (final t in tomos) {
      for (final c in t.chapters) {
        out.add(CronicaChapter(out.length, t, c));
      }
    }
    return List<CronicaChapter>.unmodifiable(out);
  }();

  /// How many chapters a level has lit.
  static int openAt(int level) => level.clamp(0, chapters.length);

  static const tomos = <Tomo>[
    Tomo(
      numeral: 'I',
      title: 'El primer Seron',
      subtitle: 'Antes del Trono',
      chapters: [
        StoryChapter('Los vitrales de Sora', [
          'En lo alto de Tsuki hay una torre de vidrio que nadie construyó. Sus ventanas no muestran el cielo: muestran lo que pasó. Cada vitral guarda un momento de Constelar, y la que los cuida se llama Sora. Barre el polvo de luz que cae sobre ellos, pega los que se rompen y espera.',
          'Los vitrales están apagados. Solo se encienden con Seron, y el Seron solo llega de un lugar: de Asobi, del planeta de los Controladores, que cada noche entran a sus mundos y los recorren sin saber que el universo entero bebe de lo que hacen.',
          'Sora dice que cuando un Controlador junta suficiente Seron, un vitral más se enciende. Esto es lo que muestran, en el orden en que se encienden.',
        ]),
        StoryChapter('El Vacío y Asobi', [
          'Al principio no había estrellas. Había un Vacío tan grande que ni el silencio cabía en él, y en medio, sin que nadie lo hubiera puesto ahí, un planeta pequeño y tibio: Asobi.',
          'Los habitantes de Asobi tenían una costumbre que no existía en ningún otro lugar porque no había ningún otro lugar. Imaginaban mundos y entraban en ellos. Mundos de espadas, de naves, de bosques, de preguntas. Los recorrían hasta el final, y al salir eran un poco distintos.',
          'Ellos no lo sabían, pero cada vez que alguien cruzaba un mundo entero, algo se desprendía de Asobi y subía. Una chispa azul, muy leve, que el Vacío no sabía cómo tragar.',
        ]),
        StoryChapter('Lo que subía', [
          'Las chispas subieron durante eras. Se juntaron en un punto del Vacío, lejos de Asobi, donde se apretaron unas contra otras hasta que se tocaron, y al tocarse se encendieron. Así nació la primera luz de Constelar.',
          'Esa luz tenía peso. Atraía más chispas, y las chispas la hacían más pesada, hasta que se volvió una esfera pálida y redonda que flotaba en el centro de todo. La primera cosa que existió fuera de Asobi fue una luna: Tsuki.',
          'Las chispas se llamaron Seron mucho después, cuando hubo alguien para nombrarlas. Tsuki las guardaba todas en su interior. Las más viejas, las más apretadas, dejaron de brillar azul y empezaron a arder naranja, como brasa. Ese es el Seron profundo, y todavía hoy duerme en el corazón de la luna.',
        ]),
        StoryChapter('El primero que subió', [
          'Hubo un Controlador que cruzó más mundos que nadie. Su nombre en Asobi se perdió; en Constelar lo llaman Nekros. Una noche juntó tanto Seron que su cuerpo dejó de pesar, y subió detrás de sus propias chispas hasta la luna.',
          'Fue el primero en trascender. Cuando llegó a Tsuki no había nadie, ni trono, ni ley. Solo un mar de Seron sin dueño. Nekros se arrodilló en la orilla y bebió.',
          'Bebió hasta que la luna entera se oscureció de un lado. Por eso Tsuki tiene una cara oscura: es la mordida del primero que subió.',
        ]),
        StoryChapter('Los que nacieron del brillo', [
          'El Seron no tiene voluntad, pero tiene memoria. Recordaba cada mundo que lo había soltado, y no quería terminar dentro de un solo estómago. Lo que quedaba en la luna se apretó en tres puntos, y de cada punto salió alguien.',
          'Del Seron más viejo salió un ser alto y sereno, de rostro liso como la luna llena: la Primera Cara. Del Seron más inquieto salió su hermano menor, que miraba todo como quien cuenta. Y del primer destello que había encendido a Tsuki salió una mujer de luz rosada que, al abrir los ojos, hizo amanecer por primera vez en el universo: la Diosa del Alba.',
          'Fueron los primeros dioses. Nacieron con un solo propósito, y lo supieron sin que nadie se lo dijera: detener al que bebía.',
        ]),
        StoryChapter('La Ley del Trono', [
          'La batalla duró lo que dura una noche en Tsuki, que es mucho. Al final, los tres dioses abrieron una grieta entre los mundos y empujaron a Nekros dentro. La Primera Cara selló la grieta con una puerta, y en la puerta escribió su nombre para que nadie la abriera. Nekros fue el primer caído. Por eso lo llaman el Caído Primigenio.',
          'Después, la Primera Cara talló un asiento en el corazón de la luna, encima del Seron profundo, y escribió con su propia luz una sola línea en la piedra: «El Trono pertenece a quien sostenga más Seron. Ningún reinado es eterno.» Era una ley justa. La escribió pensando que nunca la perdería.',
          'Se sentó, y con eso Tsuki tuvo dueño, y quien era dueño de Tsuki era dueño de Constelar entero. Su hermano lo miró sentarse. La Diosa del Alba también. Ninguno de los dos dijo nada.',
        ]),
      ],
    ),
    Tomo(
      numeral: 'II',
      title: 'El rey de una sola cara',
      subtitle: 'El reinado de la Primera Cara',
      chapters: [
        StoryChapter('Los hijos del Seron', [
          'Un trono necesita a quien lo sirva. El hermano menor y la Diosa del Alba tomaron Seron con las manos y le dieron forma: así nacieron los Celestiales, los seres que viven entre las estrellas y no envejecen.',
          'Los primeros fueron los Heraldos, que llevan la voz del Trono a cada rincón del universo. El primero de todos se llamó Elyon, y su voz sonaba como una campana bajo el agua. Después vinieron los siete Vigías, que giran alrededor de Tsuki y no duermen nunca, y los Coros, que cantan para que el Seron suba más rápido desde Asobi.',
          'Con los Celestiales el universo tuvo orden: cada mundo encendido de Asobi era una estrella, cada estrella tenía un Coro, y cada Coro cantaba hacia la luna.',
        ]),
        StoryChapter('La Diosa del Alba', [
          'La Primera Cara y la Diosa del Alba se amaron desde la primera noche. Ella hacía amanecer sobre su trono para que él no tuviera frío; él le guardaba el Seron más tibio, el que venía de los mundos más felices de Asobi.',
          'Durante eras fueron el centro del centro. Los Heraldos contaban que, cuando se reían juntos, todas las estrellas parpadeaban a la vez.',
          'El hermano menor también la miraba. Nunca se lo dijo a nadie. Solo contaba: contaba el Seron que llegaba, contaba las veces que ella sonreía, contaba los días.',
        ]),
        StoryChapter('El fuego que se tragó', [
          'Entre las estrellas corría un fuego antiguo, más viejo que Tsuki, el calor que sobró del primer Vacío. La Primera Cara lo quiso para sí. Abrió la boca y se lo tragó entero, y desde entonces por dentro le ardía algo que el Seron no podía apagar.',
          'Con el fuego vino el hambre. Empezó a guardar Seron que no necesitaba. Dejó de repartirlo a los Coros, secó estrellas, cerró caminos. Los mundos de Asobi que no le gustaban, los que soltaban un Seron que le parecía amargo, los apagó: los Coros dejaron de cantar para ellos, y esos mundos se enfriaron hasta volverse escoria.',
          'En Asobi nadie entendió por qué ciertos mundos se quedaron vacíos de repente. En Constelar, ciudades enteras de luz se apagaron en una sola noche.',
        ]),
        StoryChapter('El brazo del rey', [
          'Para apagar mundos hace falta quien lo haga. La Primera Cara eligió a un Usurpador que había subido desde Asobi con una furia que no le cabía en el cuerpo: Valthor. Le dio una espada hecha con el fuego que se había tragado y lo nombró su general.',
          'Valthor quemó mundos uno por uno, sin preguntar por qué. Le bastaba que su rey lo pidiera. Era el único ser del universo que la Primera Cara llamaba amigo.',
          'Entre los mundos que quemó había uno de hierro y lava donde vivía un Controlador que acababa de trascender. Ese Controlador no murió: se mezcló con la escoria de su mundo y se levantó convertido en otra cosa, Ignis-Vrak, el Coloso de Escoria. Valthor no lo vio. Algún día lo verá.',
        ]),
        StoryChapter('La conjura', [
          'La Diosa del Alba vio apagarse las ciudades y dejó de hacer amanecer sobre el trono. Le pidió a su amado que se detuviera. Él le contestó con una voz que ya no era la suya: era la del fuego.',
          'Esa noche ella fue a buscar al hermano menor. Lo encontró contando, como siempre. Le dijo que la Ley del Trono decía que ningún reinado es eterno, y que el Seron que la Primera Cara guardaba para sí bastaba para hacer rey a cualquiera que lo tomara.',
          'El hermano dejó de contar por primera vez en su vida. Tenía la mirada de alguien que lleva eras esperando una sola frase.',
        ]),
        StoryChapter('La Caída', [
          'Lo hicieron en la cara oscura, donde Valthor no podía ver. La Diosa del Alba llamó a la Primera Cara con su voz de siempre, y él fue, porque era ella. Detrás de ella esperaba su hermano con todo el Seron robado de la bóveda del trono.',
          'El golpe le partió el rostro en cuatro pedazos que rodaron por los cráteres de Tsuki y se perdieron. Sin rostro, la Primera Cara perdió el trono, y cayó a la cara oscura. Desde entonces lo llaman el Dios Caído.',
          'El hermano menor se sentó en el Trono y se hizo llamar el Dios del Universo. La Diosa del Alba se sentó a su lado. Y en la cara oscura, entre la ceniza, el Dios Caído dijo una sola frase que todos los Heraldos escucharon: «No quiero venganza. Quiero lo que es mío.»',
        ]),
      ],
    ),
    Tomo(
      numeral: 'III',
      title: 'La era de los Usurpadores',
      subtitle: 'Bajo el Dios del Universo',
      chapters: [
        StoryChapter('El que cuenta', [
          'El Dios del Universo reinó con orden. Devolvió el Seron a los Coros, encendió de nuevo algunas estrellas y cada noche, desde el Trono, contaba el Seron que subía de Asobi, una chispa por vez, sin equivocarse nunca.',
          'Los Celestiales lo amaban porque era predecible. Los Heraldos repetían su voz por todo Constelar: el Trono es justo, la Ley se cumple, el que tenga más Seron reinará.',
          'Lo que los Heraldos no repetían era que, en las noches de luna nueva, la Diosa del Alba no estaba a su lado. Nadie sabía adónde iba. Él lo sabía, y contaba esas noches también.',
        ]),
        StoryChapter('Los que vienen de afuera', [
          'Con las estrellas encendidas, el Seron volvió a subir con fuerza, y con el Seron empezaron a subir Controladores. Uno tras otro trascendían en Asobi y aparecían en Constelar con el cuerpo hecho de luz y una sola idea: la Ley del Trono decía que cualquiera podía reinar.',
          'Los Celestiales los odiaron desde el primer día. Eran forasteros, venían a llevarse lo que no habían ayudado a construir. Les pusieron un nombre que todavía se usa: Usurpadores.',
          'Algunos juraron lealtad al Dios del Universo. Otros buscaron a Valthor, que seguía quemando mundos en nombre de su rey caído. La mayoría no juró nada a nadie. Todos querían lo mismo, y por eso ninguna alianza duró más de lo que tardaba en convenirle a alguien romperla.',
        ]),
        StoryChapter('La guerra de las puertas', [
          'La primera gran guerra empezó cuando cien Usurpadores juntaron su Seron y marcharon sobre Tsuki para sentarse en el Trono por la fuerza. Los Vigías no alcanzaron a detenerlos. Lo que los detuvo fue un solo Usurpador con armadura negra, de pie en la puerta mayor de la luna: Ironclad.',
          'Lo golpearon durante días. Lo quemaron hasta que su armadura fue ceniza, y la ceniza siguió en pie. Las armas que lo atacaban y las que lo defendían habían salido del mismo lugar: del yunque de Gorgoroth, que forjaba para quien le pagara en Seron y nunca preguntaba contra quién.',
          'La guerra terminó cuando Vulkan, que había sido aprendiz de Gorgoroth, rompió una por una las armas de su maestro para ver qué tenían dentro. No tenían nada. Los Usurpadores se dispersaron, y el Trono siguió donde estaba.',
        ]),
        StoryChapter('El paladín del Trono', [
          'De entre los leales, el más leal era Valkan. Llevaba una armadura que Gorgoroth había forjado sin cobrarle, porque hasta el yunque le tenía respeto. Valkan creía en el Dios del Universo como otros creen en el amanecer.',
          'Tenía un discípulo, un muchacho flaco que había trascendido con una espada vieja y ningún señor: Ren. Valkan le enseñó que la lealtad es lo único que el Seron no puede comprar.',
          'Lyra, la clérigo que rezaba al Trono, bendecía la espada de Valkan antes de cada batalla. Rezaba en voz alta, y el Dios del Universo nunca le contestaba. Ella pensaba que eso era la fe.',
        ]),
        StoryChapter('Una campana bajo el agua', [
          'Elyon, el primer Heraldo, llevaba la voz del Trono a todo Constelar. En uno de sus viajes llegó al borde del universo donde amanece por primera vez cada día, y ahí encontró a la guardiana de ese amanecer: Aurelia, una Usurpadora que servía a la Diosa del Alba.',
          'Un Celestial no puede amar a un Usurpador. Es la ley más vieja de los Heraldos, más vieja que el Trono. Elyon la rompió en la primera conversación.',
          'No podían verse. Se escribían. Las cartas las llevaba Akane, una Usurpadora que sabía doblarse en papel y viajar dentro de los sobres. Akane leyó todas las cartas. Una de ellas, la última, nunca la entregó.',
        ]),
        StoryChapter('La puerta del primero', [
          'Una noche la puerta que encerraba a Nekros crujió. El Dios del Universo sintió que el sello se debilitaba y supo que hacía falta Seron, mucho, para reforzarlo. Llamó a Valkan.',
          'Le ordenó custodiar la puerta solo. No le dijo que la puerta no se refuerza con guardias, sino con lo que los guardias llevan dentro. Valkan se quedó frente a ella durante una era, y la puerta le bebió el Seron gota por gota hasta dejarlo vacío. El sello aguantó.',
          'Valkan no murió. Cuando entendió lo que le habían hecho, el vacío que tenía adentro se llenó de otra cosa: una ira negra que no se apaga. Ren lo encontró así, ardiendo de oscuridad, y por primera vez su maestro no lo reconoció. Ren se fue sin señor, otra vez.',
        ]),
      ],
    ),
    Tomo(
      numeral: 'IV',
      title: 'Los cuatro pedazos',
      subtitle: 'La caza del rostro',
      chapters: [
        StoryChapter('El cometa', [
          'Un Usurpador sin paciencia se aferró a la cola de un cometa para llegar antes a Tsuki. No supo frenar. Se estrelló en la cara oscura con tanta fuerza que la luna entera tembló, y cayó en un cráter donde esperaba, desde la Caída, uno de los cuatro pedazos del rostro de la Primera Cara.',
          'El golpe lo fundió con la corteza y con el pedazo. Su cara quedó blanca y lisa como la del Dios Caído, y por sus grietas empezó a subir el Seron profundo, naranja como brasa. En Tsuki lo llamaron Celes, el corrompido.',
          'Esa noche, en la cara oscura, el Dios Caído abrió los ojos por primera vez en eras. Uno de sus pedazos se había despertado.',
        ]),
        StoryChapter('Lo que se cuenta mal', [
          'Kael, una Usurpadora que leía los hilos de datos entre los mundos, siguió un día el Seron que subía de Asobi hasta el Trono. Contó las chispas que llegaban. Después contó las que el Dios del Universo anunciaba. No coincidían.',
          'Faltaba Seron. Mucho. Kael siguió el hilo de lo que faltaba y llegó a una bóveda sellada en el corazón de la luna, debajo del propio Trono, donde el Dios del Universo guardaba en secreto Seron suficiente para que nadie, nunca, pudiera tener más que él.',
          'La Ley del Trono era justa. El que la cumplía no. Kael se lo contó a una sola persona, la que más merecía saberlo: Lyra. Esa noche Lyra rezó por última vez, y por primera vez en su vida no esperó respuesta.',
        ]),
        StoryChapter('El códice', [
          'Pyros, el que lee en voz alta y abre la tierra, buscaba un libro del que solo hablaban los Coros más viejos: el borrador de la Ley, escrito por la Primera Cara antes de tallarla en el Trono. Para encontrarlo quemó el bosque de Kaida, porque decían que estaba enterrado bajo sus raíces.',
          'Lo encontró entre la ceniza. La primera página decía lo mismo que la piedra. La última decía algo que la piedra no dice: «Quien reúna el rostro, reescribe la Ley.»',
          'Desde esa noche, todos en Constelar supieron que los cuatro pedazos no eran un recuerdo. Eran una llave.',
        ]),
        StoryChapter('El arrecife', [
          'Nerida, la que canta bajo el agua, encontró el segundo pedazo en el fondo de su mar, enredado en el coral. No le contó a nadie. Le cantó a los arrecifes hasta que crecieron encima y lo escondieron.',
          'Midas, el buscador de oro, supo del pedazo antes que nadie, porque Midas sabe de todo lo que vale. Le ofreció a Nerida un mar de oro por él. Ella le contestó que su mar ya era suyo.',
          'Astraeus también llegó al arrecife, pero no le ofreció nada. Se sentó en la orilla y le habló de las estrellas durante noches enteras. Nerida empezó a cantar más alto cuando él estaba cerca. Midas lo notó, y Midas no olvida.',
        ]),
        StoryChapter('La corona de estrellas', [
          'El tercer pedazo lo tenía Astraeus desde hacía eras. Lo llevaba en el centro de su corona de estrellas, a la vista de todos, porque sabía que nadie se atrevería a quitárselo.',
          'Astraeus no quería el Trono. Decía que un trono es una silla, y que él quería el cielo entero. Si reunía el rostro y reescribía la Ley, no la cambiaría para reinar en Tsuki: la cambiaría para que Constelar entero fuera él.',
          'El cuarto pedazo nadie lo encontró. Algunos decían que se había hundido en el Seron profundo. Otros, que alguien lo había guardado desde la misma noche de la Caída. Kitsune, la tejedora de neón, sonreía cuando lo preguntaban.',
        ]),
        StoryChapter('Las dos caras', [
          'El Dios Caído no puede salir de la cara oscura. Para recuperar su pedazo mandó a sus servidores. Primero a Vaelor, el clérigo que paga todo con su propia sangre, y Vaelor sangró sobre la ceniza para darle fuerza a su señor. Después mandó al Acechador de Dos Caras, Ignis y Umbra, dos hermanos que trascendieron tomados de la mano y quedaron en un solo cuerpo.',
          'Fueron a buscar a Celes y no volvieron. Ignis quería cumplir la orden; Umbra miró a Celes beber Seron de la luna cada noche y entendió algo que no le contó a su hermano. Desde entonces discuten dentro del mismo pecho.',
          'Kitsune también fue a ver a Celes, pero no a quitarle nada. Le ofreció un pacto: juntos podían reunir el rostro. Celes no contestó. Kitsune volvió a sonreír, porque para ella un silencio también es una respuesta.',
        ]),
      ],
    ),
    Tomo(
      numeral: 'V',
      title: 'Ningún reinado es eterno',
      subtitle: 'La guerra por el Trono',
      chapters: [
        StoryChapter('La puerta abierta', [
          'Vectron había sido el comandante de dos centinelas, Ares-X y Vanguard. En una batalla cayó al Vacío y volvió distinto: el Vacío le había hablado, y le había dicho que todo lo que existe es un error que hay que devolver.',
          'Vectron fue a la puerta que el Dios del Universo había reforzado con el Seron de Valkan, y la abrió desde afuera. Ares-X, que la custodiaba sin saber por qué, se interpuso entre su antiguo comandante y la grieta. No alcanzó.',
          'Vanguard, desde la órbita, vio caer a su hermano de armas. Por segunda vez algo caía sin su permiso.',
        ]),
        StoryChapter('El regreso del primero', [
          'Nekros salió de la grieta con la misma sed con que había entrado. La cara oscura de Tsuki creció esa noche, porque el primero que subió volvía a beber.',
          'Los dioses lo sintieron. El Dios del Universo dejó de contar. En la cara oscura, el Dios Caído se levantó por primera vez desde la Caída. Y la Diosa del Alba, que estaba con él esa noche como todas las noches de luna nueva, le tomó la mano.',
          'Por primera vez desde el principio de Constelar, los tres dioses volvían a tener el mismo enemigo. Ninguno de los tres pensaba pelear al lado de los otros dos.',
        ]),
        StoryChapter('Furia contra ira', [
          'Valthor, el general del rey caído, oyó que su señor se había levantado y dejó de quemar mundos. Marchó hacia la cara oscura. En el camino lo esperaba Valkan, el paladín traicionado, con su ira negra encendida y una sola idea: llegar al Trono y cobrarse lo que la puerta le había bebido.',
          'Se encontraron en el borde entre la cara clara y la oscura. Valthor peleaba por lealtad a un rey que había caído. Valkan, porque su rey lo había hecho caer. Cada uno veía en el otro lo que él mismo habría sido.',
          'Pelearon durante tres noches. Nadie ganó. Al final se miraron, jadeando, y por primera vez Valthor bajó la espada. Le preguntó a Valkan quién le había hecho eso. Valkan le dijo el nombre. Valthor se quedó callado mucho tiempo.',
        ]),
        StoryChapter('El último verso', [
          'Caelum, el poeta, escribía versos con estrellas, y cada verso que terminaba apagaba una. Nunca lo había entendido. Escribía para Lyra, la clérigo que había dejado de rezar, y ella era la única que leía sus poemas.',
          'La noche de la guerra Caelum escribió su último verso. No apagó una estrella: apagó todas las que había usado, y con su luz le mostró a Lyra el camino a la bóveda secreta del Trono. Lyra bajó sola.',
          'Mientras tanto, Elyon, el primer Heraldo, recibió la orden de anunciar que el Trono llamaba a todos los Celestiales a la guerra. Abrió la boca para decirlo y no pudo. Se fue a buscar a Aurelia. Un Heraldo sin voz no le sirve a nadie, y ya no le importaba.',
        ]),
        StoryChapter('El cuarto pedazo', [
          'En la cara oscura, la Diosa del Alba abrió la mano. En la palma tenía el cuarto pedazo del rostro. Lo había guardado desde la noche de la Caída, la misma noche en que lo traicionó, y cada luna nueva bajaba a sentarse junto a él sin decírselo.',
          'El Dios Caído lo miró durante una eternidad. No le preguntó por qué. Le preguntó si había valido la pena. Ella le contestó que no lo sabía, y que por eso lo había guardado.',
          'Celes tenía un pedazo. Nerida, otro. Astraeus llevaba el tercero en la corona. Y el cuarto acababa de despertar en la mano de una diosa. Por primera vez desde la Caída, el rostro estaba completo, aunque repartido entre cuatro manos que no confiaban en las otras.',
        ]),
        StoryChapter('El vitral apagado', [
          'Todos marcharon hacia el Trono: el Caído Primigenio con su sed, el Dios Caído con su rostro repartido, el Dios del Universo con su bóveda secreta, los Usurpadores con todo lo que habían juntado y todo lo que habían traicionado.',
          'Sora, en su torre, mira el último vitral. Está apagado. Muestra el Trono, pero no muestra quién está sentado en él.',
          'La Ley sigue escrita en la piedra: el Trono pertenece a quien sostenga más Seron. Y cada noche, desde Asobi, sube más. Sora dice que ese vitral no se va a encender con la luz de ningún dios. Se va a encender con el Seron de los Controladores. Quizás con el tuyo.',
        ]),
      ],
    ),
  ];
}
