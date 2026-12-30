# Writes assets/lore/<language>.json from the translations in tool/lore/en
# and tool/lore/ja, which is what the app reads (lib/domain/lore/lore_texts.dart).
#
#   dart run tool/lore/exportar.dart <folder>   the original, in this same shape
#   python3 tool/lore/traducir.py <folder>      checks against it and writes
#
# One text file per piece: `@` an id, `=` a line of its own (a title, a
# subtitle, a hint), `#` the title of a chapter, and a paragraph per line. A
# piece that isn't translated yet is left out, and the app shows it in Spanish.
import json,os,re,sys
L=os.path.dirname(os.path.abspath(__file__))
ES=sys.argv[1]
# What the lore never says (docs/CANON.md).
BAD={'en':re.compile(r'\b(video ?games?|gam(e|es|er|ers|ing)|players?)\b',re.I),
     'ja':re.compile(r'ゲーム|プレイ')}
def pieces(path):
    """[(id, lines, [[title, paragraph…]…])…]"""
    out=[(None,[],[])]
    for n,x in enumerate(open(path,encoding='utf-8').read().splitlines(),1):
        assert x.strip()==x and x,f'{path}:{n}: empty line or loose spaces'
        if x[0]=='@': out.append((x[2:],[],[]))
        elif x[0]=='=': out[-1][1].append(x[2:])
        elif x[0]=='#': out[-1][2].append([x[2:]])
        else: out[-1][2][-1].append(x)
    return [p for p in out if p[1] or p[2]]
shape=lambda ps:[(i,len(h),[len(c) for c in cs]) for i,h,cs in ps]
def check(lang,name,ps):
    es=pieces(f'{ES}/{name}.txt')
    a,b=shape(es),shape(ps)
    if a!=b:
        for (i,h,c),(j,k,d) in zip(a,b):
            if (i,h,c)!=(j,k,d):
                at=[(n+1,x,y) for n,(x,y) in enumerate(zip(c,d)) if x!=y]
                sys.exit(f'{lang}/{name}: {i or ""} chapters {len(c)}/{len(d)}, lines {h}/{k}, (chapter, original, this) {at}')
        sys.exit(f'{lang}/{name}: {len(a)} pieces, {len(b)} here')
    for (_,h,cs),(_,k,ds) in zip(es,ps):
        for x,y in zip([*h,*sum(cs,[])],[*k,*sum(ds,[])]):
            assert not BAD[lang].search(y),f'{lang}/{name}: {y}'
            assert ('{NOMBRE}' in x)==('{NOMBRE}' in y),f'{lang}/{name}: {y}'
            if x.startswith('«') and ' / ' in x:
                assert x.count(' / ')==y.count(' / '),f'{lang}/{name}: verses: {y}'
for lang in ('en','ja'):
    d=f'{L}/{lang}'
    has=lambda n:os.path.exists(f'{d}/{n}.txt')
    def read(n):
        ps=pieces(f'{d}/{n}.txt'); check(lang,n,ps); return ps
    def tomo(n):
        if not has(n): return None
        (_,h,cs),=read(n)
        return dict(title=h[0],subtitle=h[1],chapters=cs)
    us={}
    for f in sorted(os.listdir(d)):
        if f.startswith('us_'):
            (_,h,cs),=read(f[:-4])
            us[f[3:-4]]=dict(name=h[0],epithet=h[1],hint=h[2],story=cs)
    of=lambda n:read(n) if has(n) else []
    out=dict(
        tomos=[tomo(f'tomo{i:02}') for i in range(1,11)],
        sunny=[tomo(f'sunny{i}') for i in range(1,6)],
        usurpadores=us,
        lazos={i:cs[0] for i,_,cs in of('lazos')},
        duelos={i:dict(line=h[0],story=cs[0]) for i,h,cs in of('duelos')},
        hermandades={i:dict(line=h[0],story=cs[0]) for i,h,cs in of('hermandades')})
    json.dump(out,open(f'{L}/../../assets/lore/{lang}.json','w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
    all_={f[:-4] for f in os.listdir(ES)}
    print(lang,'missing:',' '.join(sorted(all_-{f[:-4] for f in os.listdir(d)})) or 'nothing')
