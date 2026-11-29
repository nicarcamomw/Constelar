// Each Usurpador's own story, woven into the Crónica (lib/domain/lore).
//
// Writing rule (docs/CANON.md): the lore never says "jugar", "juego",
// "partida" or "jugador".
import 'usurpador.dart';

abstract final class UsurpadorStories {
  static const nekros = <StoryChapter>[
    StoryChapter('El primero', [
      'Antes de que hubiera dioses, hubo un Controlador que no sabía detenerse. Cruzaba un mundo y entraba en el siguiente sin descansar, y cuando ya no quedaban mundos nuevos en Asobi, empezó a imaginarlos solo para tener dónde entrar.',
      'Una noche su cuerpo dejó de pesar. Subió detrás de su propio Seron hasta una luna que nadie había visto todavía, y la encontró llena de una luz sin dueño. No había nadie a quien pedir permiso. Bebió.',
    ]),
    StoryChapter('La grieta', [
      'De la luz que bebía salieron tres seres que lo miraron como se mira una herida. Pelearon con él una noche entera, y al final lo empujaron dentro de una grieta entre los mundos y la cerraron con una puerta. En la puerta escribieron un nombre que no era el suyo.',
      'Dentro de la grieta no hay nada. Ni Seron, ni estrellas, ni tiempo. Nekros aprendió a vivir de su propia sed. Escuchaba, a través de la puerta, cómo arriba alguien se sentaba en un trono que había sido tallado sobre su mordida.',
    ]),
    StoryChapter('Lo que quiere', [
      'No quiere reinar. Un trono necesita una ley, y una ley necesita a alguien que la escriba. Nekros llegó antes que las leyes, y quiere volver a ese momento: una luna sin dueño y una boca para beberla.',
      'Cuando Vectron abrió la puerta, Nekros salió despacio, como quien vuelve a su casa después de un viaje largo. Lo primero que hizo fue mirar a Tsuki. Lo segundo, sonreír. La cara oscura todavía tenía la forma de sus dientes.',
    ]),
  ];

  static const valthor = <StoryChapter>[
    StoryChapter('La furia', [
      'En Asobi fue un Controlador que entraba a los mundos más difíciles por rabia, no por gusto. Los cruzaba con los dientes apretados, y cada mundo terminado le dejaba una furia nueva que no sabía dónde poner.',
      'Cuando trascendió, la furia subió con él y le sobró por todos lados: le salía por la armadura, por los ojos, por el aire que tocaba. La Primera Cara lo vio llegar y fue el único que no le tuvo miedo.',
    ]),
    StoryChapter('El general', [
      'El rey le dio una espada hecha con el fuego que se había tragado y le dijo que su furia tenía, por fin, un lugar adonde ir. Valthor quemó mundos durante eras. No preguntaba por qué. Le bastaba que su rey sonriera al verlo volver.',
      'La noche de la Caída estaba lejos, quemando otro mundo, porque su rey le había pedido que se fuera. Volvió y encontró la cara oscura llena de ceniza y a su amigo sin rostro. Desde entonces sigue quemando mundos, pero ya no por orden de nadie. Busca al culpable en cada uno.',
    ]),
    StoryChapter('Lo que quiere', [
      'Quiere devolverle el rostro a su rey y sentarlo de nuevo en el Trono. Si para eso tiene que quemar el universo, lo va a quemar de a un mundo por vez.',
      'Peleó tres noches contra Valkan y no pudo vencerlo, porque los dos pelean por la misma razón con nombres distintos. Valkan le dijo quién lo había traicionado. Valthor todavía no decide qué hacer con ese nombre. Tampoco sabe que, entre la escoria de un mundo que quemó, Ignis-Vrak lo está esperando.',
    ]),
  ];

  static const astraeus = <StoryChapter>[
    StoryChapter('El que miraba arriba', [
      'En Asobi nunca le interesaron los mundos por dentro. Le interesaba el cielo que tenían encima. Entraba a un mundo, subía a lo más alto y se quedaba mirando las estrellas hasta que el mundo se terminaba solo.',
      'Trascendió en silencio, sin darse cuenta, una noche en que miraba hacia arriba con tantas ganas que el cielo lo levantó.',
    ]),
    StoryChapter('La corona', [
      'En Constelar descubrió que podía tomar estrellas y ponérselas encima. Se hizo una corona con ellas, y en el centro puso un pedazo de piedra blanca que encontró en un cráter de Tsuki, sin saber al principio que era un pedazo del rostro de la Primera Cara.',
      'Cuando lo supo, no se lo quitó. Lo dejó a la vista de todos. Nadie se atreve a pedirle algo a quien lleva el cielo en la cabeza.',
    ]),
    StoryChapter('Lo que quiere', [
      'No quiere el Trono, que es una silla. Quiere el cielo entero. Si reúne el rostro y reescribe la Ley, no la cambiará para reinar en Tsuki: la cambiará para que Constelar sea él.',
      'Solo hay una cosa que mira más tiempo que las estrellas: a Nerida, que canta bajo el agua. Va a su arrecife a hablarle del cielo. Ella sabe lo que él lleva en la corona. Él sabe lo que ella esconde bajo el coral. Ninguno de los dos lo menciona.',
    ]),
  ];

