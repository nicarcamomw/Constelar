// The duels: two Usurpadores face to face, why, and how it ended.
// Written by tool/lore/build.py from tool/lore/duelos.py.
//
// Writing rule (docs/CANON.md): nobody dies in a duel, only loses.
import '../usurpadores/usurpador.dart';

abstract final class Duelos {
  static Duelo? byId(String id) {
    for (final d in all) {
      if (d.id == id) return d;
    }
    return null;
  }

  static List<Duelo> of(String usurpador) => [
    for (final d in all)
      if (d.involves(usurpador)) d,
  ];

  static const all = <Duelo>[
    Duelo(
      id: 'furia-contra-ira',
      a: 'valthor',
      b: 'valkan',
      winner: null,
      why:
          'Uno pelea por un rey que cayó. El otro, porque su rey lo hizo caer.',
      chapter: StoryChapter('Furia contra ira', [
        'Fueron tres noches en el borde de la luna, entre la luz y la sombra. La primera pelearon con espadas. La segunda las espadas se rompieron a la vez, y siguieron con las manos. La tercera ya no podían golpear: se sostenían el uno al otro para no caerse, y desde lejos parecía un abrazo.',
        'Cada uno encontró en el otro lo que habría sido con otro dios. Por eso ninguno pudo ganar. Para vencer a Valkan, Valthor habría tenido que creer que la lealtad no servía de nada. Para vencer a Valthor, Valkan habría tenido que volver a creer en ella.',
        'Al tercer amanecer se soltaron y se dijeron el nombre de quien los había traicionado. Era el mismo.',
      ], after: 27),
    ),
    Duelo(
      id: 'el-mismo-fuego',
      a: 'valthor',
      b: 'ignis_vrak',
      winner: 'ignis_vrak',
      why: 'La espada que quemó un mundo y el mundo que se levantó de la quemadura.',
      chapter: StoryChapter('El mismo fuego', [
        'Cada vez que Valthor golpeaba, la espada se hundía un poco en el cuerpo del coloso, y le costaba más sacarla. Tardó en entender que no era él quien tiraba. El fuego quería volver.',
        'Ignis-Vrak dejó de defenderse. Abrió los brazos y recibió la hoja en el centro del pecho, donde llevaba eras esperándola. La brasa y la espada se reconocieron y se hicieron una sola cosa. En la mano de Valthor quedó una empuñadura vacía.',
        'El Tirano cayó de rodillas al borde de un lago de lava. Nunca lo habían vencido, y no estaba furioso. El coloso tenía todo el fuego y todo el derecho a usarlo. Lo miró un largo rato y le dijo que se fuera con su rey. Fue la única vez que Valthor perdió. Años después volvió a ese lago con las manos vacías, y el coloso le hizo sitio en la roca.',
      ], after: 33),
    ),
    Duelo(
      id: 'el-nombre-propio',
      a: 'valkan',
      b: 'nekros',
      winner: 'valkan',
      why: 'Nekros lleva adentro la luz que la puerta le bebió a Valkan, gota a gota.',
      chapter: StoryChapter('El nombre propio', [
        'La ira de Valkan es negra, y la sed de Nekros también. Eran dos recipientes vacíos golpeándose en la oscuridad, y Nekros llevaba mucho más tiempo vacío. Cada golpe que recibía se lo bebía. Al cabo de una hora, Valkan estaba de rodillas.',
        'Entonces alguien gritó su nombre desde el borde del cráter. No su título ni su rango. Su nombre. Y Nekros, que hace mucho que no tiene uno, se detuvo un momento a escuchar.',
        'Bastó con eso. Valkan le metió la mano en el pecho, encontró una luz que conocía y la sacó. Nekros quedó más pequeño. No huyó. Se alejó caminando, mirando hacia atrás, hacia el lugar de donde había venido el grito.',
      ], after: 51),
    ),
    Duelo(
      id: 'tres-crateres',
      a: 'thanatos',
      b: 'nekros',
      winner: 'thanatos',
      why: 'El que nunca vio un final contra el que nunca se perdió uno.',
      chapter: StoryChapter('Tres cráteres', [
        'Duró menos que una respiración, y ninguno de los dos levantó la mano.',
        'Nekros se bebía la luna. Tres dioses no habían podido detenerlo. Thanatos subió por el borde con sus pasos de metal, se paró donde pudiera verlo bien y lo miró de la única manera que sabe mirar, como quien espera a ver cómo termina.',
        'Nekros retrocedió. Un cráter, después otro, después otro más. Dicen que Thanatos lo venció sin pelear. Él lo cuenta distinto. Dice que Nekros llevaba toda la vida corriendo, y que ese día alguien se quedó quieto delante de él.',
      ], after: 36),
    ),
    Duelo(
      id: 'hasta-que-salio-el-sol',
      a: 'ragnar',
      b: 'jadkar',
      winner: null,
      why: 'Un cazador de onis y un hombre con máscara de oni que no quiso quitársela.',
      chapter: StoryChapter('Hasta que salió el sol', [
        'Garras de acero contra lanza de jade, en un mundo apagado lleno de humo. Ragnar atacó sin preguntar. Jadkar detuvo el primer zarpazo con el asta de la lanza, y el segundo, y todos los que vinieron después.',
        '«Quítate la máscara», le decía Ragnar. Jadkar le contestó siempre lo mismo: que si no le creía con ella puesta, tampoco le creería sin ella. Era la clase de respuesta por la que uno puede pelear una noche entera.',
        'Al amanecer estaban los dos de rodillas, sin aire. Volvieron a encontrarse nueve veces, y las nueve terminaron igual. A la décima marcharon juntos, cada uno convencido de que lo hacía para vigilar al otro.',
      ], after: null),
    ),
    Duelo(
      id: 'el-que-llega-antes',
      a: 'tatsu',
      b: 'ragnar',
      winner: 'tatsu',
      why: 'Ella deshace a los onis antes de que nazcan. Él los caza después.',
      chapter: StoryChapter('El que llega antes', [
        'Apostaron una noche, porque los dos estaban seguros de tener razón. Ganaba el que terminara con más onis en un mundo recién quemado.',
        'Ragnar era más fuerte y conocía el terreno. Encontró once, y a los once los desgarró. Cuando salió el sol, volvió al lugar donde habían empezado, con las garras humeando, y buscó a Tatsu para que le diera la cuenta. Estaba sentada en una roca, descalza, con las plantas de los pies negras de ceniza.',
        '«¿Cuántos?», le preguntó él.',
        '«Ninguno», dijo ella. «No nació ninguno en todo mi lado.»',
        'Ragnar olió el aire. En la mitad de ella no había humo. Tardó mucho en decirlo, y lo dijo mirando hacia otra parte: «Ganaste.»',
      ], after: null),
    ),
    Duelo(
      id: 'romper-lo-que-hizo',
      a: 'vulkan',
      b: 'gorgoroth',
      winner: 'vulkan',
      why: 'El mejor herrero de Constelar contra el único que se atrevió a abrir sus obras.',
      chapter: StoryChapter('Romper lo que hizo tu maestro', [
        'No se tocaron. Gorgoroth estaba en una colina y Vulkan abajo, en medio de dos ejércitos, con un martillo. Fue un duelo de obras: todo lo que uno había hecho en su vida contra la pregunta del otro.',
        'Vulkan rompió espadas, hachas, corazas. Las abría con calma y mostraba lo que tenían adentro. No tenían nada. Con cada una, el viejo yunque se encogía un poco, como si el golpe le llegara a él.',
        'Ganó el aprendiz, y con eso terminó una guerra. Pero dejó dos cosas sin abrir en toda su vida, y una de ellas la hizo su maestro. Dice que esa no hace falta romperla. Ya sabe lo que tiene adentro.',
      ], after: 15),
    ),
    Duelo(
      id: 'la-unica-orden',
      a: 'vectron',
      b: 'ares_x',
      winner: 'vectron',
      why: 'El comandante que abre la puerta contra el soldado que la cuida.',
      chapter: StoryChapter('La única orden que cumplió', [
        'Vectron le había enseñado cada movimiento, así que sabía dónde iba a estar la espada verde antes de que se moviera. Ares-X también lo sabía. Peleó igual, y peleó bien, durante mucho más tiempo del que su maestro esperaba.',
        '«Apártate», le dijo Vectron.',
        'Ares-X recordó una noche de guardia, hacía eras, en que ese mismo hombre le había dicho que si alguien venía hacia él y no se detenía, daba igual quién fuera. Se puso delante de la puerta.',
        'La espada violeta le atravesó el núcleo. Ganó Vectron. Es la victoria que más le ha costado: la hoja salió con una astilla verde clavada, y desde entonces no ha podido quitársela.',
      ], after: 25),
    ),
    Duelo(
      id: 'el-libro-y-la-raiz',
      a: 'kaida',
      b: 'pyros',
      winner: 'kaida',
      why: 'Él quemó su bosque para leer un libro. Ella no le dirige la palabra.',
      chapter: StoryChapter('El libro y la raíz', [
        'Pyros volvió una sola vez al bosque quemado. Fue de noche, a leer la ceniza, porque la ceniza también recuerda. Abrió el libro, tomó aire y no alcanzó a decir la primera palabra.',
        'Una raíz le cerró la boca. Otra le quitó el libro. Una tercera, gruesa como un brazo, lo levantó por un tobillo y lo dejó colgado cabeza abajo a tres metros del suelo. Kaida estaba sentada en un tronco, pelando una semilla. No levantó la vista.',
        'Lo tuvo así hasta el amanecer. Después las raíces lo bajaron con cuidado, le sacudieron la ropa y le devolvieron el libro, cerrado. En toda la noche ella no dijo nada, y él dice que es lo más duro que le han dicho nunca.',
      ], after: null),
    ),
    Duelo(
      id: 'el-trato-perfecto',
      a: 'kitsune',
      b: 'midas',
      winner: 'kitsune',
      why: 'La que siempre gana al final contra el que sabe el precio de todo.',
      chapter: StoryChapter('El trato perfecto', [
        'Ninguno de los dos pelea. Se sentaron a una mesa, en una ciudad de neón, y se propusieron tratos durante nueve noches, cada uno intentando que el otro aceptara uno malo. Había público. Nadie entendía las reglas.',
        'Midas llevaba la aureola y veía todas las mentiras. Kitsune no dijo ni una. Le ofreció cosas verdaderas, una detrás de otra, y a la novena noche él le vendió sin darse cuenta lo único que no pensaba vender: le dijo cuánto le faltaba para sentirse satisfecho.',
        '«Todo», había contestado, porque era la verdad.',
        '«Entonces nunca vas a ganar nada», dijo Kitsune, y pagó la cena.',
      ], after: null),
    ),
    Duelo(
      id: 'dos-sombras',
      a: 'kaelen',
      b: 'vespera',
      winner: null,
      why:
          'Los dos trabajan para el mismo amo y ninguno acepta ser el segundo.',
      chapter: StoryChapter('Dos sombras en un tejado', [
        'Malakor les dio el mismo encargo a los dos, por error o por curiosidad. Había que quitarle un anillo a un hombre dormido. Llegaron la misma noche, por dos ventanas distintas.',
        'Lo que siguió duró hasta la madrugada y no hizo ningún ruido. Se quitaron el anillo once veces. Cruzaron la casa entera, el techo, el patio y otra vez la casa, a oscuras, con una pantera de luz y un cuchillo violeta, sin despertar al dueño. En algún momento dejaron de intentar ganar y empezaron a lucirse.',
        'El anillo apareció por la mañana en el dedo del hombre, donde había estado siempre. Cada uno cree que fue el otro quien lo devolvió. Malakor no les pagó a ninguno. Volvieron a trabajar por separado, pero desde esa noche los dos conocen el mismo tejado.',
      ], after: null),
    ),
    Duelo(
      id: 'el-hombro-del-herrero',
      a: 'gorgoroth',
      b: 'pyros',
      winner: 'gorgoroth',
      why: 'Los dos querían el mismo sitio frente a Sunny. Solo había uno.',
      chapter: StoryChapter('El hombro del herrero', [
        'Fue el primer duelo por una órbita, y los de Sunny todavía lo cuentan para hacer reír a los nuevos.',
        'Pyros leyó en voz alta una página que habría partido una montaña. Partió la piedra, y la lava les llegó a los tobillos. Gorgoroth metió la mano en ella, sacó un puñado y se puso a forjar un clavo. Le dio las gracias, porque se le había apagado el horno. Después lo empujó con el hombro.',
        'Pyros cayó durante tres días hasta que lo recibió un tumulto más frío. Tuvo tiempo de leer un libro entero. Cuando se encuentran, Gorgoroth le pregunta si ya aprendió a volar.',
      ], after: null),
    ),
    Duelo(
      id: 'verde-o-brasa',
      a: 'kargoth',
      b: 'malakor',
      winner: null,
      why: 'Los dos esperan junto a los caídos. Uno se lleva lo que se apaga en paz y el otro lo que arde.',
      chapter: StoryChapter('Verde o brasa', [
        'Se pelearon de verdad una sola vez. Fue por un muchacho que no terminaba de apagarse y que cambiaba de color a cada rato: verde, brasa, verde otra vez. Malakor abrió una jaula. Kargoth desenvainó.',
        'La espada partió la jaula. Las máquinas de hueso le quitaron la espada. Kargoth las rompió con las manos, y Malakor, que nunca se ensucia las suyas, le dio un golpe con el libro de cuentas. Rodaron por la ceniza como dos niños.',
        'Cuando se acordaron del muchacho, estaba sentado mirándolos. Se había puesto a reír y ya no se apagaba. Se levantó, les dio las gracias y se fue caminando. Es el único caso que ninguno de los dos tiene anotado, y ninguno lo ha reclamado como victoria.',
      ], after: null),
    ),
    Duelo(
      id: 'dos-veces',
      a: 'vanguard',
      b: 'celes',
      winner: null,
      why: 'El que debía haber disparado contra el que cayó del cielo.',
      chapter: StoryChapter('Las dos veces que lo alcanzó', [
        'Vanguard calcula trayectorias antes de que las cosas se muevan. Persiguió a Celes por media luna y lo alcanzó dos veces, las dos en campo abierto, las dos con el tiro limpio.',
        'La primera vez, Celes se dio vuelta y lo miró con su cara lisa. No levantó las manos ni echó a correr. Vanguard contó cuatro segundos y bajó el arma. Se dijo que era el viento.',
        'La segunda vez no había viento. Celes esperó un poco, por si acaso, y después siguió caminando. A los pocos pasos se detuvo, como si quisiera preguntarle algo, pero no tenía boca para eso. Vanguard lo vio alejarse y anotó en su informe que el objetivo había escapado. Fue la primera mentira de su vida.',
      ], after: null),
    ),
    Duelo(
      id: 'cien-pasos',
      a: 'thanatos',
      b: 'afelio',
      winner: null,
      why: 'El que hace que todo termine contra el único que puede impedirlo.',
      chapter: StoryChapter('Cien pasos', [
        'Empezó porque las polillas se quedaban quietas. Desde la noche en que sostuvo al Vacío con los brazos, Afelio no había vuelto a detener nada, y lo que no usaba se le escapaba solo. Una polilla clavada en el aire. Una gota que no llegaba al vaso. Le dolían los hombros y no se lo decía a nadie.',
        '«Eso no se guarda», le dijo Thanatos. «Se gasta. Conmigo.» Caminó hasta el otro extremo del prado y se dio la vuelta. «De aquí a tu piedra hay cien pasos. Detenme.»',
        'Nadie ha detenido nunca a Thanatos. Afelio lo miró con todas sus fuerzas. Pensó en la noche más larga, cuando lo vio irse sin saber si volvería. En el paso veinte la hierba dejó de moverse. En el cincuenta se callaron los tumultos, y el de metal avanzaba como quien camina dentro del agua. Las espadas de su espalda dejaron de sonar una por una. En el noventa, Afelio lloraba. No quería que llegara, y le daba miedo que no llegara.',
        'En el noventa y nueve, el pie de Thanatos se quedó en el aire.',
        'Fue un instante. Inés estaba mirando y jura que lo vio. Después el pie bajó, la hierba se movió, las polillas echaron a volar todas juntas, y él se sentó en su piedra con un ruido de metal. A Afelio ya no le dolía nada.',
        '«¿Te detuve yo», preguntó, «o te detuviste tú?»',
        'Thanatos se miró el pie durante un buen rato. Sabe cómo termina todo, y acababa de sentir, por primera vez, cómo sería no llegar. «Mañana otra vez», dijo.',
      ], after: 58),
    ),
  ];
}

/// Two Usurpadores face to face.
class Duelo {
  const Duelo({
    required this.id,
    required this.a,
    required this.b,
    required this.winner,
    required this.why,
    required this.chapter,
  });
  final String id;
  final String a;
  final String b;

  /// Who won, or null when nobody did.
  final String? winner;

  /// What they fight over, in a line.
  final String why;

  /// How it went. Its `after` is the chapter of the Crónica that tells it.
  final StoryChapter chapter;

  bool involves(String id) => a == id || b == id;

  bool openWith(Iterable<String> earned) {
    final e = earned.toSet();
    return e.contains(a) && e.contains(b);
  }
}
