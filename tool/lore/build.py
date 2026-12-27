# Regenerates the lore from the texts in this folder:
#   lib/domain/lore/cronica.dart            <- ext1..ext7.py (the 10 tomes)
#   lib/domain/usurpadores/usurpador_stories.dart <- usA..usD.py, casas.py, cierres.py
#   lib/domain/lore/lazos.dart              <- lazos.py + lazosD.py
#   lib/domain/lore/duelos.dart             <- duelos.py
#   lib/domain/lore/hermandades.dart        <- hermandades.py
#   docs/HISTORIA.md                        <- all of it, to read
#   lib/domain/lore/cronica_sunny.dart      <- sunny1..sunny5.py (its 5 tomes)
#   docs/sunny/CRONICA_SUNNY_TOMO_*.md      <- the same, to read
# Run from anywhere:  python3 tool/lore/build.py
# And docs/sunny/AFELIO.md <- afelio.py, who waits for his drawing.
# It refuses any text with "jugar", "juego", "partida" or "jugador".
import sys,re,runpy,os,subprocess
L=os.path.dirname(os.path.abspath(__file__))
os.chdir(os.path.join(L,'..','..'))  # the repo root
tomos=[runpy.run_path(f'{L}/ext{i}.py')['T'] for i in range(1,6)]
_e6=runpy.run_path(f'{L}/ext6.py'); _e7=runpy.run_path(f'{L}/ext7.py')
tomos+=[_e6['T6'],_e6['T7'],_e7['T8'],_e7['T9'],_e7['T10']]
LAZOS=[z for f in ('lazos','lazosD','lazosE') for z in runpy.run_path(f'{L}/{f}.py')['L']]
CIERRES=runpy.run_path(f'{L}/cierres.py')['C']  # id -> (Crónica chapter, title, paragraphs)
CASAS=runpy.run_path(f'{L}/casas.py')['C']  # id -> (Crónica de Sunny chapter, title, paragraphs)
bad=re.compile(r'\b(jug\w*|juegos?|partidas?)\b',re.I)
# Words of one country only: the lore is in neutral Spanish.
regional=re.compile(r'\b(ampolletas?|chic[oa]s?|vereda|apuro|apurad[oa]s?|prendid[oa]s?|parad[oa]|chuec[oa]s?|pasto|recién entonces|de a un[oa])\b',re.I)
def check(s):
    assert not bad.search(s), s
    assert not regional.search(s), (regional.search(s)[0], s)
def q(s):
    check(s)
    return "'"+s.replace('\\','\\\\').replace("'","\\'").replace('$','\\$')+"'"
def write_tomos(p,tomos):
    out=[]
    for t in tomos:
        assert len(t['chapters'])==6
        out.append(f"    Tomo(\n      numeral: {q(t['numeral'])},\n      title: {q(t['title'])},\n      subtitle: {q(t['subtitle'])},\n      chapters: [")
        for title,ps in t['chapters']:
            out.append(f"        StoryChapter({q(title)}, [")
            out+= [f"          {q(x)}," for x in ps]
            out.append("        ]),")
        out.append("      ],\n    ),")
    s=open(p).read(); i=s.index('  static const tomos = <Tomo>[')
    open(p,'w').write(s[:i]+'  static const tomos = <Tomo>[\n'+'\n'.join(out)+'\n  ];\n}\n')
write_tomos('lib/domain/lore/cronica.dart',tomos)
SUNNY=[runpy.run_path(f'{L}/sunny{k}.py')['T'] for k in range(1,6)]
write_tomos('lib/domain/lore/cronica_sunny.dart',SUNNY)


# Usurpador stories from usA/usB/usC.py.
US={}
for f in ('usA','usB','usC','usD'):
    US.update(runpy.run_path(f'{L}/{f}.py')['S'])