  static const celes = <StoryChapter>[
    StoryChapter('El Controlador', [
      'Antes de tener nombre fue un Controlador de Asobi. Cruzaba mundos uno detrás de otro, noche tras noche, y tenía una costumbre que los demás no entendían: nunca dejaba uno a medias. Si entraba a un mundo, lo recorría hasta su último rincón.',
      'Una noche juntó tanto Seron que su cuerpo dejó de pesar. El suelo se le fue de los pies y el cielo de Asobi se abrió como una puerta. Había trascendido, y lo primero que entendió fue la Ley del Trono, escrita en la piedra de Tsuki: el Trono pertenece a quien sostenga más Seron.',
    ]),
    StoryChapter('El cometa', [
      'Los Usurpadores aprenden a moverse por Constelar a saltos cortos, gastando Seron en cada uno. Él no tuvo paciencia. Se aferró a la cola de un cometa que bajaba hacia el centro del universo y lo dejó arrastrarlo. El frío de la cola le quemó medio cuerpo, y la nebulosa que atravesó se le pegó al otro medio.',
      'Vanguard, el centinela de la órbita, lo vio pasar y no alcanzó a detenerlo. Nunca había caído nada en Tsuki sin su permiso. Lo único que él no calculó fue cómo frenar.',
    ]),
    StoryChapter('La caída', [
      'Se estrelló contra la cara oscura con tanta fuerza que la luna entera tembló. Los Vigías dicen que fue la primera vez desde la Caída. Cayó en un cráter donde esperaba uno de los cuatro pedazos del rostro de la Primera Cara.',
      'El golpe lo fundió con la corteza y con el pedazo. Su rostro quedó blanco y liso, como fue el del rey caído, y por sus grietas sube el fuego que la Primera Cara se tragó, mezclado con el Seron más hondo de Tsuki. En Tsuki lo llamaron Celes, el corrompido: el que la luna se tragó y devolvió cambiado.',
    ]),
    StoryChapter('Lo que lleva', [
      'Su lado izquierdo es hielo del vacío que nunca se derrite: la cola del cometa le congeló hombrera, brazo y capa. El bastón que empuña es lo que quedó del cometa mismo, retorcido y frío, con un remolino de estrellas atrapado en la punta.',
      'En la palma alza una galaxia pequeña, encendida en el centro. Es el último mundo que cruzó en Asobi, encogido hasta caberle en la mano. Lo lleva para no olvidar de dónde viene, ni para qué vino.',
    ]),
    StoryChapter('Lo que quiere', [
      'El Dios Caído sintió despertar su pedazo esa misma noche y mandó a buscarlo: primero la sangre de Vaelor, después el Acechador de Dos Caras. Ignis y Umbra no volvieron. Gorgoroth quiere excavarle las grietas para ver qué forja con lo que hay adentro. Kitsune le ofreció un pacto que él no contestó.',
      'Celes no se arrodilla ante ningún dios. Cada noche bebe Seron de la luna por sus grietas, y según la Ley cada sorbo lo acerca al Trono. Camina sobre Tsuki como si fuera suya, porque en parte lo es. Y mira el Trono.',
    ]),
  ];

  static const aurelia = <StoryChapter>[
    StoryChapter('El primer amanecer', [
      'En Asobi le gustaban los mundos que empezaban de madrugada. Decía que en el primer minuto de luz todo es posible. Cuando trascendió, la luz la reconoció.',
      'La Diosa del Alba la eligió como guardiana del borde del universo donde amanece por primera vez cada día. Le dio alas de luz y un vestido que no se ensucia. Aurelia juró servirla para siempre, sin saber todavía a quién servía.',
    ]),
    StoryChapter('Las cartas', [
      'Elyon, el primer Heraldo, llegó una vez a su borde del universo con un mensaje del Trono. Se quedó a ver el amanecer. Volvió al día siguiente sin mensaje.',
      'Un Celestial no puede amar a un Usurpador. Se escribieron durante eras, y Akane, doblada en papel, llevó cada carta. Aurelia guardó todas menos una, la última, que nunca llegó. Todavía no sabe qué decía.',
    ]),
    StoryChapter('Lo que sabe', [
      'Una noche de luna nueva siguió a su diosa sin que ella lo supiera, y la vio bajar a la cara oscura y sentarse junto al Dios Caído. Así supo que el amanecer que ella cuidaba lo había encendido una traidora.',
      'No dejó su puesto. Cada mañana sigue encendiendo la primera luz. Pero ya no lo hace por su diosa: lo hace por el Heraldo que dejó de tener voz para venir a buscarla.',
    ]),
  ];

  static const lyra = <StoryChapter>[
    StoryChapter('La que rezaba', [
      'En Asobi buscaba mundos con templos, con cielos llenos de cosas que no se pueden tocar. Cuando trascendió, lo primero que hizo fue buscar a quién rezarle en Constelar. Encontró al Dios del Universo, sentado en el Trono, contando.',
      'Se volvió su clérigo. Rezaba en voz alta, con dos bastones encendidos de astros en las manos, y bendecía la espada de Valkan antes de cada batalla. El dios nunca le contestó. Ella pensaba que ese silencio era la prueba de su fe.',
    ]),
    StoryChapter('Lo que contó Kael', [
      'Una noche Kael fue a buscarla con un hilo de datos en la mano. Le mostró las cuentas: el Seron que subía de Asobi y el que el Trono anunciaba. Le mostró la bóveda bajo el Trono.',
      'Lyra rezó esa noche como siempre. Al terminar, por primera vez, no esperó respuesta. Se dio cuenta de que el silencio del dios no era una prueba: era una costumbre.',
    ]),
    StoryChapter('Lo que hará', [
      'Caelum le escribe versos desde siempre, y ella es la única que los lee. La noche de la guerra, él escribió el último y con su luz le mostró el camino a la bóveda secreta.',
      'Lyra bajó sola. Lleva los mismos bastones con los que rezaba. Ahora sirven para abrir puertas.',
    ]),
  ];

