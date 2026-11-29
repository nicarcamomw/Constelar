import 'requirement.dart';
import 'usurpador.dart';

/// Constelar's Usurpadores. The art comes from `Usurpadores/<rareza>/` through
/// tool/import_usurpador.dart (lossless WebP: full body and face).
///
/// Requirements grow with rarity: R around 500–2.000 Seron and one easy
/// feat, SR 3.000–6.000, SSR 9.000–16.000 (Celes, 8.000), UL 30.000 and up
/// with two feats. Stories are being written; a Usurpador with none says so.
///
/// Writing rule (docs/CANON.md): the lore never says "jugar", "juego",
/// "partida" or "jugador". Controladores enter, cross and conquer worlds.
abstract final class UsurpadorCatalog {
  /// In the order they're usually earned: R first, the gods of Seron last.
  static const all = <Usurpador>[
    akane,
    aresX,
    jadkar,
    kael,
    kaida,
    khora,
    nerida,
    ren,
    sora,
    vanguard,
    vespera,
    vulkan,
    vaelor,
    ignisUmbra,
    kaelen,
    kitsune,
    vectron,
    midas,
    pyros,
    gorgoroth,
    ironclad,
    ragnar,
    celes,
    aurelia,
    lyra,
    caelum,
    malakor,
    ignisVrak,
    valkan,
    astraeus,
    valthor,
    nekros,
  ];

  static Usurpador? byId(String id) {
    for (final u in all) {
      if (u.id == id) return u;
    }
    return null;
  }

  static const akane = Usurpador(
    id: 'akane',
    kanji: '紙影',
    name: 'Akane',
    epithet: 'la Sombra de Papel',
    rarity: Rarity.r,
    requirements: [Requirement.seron(500), Requirement.estrellas(1)],
    hasPortrait: true,
    hint: 'Se dobla, se corta y vuelve a desplegarse.',
  );

  static const aresX = Usurpador(
    id: 'ares_x',
    kanji: '紅衛',
    name: 'Ares-X',
    epithet: 'el Centinela Carmesí',
    rarity: Rarity.r,
    requirements: [Requirement.seron(800), Requirement.horas(20)],
    hasPortrait: true,
    hint: 'Vigila una puerta que nadie más recuerda.',
  );