ids=re.findall(r"story: UsurpadorStories\.(\w+)",open('lib/domain/usurpadores/usurpador_catalog.dart').read())
assert sorted(ids)==sorted(US)==sorted(CIERRES), set(ids)^set(US)^set(CIERRES)
assert all(1<=c[0]<=60 for c in CIERRES.values())
assert len(CASAS)==18 and set(CASAS)<set(US) and all(1<=c[0]<=30 for c in CASAS.values())
d=["// Each Usurpador's own story, woven into the Crónica (lib/domain/lore).","//",
"// Writing rule (docs/CANON.md): the lore never says \"jugar\", \"juego\",","// \"partida\" or \"jugador\". Every power has an origin (the laws of Seron).",
"import 'usurpador.dart';","","abstract final class UsurpadorStories {"]
for k in ids:
    d.append(f"  static const {k} = <StoryChapter>[")
    for title,ps in US[k]:
        d.append(f"    StoryChapter({q(title)}, [")
        d+=[f"      {q(x)}," for x in ps]
        d.append("    ]),")
    if k in CASAS:
        on_wall,title,ps=CASAS[k]
        d.append(f"    StoryChapter({q(title)}, [")
        d+=[f"      {q(x)}," for x in ps]
        d.append(f"    ], afterSunny: {on_wall}),")
    after,title,ps=CIERRES[k]
    d.append(f"    StoryChapter({q(title)}, [")
    d+=[f"      {q(x)}," for x in ps]
    d.append(f"    ], after: {after}),")
    d.append("  ];\n")
d.append("}")
open('lib/domain/usurpadores/usurpador_stories.dart','w').write('\n'.join(d)+'\n')


z=["// Lazos: side stories between two Usurpadores, outside the Crónica.","// Each one opens once both Usurpadores are earned.","//","// Writing rule (docs/CANON.md): the lore never says \"jugar\", \"juego\",","// \"partida\" or \"jugador\".","import '../usurpadores/usurpador.dart';","","/// What ties the two.","enum LazoKind { amor, familia, rivalidad, maestro, deuda, pacto }","",
"/// A story between two Usurpadores.","class Lazo {","  const Lazo({required this.id, required this.a, required this.b, required this.kind, required this.chapter});","  final String id;","  final String a;","  final String b;","  final LazoKind kind;","  final StoryChapter chapter;","","  bool involves(String id) => a == id || b == id;","","  /// The other one, seen from [id].","  String other(String id) => a == id ? b : a;","","  bool openWith(Iterable<String> earned) {","    final e = earned.toSet();","    return e.contains(a) && e.contains(b);","  }","}","",
"abstract final class Lazos {","  static Lazo? byId(String id) {","    for (final l in all) {","      if (l.id == id) return l;","    }","    return null;","  }","","  static List<Lazo> of(String usurpador) => [for (final l in all) if (l.involves(usurpador)) l];","","  static const all = <Lazo>["]
for (lid,title,a,b,kind,ps) in LAZOS:
    assert a in US and b in US,(a,b)
    cid=lambda x: re.sub('([A-Z])', r'_\1', x).lower()
    z.append(f"    Lazo(id: {q(lid)}, a: {q(cid(a))}, b: {q(cid(b))}, kind: LazoKind.{kind}, chapter: StoryChapter({q(title)}, [")
    z+=[f"      {q(x)}," for x in ps]
    z.append("    ])),")
z+=["  ];","}"]
open('lib/domain/lore/lazos.dart','w').write('\n'.join(z)+'\n')

# The duels. (Where each one stands on the map of Lazos: mapa.py.)
DUELOS=runpy.run_path(f'{L}/duelos.py')['D']
w=["// The duels: two Usurpadores face to face, why, and how it ended.",
"// Written by tool/lore/build.py from tool/lore/duelos.py.","//",
"// Writing rule (docs/CANON.md): nobody dies in a duel, only loses.",
"import '../usurpadores/usurpador.dart';","","abstract final class Duelos {",
"  static Duelo? byId(String id) {","    for (final d in all) {","      if (d.id == id) return d;","    }","    return null;","  }","",
"  static List<Duelo> of(String usurpador) => [for (final d in all) if (d.involves(usurpador)) d];","",
"  static const all = <Duelo>["]
for (did,title,a,b,win,after,why,ps) in DUELOS:
    assert a in US and b in US and win in ('a','b',None),did
    w.append(f"    Duelo(id: {q(did)}, a: {q(cid(a))}, b: {q(cid(b))}, winner: {q(cid(a if win=='a' else b)) if win else 'null'}, why: {q(why)}, chapter: StoryChapter({q(title)}, [")
    w+=[f"      {q(x)}," for x in ps]
    w.append(f"    ], after: {after or 'null'})),")
w+=["  ];","}","","""/// Two Usurpadores face to face.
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
}"""]
open('lib/domain/lore/duelos.dart','w').write('\n'.join(w)+'\n')