  static const caelum = <StoryChapter>[
    StoryChapter('El poeta', [
      'En Asobi elegía los mundos por cómo sonaban sus nombres. Escribía poemas sobre cada uno al terminarlo, y cuando trascendió descubrió que en Constelar sus versos se escriben solos en el cielo, con estrellas.',
      'Lo que no descubrió hasta mucho después es que cada verso que termina apaga la estrella que usó. Sus poemas más bellos dejaron huecos oscuros por todo el firmamento.',
    ]),
    StoryChapter('La canción de la Caída', [
      'Caelum fue quien escribió lo que pasó en la cara oscura, verso por verso, con la luz de las estrellas que la Primera Cara había secado. Esa canción es la que cantan los Coros cuando nadie del Trono los escucha.',
      'La escribió para Lyra, como todo lo que escribe. Ella era una clérigo del Trono y él un poeta que contaba la traición del Trono. Nunca se lo reprochó. Solo leía.',
    ]),
    StoryChapter('El último verso', [
      'La noche de la guerra escribió su último verso. Usó todas las estrellas que había apagado en su vida, y con esa luz le mostró a Lyra el camino a la bóveda bajo el Trono.',
      'Desde entonces no escribe. Dice que ya dijo lo único que importaba. Los Coros dicen que, si se mira bien, los huecos oscuros que dejó en el cielo forman una sola palabra. Nadie se pone de acuerdo en cuál.',
    ]),
  ];

  static const malakor = <StoryChapter>[
    StoryChapter('El que guardaba', [
      'En Asobi guardaba todo: cada objeto, cada secreto de cada mundo. No por usarlos. Por tenerlos. Cuando trascendió, descubrió que en Constelar había algo mucho más valioso que guardar.',
      'Cuando un Usurpador se apaga, su Seron no desaparece: queda flotando, con la forma de quien fue. Malakor aprendió a atraparlos con máquinas de hueso y luz verde. Los llama almas. Los guarda.',
    ]),
    StoryChapter('El banco', [
      'Hoy tiene más almas que monedas tiene Midas, y presta Seron a quien lo necesite a cambio del alma que dejará algún día. Vespera y Kaelen trabajan para él: ella cobra, él persigue a los que no pagan.',
      'Ironclad le debe la vida desde la guerra de las puertas. Malakor nunca se la ha cobrado. Le gusta tener deudores que no se pueden morir.',
    ]),
    StoryChapter('Lo que quiere', [
      'La Ley dice que el Trono es de quien sostenga más Seron. No dice que tenga que ser suyo. Malakor quiere comprar el Trono alma por alma.',
      'Cuando Nekros salió de la grieta, Malakor fue el único que no se asustó. Fue a ofrecerle un trato. Nekros lo miró con la misma sed con que mira la luna, y Malakor entendió, por primera vez, lo que sienten sus deudores.',
    ]),
  ];

  static const ignisVrak = <StoryChapter>[
    StoryChapter('El mundo de hierro', [
      'Fue un Controlador que amaba un mundo de hierro y lava. Lo recorrió tantas veces que lo conocía de memoria. Trascendió dentro de él, justo la noche en que la Primera Cara decidió que el Seron de ese mundo le parecía amargo.',
      'Valthor llegó con la espada del rey y lo quemó. El mundo se fundió en escoria, y él se fundió con el mundo.',
    ]),
    StoryChapter('El coloso', [
      'Se levantó de la escoria con alas de hierro torcido y un cuerpo que todavía chorrea lava. Le quedó la forma de dragón que tenía la montaña más alta de su mundo, porque era lo último que estaba mirando.',
      'No recuerda su nombre de Controlador. En Constelar lo llaman Ignis-Vrak, el Coloso de Escoria, porque está hecho de lo que sobra cuando se funde un mundo.',
    ]),
    StoryChapter('Lo que quiere', [
      'Odia a los dos dioses por igual: al que apagó su mundo y al que se sentó en el Trono sin devolverlo. Quiere romper el Trono, no ocuparlo.',
      'Sabe quién empuñaba la espada esa noche. Valthor no lo sabe todavía. El día que se encuentren, uno de los dos va a terminar siendo escoria.',
    ]),
  ];

  static const valkan = <StoryChapter>[
    StoryChapter('El leal', [
      'En Asobi elegía siempre el bando del orden, en cada mundo. Defendía murallas, escoltaba reyes, cumplía juramentos. Cuando trascendió, juró lealtad al Dios del Universo antes de que nadie se lo pidiera.',
      'Fue el paladín del Trono. Gorgoroth le forjó la armadura sin cobrarle. Lyra le bendecía la espada. Ren, su discípulo, aprendió de él que la lealtad es lo único que el Seron no puede comprar.',
    ]),
    StoryChapter('La puerta', [
      'Su dios le ordenó custodiar la puerta del Caído Primigenio, solo. No le dijo que la puerta se reforzaba bebiéndose al guardia. Valkan se quedó una era entera, y la puerta le bebió el Seron hasta el fondo.',
      'Cuando entendió lo que le habían hecho, el vacío que le quedó adentro se llenó de una ira negra que arde sin luz. Su armadura se agrietó y por las grietas sale fuego oscuro. Ren lo encontró así, y su maestro no lo reconoció.',
    ]),
    StoryChapter('Lo que quiere', [
      'Quiere llegar al Trono y cobrarse lo que la puerta le bebió, gota por gota. No le interesa sentarse. Le interesa ver la cara del que lo mandó.',
      'Peleó tres noches contra Valthor y entendió que pelean por lo mismo. Le dijo el nombre de su traidor. Valthor le contestó con el nombre del suyo. Ninguno de los dos supo qué hacer con eso.',
    ]),
  ];

