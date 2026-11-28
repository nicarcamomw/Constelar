import 'mask.dart';

/// Constelar's Usurpadores. The art comes from the "Mascaras Constelar"
/// folder through tool/import_mask.dart; the masks from Tsuki join in Fase 3.
abstract final class MaskCatalog {
  static const all = <Mask>[getsumen];

  static const getsumen = Mask(
    id: 'getsumen',
    kanji: '月面',
    name: 'Getsumen',
    epithet: 'El que cayó en la luna',
    rarity: MaskRarity.ssr,
    seron: 3000,
    hint: 'Hay quien no frenó al trascender.',
    lore: [
      'Fue un Controlador de Asobi que juntó tanto Seron que, al trascender, '
          'no supo frenar. Cruzó Constelar montado en un cometa y se estrelló contra Tsuki.',
      'El golpe lo fundió con la corteza de la luna. Su rostro es roca lunar, y por sus grietas '
          'sube el Seron que Tsuki guarda en lo más hondo: tan apretado que ya no brilla azul, '
          'sino como brasa.',
      'Su mitad izquierda quedó congelada por la cola del cometa. La derecha todavía arrastra '
          'la nebulosa por la que vino, con cristales de Seron que nunca terminaron de enfriarse. '
          'Las rocas que flotan a su alrededor son pedazos de Tsuki que arrancó al caer.',
      'En el centro de su frente está el cráter del impacto. Los clanes que pelean en Tsuki lo '
          'respetan y le temen: nadie ha tocado el Seron de la luna tan de cerca.',
    ],
  );
}
