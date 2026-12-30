"""python3 make_people.py <φάκελος people> [όνομα...]: φτιάχνει τους ανθρώπους με το Blender (bpy). Θέλει τα δεδομένα από το fetch.sh και τη μάσκα από το fetch_ph.py (PROPS)."""
import sys,time,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,bpy,bl,scanmask,gear,bake
from people import *
from PIL import Image
def make(k,out):
    import dress; bl.clear(); t=time.time(); m=dress.dress(k); P=[]
    for o in m.parts:
        l=bake.lower(o,o['tris']); P.append((o,l))
        if o['sub']: x=o.modifiers.new('s','SUBSURF'); x.levels=x.render_levels=1
    bake.unwrap([l for _,l in P],.003,dict(skin=.8,hood=.9)); bake.bake(P,1024,f'{out}/{k}'); low=[l for _,l in P]; mk=[]
    L=scanmask.load()
    for n,v,f,u,w in scanmask.build(m,L,dict(manos=-1,sarri=1,vergou=1,maria=-1)[k]): o=bl.mesh('mk'+n,v,f); y=o.data.uv_layers.new(name='uv'); y.data.foreach_set('uv',u.astype('f4').ravel()); m.group(o,w); mk.append(o)
    g=bl.mesh('gl',*scanmask.glass(m,L)); g.data.uv_layers.new(name='uv'); m.group(g,'head'); S=[(k,low),('mask',mk),('glass',[g])]
    if m.hair: S.append(('hair',[bake.lower(m.hair,1600)])); Image.open(f'{gear.TMP}/{k}_hair.png').save(f'{out}/{k}_hair.webp',quality=88,method=6)
    sf=m.surf(*m.parts); bx,by={'manos':(.075,.14),'sarri':(-.080,.145),'vergou':(.085,.135),'maria':(.080,.165)}[k]; b,n=gear.ray(sf,bx,m.J['chest'][1]+by); r=lambda v:[round(float(x),4) for x in v]
    head=dict(bones=BONES,up=[BONES.index(UP[b]) if UP[b] else -1 for b in BONES],rest=[r(m.J[b]) for b in BONES],tip=[r(m.T[b]) for b in BONES],badge=r(b),badge_n=r(n),eye=r(m.fit((0,.004,.10))),mouth=r(m.fit((0,-.15,.13))))
    bake.write(f'{out}/{k}.bin',head,[(n,bake.surface(q)) for n,q in S]); print(k,round(time.time()-t),'s')
if __name__=='__main__':
    out=sys.argv[1]; n=sys.argv[2:] or ['mask']+list(ALL)
    for k in n: scanmask.textures(out) if k=='mask' else make(k,out)