  static const vaelor = <StoryChapter>[
    StoryChapter('El que pagaba', [
      'En Asobi elegía los caminos más duros de cada mundo, los que cuestan algo. Decía que lo que no se paga no vale. Cuando trascendió, buscó un dios que entendiera eso.',
      'El Dios del Universo no le cobraba nada. El Dios Caído sí. Vaelor bajó a la cara oscura y se ofreció entero.',
    ]),
    StoryChapter('La sangre', [
      'Su Seron se volvió rojo. Cada vez que pide algo a su señor, lo paga primero sangrando sobre la ceniza, y la sangre le da fuerza al Dios Caído para mover un poco el mundo desde su prisión.',
      'Sangró para mandar a buscar a Celes. Sangró para que el Acechador de Dos Caras llegara hasta él. Ninguno volvió con el pedazo. Vaelor siguió sangrando.',
    ]),
    StoryChapter('Lo que sabe', [
      'Fue el primero en ver a la Diosa del Alba bajar a la cara oscura. No se lo dijo a nadie, ni siquiera a su señor, porque su señor ya lo sabía.',
      'Es el único servidor del Dios Caído que no quiere el Trono para sí. Quiere ver a su dios con el rostro entero. Dice que un dios sin cara no puede devolverle a nadie lo que le pagaron.',
    ]),
  ];

  static const ignisUmbra = <StoryChapter>[
    StoryChapter('Dos hermanos', [
      'Fueron dos Controladores, hermanos, que siempre cruzaban los mundos juntos: ella al frente, con fuego; él atrás, cuidándole la espalda desde la sombra. Trascendieron la misma noche, tomados de la mano, y no se soltaron a tiempo.',
      'Llegaron a Constelar en un solo cuerpo con dos caras. Ignis arde del lado derecho. Umbra mira desde el izquierdo. Se llaman entre ellos por el nombre, para no olvidar que son dos.',
    ]),
    StoryChapter('La orden', [
      'Ignis juró servir al Dios Caído, y Umbra la siguió porque siempre la sigue. Vaelor sangró para mandarlos a buscar a Celes y quitarle el pedazo del rostro.',
      'Lo encontraron bebiendo Seron de la luna por sus grietas. Ignis quiso atacar. Umbra no movió su mitad. Por primera vez en su vida, el cuerpo no se movió.',
    ]),
    StoryChapter('La discusión', [
      'Umbra vio algo en Celes que no le quiere contar a su hermana. Desde esa noche discuten dentro del mismo pecho, en voz baja, sin poder alejarse uno del otro.',
      'No volvieron a la cara oscura. Andan por Constelar con una cara que arde y otra que duda, y nadie sabe a cuál de las dos le está hablando cuando les habla.',
    ]),
  ];

  static const kaelen = <StoryChapter>[
    StoryChapter('Los hermanos', [
      'Kaelen y su hermana Kael cruzaron cientos de mundos juntos en Asobi: ella los entendía, él los atravesaba. Trascendieron con días de diferencia y se buscaron en Constelar durante un año entero.',
      'Cuando se encontraron, ella leía los hilos de datos entre los mundos. Él había aprendido a moverse entre las sombras como si fueran suyas, y llevaba la piel de una pantera de luz violeta.',
    ]),
    StoryChapter('El cobrador', [
      'Kaelen trabaja para Malakor. Persigue a los que le deben un alma y no pagan. Es el mejor, porque nadie lo ve llegar, salvo una persona.',
      'Vespera, la sombra de acero, cobra para el mismo amo. Se odiaron desde el primer encargo compartido. Se enamoraron en el segundo. Ninguno de los dos lo admite.',
    ]),
    StoryChapter('Lo que pasó', [
      'Kael le contó a Lyra el secreto de la bóveda. Malakor quería ese secreto para venderlo, y mandó a Kaelen a buscar a su hermana.',
      'Kaelen la encontró. No se la llevó. Volvió con las manos vacías y le dijo a Malakor que no la había visto. Es la primera vez que miente a su amo, y Vespera lo sabe.',
    ]),
  ];

  static const kitsune = <StoryChapter>[
    StoryChapter('Las ciudades apagadas', [
      'En Asobi le gustaban los mundos de ciudades de noche, con luces que no se apagan nunca. Cuando trascendió, llegó a Constelar justo después de que la Primera Cara apagara las ciudades de luz que no le gustaban.',
      'Recogió lo que quedaba de esa luz, los restos de neón de ciudades que ya no existen, y aprendió a tejerla. Su capa, sus manos y su máscara de zorro brillan con la luz de lugares muertos.',
    ]),
    StoryChapter('Los pactos', [
      'Kitsune no pelea. Ofrece tratos. Le ofreció a Celes reunir juntos el rostro de la Primera Cara, y él no contestó. Le ofreció a Midas una ciudad de neón a cambio de un secreto, y Midas aceptó.',
      'Todos sus pactos son justos. Lo que nadie entiende es por qué, al final, siempre le conviene más a ella.',
    ]),
    StoryChapter('Lo que sabe', [
      'Cuando le preguntan dónde está el cuarto pedazo del rostro, sonríe. Hace eras tejió un hilo de neón alrededor de la muñeca de la Diosa del Alba, sin que ella lo notara, y por ese hilo ve todo lo que la diosa toca.',
      'Sabe lo que la diosa guardaba en la mano. No se lo ha dicho a nadie. Un secreto así no se regala: se cambia, en el momento justo, por algo que valga más.',
    ]),
  ];

