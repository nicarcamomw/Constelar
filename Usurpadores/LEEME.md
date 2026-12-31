# Usurpadores · arte original

De aquí salen los personajes de la app (`tool/import_usurpador.dart` los
recorta, también los de fondo beige, y los deja en `assets/usurpadores/`
como WebP sin pérdida: los mismos píxeles que un PNG, un tercio más livianos).
Estos originales no se tocan: son la fuente. Cada subcarpeta es una rareza;
para cambiar la de alguno, basta con moverlo de carpeta.

| Rareza | Cuántos | Quiénes |
|---|---|---|
| UL | 5 | Astraeus, Valthor, Nekros, Thanatos, Afelio |
| SSR | 9 | Celes, Aurelia, Lyra, Caelum, Malakor, Kargoth, Ignis-Vrak, Lilith, Valkan |
| SR | 12 | Vaelor, Ignis & Umbra, Kaelen (Pantera), Kitsune, Vectron, Midas, Kurogane, Pyros, Gorgoroth, Anselmo, Ironclad, Ragnar |
| R | 14 | Akane, Ares-X, Amaya, Jadkar, Kael, Kaida, Khora, Nerida, Ren, Tatsu, Sora, Vanguard, Vespera, Vulkan |

Criterio: más comunes abajo y pocos arriba; sube quien tiene escala cósmica
o divina y un diseño más imponente (halos, alas, galaxias).

## Notas
- **Celes** reemplaza a Getsumen (mismo arte). **Kael** es la Tejedora de
  Datos (antes Kaelen); Kaelen es el Acechador de la Pantera. **Kurogane**
  es el Puño de la Desintegración (llegó como "Kael", se renombró para no
  confundirlo con la Tejedora).
- Todos están en la app con su historia (`docs/HISTORIA.md`).
- **Bordes**: después de importar uno, `tool/usurpador_edges.py` le quita
  el borde claro punteado que el recorte por color deja junto al contorno
  negro (humo, fuego y chispas quedan igual); cómo correrlo está al inicio
  del script.
- **Afelio** lleva un paso más: `tool/afelio_calcina.py` le pone su fuego
  negro, dorado y violeta y deshace en ceniza el borde del manto. El blanco del
  pecho y de las palmas es luz: `tool/import_usurpador.dart` lo sabe (`_lights`).
- **Avatares**: `tool/usurpador_avatars.py` los recorta de estos originales
  (cada cara tiene medidos sus ojos y su mentón) y les quita el fondo con
  rembg; cómo correrlo está al inicio del script.
