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
| `cierres.py` | El último capítulo de cada Usurpador (`C`): cuándo se abre, título y texto |
| `lazos.py`, `lazosD.py`, `lazosE.py` | Los Lazos (`L`) |
| `duelos.py` | Los duelos (`D`): quiénes, quién ganó (o nadie), por qué y cómo fue |
| `hermandades.py` | Las hermandades (`H`): sus miembros y su historia |
| `mapa.py` | Calcula el lugar de cada uno en el mapa de lazos. Se corre aparte, solo al agregar un Lazo o un Usurpador |

`sunny1.py`, `sunny2.py`… son los tomos de la Crónica de Sunny. `build.py` los deja
listos para leer en `docs/sunny/`; entran a la app cuando estén los cinco
(`docs/sunny/PLAN.md`).

Para cambiar algo: edita el texto y corre

```
python3 tool/lore/build.py
```

Regla (docs/CANON.md): el lore nunca dice "jugar", "juego", "partida" ni
"jugador"; el script se detiene si aparece. Un Usurpador nuevo necesita su
entrada en `lib/domain/usurpadores/usurpador_catalog.dart` y su historia en
`usD.py`, y su cierre en `cierres.py` (el script verifica que coincidan).