  static const vectron = <StoryChapter>[
    StoryChapter('El comandante', [
      'En Asobi dirigía escuadrones en mundos de naves y guerras entre estrellas. Cuando trascendió, los Celestiales le dieron el mando de los centinelas de la órbita. Sus dos mejores soldados se llamaban Ares-X y Vanguard.',
      'Los entrenó él. Les enseñó que un centinela no pregunta qué protege, solo lo protege.',
    ]),
    StoryChapter('El vacío', [
      'En una batalla cayó al borde más hondo de Constelar, al Vacío: la oscuridad con la que nació el universo, adonde nunca llegó una chispa. Estuvo ahí un instante que le pareció una era. El Vacío no tiene nada, pero tiene voz, y le habló.',
      'Le dijo que toda la luz es un error, que cuando Constelar nació era oscuro y quieto y que esa oscuridad era perfecta. Vectron volvió con una armadura violeta que absorbe la luz y una idea que no se le va.',
    ]),
    StoryChapter('La puerta', [
      'Fue a la puerta que encerraba a Nekros y la abrió desde afuera, porque el Caído Primigenio quiere lo mismo que el Vacío: una luna sin dueño, un universo sin ley.',
      'Ares-X se interpuso. Era su soldado. Vectron lo había entrenado para proteger sin preguntar, y Ares-X protegió la puerta sin saber qué había detrás. Vectron pasó igual. Vanguard lo vio todo desde la órbita.',
    ]),
  ];

  static const midas = <StoryChapter>[
    StoryChapter('El buscador', [
      'En Asobi buscaba tesoros en cada mundo: no los usaba, los contaba. Cuando trascendió, descubrió que el oro de Constelar es el Seron, y que el más valioso es el más profundo, el que arde naranja en el corazón de Tsuki.',
      'Desde entonces lo busca. Compra, vende, presta. Sabe el precio de todo lo que existe, y de algunas cosas que todavía no existen.',
    ]),
    StoryChapter('La aureola', [
      'La aureola dorada que lleva sobre la cabeza no es suya. Era de Thessar, uno de los siete Vigías que giran alrededor de Tsuki. Midas se la compró con una promesa que nunca cumplió.',
      'Desde entonces quedan seis Vigías mirando la luna, y uno que mira el suelo buscando a quien le debe.',
    ]),
    StoryChapter('Lo que quiere', [
      'Quiere el segundo pedazo del rostro, el que Nerida esconde en su arrecife. Le ofreció un mar de oro, y ella se rió. Quiere también el tercero, pero a Astraeus no se le ofrece nada.',
      'Vio a Astraeus sentarse noches enteras en la orilla del arrecife, y vio a Nerida cantar más alto. Midas no olvida. Tiene un precio guardado para cada uno de los dos.',
    ]),
  ];

  static const pyros = <StoryChapter>[
    StoryChapter('El lector', [
      'En Asobi le gustaban los mundos de libros prohibidos y hechizos que se leen en voz alta. Cuando trascendió, descubrió que en Constelar las palabras pesan: si las lee con fuerza, la tierra se abre y sale lava.',
      'Se volvió el Invocador de la Lava. Lleva siempre un libro encendido en una mano y una llama en la otra.',
    ]),
    StoryChapter('El bosque', [
      'Los Coros más viejos hablaban de un libro enterrado: el borrador de la Ley del Trono, escrito por la Primera Cara antes de tallarla. Decían que estaba bajo las raíces del bosque de Kaida.',
      'Pyros fue a buscarlo y leyó en voz alta. El bosque ardió entero. Kaida lo vio desde lejos y no pudo hacer nada. Entre la ceniza, Pyros encontró el códice.',
    ]),
    StoryChapter('La última página', [
      'La primera página dice lo mismo que la piedra del Trono. La última dice algo que nadie había leído: «Quien reúna el rostro, reescribe la Ley.»',
      'Pyros fue quien se lo contó a todo Constelar, leyéndolo en voz alta desde lo alto de un volcán. Kaida no lo perdona. Él no entiende por qué: le devolvió al universo la única frase que importaba.',
    ]),
  ];

  static const gorgoroth = <StoryChapter>[
    StoryChapter('El yunque', [
      'En Asobi le gustaban los mundos donde se fabrica todo con las propias manos. Forjaba espadas en cada uno. Cuando trascendió, su cuerpo entero se volvió de hierro, y su pecho se volvió un yunque que nunca se enfría.',
      'Sobre él se forja lo mejor de Constelar. La armadura de Valkan salió de su pecho. Las armas de los dos bandos de la guerra de las puertas, también.',
    ]),
    StoryChapter('El aprendiz', [
      'Vulkan fue su aprendiz durante eras. Aprendió a forjar mejor que nadie y, un día, empezó a romper lo que su maestro forjaba para ver qué tenía adentro.',
      'Al final de la guerra rompió todas las armas de Gorgoroth, y no tenían nada adentro. Gorgoroth nunca se lo perdonó. Dice que las cosas no tienen que tener algo adentro para valer.',
    ]),
    StoryChapter('Lo que quiere', [
      'Quiere excavar las grietas de Celes. Dice que por ellas sube el fuego que la Primera Cara se tragó, y que con ese fuego podría forjar algo que nadie pueda romper. Ni siquiera Vulkan.',
      'Nunca pregunta para quién forja. Pero de esa arma sí quiere ser el único dueño.',
    ]),
  ];

  static const ironclad = <StoryChapter>[
    StoryChapter('El muro', [
      'En Asobi elegía siempre ser quien aguanta: el que está adelante, el que recibe el golpe para que otros pasen. Cuando trascendió, su cuerpo se volvió una armadura negra con un escudo tan grande como una puerta.',
      'Juró defender el Trono porque alguien tenía que hacerlo, no por amor al dios que se sentaba en él.',
    ]),
    StoryChapter('La guerra de las puertas', [
      'Cien Usurpadores marcharon sobre Tsuki y él solo se paró en la puerta mayor. Lo golpearon durante días. Lo quemaron hasta volver ceniza su armadura, y la ceniza siguió en pie.',
      'Casi se apaga. Malakor le prestó Seron para no caer, a cambio de un alma que todavía no le ha cobrado. Ironclad sabe que algún día se la cobrará.',
    ]),
    StoryChapter('Lo que sabe', [
      'Valkan era su hermano de armas. Cuando supo lo que la puerta le hizo, Ironclad no dijo nada. Siguió en su puesto.',
      'Ahora custodia el Trono sabiendo lo que hay debajo, en la bóveda secreta. Dice que su juramento era defender el Trono, no al que se sienta en él. Todavía no decide qué significa eso.',
    ]),
  ];

