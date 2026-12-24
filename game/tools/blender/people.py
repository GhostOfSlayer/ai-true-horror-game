"""Οι τέσσερις εργαζόμενοι: σώμα, ρούχα, εξοπλισμός. Μονάδες μέτρα, Υ πάνω, κοιτούν προς +Ζ."""
import glob,bpy,bmesh,math
import numpy as np
import mh,bl
from mathutils import Vector,kdtree,bvhtree
A=np.array; Y='young'; O='old'
BONES=['hips','spine','chest','neck','head']+[b+s for s in 'LR' for b in ('clav','arm','fore','hand','fing','fing2','thumb','leg','shin','foot','toe')]
UP={'hips':None,'spine':'hips','chest':'spine','neck':'chest','head':'neck'}
for s in 'LR': UP.update({'clav'+s:'chest','arm'+s:'clav'+s,'fore'+s:'arm'+s,'hand'+s:'fore'+s,'fing'+s:'hand'+s,'fing2'+s:'fing'+s,'thumb'+s:'hand'+s,'leg'+s:'hips','shin'+s:'leg'+s,'foot'+s:'shin'+s,'toe'+s:'foot'+s})
ALL={
 'manos':dict(g='male',ages={Y:.45,O:.55},mu=dict(average=.8,max=.2),we=dict(average=.45,max=.55),tall=1.83,skin='middleage_caucasian_male',hair='hair/short04',hairc=(.55,.53,.50)),
 'sarri':dict(g='female',ages={Y:.6,O:.4},mu=dict(average=1),we=dict(average=.8,min=.2),tall=1.69,skin='middleage_caucasian_female',hair='hair/short03',hairc=(.62,.50,.42)),
 'vergou':dict(g='female',ages={Y:1.0},mu=dict(average=.8,min=.2),we=dict(average=.7,min=.3),tall=1.63,skin='young_caucasian_female',hair='hair/ponytail01',hairc=(1.0,.62,.42)),
 'maria':dict(g='female',ages={Y:.8,O:.2},mu=dict(max=.7,average=.3),we=dict(average=1),tall=1.72,skin='young_caucasian_female',hair='hair/bob02',hairc=(.17,.14,.13))}
def bone_of(n):
    s=n[-1] if n[-2:] in('.L','.R') else ''; b=n.split('____')[0]; b=b[:-2] if s else b
    if '____' in n and n[-2:] not in('.L','.R') and '.' in n: s=n.split('.')[1][0]; b=n.split('.')[0]
    if b in('root','spine05','pelvis'): return 'hips'
    if b in('spine04','spine03'): return 'spine'
    if b in('spine02','spine01','breast'): return 'chest'
    if b.startswith('neck'): return 'neck'
    for a,c in (('clavicle','clav'),('shoulder','clav'),('upperarm','arm'),('lowerarm','fore'),('wrist','hand'),('metacarpal','hand'),('finger1','thumb'),('upperleg','leg'),('lowerleg','shin'),('foot','foot'),('toe','toe')):
        if b.startswith(a): return c+s
    if b.startswith('finger'): return ('fing' if b.endswith('-1') else 'fing2')+s
    return 'head'
def weights():
    B=mh.base(); m=A([BONES.index(bone_of(n)) for n in B['bones']]); W=np.zeros((len(B['v']),len(BONES)))
    for k in range(4): np.add.at(W,(np.arange(len(W)),m[B['si'][:,k]]),B['sw'][:,k])
    return W/np.maximum(W.sum(1,keepdims=True),1e-9)