# The brotherhoods.
HERMANDADES=runpy.run_path(f'{L}/hermandades.py')['H']
w=["// The brotherhoods: groups whose story opens with all of them earned.",
"// Written by tool/lore/build.py from tool/lore/hermandades.py.",
"import '../usurpadores/usurpador.dart';","","abstract final class Hermandades {",
"  static Hermandad? byId(String id) {","    for (final h in all) {","      if (h.id == id) return h;","    }","    return null;","  }","",
"  static List<Hermandad> of(String usurpador) => [for (final h in all) if (h.members.contains(usurpador)) h];","",
"  static const all = <Hermandad>["]
for (hid,title,ms,after,line,ps) in HERMANDADES:
    assert len(ms)>2 and len(set(ms))==len(ms),hid
    w.append(f"    Hermandad(id: {q(hid)}, members: [{', '.join(q(x) for x in ms)}], line: {q(line)}, chapter: StoryChapter({q(title)}, [")
    w+=[f"      {q(x)}," for x in ps]
    w.append(f"    ], after: {after or 'null'})),")
w+=["  ];","}","","""/// Three or more Usurpadores with a story of their own.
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
}"""]
open('lib/domain/lore/hermandades.dart','w').write('\n'.join(w)+'\n')
cat=open('lib/domain/usurpadores/usurpador_catalog.dart').read()
uns=lambda s:s.replace("\\'","'").replace('\\$','$')
us=[dict(name=uns(m.group(1)),epithet=uns(m.group(2)),rarity=m.group(3),sid=m.group(4)) for m in re.finditer(r"name: '((?:[^'\\]|\\.)*)',\s*epithet: '((?:[^'\\]|\\.)*)',.*?rarity: Rarity\.(\w+).*?story: UsurpadorStories\.(\w+)",cat,re.S)]
assert len(us)==39
stories={k:US[k]+[c[1:] for c in (CASAS.get(k),CIERRES[k]) if c] for k in ids}
o=['# Constelar · La historia completa','',
'> Todo el lore de Constelar en un solo texto: la **Crónica de Constelar** (la historia general, que en la app se enciende capítulo a capítulo al subir de nivel, del Nv. 1 al 1000) y las **historias de los 39 Usurpadores**, por rareza, con el nombre completo de cada uno.','',
'## Constelar','',
'Constelar es el universo original y el único: no hay nada antes, nada fuera y nada después. Todo lo que existe (Asobi, Tsuki, los dioses, los Celestiales, los Usurpadores) nació dentro de Constelar. El Vacío no es otro lugar: es la oscuridad de Constelar adonde todavía no llegó la luz.','',
'## La jerarquía de Constelar','',
'- **Los Dioses**: la Primera Cara (hoy el Dios Caído), su hermano el Dios del Universo y la Diosa del Alba.',
'- **Los Celestiales**: los Heraldos (Elyon), los siete Vigías (Thessar) y los Coros.',
'- **Los Usurpadores**: Controladores que trascendieron y quieren el Trono. Ninguna lealtad les dura.',
'- **Los Controladores**: los humanos de Asobi, que con cada mundo que cruzan sueltan el Seron que mueve todo.','',
'> «El Trono pertenece a quien sostenga más Seron. Ningún reinado es eterno.» (La Ley del Trono)','',
'---','','# Parte I · La Crónica de Constelar','']
def level_for(index):  # the same curve as levelsFor (cronica.dart)
    lv=1
    for i in range(1,index+1): lv=max(lv+1,int(1000*(i/59)**1.8+.5))
    return min(lv,1000)
n=0
for t in tomos:
    o+=[f"## Tomo {t['numeral']} · {t['title']}",f"*{t['subtitle']}*",'']
    for title,ps in t['chapters']:
        n+=1
        lv=level_for(n-1)
        o+=[f"### Capítulo {n} · {title}",f"*Se enciende en Nv. {lv}*",'']
        for p in ps:
            if re.match(r'^[A-ZÁÉÍÓÚÑ ,()]+[(:]',p): o+=[f"**{p}**",'']
            elif p.startswith('«') and ' / ' in p: o+=['> '+p.replace(' / ','  \n> '),'']
            elif p=='{NOMBRE}': o+=['*[El nombre verdadero, en las letras del Seron. En la app se dibuja; con letras de Asobi no se puede escribir.]*','']
            else: o+=[p,'']
