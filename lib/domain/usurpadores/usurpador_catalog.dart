import 'requirement.dart';
import 'usurpador.dart';
import 'usurpador_stories.dart';

/// Constelar's Usurpadores. The art comes from `Usurpadores/<rareza>/` through
/// tool/import_usurpador.dart (lossless WebP: full body and face).
///
/// Those of Tsuki ask for Seron and games, those of Sunny for Solen and what's
/// been watched (casa.dart); one already earned stays, whatever it asks now.
/// Requirements grow with rarity: R around 500–2.000 and one easy feat, SR
/// 3.000–6.000, SSR 9.000–16.000 (Celes, 8.000), UL 30.000 and up
/// with two feats (Thanatos, the last, 60.000). Their stories
/// (usurpador_stories.dart) weave into the Crónica
/// (lib/domain/lore/cronica.dart).
///
/// Writing rule (docs/CANON.md): the lore never says "jugar", "juego",
/// "partida" or "jugador". Controladores enter, cross and conquer worlds.
abstract final class UsurpadorCatalog {
  /// In the order they're usually earned: R first, the gods of Seron last.
  static const all = <Usurpador>[
    akane,
    aresX,
    amaya,
    jadkar,
    kael,
    kaida,
    khora,
    nerida,
    ren,
    tatsu,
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
    kurogane,
    pyros,
    gorgoroth,
    anselmo,
    ironclad,
    ragnar,
    celes,
    aurelia,
    lyra,
    caelum,
    malakor,
    kargoth,
    ignisVrak,
    lilith,
    valkan,
    astraeus,
    valthor,
    nekros,
    thanatos,
    afelio,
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
    requirements: [Requirement.solen(500), Requirement.vistas(1)],
    hasPortrait: true,
    hint: 'Se dobla, se corta y vuelve a desplegarse.',
    story: UsurpadorStories.akane,
  );

  static const aresX = Usurpador(
    id: 'ares_x',
    kanji: '紅衛',
    name: 'Ares-X',
    epithet: 'el Centinela Carmesí',
    rarity: Rarity.r,
    requirements: [
      Requirement.solen(800),
      Requirement.generoVisto('cienciaFiccion', 1),
    ],
    hasPortrait: true,
    hint: 'Vigila una puerta que nadie más recuerda.',
    story: UsurpadorStories.aresX,
  );

  static const amaya = Usurpador(
    id: 'amaya',
    kanji: '翡守',
    name: 'Amaya',
    epithet: 'la Guardiana de Jade',
    rarity: Rarity.r,
    requirements: [
      Requirement.seron(900),
      Requirement.genero('Mundo abierto', 1),
    ],
    hasPortrait: true,
    hint: 'Cuida una piedra que todavía recuerda una noche.',
    story: UsurpadorStories.amaya,
  );

  static const jadkar = Usurpador(
    id: 'jadkar',
    kanji: '翡槍',
    name: 'Jadkar',
    epithet: 'el Portador de la Lanza de Jade',
    rarity: Rarity.r,
    requirements: [
      Requirement.solen(1000),
      Requirement.generoVisto('accion', 1),
    ],
    hasPortrait: true,
    hint: 'Su lanza fue tallada de una sola piedra verde.',
    story: UsurpadorStories.jadkar,
  );

  static const kael = Usurpador(
    id: 'kael',
    kanji: '電織',
    name: 'Kael',
    epithet: 'la Tejedora de Datos',
    rarity: Rarity.r,
    requirements: [Requirement.seron(500), Requirement.estrellas(1)],
    hasPortrait: true,
    hint: 'Lee los hilos de datos que unen los mundos.',
    story: UsurpadorStories.kael,
  );

  static const kaida = Usurpador(
    id: 'kaida',
    kanji: '森霊',
    name: 'Kaida',
    epithet: 'la espíritu druida',
    rarity: Rarity.r,
    requirements: [
      Requirement.solen(1200),
      Requirement.generoVisto('aventura', 1),
    ],
    hasPortrait: true,
    hint: 'Donde pisa, el bosque recuerda que está vivo.',
    story: UsurpadorStories.kaida,
  );

  static const khora = Usurpador(
    id: 'khora',
    kanji: '屑拾',
    name: 'Khora',
    epithet: 'la Chatarrera',
    rarity: Rarity.r,
    requirements: [Requirement.solen(1200), Requirement.vistas(5)],
    hasPortrait: true,
    hint: 'Lo que otros tiran, ella lo enciende.',
    story: UsurpadorStories.khora,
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
    story: UsurpadorStories.nerida,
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
    story: UsurpadorStories.ren,
  );

