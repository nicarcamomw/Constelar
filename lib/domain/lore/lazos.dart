// Lazos: side stories between two Usurpadores, outside the Crónica.
// Each one opens once both Usurpadores are earned.
//
// Writing rule (docs/CANON.md): the lore never says "jugar", "juego",
// "partida" or "jugador".
import '../usurpadores/usurpador.dart';

/// What ties the two.
enum LazoKind { amor, familia, rivalidad, maestro, deuda, pacto }

/// A story between two Usurpadores.
class Lazo {
  const Lazo({
    required this.id,
    required this.a,
    required this.b,
    required this.kind,
    required this.chapter,
  });
  final String id;
  final String a;
  final String b;
  final LazoKind kind;
  final StoryChapter chapter;

  bool involves(String id) => a == id || b == id;

  /// The other one, seen from [id].
  String other(String id) => a == id ? b : a;

  bool openWith(Iterable<String> earned) {
    final e = earned.toSet();
    return e.contains(a) && e.contains(b);
  }
}

abstract final class Lazos {
  static Lazo? byId(String id) {
    for (final l in all) {
      if (l.id == id) return l;
    }
    return null;
  }

  static List<Lazo> of(String usurpador) => [
    for (final l in all)
      if (l.involves(usurpador)) l,
  ];