  static const ragnar = <StoryChapter>[
    StoryChapter('El cazador', [
      'En Asobi cazaba monstruos en todos los mundos que podía. Cuando trascendió, descubrió que en Constelar los monstruos existen: de la furia del rey caído brotaron demonios enmascarados que vagan por los mundos apagados. Les dicen onis.',
      'Se volvió su cazador. Con garras de acero y un pelaje que huele a humo, los desgarra uno por uno. Los onis aprendieron, por fin, a temerle a algo.',
    ]),
    StoryChapter('La máscara verde', [
      'Una noche vio a un guerrero con máscara de oni y una lanza de jade, y lo atacó. Era Jadkar, y la máscara era solo una máscara.',
      'Pelearon hasta el amanecer. Ninguno pudo vencer al otro. Ragnar nunca le pidió perdón. Sigue convencido de que, debajo de esa máscara, algo huele a oni.',
    ]),
    StoryChapter('Lo que quiere', [
      'No quiere el Trono. Quiere saber de dónde salen los onis, y la respuesta que encuentra en cada mundo apagado es la misma: de la cara oscura.',
      'Si el Dios Caído recupera su rostro, los onis serán un ejército. Ragnar está dispuesto a desgarrar a un dios para impedirlo.',
    ]),
  ];

  static const akane = <StoryChapter>[
    StoryChapter('El papel', [
      'En Asobi le gustaban los mundos de papel: casas que se doblan, cartas que vuelan, dragones de origami. Cuando trascendió, su cuerpo aprendió a hacer lo mismo. Puede doblarse hasta caber en un sobre y desplegarse al otro lado del universo.',
      'Lleva un abanico rojo que también es una espada. Con un movimiento corta, con otro se esconde detrás.',
    ]),
    StoryChapter('La mensajera', [
      'Elyon, el primer Heraldo, y Aurelia, la guardiana del alba, no podían verse. La encontraron a ella para que llevara sus cartas. Durante eras viajó doblada dentro de los sobres, de un borde del universo al otro.',
      'Leyó todas las cartas. No por chismosa: al viajar dentro del papel, las palabras se le quedan pegadas. Sabe todo lo que se dijeron.',
    ]),
    StoryChapter('La última carta', [
      'Hay una carta que nunca entregó: la última que Elyon le escribió a Aurelia. Decía algo que, si Aurelia lo leía, la habría hecho dejar su puesto en el amanecer. Akane pensó que el universo no podía quedarse sin amanecer.',
      'Todavía la lleva doblada adentro, contra el pecho. Algún día tendrá que decidir si la entrega. Elyon ya no tiene voz para preguntarle.',
    ]),
  ];

  static const aresX = <StoryChapter>[
    StoryChapter('El centinela', [
      'En Asobi le gustaban los mundos de armaduras y máquinas. Cuando trascendió, su cuerpo se volvió plata y carmesí, y en el pecho le quedó un núcleo verde que no se apaga. Vectron lo entrenó junto a Vanguard: los dos centinelas de la órbita.',
      'Vectron le enseñó que un centinela no pregunta qué protege. Ares-X nunca preguntó.',
    ]),
    StoryChapter('La puerta que nadie recuerda', [
      'Lo pusieron a custodiar una puerta en un rincón olvidado de Constelar. Nadie le dijo qué había detrás. Durante eras la vigiló sin que nadie viniera, con su espada verde siempre encendida.',
      'Cuando Valkan llegó a reforzarla y la puerta le bebió el Seron, Ares-X lo vio todo y no hizo nada, porque su orden era vigilar la puerta, no a los que venían a ella.',
    ]),
    StoryChapter('El último turno', [
      'Una noche llegó su antiguo comandante. Vectron venía a abrir la puerta. Ares-X se puso delante, como le habían enseñado, sin saber todavía qué protegía.',
      'No alcanzó. Cayó defendiendo una puerta sin saber que detrás estaba el primero que subió. Khora, la chatarrera, recogió sus pedazos. Dice que el núcleo verde todavía late.',
    ]),
  ];

  static const jadkar = <StoryChapter>[
    StoryChapter('La piedra verde', [
      'En Asobi le gustaban los mundos de guerreros antiguos, de honor y montañas. Cuando trascendió, cayó en Tsuki sobre una veta de piedra verde que brillaba con Seron. Talló de ella una lanza, de una sola pieza.',
      'Gorgoroth quiso comprarle la piedra. Jadkar le dijo que una lanza tallada de una sola piedra no se vende: se hereda o se pierde.',
    ]),
    StoryChapter('La máscara', [
      'Lleva una máscara de oni porque así asustaba a sus enemigos en Asobi, y la costumbre subió con él. Ragnar, el cazador de onis, la vio una noche y lo atacó sin preguntar.',
      'Pelearon hasta el amanecer. Jadkar no se quitó la máscara para demostrar que era humano. Dice que si alguien no le cree, no le va a creer tampoco al verle la cara.',
    ]),
    StoryChapter('Lo que esconde', [
      'La piedra verde de su lanza no es una piedra cualquiera. Es corteza de Tsuki empapada en Seron profundo, del mismo cráter donde cayó uno de los pedazos del rostro.',
      'Cuando la lanza toca a Celes, brilla más. Jadkar todavía no sabe por qué. Ragnar sí lo sospecha.',
    ]),
  ];