class Man:
    def __init__(s,k):
        s.k=k; s.S=S=ALL[k]; s.B=mh.base(); s.v=mh.body(S); h=s.v[:13380,1]; s.sc=S['tall']/(h.max()-h.min()); s.y0=h.min(); s.W=weights(); s.b=s.f(s.v); s.parts=[]; s.hide=set()
        j=lambda n:s.f(mh.joint(s.v,n)[None])[0]; J={'hips':j('spine05____head'),'spine':j('spine04____head'),'chest':j('spine02____head'),'neck':j('neck01____head'),'head':j('head____head')}; T={'hips':j('spine05____tail'),'spine':j('spine02____head'),'chest':j('neck01____head'),'neck':j('head____head'),'head':j('head____tail')}
        for q in 'LR':
            for a,h_,t_ in (('clav','clavicle.%s____head','upperarm01.%s____head'),('arm','upperarm01.%s____head','lowerarm01.%s____head'),('fore','lowerarm01.%s____head','wrist.%s____head'),('hand','wrist.%s____head','finger3-1.%s____head'),('fing','finger3-1.%s____head','finger3-2.%s____head'),('fing2','finger3-2.%s____head','finger3-3.%s____tail'),('thumb','finger1-1.%s____head','finger1-3.%s____tail'),('leg','upperleg01.%s____head','lowerleg01.%s____head'),('shin','lowerleg01.%s____head','foot.%s____head'),('foot','foot.%s____head','toe2-1.%s____head'),('toe','toe2-1.%s____head','toe2-3.%s____tail')):
                J[a+q]=j(h_%q); T[a+q]=j(t_%q)
        s.J,s.T=J,T; s.eye=(j('eye.L____head')+j('eye.R____head'))/2
    def f(s,p): return (np.asarray(p,float)-[0,s.y0,0])*s.sc
    def add(s,name,v,F,W,mat,uv=None,U=None,tris=1500,sub=0,wrap=None):
        """Κομμάτι: το λεπτομερές πλέγμα με βάρη οστών. tris: πόσα τρίγωνα μένουν στο παιχνίδι."""
        o=bl.mesh(name,v,F,uv,U,mat); s.group(o,W); o['tris']=tris; o['sub']=sub; s.parts.append(o); return o
    def group(s,o,W):
        o.vertex_groups.clear()
        if isinstance(W,str): g=o.vertex_groups.new(name=W); g.add(range(len(o.data.vertices)),1,'REPLACE'); return
        for i,b in enumerate(BONES):
            nz=np.nonzero(W[:,i]>.004)[0]
            if len(nz):
                g=o.vertex_groups.new(name=b)
                for q in nz: g.add([int(q)],float(W[q,i]),'REPLACE')
    def wear(s,path,pick,mat,name,tris,sub=1,W=None,grow=0):
        p,F,U,uv,r,w,dv=mh.proxy(path,s.v); s.hide|=set(dv); p=s.f(p); WW=(s.W[r]*w[...,None]).sum(1); WW/=WW.sum(1,keepdims=True); c=A([p[q].mean(0) for q in F]); cc=comps(F,len(p)); ks=[i for i in range(len(F)) if pick(c[i],p[[x for x in range(len(p)) if False] or F[i]],cc[F[i][0]])]
        ks=[i for i in ks if max(np.linalg.norm(p[F[i][a]]-p[F[i][a-1]]) for a in range(len(F[i])))<.16]; F=[F[i] for i in ks]; U=[U[i] for i in ks]; used=np.unique(np.concatenate(F)); m=-np.ones(len(p),int); m[used]=range(len(used)); F=[[int(m[x]) for x in q] for q in F]
        return s.add(name,p[used],F,WW[used],mat,uv,U,tris,sub)
    def surf(s,*objs):      # δέντρο για ρίψη ακτίνων πάνω σε πολλά κομμάτια
        V=[];F=[];o=0
        for q in objs: v=bl.verts(q); V+=v.tolist(); F+=[[x+o for x in p.vertices] for p in q.data.polygons]; o+=len(v)
        return bvhtree.BVHTree.FromPolygons(V,F)
    def near(s,v,objs):     # βάρη από την κοντινότερη κορυφή άλλων κομματιών
        P=[];G=[]
        for o in objs: P.append(bl.verts(o)); G.append(read(o))
        P=np.concatenate(P); G=np.concatenate(G); t=kdtree.KDTree(len(P)); [t.insert(p,i) for i,p in enumerate(P)]; t.balance(); R=np.zeros((len(v),len(BONES)))
        for i,p in enumerate(v):
            for _,q,d in t.find_n(p,6): R[i]+=G[q]/(d+.004)
        return R/R.sum(1,keepdims=True)
def read(o):
    G=np.zeros((len(o.data.vertices),len(BONES))); n=[BONES.index(g.name) for g in o.vertex_groups]
    for i,v in enumerate(o.data.vertices):
        for g in v.groups: G[i,n[g.group]]=g.weight
    return G/np.maximum(G.sum(1,keepdims=True),1e-9)
def comps(F,n):
    p=list(range(n))
    def fd(x):
        while p[x]!=x: p[x]=p[p[x]]; x=p[x]
        return x
    for q in F:
        a=fd(q[0])
        for x in q[1:]: p[fd(x)]=a
    return A([fd(i) for i in range(n)])