  static const jadkar = Usurpador(
    id: 'jadkar',
    kanji: '翡槍',
    name: 'Jadkar',
    epithet: 'el Portador de la Lanza de Jade',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1000), Requirement.genero('Acción', 1)],
    hasPortrait: true,
    hint: 'Su lanza fue tallada de una sola piedra verde.',
  );

  static const kael = Usurpador(
    id: 'kael',
    kanji: '電織',
    name: 'Kael',
    epithet: 'la Tejedora de Datos',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1000), Requirement.horas(30)],
    hasPortrait: true,
    hint: 'Lee los hilos de datos que unen los mundos.',
  );

  static const kaida = Usurpador(
    id: 'kaida',
    kanji: '森霊',
    name: 'Kaida',
    epithet: 'la espíritu druida',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1200), Requirement.genero('Aventura', 1)],
    hasPortrait: true,
    hint: 'Donde pisa, el bosque recuerda que está vivo.',
  );

  static const khora = Usurpador(
    id: 'khora',
    kanji: '屑拾',
    name: 'Khora',
    epithet: 'la Chatarrera',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1200), Requirement.estrellas(2)],
    hasPortrait: true,
    hint: 'Lo que otros tiran, ella lo enciende.',
  );

  static const nerida = Usurpador(
    id: 'nerida',
    kanji: '礁影',
    name: 'Nerida',
    epithet: 'la Sombra de los Arrecifes',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1500), Requirement.horasEnUno(15)],
    hasPortrait: true,
    hint: 'Canta bajo el agua para que los arrecifes la escondan.',
  );

  static const ren = Usurpador(
    id: 'ren',
    kanji: '浪人',
    name: 'Ren',
    epithet: 'el Ronin de la Chatarra',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1500), Requirement.genero('Indie', 1)],
    hasPortrait: true,
    hint: 'Sin señor y sin espada nueva, sigue su camino.',
  );

  static const sora = Usurpador(
    id: 'sora',
    kanji: '彩窓',
    name: 'Sora',
    epithet: 'la Custodia de los Vitrales',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1800), Requirement.genero('Puzzle', 1)],
    hasPortrait: true,
    hint: 'Guarda la luz que pasa por los vitrales rotos.',
  );

  static const vanguard = Usurpador(
    id: 'vanguard',
    kanji: '軌衛',
    name: 'Vanguard',
    epithet: 'el Centinela de Órbita',
    rarity: Rarity.r,
    requirements: [Requirement.seron(1800), Requirement.genero('Shooter', 1)],
    hasPortrait: true,
    hint: 'Patrulla la órbita para que nada caiga sin permiso.',
  );

  static const vespera = Usurpador(
    id: 'vespera',
    kanji: '鋼影',
    name: 'Vespera',
    epithet: 'la Sombra de Acero',
    rarity: Rarity.r,
    requirements: [Requirement.seron(2000), Requirement.estrellas(3)],
    hasPortrait: true,
    hint: 'Su acero no brilla: así nadie la ve llegar.',
  );

  static const vulkan = Usurpador(
    id: 'vulkan',
    kanji: '鉄砕',
    name: 'Vulkan',
    epithet: 'el Rompehierro',
    rarity: Rarity.r,
    requirements: [Requirement.seron(2000), Requirement.horas(50)],
    hasPortrait: true,
    hint: 'Rompe el hierro para ver qué hay dentro.',
  );

  static const vaelor = Usurpador(
    id: 'vaelor',
    kanji: '血祭',
    name: 'Vaelor',
    epithet: 'el Clérigo del Sacrificio',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(3000), Requirement.horasEnUno(40)],
    hasPortrait: true,
    hint: 'Todo lo que pide, lo paga primero con su propia sangre.',
  );

  static const ignisUmbra = Usurpador(
    id: 'ignis_umbra',
    kanji: '二面',
    name: 'Ignis & Umbra',
    epithet: 'el Acechador de Dos Caras',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(3200), Requirement.estrellas(4)],
    hasPortrait: true,
    hint: 'Una cara arde, la otra mira. Nunca sabes cuál te habla.',
  );

  static const kaelen = Usurpador(
    id: 'kaelen',
    kanji: '黒豹',
    name: 'Kaelen',
    epithet: 'el Acechador de la Pantera',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(3500), Requirement.genero('Acción', 3)],
    hasPortrait: true,
    hint: 'Se mueve entre las sombras como si fueran suyas.',
  );

  static const kitsune = Usurpador(
    id: 'kitsune',
    kanji: '狐火',
    name: 'Kitsune',
    epithet: 'la Tejedora de Neón',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(3500), Requirement.genero('Indie', 3)],
    hasPortrait: true,
    hint: 'Teje con la luz de ciudades que ya no existen.',
  );

  static const vectron = Usurpador(
    id: 'vectron',
    kanji: '虚巨',
    name: 'Vectron',
    epithet: 'el Titán de Vacío',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(4000), Requirement.genero('Shooter', 2)],
    hasPortrait: true,
    hint: 'Del vacío vino, y al vacío quiere devolverlo todo.',
  );

  static const midas = Usurpador(
    id: 'midas',
    kanji: '黄金',
    name: 'Midas',
    epithet: 'el Buscador de Oro',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(4000), Requirement.horas(150)],
    hasPortrait: true,
    hint: 'Busca un oro que no se toca: el Seron más puro.',
  );

  static const pyros = Usurpador(
    id: 'pyros',
    kanji: '熔岩',
    name: 'Pyros',
    epithet: 'el Invocador de la Lava',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(4500), Requirement.genero('RPG', 2)],
    hasPortrait: true,
    hint: 'Lee en voz alta, y la tierra se abre.',
  );

  static const gorgoroth = Usurpador(
    id: 'gorgoroth',
    kanji: '鉄床',
    name: 'Gorgoroth',
    epithet: 'el yunque viviente',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(5000), Requirement.horasEnUno(60)],
    hasPortrait: true,
    hint: 'Sobre él se forjaron armas que nunca volvieron.',
  );

  static const ironclad = Usurpador(
    id: 'ironclad',
    kanji: '灰塁',
    name: 'Ironclad',
    epithet: 'el Bastión de Ceniza',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(5500), Requirement.estrellas(6)],
    hasPortrait: true,
    hint: 'Ningún golpe lo derribó; el fuego solo lo volvió ceniza.',
  );

  static const ragnar = Usurpador(
    id: 'ragnar',
    kanji: '鬼裂',
    name: 'Ragnar',
    epithet: 'el Desgarrador de Onis',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(6000), Requirement.genero('Terror', 2)],
    hasPortrait: true,
    hint: 'Los onis aprendieron a temerle a algo.',
  );

  static const aurelia = Usurpador(
    id: 'aurelia',
    kanji: '暁',
    name: 'Aurelia',
    epithet: 'la Guardiana del Alba',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(9000), Requirement.completos(2)],
    hasPortrait: true,
    hint: 'Cada amanecer de Asobi le debe algo.',
  );

  static const lyra = Usurpador(
    id: 'lyra',
    kanji: '天祈',
    name: 'Lyra',
    epithet: 'la Clérigo del Firmamento',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(10000), Requirement.estrellas(10)],
    hasPortrait: true,
    hint: 'Reza a un cielo que no responde, y aun así la escucha.',
  );

  static const caelum = Usurpador(
    id: 'caelum',
    kanji: '星詩',
    name: 'Caelum',
    epithet: 'el Poeta del Cosmos',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(11000), Requirement.genero('Narrativo', 2)],
    hasPortrait: true,
    hint: 'Escribe versos con estrellas; cada uno que termina se apaga.',
  );

  static const malakor = Usurpador(
    id: 'malakor',
    kanji: '魂機',
    name: 'Malakor',
    epithet: 'el Tecnomante de las Almas',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(12000), Requirement.horasEnUno(100)],
    hasPortrait: true,
    hint: 'Guarda almas como otros guardan monedas.',
  );

  static const ignisVrak = Usurpador(
    id: 'ignis_vrak',
    kanji: '滓竜',
    name: 'Ignis-Vrak',
    epithet: 'el Coloso de Escoria',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(14000), Requirement.genero('Soulslike', 2)],
    hasPortrait: true,
    hint: 'Nació de lo que sobra cuando se funde un mundo.',
  );

  static const valkan = Usurpador(
    id: 'valkan',
    kanji: '黒怒',
    name: 'Valkan',
    epithet: 'el Paladín de la Ira Negra',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(16000), Requirement.estrellas(15)],
    hasPortrait: true,
    hint: 'Juró proteger, y su ira terminó siendo su escudo.',
  );

  static const astraeus = Usurpador(
    id: 'astraeus',
    kanji: '星海',
    name: 'Astraeus',
    epithet: 'el Usurpador de las Estrellas infinitas',
    rarity: Rarity.ul,
    requirements: [Requirement.seron(30000), Requirement.estrellas(25), Requirement.completos(5)],
    hasPortrait: true,
    hint: 'Hay quien no quiere el Trono de Tsuki, sino el cielo entero que lo rodea.',
  );

  static const valthor = Usurpador(
    id: 'valthor',
    kanji: '天怒',
    name: 'Valthor',
    epithet: 'el Tirano de la Furia Cósmica',
    rarity: Rarity.ul,
    requirements: [Requirement.seron(40000), Requirement.horas(600), Requirement.horasEnUno(150)],
    hasPortrait: true,
    hint: 'Su furia no cabe en un mundo: por eso los quema de a uno.',
  );

  static const nekros = Usurpador(
    id: 'nekros',
    kanji: '原堕',
    name: 'Nekros',
    epithet: 'el Caído Primigenio',
    rarity: Rarity.ul,
    requirements: [Requirement.seron(50000), Requirement.completos(10), Requirement.estrellas(30)],
    hasPortrait: true,
    hint: 'Cayó antes que la Primera Cara, y nadie recuerda desde dónde.',
  );

  /// Was Getsumen: the same art, now Celes. Earned trophies and avatars
  /// moved over in schema 5.
  static const celes = Usurpador(
    id: 'celes',
    kanji: '月蝕',
    name: 'Celes',
    epithet: 'el corrompido',
    rarity: Rarity.ssr,
    // "Nunca dejaba uno a medias": a world crossed to its last corner.
    requirements: [Requirement.seron(8000), Requirement.completos(1)],
    hasPortrait: true,
    hint: 'Hay quien no supo frenar al trascender.',
    story: [
      StoryChapter('El Controlador', [
        'Antes de tener nombre fue un Controlador de Asobi. Cruzaba mundos uno detrás de otro, '
            'noche tras noche, y tenía una costumbre que los demás no entendían: nunca dejaba uno a '
            'medias. Si entraba a un mundo, lo recorría hasta su último rincón.',
        'Cada mundo que terminaba soltaba Seron, y ese Seron subía por el vacío hasta Tsuki, como '
            'sube el de todos los Controladores. Él no lo sabía. Nadie en Asobi lo sabe.',
        'Hasta que una noche juntó tanto que su cuerpo dejó de pesar. El suelo se le fue de los pies '
            'y el cielo de Asobi se abrió como una puerta. Había trascendido.',
      ]),
      StoryChapter('La Ley del Trono', [
        'Lo primero que entiende quien trasciende es hacia dónde va todo el Seron del universo: a '
            'Tsuki, la luna del centro de Constelar. Y lo segundo es la ley que la gobierna, escrita '
            'con sangre por la Runa de Sangre en una sola línea: «El Trono pertenece a quien sostenga '
            'más Seron. Ningún reinado es eterno.»',
        'Quien se sienta en el Trono controla Tsuki. Y quien controla Tsuki controla Constelar '
            'entero: cada estrella, cada mundo, cada cielo.',
        'Él decidió que ese sería él. En Tsuki tienen un nombre para los que llegan desde Asobi con '
            'esa idea en la cabeza: Usurpadores.',
      ]),
      StoryChapter('El cometa', [
        'Los Usurpadores aprenden a moverse por Constelar a saltos cortos, gastando Seron en cada '
            'uno, con la paciencia de quien cruza un océano nadando. Él no tuvo paciencia.',
        'Encontró un cometa que bajaba hacia el centro del universo, se aferró a su cola y lo dejó '
            'arrastrarlo. Cruzó en una noche lo que a otros les toma eras. El frío de la cola le quemó '
            'medio cuerpo, y la nebulosa que atravesó se le pegó al otro medio. No le importó.',
        'Lo único que no calculó fue cómo frenar.',
      ]),
      StoryChapter('La caída', [
        'Se estrelló contra la cara oscura de Tsuki con tanta fuerza que la luna entera tembló. Los '
            'Antiguos dicen que fue la primera vez desde la Caída.',
        'Cayó en un cráter sin nombre, y en ese cráter había algo esperando. Cuando la Primera Cara '
            'cayó del Trono hace eras, su rostro se rompió, y cuatro pedazos rodaron por los cráteres. '
            'Nadie supo nunca qué fue de ellos. Uno estaba ahí.',
        'El golpe lo fundió con la corteza de la luna y con ese fragmento. Desde entonces su rostro '
            'es blanco y liso como la luna llena, igual que fue el de la Primera Cara, y por sus '
            'grietas sube el fuego cósmico que ella se tragó, mezclado con el Seron más hondo de Tsuki. '
            'Por eso no brilla azul, sino como brasa.',
        'En su frente quedó marcado el cráter del impacto. En Tsuki lo llamaron Celes, el corrompido: el que la luna '
            'se tragó y devolvió cambiado.',
      ]),
      StoryChapter('Lo que lleva', [
        'Su lado izquierdo es hielo del vacío que nunca se derrite: hombrera, brazo y capa quedaron '
            'congelados por la cola del cometa. El bastón que empuña es lo que quedó del cometa mismo, '
            'retorcido y frío, con un remolino de estrellas atrapado en la punta.',
        'Su lado derecho todavía arrastra la nebulosa por la que vino. Su túnica es cielo abierto, '
            'con galaxias que giran despacio entre los pliegues, y en su hombro crecen cristales de '
            'Seron que nunca terminaron de enfriarse.',
        'En la palma alza una galaxia pequeña, encendida en el centro. Es el último mundo que cruzó '
            'en Asobi, encogido hasta caberle en la mano. Lo lleva consigo para no olvidar de dónde '
            'viene, ni para qué vino.',
      ]),
      StoryChapter('Lo que quiere', [
        'En la cara oscura, el Dios Caído sintió despertar el fragmento esa misma noche. Lo que '
            'lleva Celes en la cara es suyo, y él siempre dijo que no quiere venganza: quiere lo que '
            'es suyo. Ya envió a dos de sus Ultras a buscarlo. Ninguno ha vuelto.',
        'En el Trono, el Dios del Universo cuenta el Seron que llega a la luna, como cada noche. '
            'Ahora también cuenta a Celes, porque por sus grietas el Usurpador bebe Seron '
            'directamente de Tsuki, un poco cada noche. Y según la Ley del Trono, cada sorbo lo acerca.',
        'Los clanes no saben qué hacer con él. La Forja de Hierro quiere excavarle las grietas. Los '
            'Antiguos dicen que la luna recuerda su caída y que eso no es buena señal. La Corte del '
            'Zorro ya le mandó a alguien a ofrecerle un pacto, que él no contestó.',
        'Celes no se arrodilla ante ningún dios ni sirve a ningún clan. Camina sobre Tsuki como '
            'si fuera suya, porque en parte lo es. Y mira el Trono.',
        'Quedan tres fragmentos sueltos por los cráteres. Él no es el único Usurpador que los busca.',
      ]),
    ],
  );
}
