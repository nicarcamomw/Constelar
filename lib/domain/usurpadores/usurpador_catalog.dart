import 'requirement.dart';
import 'usurpador.dart';

/// Constelar's Usurpadores. The art comes from the "Usurpadores Constelar"
/// folder through tool/import_usurpador.dart.
///
/// Writing rule (docs/CANON.md): the lore never says "jugar", "juego",
/// "partida" or "jugador". Controladores enter, cross and conquer worlds.
abstract final class UsurpadorCatalog {
  static const all = <Usurpador>[getsumen];

  static Usurpador? byId(String id) {
    for (final u in all) {
      if (u.id == id) return u;
    }
    return null;
  }

  static const getsumen = Usurpador(
    id: 'getsumen',
    kanji: '月面',
    name: 'Getsumen',
    epithet: 'El que cayó en la luna',
    rarity: Rarity.ssr,
    // "Nunca dejaba uno a medias": a world crossed to its last corner.
    requirements: [Requirement.seron(3000), Requirement.completos(1)],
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
        'En su frente quedó marcado el cráter del impacto. Lo llamaron Getsumen: cara de luna.',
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
            'lleva Getsumen en la cara es suyo, y él siempre dijo que no quiere venganza: quiere lo que '
            'es suyo. Ya envió a dos de sus Ultras a buscarlo. Ninguno ha vuelto.',
        'En el Trono, el Dios del Universo cuenta el Seron que llega a la luna, como cada noche. '
            'Ahora también cuenta a Getsumen, porque por sus grietas el Usurpador bebe Seron '
            'directamente de Tsuki, un poco cada noche. Y según la Ley del Trono, cada sorbo lo acerca.',
        'Los clanes no saben qué hacer con él. La Forja de Hierro quiere excavarle las grietas. Los '
            'Antiguos dicen que la luna recuerda su caída y que eso no es buena señal. La Corte del '
            'Zorro ya le mandó a alguien a ofrecerle un pacto, que él no contestó.',
        'Getsumen no se arrodilla ante ningún dios ni sirve a ningún clan. Camina sobre Tsuki como '
            'si fuera suya, porque en parte lo es. Y mira el Trono.',
        'Quedan tres fragmentos sueltos por los cráteres. Él no es el único Usurpador que los busca.',
      ]),
    ],
  );
}
