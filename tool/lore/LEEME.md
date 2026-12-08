# Generador del lore

Los textos de la historia viven aquí, en Python (una lista por tomo, por
Usurpador y por Lazo), y `build.py` los convierte en el código de la app y en
`docs/HISTORIA.md`.

| Archivo | Qué tiene |
|---|---|
| `ext1.py` … `ext5.py` | Tomos I a V de la Crónica (`T`) |
| `ext6.py` | Tomos VI y VII (`T6`, `T7`) |
| `ext7.py` | Tomos VIII, IX y X (`T8`, `T9`, `T10`) |
| `usA.py` … `usD.py` | La historia de cada Usurpador (`S`, por id en camelCase) |
| `lazos.py`, `lazosD.py` | Los Lazos (`L`) |

Para cambiar algo: edita el texto y corre

```
python3 tool/lore/build.py
```

Regla (docs/CANON.md): el lore nunca dice "jugar", "juego", "partida" ni
"jugador"; el script se detiene si aparece. Un Usurpador nuevo necesita su
entrada en `lib/domain/usurpadores/usurpador_catalog.dart` y su historia en
`usD.py` (el script verifica que coincidan).