  static const tatsu = Usurpador(
    id: 'tatsu',
    kanji: '炎守',
    name: 'Tatsu',
    epithet: 'la Guardiana del Fuego',
    rarity: Rarity.r,
    requirements: [
      Requirement.solen(1600),
      Requirement.generoVisto('animacion', 1),
    ],
    hasPortrait: true,
    hint: 'Pelea con el fuego que otros dejaron tirado.',
    story: UsurpadorStories.tatsu,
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
    story: UsurpadorStories.sora,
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
    story: UsurpadorStories.vanguard,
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
    story: UsurpadorStories.vespera,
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
    story: UsurpadorStories.vulkan,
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
    story: UsurpadorStories.vaelor,
  );

  static const ignisUmbra = Usurpador(
    id: 'ignis_umbra',
    kanji: '二面',
    name: 'Ignis & Umbra',
    epithet: 'el Acechador de Dos Caras',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(3200), Requirement.estrellas(4)],
    hasPortrait: true,
    hint: 'Una cara arde, la otra mira. Nunca se sabe cuál es la que habla.',
    story: UsurpadorStories.ignisUmbra,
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
    story: UsurpadorStories.kaelen,
  );

  static const kitsune = Usurpador(
    id: 'kitsune',
    kanji: '狐火',
    name: 'Kitsune',
    epithet: 'la Tejedora de Neón',
    rarity: Rarity.sr,
    requirements: [
      Requirement.solen(3500),
      Requirement.generoVisto('animacion', 3),
    ],
    hasPortrait: true,
    hint: 'Teje con la luz de ciudades que ya no existen.',
    story: UsurpadorStories.kitsune,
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
    story: UsurpadorStories.vectron,
  );

  static const midas = Usurpador(
    id: 'midas',
    kanji: '黄金',
    name: 'Midas',
    epithet: 'el Buscador de Oro',
    rarity: Rarity.sr,
    requirements: [
      Requirement.solen(4000),
      Requirement.generoVisto('crimen', 3),
    ],
    hasPortrait: true,
    hint: 'Busca un oro que no se toca: el Seron más puro.',
    story: UsurpadorStories.midas,
  );

  static const kurogane = Usurpador(
    id: 'kurogane',
    kanji: '崩拳',
    name: 'Kurogane',
    epithet: 'el Puño de la Desintegración',
    rarity: Rarity.sr,
    requirements: [Requirement.seron(4200), Requirement.genero('Lucha', 2)],
    hasPortrait: true,
    hint: 'Lo que toca su puño no muere: se suelta.',
    story: UsurpadorStories.kurogane,
  );

  static const pyros = Usurpador(
    id: 'pyros',
    kanji: '熔岩',
    name: 'Pyros',
    epithet: 'el Invocador de la Lava',
    rarity: Rarity.sr,
    requirements: [
      Requirement.solen(4500),
      Requirement.generoVisto('fantasia', 3),
    ],
    hasPortrait: true,
    hint: 'Lee en voz alta, y la tierra se abre.',
    story: UsurpadorStories.pyros,
  );

  static const gorgoroth = Usurpador(
    id: 'gorgoroth',
    kanji: '鉄床',
    name: 'Gorgoroth',
    epithet: 'el yunque viviente',
    rarity: Rarity.sr,
    requirements: [Requirement.solen(5000), Requirement.horasVistas(40)],
    hasPortrait: true,
    hint: 'Sobre él se forjaron armas que nunca volvieron.',
    story: UsurpadorStories.gorgoroth,
  );

  static const anselmo = Usurpador(
    id: 'anselmo',
    kanji: '毒鬼',
    name: 'Anselmo',
    epithet: 'el Tóxico',
    rarity: Rarity.sr,
    requirements: [
      Requirement.solen(5200),
      Requirement.generoVisto('comedia', 4),
    ],
    hasPortrait: true,
    hint: 'Respira lo que otros tiraron, y se ofende si se lo dicen.',
    story: UsurpadorStories.anselmo,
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
    story: UsurpadorStories.ironclad,
  );

  static const ragnar = Usurpador(
    id: 'ragnar',
    kanji: '鬼裂',
    name: 'Ragnar',
    epithet: 'el Desgarrador de Onis',
    rarity: Rarity.sr,
    requirements: [
      Requirement.solen(6000),
      Requirement.generoVisto('terror', 4),
    ],
    hasPortrait: true,
    hint: 'Los onis aprendieron a temerle a algo.',
    story: UsurpadorStories.ragnar,
  );

  static const aurelia = Usurpador(
    id: 'aurelia',
    kanji: '暁',
    name: 'Aurelia',
    epithet: 'la Guardiana del Alba',
    rarity: Rarity.ssr,
    requirements: [
      Requirement.solen(9000),
      Requirement.generoVisto('drama', 10),
    ],
    hasPortrait: true,
    hint: 'Cada amanecer de Asobi le debe algo.',
    story: UsurpadorStories.aurelia,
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
    story: UsurpadorStories.lyra,
  );

  static const caelum = Usurpador(
    id: 'caelum',
    kanji: '星詩',
    name: 'Caelum',
    epithet: 'el Poeta del Cosmos',
    rarity: Rarity.ssr,
    requirements: [
      Requirement.solen(11000),
      Requirement.generoVisto('romance', 5),
    ],
    hasPortrait: true,
    hint: 'Escribe versos con estrellas; cada uno que termina se apaga.',
    story: UsurpadorStories.caelum,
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
    story: UsurpadorStories.malakor,
  );

  static const kargoth = Usurpador(
    id: 'kargoth',
    kanji: '魂主',
    name: 'Kargoth',
    epithet: 'el Señor de las Almas',
    rarity: Rarity.ssr,
    requirements: [
      Requirement.solen(13000),
      Requirement.generoVisto('belica', 3),
    ],
    hasPortrait: true,
    hint: 'Los que se apagan con furia no se vuelven verdes.',
    story: UsurpadorStories.kargoth,
  );

  static const ignisVrak = Usurpador(
    id: 'ignis_vrak',
    kanji: '滓竜',
    name: 'Ignis-Vrak',
    epithet: 'el Coloso de Escoria',
    rarity: Rarity.ssr,
    requirements: [Requirement.solen(14000), Requirement.series(5)],
    hasPortrait: true,
    hint: 'Nació de lo que sobra cuando se funde un mundo.',
    story: UsurpadorStories.ignisVrak,
  );

  static const lilith = Usurpador(
    id: 'lilith',
    kanji: '冥織',
    name: 'Lilith',
    epithet: 'la Tejedora del Inframundo',
    rarity: Rarity.ssr,
    requirements: [Requirement.seron(15000), Requirement.genero('Terror', 3)],
    hasPortrait: true,
    hint: 'Teje hacia abajo, adonde nunca llegó una chispa.',
    story: UsurpadorStories.lilith,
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
    story: UsurpadorStories.valkan,
  );

  static const astraeus = Usurpador(
    id: 'astraeus',
    kanji: '星海',
    name: 'Astraeus',
    epithet: 'el Usurpador de las Estrellas infinitas',
    rarity: Rarity.ul,
    requirements: [
      Requirement.seron(30000),
      Requirement.estrellas(25),
      Requirement.completos(5),
    ],
    hasPortrait: true,
    hint: 'Hay quien no quiere el Trono de Tsuki, sino el cielo entero que lo rodea.',
    story: UsurpadorStories.astraeus,
  );

  static const valthor = Usurpador(
    id: 'valthor',
    kanji: '天怒',
    name: 'Valthor',
    epithet: 'el Tirano de la Furia Cósmica',
    rarity: Rarity.ul,
    requirements: [
      Requirement.solen(40000),
      Requirement.horasVistas(300),
      Requirement.series(10),
    ],
    hasPortrait: true,
    hint: 'Su furia no cabe en un mundo: por eso los quema de a uno.',
    story: UsurpadorStories.valthor,
  );

  static const nekros = Usurpador(
    id: 'nekros',
    kanji: '原堕',
    name: 'Nekros',
    epithet: 'el Caído Primigenio',
    rarity: Rarity.ul,
    requirements: [
      Requirement.seron(50000),
      Requirement.completos(10),
      Requirement.estrellas(30),
    ],
    hasPortrait: true,
    hint: 'Cayó antes que la Primera Cara, y nadie recuerda desde dónde.',
    story: UsurpadorStories.nekros,
  );

  static const thanatos = Usurpador(
    id: 'thanatos',
    kanji: '終歩',
    name: 'Thanatos',
    epithet: 'la Muerte Andante',
    rarity: Rarity.ul,
    requirements: [
      Requirement.solen(60000),
      Requirement.vistas(250),
      Requirement.series(15),
    ],
    hasPortrait: true,
    hint: 'Ningún reinado es eterno, y alguien tiene que ir a decírselo.',
    story: UsurpadorStories.thanatos,
  );

  /// Who lives in La Mancha, inside Sunny. He wants nobody to leave: what he
  /// asks for is stories seen to their end.
  static const afelio = Usurpador(
    id: 'afelio',
    kanji: '日蝕',
    name: 'Afelio',
    epithet: 'el Eclipse que no termina',
    rarity: Rarity.ul,
    requirements: [
      Requirement.solen(80000),
      Requirement.vistas(300),
      Requirement.series(25),
    ],
    hasPortrait: true,
    hint: 'Vive dentro del sol, lo más lejos de su luz que se puede estar.',
    story: UsurpadorStories.afelio,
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
    story: UsurpadorStories.celes,
  );
}
