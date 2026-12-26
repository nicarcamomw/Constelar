// The brotherhoods: groups whose story opens with all of them earned.
// Written by tool/lore/build.py from tool/lore/hermandades.py.
import '../usurpadores/usurpador.dart';

abstract final class Hermandades {
  static Hermandad? byId(String id) {
    for (final h in all) {
      if (h.id == id) return h;
    }
    return null;
  }

  static List<Hermandad> of(String usurpador) => [
    for (final h in all)
      if (h.members.contains(usurpador)) h,
  ];

  static const all = <Hermandad>[
    Hermandad(
      id: 'la-puerta',
      members: ['valkan', 'ironclad', 'ren', 'lyra'],
      line: 'Los que sirvieron al Trono antes de saber lo que había debajo.',
      chapter: StoryChapter('La puerta', [
        'Hubo una época en que cenaban juntos. Era una mesa pequeña, en el cuarto de guardia de la puerta mayor, y siempre sobraba un plato porque Valkan contaba también al que estaba de turno.',
        'Ironclad no hablaba. Lyra bendecía el pan, y Ren, que acababa de llegar y tenía hambre de años, ya se había comido el suyo antes de que terminara la oración. Valkan fingía enojarse. Después partía el propio por la mitad y le pasaba la parte más grande.',
        'No discutían sobre el dios. Cada uno creía en él a su manera: Valkan con la espada, Lyra con la voz, Ironclad con la espalda. Ren no creía en el dios. Creía en ellos.',
        'La mesa se rompió la noche en que Valkan partió solo hacia la puerta del primero. Nadie volvió a poner los platos. Cada uno descubrió por su cuenta que el Trono les había mentido, y cada uno se quedó con esa vergüenza a solas, pensando que los otros lo odiarían por haber creído.',
        'Mucho después de la guerra, Ren encontró la mesa entre los escombros. Le faltaba una pata. Khora se la arregló. La puso junto a la puerta mayor, donde quedaba la ceniza de Ironclad, y mandó a decir a los otros dos que había cena.',
        'Vinieron. Lyra bendijo el pan. Pusieron cuatro platos, y el cuarto lo dejaron sobre la ceniza. Nadie habló durante un buen rato. Entonces Valkan partió el suyo por la mitad y le pasó a Ren la parte más grande.',
      ], after: 58),
    ),
    Hermandad(
      id: 'el-taller',
      members: ['khora', 'ren', 'ares_x', 'anselmo', 'vanguard'],
      line: 'Cosas rotas que nadie fue a buscar, arreglándose unas a otras.',
      chapter: StoryChapter('El taller', [
        'En el taller de Khora hay una regla escrita con tiza sobre la puerta: «Aquí nadie sobra». Ella dice que se refiere a los tornillos.',
        'Ren llegó por una espada que no estaba rota. Anselmo llegó por un tornillo que murmuraba. Vanguard llegó por vergüenza, con una pieza de su propia armadura en la mano, y pasó tres noches de pie en la puerta porque nadie le había dicho que podía entrar. Ares-X llegó en un saco.',
        'Ninguno es bueno para lo mismo. Ren carga. Anselmo afloja el óxido con el aliento, siempre que alguien abra antes la ventana. Vanguard calcula. Tarda una tarde entera en decidir dónde va una pieza y tiene razón todas las veces. Khora suelda, y mientras suelda canta, y mientras canta se olvida de comer. Por eso alguien deja un plato junto a la mesa. Los cuatro niegan ser quien lo deja.',
        'Cuando Ares-X abrió los ojos, lo primero que hizo fue preguntar cuál era su puesto. Se miraron entre ellos. Nadie había pensado en eso.',
        '«Ahí», dijo Khora, y le señaló un banco. «Siéntate.»',
        '«¿Qué vigilo?»',
        '«Nada. Es que está listo el almuerzo.»',
        'Tardó un tiempo en entender la orden. Pero en Constelar no se conoce a otro centinela que haya cumplido una con tanto cuidado.',
      ], after: 46),
    ),
    Hermandad(
      id: 'las-mascaras-de-zorro',
      members: ['kitsune', 'thanatos', 'tatsu', 'lilith'],
      line: 'Hay un trato que se paga llevando la cara de otra. Ellos son los que lo aceptaron.',
      chapter: StoryChapter('Las máscaras de zorro', [
        'Se juntan una vez al año en una ciudad de neón, en la azotea más alta. No es una ceremonia. Kitsune invita, y a Kitsune es difícil decirle que no.',
        'Hay una mesa baja con cuatro cojines. Thanatos no cabe en el suyo, así que se sienta en el suelo, y la azotea cruje. Tatsu llega saltando desde la calle de al lado. Lilith llega desde abajo, con el hilo rojo enrollado en la muñeca y tierra de un sitio que nadie más conoce. Los tres se quitan la máscara y la ponen boca arriba en la mesa.',
        'Kitsune no se quita la suya.',
        'Cada año Tatsu le pregunta qué les va a cobrar. Cada año ella responde que todavía no. Lilith sospecha que lo que Kitsune quería ya lo tiene: gente que venga. Se lo dijo una vez, en voz baja, sirviéndole té. Kitsune dejó caer la taza, y a Kitsune nunca se le cae nada.',
        'Thanatos no habla en esas reuniones. Mira las ventanas encendidas, una por una. Cuando se va, las cuenta otra vez desde la calle, para asegurarse de que sigan todas.',
        'Un año preguntaron para quién era la máscara que estaba colgada junto a la puerta, sin estrenar. Kitsune la miró un momento, como si se le hubiera olvidado que estaba ahí.',
        '«Para el que falta», dijo.',
      ], after: null),
    ),
    Hermandad(
      id: 'los-hijos-del-fuego',
      members: ['valthor', 'ignis_vrak', 'ragnar', 'jadkar', 'tatsu'],
      line: 'El fuego del rey los marcó a todos: al que quemó, al quemado y a los que vinieron después.',
      chapter: StoryChapter('Los hijos del fuego', [
        'Todo empezó con una sola espada. Valthor la llevaba. Ignis-Vrak nació de lo que ella quemó. Los onis salieron de las brasas que iba dejando, y Ragnar se llenó las garras de ellos. Jadkar talló su lanza en la piedra donde había salpicado ese mismo fuego. Y Tatsu cayó descalza en medio del incendio y se puso a barrer.',
        'No son amigos. Durante eras quisieron matarse, y casi todos tenían motivos.',
        'Pero hay una noche, cuando ha pasado la guerra, en que el mundo a medio quemar de Valthor empieza a arder más fuerte de lo normal. Él solo no puede con las llamas. Tatsu va, porque siempre va. Ragnar siente el tirón en las garras y aparece con los suyos. Jadkar clava la lanza en la línea, y el fuego, que la reconoce, se detiene a mirarla.',
        'El último en llegar es el coloso. Se queda en lo alto de una colina, y todos dejan de moverse. Es el que más razones tiene para dejar que aquello arda.',
        'Ignis-Vrak baja despacio. Camina entre las llamas, que no le hacen nada, se tumba de costado a lo largo de la línea y forma un muro con su propio cuerpo.',
        '«Es el mundo de alguien», dice.',
        'Amanece y la mitad verde sigue ahí. Están los cinco sentados en la hierba, negros de hollín, sin saber de qué hablar. Tatsu saca un pan. Está quemado. Es lo más gracioso que les ha pasado a todos en eras.',
      ], after: 58),
    ),
    Hermandad(
      id: 'los-centinelas',
      members: ['vectron', 'vanguard', 'ares_x'],
      line: 'Un comandante y los dos soldados que entrenó.',
      chapter: StoryChapter('Los centinelas', [
        'Vectron les enseñó tres cosas. A no dormirse. A no moverse de su puesto. A no preguntar qué protegían.',
        'La tercera no se la había enseñado nadie a él. La inventó una noche, porque Vanguard, que era nuevo, le había preguntado qué había del otro lado de la órbita, y él no lo sabía. Le dio vergüenza admitirlo. Le contestó que un centinela no pregunta, y sonó tan bien que lo siguió repitiendo.',
        'Con los años, esa frase abrió una puerta. Ares-X vigiló a ciegas algo que debía haber sabido. Vanguard miró desde arriba sin entender lo que veía. Y Vectron, que nunca reconoció que él también tenía preguntas, se fue a hacérselas al único que siempre contesta, que es el Vacío.',
        'Quedan dos. Hacen guardia en la puerta de un taller, uno a cada lado, y se pasan la noche haciéndose preguntas. Por qué la nieve no pesa. Quién le puso nombre a la hierba. Si él todavía los oirá.',
        'A la última no le han encontrado respuesta. Pero dejan siempre un sitio libre entre los dos, del ancho de un hombre con armadura.',
      ], after: 55),
    ),
    Hermandad(
      id: 'los-del-banco',
      members: ['malakor', 'kaelen', 'vespera'],
      line: 'Un banco de almas y los dos que cobraban en su nombre.',
      chapter: StoryChapter('Los del banco', [
        'Malakor pagaba los viernes. Dejaba el sobre en la mesa, sin mirarlos, y anotaba la cifra en un libro. Kaelen contaba lo suyo delante de él para molestarlo. Vespera nunca lo contaba.',
        'Los dos creían que era un hombre sin nada adentro. Lo creyeron hasta que una noche llegaron antes de hora y lo oyeron hablar. Estaba en la bóveda, de espaldas, con una lámpara, caminando entre las jaulas. Les decía buenas noches a las almas. A todas, por su nombre. Tardaba horas.',
        'Se fueron sin hacer ruido y no lo comentaron, pero desde entonces Vespera empezó a traerlas con más cuidado.',
        'Cuando el banco se abrió y las almas se fueron, Malakor se quedó de pie entre las jaulas vacías con el libro en la mano. Kaelen y Vespera estaban en la puerta. Ya no tenían amo. Podían irse, o cobrarse lo que les debía, que era mucho.',
        'Vespera entró, recogió la lámpara del suelo y la encendió. Kaelen puso una silla.',
        '«Es viernes», dijo.',
        'Malakor lo miró sin entender. Kaelen dejó un sobre en la mesa. Adentro no había nada, salvo una lista de nombres, escrita con dos letras distintas. Eran todos los que habían visto llegar bien a donde iban.',
      ], after: 47),
    ),
  ];
}

/// Three or more Usurpadores with a story of their own.
class Hermandad {
  const Hermandad({
    required this.id,
    required this.members,
    required this.line,
    required this.chapter,
  });
  final String id;
  final List<String> members;

  /// What makes them one, in a line.
  final String line;

  /// Its name and its story. `after`, when it has one, is the chapter of the
  /// Crónica that has to be lit first.
  final StoryChapter chapter;

  int earnedOf(Iterable<String> earned) =>
      members.where(earned.toSet().contains).length;

  bool openWith(Iterable<String> earned) => earnedOf(earned) == members.length;
}