  static const kael = <StoryChapter>[
    StoryChapter('La que entendía', [
      'En Asobi cruzaba los mundos con su hermano Kaelen: él los atravesaba, ella los entendía. Leía sus reglas escondidas, sus caminos secretos, sus números. Cuando trascendió, empezó a ver los hilos de datos que unen todos los mundos de Constelar.',
      'Teje esos hilos con las manos. Puede ver por dónde sube el Seron desde Asobi, cuánto, y adónde va.',
    ]),
    StoryChapter('La cuenta', [
      'Un día contó el Seron que llegaba al Trono y lo comparó con lo que anunciaba el Dios del Universo. Faltaba. Siguió el hilo de lo que faltaba hasta una bóveda sellada debajo del Trono.',
      'Se lo contó a Lyra, la clérigo que rezaba al dios. Fue lo más difícil que hizo en su vida: le quitó a alguien lo único en lo que creía.',
    ]),
    StoryChapter('El hermano', [
      'Malakor quería el secreto de la bóveda para venderlo y mandó a buscarla a su mejor cobrador: su propio hermano. Kaelen la encontró en un rincón de datos donde se escondía.',
      'Se miraron un largo rato. Él se dio vuelta y se fue sin decir nada. Kael sabe que su hermano le mintió a su amo por ella, y que esa mentira se va a cobrar algún día.',
    ]),
  ];

  static const kaida = <StoryChapter>[
    StoryChapter('El bosque', [
      'En Asobi le gustaban los mundos de bosques infinitos, donde se puede caminar días sin ver un camino. Cuando trascendió, donde pisaba crecían árboles. Plantó un bosque entero con su Seron, en un rincón de Constelar, y vivió en él.',
      'Su cuerpo se volvió de corteza y hojas de otoño. Caelum escribió un poema sobre ella, y el poema apagó una estrella justo encima de su bosque. Ella le perdonó la estrella. Le gustó el poema.',
    ]),
    StoryChapter('El fuego', [
      'Pyros llegó buscando un libro enterrado bajo sus raíces. Leyó en voz alta y el bosque ardió entero.',
      'Kaida lo vio desde lejos y no pudo hacer nada. Cuando llegó, quedaba ceniza, y Pyros se iba con un códice bajo el brazo.',
    ]),
    StoryChapter('Lo que crece', [
      'Volvió a plantar. Dice que la ceniza es la mejor tierra. Su bosque nuevo es más pequeño, y crece más despacio.',
      'No perdona a Pyros. Pero leyó la última página del códice, como todos, y entiende que ese libro no podía quedarse enterrado. Eso es lo que más le duele.',
    ]),
  ];

  static const khora = <StoryChapter>[
    StoryChapter('La chatarrera', [
      'En Asobi le gustaban los mundos rotos: ciudades en ruinas, máquinas abandonadas, cosas que nadie quiere. Cuando trascendió, descubrió que en Constelar sobra chatarra: restos de batallas, armaduras vacías, armas que Vulkan rompió.',
      'Recoge todo. Con lo que otros tiran se hizo un bastón con una ampolleta que nunca se apaga y una armadura que suena al caminar.',
    ]),
    StoryChapter('Ren', [
      'Conoció a Ren revolviendo el mismo montón de chatarra después de la guerra de las puertas. Él buscaba una espada nueva. Ella le dijo que la vieja estaba bien, que solo había que afilarla.',
      'Se la afiló. Desde entonces él vuelve cada vez que la espada se mella. Ella sabe que la espada no se mella tan seguido.',
    ]),
    StoryChapter('El núcleo verde', [
      'Cuando Ares-X cayó en la puerta, nadie fue a buscarlo. Khora sí. Recogió sus pedazos uno por uno y se los llevó.',
      'Dice que el núcleo verde de su pecho todavía late. Lo está reconstruyendo con chatarra, despacio. No sabe si lo que va a despertar será el mismo centinela.',
    ]),
  ];

  static const nerida = <StoryChapter>[
    StoryChapter('El mar', [
      'En Asobi le gustaban los mundos de agua: islas, arrecifes, naufragios. Cuando trascendió, cayó en un mar de Constelar y le crecieron escamas en vez de piernas. Se quedó ahí, cantando.',
      'Su canto hace crecer el coral. Los arrecifes la esconden cuando quiere y la sacan a la superficie cuando la llaman.',
    ]),
    StoryChapter('El pedazo', [
      'Encontró el segundo pedazo del rostro de la Primera Cara enredado en el fondo de su mar. No le contó a nadie. Le cantó a los arrecifes hasta que crecieron encima y lo escondieron.',
      'Midas supo igual. Le ofreció un mar de oro. Nerida le contestó que su mar ya era suyo, y se sumergió.',
    ]),
    StoryChapter('Astraeus', [
      'Astraeus se sienta en la orilla de su arrecife y le habla de las estrellas durante noches enteras. Ella sabe que lleva el tercer pedazo en la corona. Él sabe lo que ella esconde bajo el coral.',
      'Ninguno de los dos lo menciona. Nerida canta más alto cuando él está cerca. Los arrecifes, que la conocen, crecen un poco más encima del pedazo cada vez que él se va.',
    ]),
  ];