  static const all = <Lazo>[
    Lazo(
      id: 'el-tejado',
      a: 'kaelen',
      b: 'vespera',
      kind: LazoKind.amor,
      chapter: StoryChapter('El tejado', [
        'Llevaban eras sentándose en el mismo tejado después de cada encargo, sin hablar. Era un mundo apagado de ciudades de piedra, y el tejado era el más alto. Desde ahí se veía la luna entera.',
        'Esa noche Vespera llegó primero. Kaelen llegó tarde y con una herida en el brazo: un deudor de Malakor que no quería pagar. Se sentó a su lado sin decir nada, como siempre. Ella le miró el brazo. Sacó una venda de su cinturón, le tomó la muñeca y empezó a vendarlo, sin pedirle permiso.',
        '—Te dije que ese era mío —dijo ella.',
        '—Llegué primero.',
        '—Llegaste tarde a vendarte.',
        'Kaelen se rió. Fue la primera vez que ella lo escuchaba reírse. Se quedó con las manos quietas sobre la venda.',
        '—¿Por qué siempre vienes aquí? —preguntó él.',
        'Vespera tardó mucho en contestar. Pensó en la voz del borde, la que le habla en la oscuridad y le dice que nació para tragar la luz. Pensó en que esa voz se calla en este tejado. Pensó en no decirlo.',
        '—Porque aquí no estoy sola —dijo al final.',
        'Kaelen no dijo nada. Pero esa noche, por primera vez, no se fue cuando terminó la venda. Se quedaron hasta el amanecer, hombro con hombro, mirando la luna. Ninguno de los dos dijo la palabra. No hizo falta. Los Coros dicen que en ese tejado, desde esa noche, la oscuridad es un poco menos oscura.',
      ]),
    ),
    Lazo(
      id: 'la-espada-que-no-se-mella',
      a: 'khora',
      b: 'ren',
      kind: LazoKind.amor,
      chapter: StoryChapter('La espada que no se mella', [
        'Ren entró al taller con la espada en la mano, como siempre.',
        '—Se melló —dijo.',
        'Khora la tomó, la puso bajo la luz de la ampolleta y la miró de punta a punta. No tenía una sola marca. Nunca la había tenido. Era la única cosa que había subido de Asobi intacta, hecha del mismo calor con que nació Constelar, y no se mellaba con nada.',
        'La afiló igual. Despacio, con la piedra de siempre, mientras Ren se sentaba en el banco de chatarra a mirarla.',
        '—Esta espada no necesita afilarse —dijo Khora sin levantar la vista—. Lo sé desde la primera vez.',
        'Ren se quedó quieto. —¿Y por qué la afilas?',
        '—Porque si no la afilo, no vuelves.',
        'Pasó un rato largo. Solo se escuchaba la piedra contra el filo. Khora terminó, le devolvió la espada y se dio vuelta hacia su mesa, donde el núcleo verde de Ares-X latía entre la chatarra.',
        'Ren no se fue. Se levantó, tomó una pieza de metal del suelo, la miró, y se la acercó.',
        '—Esta te sirve para el brazo izquierdo —dijo.',
        'Khora la miró. Le servía. —¿Desde cuándo sabes de chatarra?',
        '—Desde que vengo a que me afilen una espada que no se mella.',
        'Desde esa noche, Ren no vuelve con la espada. Vuelve con piezas.',
      ]),
    ),
    Lazo(
      id: 'menos-salado',
      a: 'astraeus',
      b: 'nerida',
      kind: LazoKind.amor,
      chapter: StoryChapter('Menos salado', [
        'Astraeus le hablaba de una estrella pequeña, una que había nacido de un mundo donde dos personas se perdían en un barco y se encontraban al final. Nerida escuchaba con la cabeza fuera del agua, los codos apoyados en una roca.',
        '—¿Por qué siempre me hablas de esa? —preguntó ella.',
        '—Porque es la única que no quiero en la corona —dijo él—. Si me la pongo, se me mete adentro, como todas. Y no quiero que esa se me olvide como si fuera mía. Quiero acordarme de que es de ellos.',
        'Nerida lo miró mucho rato. Él miraba arriba, siempre arriba.',
        '—¿Sabes que el mar cambia cuando vienes? —dijo ella.',
        'Astraeus bajó la vista por primera vez esa noche.',
        '—Se pone menos salado. Desde la primera noche. Este mar es tristeza, ¿sabes? La tristeza de lo que tengo escondido en el fondo. Y cuando tú estás en la orilla, con lo que llevas en la frente, la tristeza se calma.',
        'Astraeus se tocó la corona, el pedazo blanco del centro. —Son dos pedazos de la misma cara —dijo—. Se reconocen.',
        '—No creo que sea por los pedazos —dijo Nerida.',
        'Se sumergió antes de que él pudiera contestar. Pero esa noche cantó más alto que nunca, y el arrecife creció tanto que asomó sobre el agua, y Astraeus se quedó en la orilla hasta el amanecer, sin mirar el cielo ni una sola vez.',
      ]),
    ),
    Lazo(
      id: 'lo-que-quedo-del-fuego',
      a: 'valthor',
      b: 'ignis_vrak',
      kind: LazoKind.rivalidad,
      chapter: StoryChapter('Lo que quedó del fuego', [
        'Mucho después de la batalla, cuando la espada ya era parte del pecho del coloso, Valthor volvió al lago de lava donde habían peleado. No sabía por qué. Tenía las manos vacías y la calma le seguía dando miedo.',
        'Ignis-Vrak estaba ahí, sentado sobre una roca de escoria, mirando el lago.',
        '—¿Viniste a pedirla de vuelta? —preguntó el coloso.',
        '—No. —Valthor se sentó lejos, en otra roca—. Vine a preguntarte cómo era tu mundo.',
        'Ignis-Vrak tardó en contestar. Nadie se lo había preguntado nunca.',
        '—Tenía una montaña con forma de dragón —dijo—. Ríos de hierro que bajaban de noche, brillando. Una forja abandonada en una cueva donde me quedaba horas. No era un mundo amargo. Era el mío.',
        'Valthor escuchó todo. Cada cueva, cada puente. El coloso habló durante horas, y Valthor no lo interrumpió ni una vez.',
        '—Quemé mil mundos así —dijo al final—. Ninguno era amargo. Eran de alguien.',
        '—Sí.',
        '—No te voy a pedir perdón. No sé cómo se hace.',
        'Ignis-Vrak lo miró con los ojos de lava. Dentro de su pecho, la brasa de la espada latió una vez, tranquila. —Tampoco te lo iba a dar —dijo—. Pero puedes volver a preguntar.',
        'Valthor volvió muchas veces. Dicen que ahora conoce el mundo de hierro mejor que nadie, salvo uno.',
      ]),
    ),
    Lazo(
      id: 'lo-que-tiene-adentro',
      a: 'gorgoroth',
      b: 'vulkan',
      kind: LazoKind.maestro,
      chapter: StoryChapter('Lo que tiene adentro', [
        'El primer día de Vulkan en la forja, Gorgoroth le puso un martillo en la mano y un lingote en el yunque de su pecho.',
        '—Golpea —le dijo.',
        'Vulkan golpeó. El lingote se partió en dos.',
        'Gorgoroth se quedó mirando los dos pedazos. Nunca, en eras, un aprendiz había partido un lingote en el primer golpe. Lo normal era aplastarlo. Partirlo era otra cosa.',
        '—¿Por qué lo partiste?',
        '—Quería ver qué tenía adentro —dijo Vulkan.',
        '—Hierro. Tiene hierro adentro.',
        'Vulkan recogió uno de los pedazos y lo miró de cerca, el borde brillante del corte. —No —dijo—. Tiene algo más. Del mundo de donde vino. Se siente.',
        'Gorgoroth se rió fuerte, con esa risa de metal que hacía temblar la forja. Le quitó el pedazo y lo tiró al montón de chatarra.',
        '—Las cosas no tienen que tener algo adentro para valer, muchacho. Tienen que servir. Aprende a hacerlas servir y vas a ser el mejor herrero de Constelar.',
        'Vulkan aprendió. Fue el mejor herrero de Constelar después de su maestro. Pero nunca dejó de partir las cosas para ver qué tenían adentro, y nunca le dijo a Gorgoroth que aquel primer lingote recordaba una montaña.',
        'Eras después, cuando Gorgoroth se puso entero dentro de un escudo, Vulkan entendió que su maestro siempre había sabido que tenía razón. Solo le daba miedo descubrir qué tenía él adentro.',
      ]),
    ),
    Lazo(
      id: 'el-mapa',
      a: 'kael',
      b: 'kaelen',
      kind: LazoKind.familia,
      chapter: StoryChapter('El mapa', [
        'En Asobi, cuando eran niños, Kael y Kaelen tenían un solo control para los dos. Él lo sostenía. Ella se sentaba a su lado con un cuaderno y dibujaba el mapa del mundo que estaban cruzando.',
        '—Izquierda —decía ella—. Hay un pasadizo detrás de la cascada.',
        '—No hay nada detrás de la cascada.',
        '—Hay. Las reglas del mundo lo dicen. Mira cómo cae el agua.',
        'Él iba a la izquierda. Siempre había algo detrás de la cascada.',
        'Cuando trascendieron con días de diferencia y él la buscó un año entero por Constelar, lo que más extrañaba no era su cara. Era su voz diciéndole por dónde ir.',
        'Cuando por fin la encontró, ella estaba sentada en el aire, rodeada de hilos de luz que solo ella veía, tejiendo. Lo vio llegar y sonrió como si lo hubiera estado esperando.',
        '—Estás más frío —le dijo, al abrazarlo.',
        '—Llegué muy lejos buscándote. Hasta el borde.',
        'Kael miró los hilos alrededor de su hermano. Vio, en el borde de su luz, un violeta que no le gustó. No dijo nada. Le tomó la mano y le dibujó en la palma, con un dedo de luz, un mapa pequeño.',
        '—¿Qué es? —preguntó él.',
        '—El camino de vuelta a mí. Por si alguna vez te pierdes.',
        'Kaelen nunca supo leer mapas. Pero ese lo lleva en la mano desde entonces, y cuando la voz del borde le habla, lo aprieta.',
      ]),
    ),
    Lazo(
      id: 'las-dos-mascaras',
      a: 'ragnar',
      b: 'jadkar',
      kind: LazoKind.rivalidad,
      chapter: StoryChapter('Las dos máscaras', [
        'Pelearon hasta el amanecer la primera noche. Garras de acero contra lanza de jade, en un mundo apagado lleno de humo.',
        'Ragnar lo había visto de lejos: un guerrero con máscara de oni caminando entre los escombros. Atacó sin preguntar. Siempre atacaba sin preguntar a los onis.',
        'Jadkar paró el primer zarpazo con el asta de la lanza. Y el segundo. Y el décimo. Al vigésimo, Ragnar entendió que el oni no peleaba como oni. Peleaba como alguien que había entrenado toda una vida en templos sobre las nubes.',
        '—Quítate la máscara —gruñó Ragnar.',
        '—No.',
        '—Si eres humano, demuéstralo.',
        '—Si no me crees con ella puesta, no me vas a creer sin ella.',
        'Siguieron peleando. Cuando salió el sol, los dos estaban de rodillas, sin aliento, uno frente al otro. Ninguno había ganado.',
        'Ragnar olfateó el aire. —Hueles a oni.',
        'Jadkar lo miró a través de los ojos de la máscara. —Tú también.',
        'Ragnar se quedó callado. Nadie le había dicho eso nunca. Se levantó y se fue sin pedir perdón.',
        'Pero esa noche, en su cueva, se miró las garras mucho tiempo. Tenían una costra negra que antes no tenían. Se la raspó. Debajo, las garras no eran de acero.',
      ]),
    ),
    Lazo(
      id: 'la-palabra',
      a: 'lyra',
      b: 'caelum',
      kind: LazoKind.amor,
      chapter: StoryChapter('La palabra', [
        'El primer poema de Caelum que Lyra leyó estaba escrito en el cielo, encima de su templo. Ella salió a rezar una noche y lo vio: tres líneas de estrellas que decían algo sobre una mujer que hablaba con quien no contesta.',
        'Lo leyó entero. Cuando terminó, las estrellas del poema se apagaron, y quedaron tres líneas de huecos negros en el cielo.',
        'Al día siguiente, Caelum apareció en la puerta del templo con las manos en los bolsillos.',
        '—Lo siento —dijo—. Por las estrellas. No sabía que se apagaban.',
        '—¿Era para mí?',
        'Caelum miró el suelo. —Todo lo que escribo es para alguien.',
        'Lyra no le preguntó para quién. Le dio las gracias y volvió a rezar.',
        'Desde esa noche, Caelum le escribió miles de poemas. Ella los leyó todos. Nunca le contestó con palabras, ni escritas ni dichas. Pero dejó de rezar mirando al Trono y empezó a rezar mirando al cielo, a los huecos negros que dejaban los versos.',
        'Caelum nunca supo que ella había aprendido a leer los huecos. Que, si se miraban todos juntos, desde el techo del templo, formaban una sola palabra. Que la leyó la primera noche que hubo suficientes.',
        'Ella no se la dijo. Le parecía que una palabra así no se dice. Se guarda. Como se guarda una oración que por fin tiene a quién ir.',
      ]),
    ),
    Lazo(
      id: 'las-cartas-guardadas',
      a: 'akane',
      b: 'aurelia',
      kind: LazoKind.pacto,
      chapter: StoryChapter('Las cartas guardadas', [
        'Una mañana, Akane llegó al borde del amanecer sin ninguna carta. Se desplegó de un sobre vacío frente a Aurelia.',
        '—Elyon no escribió hoy —dijo—. Lo mandaron lejos con un mensaje del Trono.',
        'Aurelia asintió. Se sentó al filo del borde, con las alas plegadas. Akane, que nunca se quedaba, se quedó.',
        '—¿Dónde las guardas? —preguntó Akane—. Las cartas. Son miles.',
        'Aurelia sonrió y señaló el horizonte. —En la luz. Cada mañana, cuando enciendo el alba, brillan un segundo. Mira.',
        'Encendió la primera luz. Y en el borde del universo, durante un instante, Akane vio flotar frases enteras, en la letra de Elyon y en la de Aurelia, todas a la vez. Las reconoció. Las tenía pegadas en su propio cuerpo.',
        '—Yo también las guardo —dijo Akane, sin pensar. Se arremangó y le mostró el brazo: debajo de la piel de papel se veían líneas de tinta. Frases de Elyon.',
        'Aurelia la miró mucho rato. —Entonces eres la única que sabe todo lo que nos dijimos.',
        '—Sí.',
        '—¿Y a ti quién te escribe?',
        'Akane no contestó. Bajó la manga, se dobló en un sobre y se fue. Pero no se llevó la pregunta: se le quedó pegada, como todo lo que lee. Y la lleva junto a la carta que todavía no entregó.',
      ]),
    ),
    Lazo(
      id: 'la-primera-leccion',
      a: 'valkan',
      b: 'ren',
      kind: LazoKind.maestro,
      chapter: StoryChapter('La primera lección', [
        'Valkan encontró a Ren en un mundo apagado, peleando solo contra tres onis con una espada vieja. Iba ganando.',
        'Valkan esperó a que terminara. Después se acercó.',
        '—Peleas bien —dijo—. Para alguien que no tiene a nadie.',
        'Ren limpió la espada. —No necesito a nadie.',
        '—Nadie necesita a nadie. Por eso vale cuando alguien se queda.',
        'Ren lo miró de arriba abajo: la armadura de Gorgoroth, la espalda recta, la espada bendecida. —¿Tú a quién tienes?',
        '—A mi dios. A mi juramento. —Valkan dudó—. Y a una clériga que me bendice la espada aunque su dios no le contesta.',
        '—Tu dios no te contesta tampoco.',
        '—No. Pero yo sigo. Esa es la lección, muchacho: todo en Constelar se puede comprar con Seron. Las armas, los aliados, las almas. Lo único que el Seron no puede comprar es la lealtad.',
        'Ren se quedó pensando. Nadie le había dicho nunca algo que pareciera tan verdad.',
        '—¿Me la enseñas? —preguntó.',
        'Valkan sonrió. Fue la única vez que Ren lo vio sonreír antes de la puerta. Mucho después, cuando su maestro no lo reconoció, Ren pensó que la lección había sido mentira. Mucho más después, cuando Valkan volvió a reconocerlo, entendió que la lección era verdad. Solo que la lealtad no protege a quien la tiene. Protege a quien la recibe.',
      ]),
    ),
    Lazo(
      id: 'la-deuda',
      a: 'malakor',
      b: 'ironclad',
      kind: LazoKind.deuda,
      chapter: StoryChapter('La deuda', [
        'Malakor visitaba a Ironclad una vez por era, en la puerta mayor. Nunca le cobraba. Solo lo miraba.',
        '—¿Cómo están? —preguntaba siempre.',
        'Ironclad sabía que no preguntaba por él. Preguntaba por las tres almas que le había puesto adentro, las que sostenían la ceniza.',
        '—Uno sueña con barcos —contestó Ironclad esa vez—. Otra canta de noche. El tercero tiene miedo.',
        'Malakor anotó algo en un libro de hueso.',
        '—¿Por qué no me cobras? —preguntó Ironclad—. Te debo un alma desde la guerra de las puertas.',
        'Malakor cerró el libro. —Porque si te cobro, te caes. Y un deudor que no se puede morir vale más que un alma en una jaula.',
        '—No es por eso.',
        'Malakor lo miró. Ironclad nunca hablaba. Esta vez sí.',
        '—Vienes a verlos —dijo Ironclad—. A los tres. Eran tuyos antes de ser míos. Los guardaste eras en tus jaulas, y les tienes cariño. No me cobras porque no quieres que vuelvan a una jaula.',
        'Malakor no dijo nada. Se fue sin despedirse.',
        'Cuando su banco se abrió, eras después, y las tres almas subieron hacia el cielo como estrellas, Malakor estaba sentado en el suelo de sus bóvedas vacías. Levantó la vista y vio tres estrellas nuevas encenderse encima del Trono. Las reconoció. Por primera vez en su vida, no intentó atraparlas.',
      ]),
    ),
    Lazo(
      id: 'el-secreto-de-la-aureola',
      a: 'midas',
      b: 'kitsune',
      kind: LazoKind.pacto,
      chapter: StoryChapter('El secreto de la aureola', [
        'Kitsune encontró a Midas contando monedas en la cubierta de su barca dorada. Se sentó frente a él sin pedir permiso.',
        '—Tengo una ciudad para ti —dijo—. De neón. Entera. Con calles que no se apagan nunca.',
        'Midas no levantó la vista. —¿A cambio de qué?',
        '—De algo que solo tú puedes ver. —Kitsune señaló la aureola de Thessar, que brillaba sobre la cabeza de Midas—. Esa aureola ve a través de las mentiras. Quiero que mires a alguien con ella y me digas qué ves.',
        '—¿A quién?',
        '—Al que se sienta en el Trono.',
        'Midas dejó las monedas. Lo pensó mucho, como piensa todo. Una ciudad de neón valía mucho. Y mirar a un dios no costaba nada.',
        'Aceptó. Esa noche voló hasta el borde del cráter y miró al Dios del Universo a través de la aureola. Volvió pálido.',
        '—¿Qué viste? —preguntó Kitsune.',
        'Midas tardó en contestar. —No miente sobre el Seron. Miente sobre otra cosa. Cuenta, y cuenta, y cuenta, para no tener que pensar en una sola cosa que no es un número.',
        '—¿Cuál?',
        'Midas se lo dijo al oído. Kitsune sonrió detrás de la máscara y le dio la ciudad.',
        'Ninguno de los dos ha dicho nunca qué era. Pero desde esa noche, Kitsune supo con exactitud cuándo tirar del hilo que llevaba eras atado a la muñeca de la diosa. Y Midas, que sabe el precio de todo, sabe que vendió algo que valía mucho más que una ciudad.',
      ]),
    ),
  ];
}
