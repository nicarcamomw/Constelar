"""Where each Usurpador stands on the map of Lazos: lib/domain/lore/mapa_lazos.dart.

Run it only when a Lazo or a Usurpador is added (about half a minute):
    python3 tool/lore/mapa.py

Sunny's own above, Tsuki's own below; everything is measured in widths of the
map, so it holds at any size. Looks for the places with the fewest crossings,
no line passing behind a third face and no two faces touching.
"""
import math,os,random,re,runpy,subprocess
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
snake=lambda x: re.sub('([A-Z])', r'_\1', x).lower()
E=[(snake(z[2]),snake(z[3])) for f in ('lazos','lazosD','lazosE')
   for z in runpy.run_path(f'tool/lore/{f}.py')['L']]
ids=re.findall(r"^\s+id: '(\w+)'",open('lib/domain/usurpadores/usurpador_catalog.dart').read(),re.M)
casa=open('lib/domain/usurpadores/casa.dart').read().split('const _sunny')[1].split('};')[0]
sunny=set(re.findall(r"'(\w+)'",casa))
assert len(ids)==40 and len(sunny)==19 and sunny<=set(ids)
H,MID=1.9,0.86          # the map's height and where the two houses meet
GAP,MARGIN=0.175,0.09   # least distance between faces, and to the edge
rnd=random.Random(7)
def place(u):
    lo,hi=(MARGIN,MID-0.09) if u in sunny else (MID+0.09,H-MARGIN)
    return (rnd.uniform(MARGIN,1-MARGIN),rnd.uniform(lo,hi))
def clamp(u,p):
    lo,hi=(MARGIN,MID-0.09) if u in sunny else (MID+0.09,H-MARGIN)
    return (min(max(p[0],MARGIN),1-MARGIN),min(max(p[1],lo),hi))
def side(a,b,c): return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
def crosses(a,b,c,d): return side(a,b,c)*side(a,b,d)<0 and side(c,d,a)*side(c,d,b)<0
def off(p,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]; n=dx*dx+dy*dy or 1e-9
    t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/n))
    return math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dy)
def cost(P,u):
    """What [u] adds to the whole map."""
    c=0; p=P[u]
    for v in ids:
        if v==u: continue
        d=math.dist(p,P[v])
        if d<GAP: c+=6+(GAP-d)*60
    mine=[e for e in E if u in e]
    for a,b in E:
        if u in (a,b): continue
        d=off(p,P[a],P[b])
        if d<0.08: c+=3+(0.08-d)*30
    for e in mine:
        a,b=e; c+=math.dist(P[a],P[b])*2.2
        for v in ids:
            if v in e: continue
            d=off(P[v],P[a],P[b])
            if d<0.08: c+=3+(0.08-d)*30
        for f in E:
            if set(e)&set(f): continue
            if crosses(P[a],P[b],P[f[0]],P[f[1]]): c+=2
    return c
best=None
for _ in range(4):
    P={u:place(u) for u in ids}; T=3.0
    for step in range(22000):
        u=rnd.choice(ids); old=P[u]; was=cost(P,u)
        r=0.5*T/3+0.03
        if rnd.random()<.15:
            v=rnd.choice([x for x in ids if (x in sunny)==(u in sunny) and x!=u])
            was+=cost(P,v); P[u],P[v]=P[v],P[u]
            if cost(P,u)+cost(P,v)-was>0 and rnd.random()>math.exp(-(cost(P,u)+cost(P,v)-was)/T): P[u],P[v]=P[v],P[u]
        else:
            P[u]=clamp(u,(old[0]+rnd.gauss(0,r),old[1]+rnd.gauss(0,r)))
            d=cost(P,u)-was
            if d>0 and rnd.random()>math.exp(-d/T): P[u]=old
        T=max(0.01,T*0.9997)
    s=sum(cost(P,u) for u in ids)
    if best is None or s<best[0]: best=(s,dict(P))
P=best[1]
near=min(math.dist(P[a],P[b]) for a in ids for b in ids if a<b)
cr=sum(crosses(P[a],P[b],P[c],P[d]) for i,(a,b) in enumerate(E) for c,d in E[i+1:] if not {a,b}&{c,d})
beh=sum(off(P[v],P[a],P[b])<0.065 for a,b in E for v in ids if v not in (a,b))
print(f'nearest {near:.3f}  crossings {cr}  lines behind a face {beh}')
o=["// Where each Usurpador stands on the map of Lazos.",
"// Written by tool/lore/mapa.py: run it again when one is added.","",
"/// In widths of the map: x from 0 to 1, y from 0 to [height]. Those of","/// Sunny stand above [horizon], those of Tsuki below.",
"abstract final class MapaLazos {",f"  static const height = {H};",f"  static const horizon = {MID};","",
"  static const places = <String, (double, double)>{"]
o+=[f"    '{u}': ({P[u][0]:.3f}, {P[u][1]:.3f})," for u in ids]+["  };","}"]
open('lib/domain/lore/mapa_lazos.dart','w').write('\n'.join(o)+'\n')
subprocess.run(['dart','format','lib/domain/lore/mapa_lazos.dart'],check=False,capture_output=True)