  static const ren = <StoryChapter>[
    StoryChapter('Sin señor', [
      'En Asobi elegía mundos de espadas y caminos solitarios. Trascendió con una espada vieja y ningún señor. Vagó por Constelar hasta que lo encontró Valkan, el paladín del Trono, y lo tomó como discípulo.',
      'Valkan le enseñó que la lealtad es lo único que el Seron no puede comprar. Ren se lo creyó entero.',
    ]),
    StoryChapter('El maestro', [
      'Cuando la puerta le bebió el Seron a su maestro, Ren fue a buscarlo. Lo encontró ardiendo de ira negra, y Valkan no lo reconoció.',
      'Ren se fue sin decir nada. Otra vez sin señor, otra vez con la espada vieja. Ahora sabe que la lealtad tampoco protege de nada.',
    ]),
    StoryChapter('Khora', [
      'Su espada se mella seguido. Cada vez vuelve al taller de Khora, la chatarrera, para que se la afile. Ella sabe que no se mella tan seguido.',
      'No ha vuelto a jurar lealtad a nadie. Pero cuando Khora le pidió ayuda para cargar los pedazos de Ares-X, no preguntó nada. Los cargó él solo.',
    ]),
  ];

  static const sora = <StoryChapter>[
    StoryChapter('La torre', [
      'En Asobi le gustaban los mundos de catedrales y vitrales, donde la luz cuenta historias. Cuando trascendió, encontró en lo alto de Tsuki una torre de vidrio que nadie construyó, con ventanas que no muestran el cielo sino lo que pasó.',
      'Se quedó a cuidarla. Su piel se volvió de vidrio de colores, y cuando le da la luz se ven historias pasar por su cuerpo.',
    ]),
    StoryChapter('Los vitrales', [
      'Cada vitral guarda un momento de Constelar, desde el nacimiento de Constelar hasta hoy. Están apagados. Solo los enciende el Seron que sube de Asobi, y cada vez que un Controlador junta suficiente, uno más se ilumina.',
      'Sora barre el polvo de luz, pega los que se rompen y los mira. Es la única que conoce toda la historia. No la cuenta: la muestra.',
    ]),
    StoryChapter('El último', [
      'Hay un vitral al final de la torre que muestra el Trono, pero no quién está sentado en él. Ese no se enciende con la luz de los dioses.',
      'Sora dice que lo va a encender el Seron de los Controladores. Mientras tanto, lo cuida como a los demás, y cada noche mira hacia Asobi.',
    ]),
  ];

  static const vanguard = <StoryChapter>[
    StoryChapter('La órbita', [
      'En Asobi le gustaban los mundos de defensa: torres, perímetros, cielos que hay que proteger. Cuando trascendió, Vectron lo entrenó junto a Ares-X, y le dieron la órbita de Tsuki para patrullar.',
      'Su trabajo es simple: nada cae en la luna sin su permiso. Durante eras, nada cayó.',
    ]),
    StoryChapter('El cometa', [
      'Una noche pasó un cometa con alguien aferrado a la cola. Vanguard disparó, pero llegó tarde. El cometa se estrelló en la cara oscura y la luna entera tembló.',
      'Así llegó Celes. Fue la primera vez que algo cayó sin su permiso. Vanguard lo persigue desde entonces, más por vergüenza que por orden.',
    ]),
    StoryChapter('La segunda vez', [
      'La segunda vez fue peor. Desde la órbita vio a su antiguo comandante abrir la puerta del Caído Primigenio, y vio caer a Ares-X, su hermano de armas, sin poder bajar a tiempo.',
      'Ya no patrulla la órbita. Baja. Dice que un centinela que solo mira desde arriba no protege nada.',
    ]),
  ];

  static const vespera = <StoryChapter>[
    StoryChapter('El acero', [
      'En Asobi le gustaban los mundos de sigilo, donde ganar es que nadie te vea. Cuando trascendió, su piel se volvió violeta oscuro y su armadura de un acero que no refleja la luz. Así nadie la ve llegar.',
      'Malakor la contrató para cobrar las almas que le deben. Es la mejor en lo suyo. Casi.',
    ]),
    StoryChapter('Kaelen', [
      'En su primer encargo compartido, Kaelen le robó la presa. En el segundo, ella le salvó la vida. Se odian desde el primero. Se enamoraron en el segundo.',
      'No se lo dicen. Se pelean por cada encargo, y al final del día se sientan en el mismo tejado de algún mundo apagado, sin hablar.',
    ]),
    StoryChapter('La mentira', [
      'Sabe que Kaelen le mintió a Malakor: encontró a su hermana Kael y la dejó ir. Vespera no se lo contó a nadie.',
      'Si Malakor lo descubre, le van a ordenar cobrar el alma de Kaelen. Ella ya decidió qué va a hacer ese día. No se lo ha dicho a nadie, ni siquiera a él.',
    ]),
  ];

  static const vulkan = <StoryChapter>[
    StoryChapter('El aprendiz', [
      'En Asobi le gustaba desarmar los mundos para ver cómo funcionaban. Cuando trascendió, se hizo aprendiz de Gorgoroth, el yunque viviente, y aprendió a forjar mejor que nadie.',
      'Pero nunca le bastó con hacer cosas. Quería saber qué tenían adentro.',
    ]),
    StoryChapter('El rompehierro', [
      'Empezó a romper lo que su maestro forjaba. Al final de la guerra de las puertas rompió todas las armas de Gorgoroth, una por una, delante de los dos ejércitos. No tenían nada adentro.',
      'Los Usurpadores se dispersaron, porque nadie quiere pelear con armas que ya se rompieron una vez. Gorgoroth nunca lo perdonó.',
    ]),
    StoryChapter('Lo que quiere', [
      'Quiere romper el Trono. No para sentarse: para ver qué tiene adentro. Kael le contó que debajo hay una bóveda secreta, y desde entonces no piensa en otra cosa.',
      'Sabe que Gorgoroth quiere forjar algo irrompible con el fuego de Celes. Vulkan lo está esperando. Todavía no ha encontrado nada que no pueda romper.',
    ]),
  ];
}