o+=['---','','# Parte II · Los Usurpadores','']
names={'ul':'UL · Ultra','ssr':'SSR · Súper Súper Raro','sr':'SR · Súper Raro','r':'R · Raro'}
for r in ['ul','ssr','sr','r']:
    o+=[f'## {names[r]}','']
    for u in [x for x in us if x['rarity']==r]:
        o+=[f"### {u['name']}, {u['epithet']}",'']
        for i,(title,ps) in enumerate(stories[u['sid']],1):
            sealed=''
            if i==len(stories[u['sid']]): sealed=f" *(se abre con el capítulo {CIERRES[u['sid']][0]} de la Crónica)*"
            elif i==len(US[u['sid']])+1: sealed=f" *(se abre con el capítulo {CASAS[u['sid']][0]} de la Crónica de Sunny)*"
            o+=[f"**{i}. {title}**"+sealed,'']+[p+'\n' for p in ps]
o+=['---','','# Parte III · Lazos','','> Historias entre dos Usurpadores, fuera de la Crónica. En la app se abren al tener a los dos.','']
nm={u['sid']:u['name'] for u in us}
for (lid,title,a,b,kind,ps) in LAZOS:
    o+=[f"### {title}",f"*{nm[a]} y {nm[b]} · {kind}*",'']+[p+'\n' for p in ps]
o+=['---','','# Parte IV · Duelos','','> Nadie muere en un duelo: el que pierde queda derrotado y nada más. En la app se abren al tener a los dos.','']
for (did,title,a,b,win,after,why,ps) in DUELOS:
    end=f"Ganó {nm[a if win=='a' else b]}" if win else 'Sin ganador'
    o+=[f"### {title}",f"*{nm[a]} contra {nm[b]} · {end}*",'',f"**{why}**",'']+[p+'\n' for p in ps]
o+=['---','','# Parte V · Hermandades','','> Se abren al tenerlos a todos.','']
back={cid(k):k for k in US}
for (hid,title,ms,after,line,ps) in HERMANDADES:
    o+=[f"### {title}",f"*{', '.join(nm[back[m]] for m in ms)}*",'',f"**{line}**",'']+[p+'\n' for p in ps]
open('docs/HISTORIA.md','w').write('\n'.join(o))
print('words',len(' '.join(o).split()))

# The Crónica de Sunny, to read.
for k,t in enumerate(SUNNY,1):
    r=['# La Crónica de Sunny','',f"## Tomo {t['numeral']} · {t['title']}",f"*{t['subtitle']}*",'']
    for i,(title,ps) in enumerate(t['chapters'],(k-1)*6+1):
        r+=[f'### Capítulo {i} · {title}','']
        for x in [title,*ps]: check(x)
        for x in ps: r+=[x,'']
    open(f'docs/sunny/CRONICA_SUNNY_TOMO_{k}.md','w').write('\n'.join(r))

# Same formatting as the rest of the code (dart format), when available.
try:
    subprocess.run(['dart','format','lib/domain/lore','lib/domain/usurpadores/usurpador_stories.dart'],check=True,capture_output=True)
except Exception as e:
    print('dart format no corrió:', e)

# Afelio: written, and not in the app until he's drawn.
A=runpy.run_path(f'{L}/afelio.py')
def say(title,ps,note=''):
    for x in (title,*ps): check(x)
    return [f'### {title}',*([f'*{note}*'] if note else []),*ps]
o=['# Afelio, el Eclipse que no termina (日蝕)',
'Su historia, su Lazo y su duelo. Todavía no están en la app: esperan su dibujo ([la ficha](../DISENOS_NUEVOS.md)). Sale de `tool/lore/afelio.py`; no se edita aquí.',
'## Su historia']
for title,ps in A['S']: o+=say(title,ps)
o+=say(*A['CASA'][1:],f"Se abrirá con el capítulo {A['CASA'][0]} de la Crónica de Sunny.")
o+=say(*A['CIERRE'][1:],f"Se abrirá con el capítulo {A['CIERRE'][0]} de la Crónica.")
o+=['## Su Lazo con Celes']+say(A['LAZO'][1],A['LAZO'][5])
check(A['DUELO'][6])
o+=['## Su duelo con Thanatos']+say(A['DUELO'][1],A['DUELO'][7],A['DUELO'][6])
o.append('*Sin ganador.*')
open('docs/sunny/AFELIO.md','w').write('\n\n'.join(o)+'\n')
