"""python3 make_people.py <φάκελος people> [όνομα...]: φτιάχνει τους ανθρώπους με το Blender (bpy). Θέλει τα δεδομένα από το fetch.sh."""
import sys,time,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,bpy,bl,mask,gear,bake
from people import *
from PIL import Image
def dome(m):       # γυαλιά
    V=[];F=[]
    for s in(-1,1):
        n=20; o=len(V)
        for r,z in((0,.0105),(.014,.0088),(.0278,.0035)):
            for i in range(1 if r==0 else n): a=2*math.pi*i/n; p=gear.rotp(gear.rotp(A([s*gear.LX+r*math.cos(a),gear.LY+r*math.sin(a),.1+z]),(s*gear.LX,gear.LY,.1),0,-.10),(s*gear.LX,gear.LY,.1),1,s*.30); V.append(p)
        F+=[[o,o+1+i,o+1+(i+1)%n] for i in range(n)]+[[o+1+i,o+1+n+i,o+1+n+(i+1)%n,o+1+(i+1)%n] for i in range(n)]
    return m(A(V)),F
def masklow():
    M=mask.build(); L=[]
    for k,n in(('lo',2900),('lc',520)): o=bl.mesh('m'+k,M[k][0],M[k][1]); q=bake.lower(o,n); bpy.data.objects.remove(o); L.append(q)
    bake.unwrap(L,.005); return M,L
def makemask(out):
    bl.clear(); M,L=masklow(); W=lambda n,c,r,b:(gear.cloth(n,c,rough=r,dirt=.75,scale=14,bump=b)); hi=bl.mesh('hi',*M['hi'],mat=W('rub',(.150,.145,.135),.50,320)); hc=bl.mesh('hc',*M['hc'],mat=W('can',(.33,.35,.26),.42,200)); bake.bake([(hi,L[0]),(hc,L[1])],1024,out+'/mask',ext=.004,ao=48)
    import pickle; pickle.dump([(bl.verts(o),[list(p.vertices) for p in o.data.polygons],A([list(d.uv) for d in o.data.uv_layers[0].data])) for o in L],open(gear.TMP+'/masklow.pkl','wb'))
def make(k,out):
    import dress,pickle; bl.clear(); t=time.time(); m=dress.dress(k); P=[]
    for o in m.parts:
        l=bake.lower(o,o['tris']); P.append((o,l))
        if o['sub']: x=o.modifiers.new('s','SUBSURF'); x.levels=x.render_levels=1
    bake.unwrap([l for _,l in P],.003,dict(skin=1.15,hood=.9,straps=.8)); bake.bake(P,1024,f'{out}/{k}'); low=[l for _,l in P]; mk=[]
    for v,f,u in pickle.load(open(gear.TMP+'/masklow.pkl','rb')):
        o=bl.mesh('mk',m.fit(v),f); y=o.data.uv_layers.new(name='uv'); y.data.foreach_set('uv',u.astype('f4').ravel()); m.group(o,'head'); mk.append(o)
    g=bl.mesh('gl',*dome(m.fit)); g.data.uv_layers.new(name='uv'); m.group(g,'head'); h=bake.lower(m.hair,2400); Image.open(f'{gear.TMP}/{k}_hair.png').save(f'{out}/{k}_hair.webp',quality=88,method=6)
    sf=m.surf(*m.parts); bx,by={'manos':(.075,.14),'sarri':(-.080,.145),'vergou':(.085,.135),'maria':(.080,.165)}[k]; b,n=gear.ray(sf,bx,m.J['chest'][1]+by); r=lambda v:[round(float(x),4) for x in v]
    head=dict(bones=BONES,up=[BONES.index(UP[b]) if UP[b] else -1 for b in BONES],rest=[r(m.J[b]) for b in BONES],tip=[r(m.T[b]) for b in BONES],badge=r(b),badge_n=r(n),eye=r(m.fit((0,gear.LY,.11))),mouth=r(m.fit((0,1.588,.16))))
    bake.write(f'{out}/{k}.bin',head,[(k,bake.surface(low)),('mask',bake.surface(mk)),('glass',bake.surface([g])),('hair',bake.surface([h]))]); print(k,round(time.time()-t),'s')
if __name__=='__main__':
    out=sys.argv[1]; n=sys.argv[2:] or ['mask']+list(ALL)
    for k in n: makemask(out) if k=='mask' else make(k,out)
