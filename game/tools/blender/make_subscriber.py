"""Ο Συνδρομητής στο Blender: ανθρώπινο σώμα τραβηγμένο στα 2,8 μέτρα, πλευρά, σπόνδυλοι, καλώδια μέσα στο δέρμα, κεφάλι παλιό ακουστικό με δόντια.
python3 make_subscriber.py <φάκελος people> [μόνο κινήσεις: anim]"""
import sys,os,time,pickle; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import people as PP
FN=[f+p for f in('ix','md','rg','pk','tb') for p in('1','2')]
PP.BONES[:]=['hips','spine','chest','neck','head']+[b+s for s in 'LR' for b in ['clav','arm','fore','hand']+FN+['leg','shin','foot','toe']]
PP.UP.clear(); PP.UP.update({'hips':None,'spine':'hips','chest':'spine','neck':'chest','head':'neck'})
for s in 'LR':
    PP.UP.update({'clav'+s:'chest','arm'+s:'clav'+s,'fore'+s:'arm'+s,'hand'+s:'fore'+s,'leg'+s:'hips','shin'+s:'leg'+s,'foot'+s:'shin'+s,'toe'+s:'foot'+s})
    for f in('ix','md','rg','pk','tb'): PP.UP.update({f+'1'+s:'hand'+s,f+'2'+s:f+'1'+s})
_bo=PP.bone_of; BONES,UP=PP.BONES,PP.UP
def bone_of(n):
    b=n.split('____')[0] if n[-2:] in('.L','.R') else n
    if n.startswith('finger'): s=n.split('.')[1][0]; return {'1':'tb','2':'ix','3':'md','4':'rg','5':'pk'}[n[6]]+('1' if n[8]=='1' else '2')+s
    return _bo(n)
PP.bone_of=bone_of
from gear import *
import bake,anim
from anim import Rig,ex,arc,ease,pack,TAU
from mathutils import Quaternion
import json,struct,zlib
S=dict(g='male',ages={'young':.4,'old':.6},mu=dict(min=1.),we=dict(min=1.),tall=1.80,extra=[('stomach/stomach-tone-incr',1),('measure/measure-waist-circ-decr',1.),('torso/torso-scale-depth-decr',.5),('armslegs/l-hand-fingers-length-incr',1),('armslegs/r-hand-fingers-length-incr',1),('armslegs/l-hand-fingers-diameter-decr',1),('armslegs/r-hand-fingers-diameter-decr',1),('measure/measure-thigh-circ-decr',.7),('measure/measure-calf-circ-decr',.7),('measure/measure-upperarm-circ-decr',.7)])
NJ={'hips':(0,1.27,0),'spine':(0,1.40,-.015),'chest':(0,1.66,-.01),'neck':(0,2.10,.05),'head':(0,2.36,.15)}; NT={'head':(0,2.62,.16)}
for s,g in(('L',1),('R',-1)): NJ.update({'clav'+s:(g*.02,2.03,.06),'arm'+s:(g*.200,2.005,.03),'fore'+s:(g*.30,1.42,-.02),'hand'+s:(g*.33,.82,.10),'leg'+s:(g*.095,1.25,.0),'shin'+s:(g*.135,.68,.065),'foot'+s:(g*.125,.105,-.04),'toe'+s:(g*.150,.035,.115)}); NT['toe'+s]=(g*.158,.018,.21)
RAD={'hips':(.92,1,.92),'spine':(.80,1,.80),'chest':(1.0,1,1.02),'neck':(.74,1,.74),'head':(.5,.5,.5),'clav':.9,'arm':.80,'fore':.74,'hand':.95,'leg':.74,'shin':.72,'foot':.92,'toe':.95}
HC=A((0,2.545,.27)); HK=1.12
def stretch(m):
    """Κάθε οστό παίρνει νέα θέση, μήκος και πάχος. Το δέρμα ακολουθεί τα βάρη."""
    J,T=m.J,m.T; NJ_={k:A(v,float) for k,v in NJ.items()}; NT_={}
    ch={b:[c for c in BONES if UP[c]==b] for b in BONES}; main={'hips':'spine','spine':'chest','chest':'neck','neck':'head'}
    for s in 'LR':
        main.update({'clav'+s:'arm'+s,'arm'+s:'fore'+s,'fore'+s:'hand'+s,'hand'+s:'md1'+s,'leg'+s:'shin'+s,'shin'+s:'foot'+s,'foot'+s:'toe'+s}); main.update({f+'1'+s:f+'2'+s for f in('ix','md','rg','pk','tb')})
        # δάχτυλα: ίδια διάταξη με το χέρι, γυρισμένα προς τα κάτω και μακρύτερα
        q=arc(T['fore'+s]-J['fore'+s],NJ_['hand'+s]-NJ_['fore'+s]); r=lambda v:A(q@Vector(v))
        for f in('ix','md','rg','pk','tb'): a=J[f+'1'+s]-J['hand'+s]; NJ_[f+'1'+s]=NJ_['hand'+s]+r(a)*1.30; NJ_[f+'2'+s]=NJ_[f+'1'+s]+r(J[f+'2'+s]-J[f+'1'+s])*(2.0 if f!='tb' else 1.7); NT_[f+'2'+s]=NJ_[f+'2'+s]+r(T[f+'2'+s]-J[f+'2'+s])*(2.0 if f!='tb' else 1.7)
    V=np.zeros_like(m.b)
    for i,b in enumerate(BONES):
        w=m.W[:,i]
        if w.max()<=0: continue
        a=J[b]; e=J[main[b]] if b in main else T[b]; na=NJ_[b]; ne=NJ_[main[b]] if b in main else(NT_.get(b) if b in NT_ else A(NT[b])); d=e-a; L=np.linalg.norm(d); d/=L; nd=ne-na; nL=np.linalg.norm(nd); nd/=nL; q=A(arc(d,nd).to_matrix()); p=(m.b-a); t=p@d; o=p-t[:,None]*d; k=RAD.get(b) or RAD.get(b[:-1]) or .88
        NT_[b]=ne; pr=(o*(A(k) if isinstance(k,tuple) else k))@q.T; V+=w[:,None]*(na+pr+np.outer(t*nL/L,nd))
    m.b=V; m.J=NJ_; m.T=NT_
class Mon(Man):
    def __init__(s):
        PP.ALL['mon']=S; Man.__init__(s,'mon'); stretch_joints(s); stretch(s)
def stretch_joints(m):
    j=lambda n:m.f(mh.joint(m.v,n)[None])[0]
    for s in 'LR':
        for f,n in(('tb',1),('ix',2),('md',3),('rg',4),('pk',5)): m.J[f+'1'+s]=j(f'finger{n}-1.{s}____head'); m.J[f+'2'+s]=j(f'finger{n}-2.{s}____head'); m.T[f+'1'+s]=m.J[f+'2'+s]; m.T[f+'2'+s]=j(f'finger{n}-3.{s}____tail')
# ---------------------------------------------------------------- ακουστικό
def nz(p,f,s=0): x,y,z=p[...,0]*f+s,p[...,1]*f+s*2.1,p[...,2]*f-s; return (np.sin(x+np.sin(y*1.3+z))*np.sin(y*1.1+np.sin(z*1.7+x))+np.sin(z*1.2+np.sin(x*1.5+y)))/2
def cup(p,s):
    """Χοάνη: t στον άξονα, r ακτίνα. s=1 ακουστικό (πάνω), s=-1 μικρόφωνο (κάτω)."""
    a=A((0,s*.232,-.004)); an=.24*s; u=A((0,-math.sin(an),math.cos(an))); q=p-a; t=q@u; o=q-t[...,None]*u; r=ln(o); return t,r,o
def cupd(p,s,low=False):
    t,r,o=cup(p,s); k=np.clip(t/.085,0,1); R=.046+.066*k*k*(3-2*k); d=np.maximum((r-R)*.8,np.abs(t-.052)-.066); d=smax(d,(t-.118),.006)
    for g in(() if low else(.070,.096)): d=np.maximum(d,-np.maximum(np.abs(t-g)-.0014,R-.0028-r))
    lip=np.sqrt((r-.106)**2+(t-.112)**2)-.0085; d=smin(d,lip,.004); d=smax(d,-(np.sqrt((r/.100)**2+((t-.124)/.022)**2)-1)*.02,.003); return d
def holes(p,s):
    t,r,o=cup(p,s); an=np.arctan2(o[...,1],o[...,0]); H=r-.0085
    for n,R in((6,.034),(11,.064)): h=np.sqrt((r*np.cos(np.abs((an*n/TAU)%1-.5)*TAU/n)-R)**2+(r*np.sin(np.abs((an*n/TAU)%1-.5)*TAU/n))**2)-.0078; H=np.minimum(H,h)
    return np.maximum(H,.075-t)
def breach(p):       # σπασμένο μικρόφωνο
    t,r,o=cup(p,-1); an=np.arctan2(o[...,1],o[...,0]); R=.070+.010*np.sin(an*3+1)+.006*np.sin(an*7+.5)+.004*np.sin(an*13); return np.maximum(r-R+np.clip(.09-t,0,1)*.25,.030-t)
def crackf(p): return np.abs(nz(p,17,1.3)+.35*nz(p,46,.4)-.08)
def handset(p,low=False):
    d=None; P=[(0,-.235,.012),(0,-.165,-.022),(0,-.08,-.052),(0,0,-.060),(0,.08,-.052),(0,.165,-.022),(0,.235,.012)]; R=[.050,.041,.037,.038,.037,.041,.050]
    for i in range(6): e=cone(p,P[i],P[i+1],R[i],R[i+1]); d=e if d is None else smin(d,e,.02)
    d=smin(d,smax(np.abs(p[...,0])-.012,d-.0065,.004),.006)         # ράχη στη λαβή
    for y in(() if low else(-.115,.115)): d=np.maximum(d,-np.maximum(np.abs(p[...,1]-y)-.0015,-(d+.0035)))
    for s in(1,-1): d=smin(d,cupd(p,s,low),.012)
    
    if low: return smax(d,-breach(p),.0025)
    d=np.maximum(d,-holes(p,1)); d=np.maximum(d,-holes(p,-1)); d=smax(d,-breach(p),.0025); c=crackf(p); d=d+np.where(d>-.02,.0042*np.exp(-(c/.045)**2),0)+.0007*nz(p,150); return d
def hcolor(p,d0):
    base=A((.013,.011,.010)); wear=np.clip(nz(p,60)*.6+.1,0,1)[...,None]*A((.040,.022,.012)); c=base+wear; cr=np.exp(-(crackf(p)/.05)**2)[...,None]; c=c*(1-cr)+A((.055,.009,.007))*cr; t,r,o=cup(p,-1); inn=(np.clip((.078-r)/.012,0,1)*np.clip((.094-t)/.012,0,1)*(t>.0))[...,None]; fl=A((.16,.022,.018))*(1+.5*nz(p,70)[...,None]); c=c*(1-inn)+fl*inn; h=np.clip(-holes(p,1)/.002+1,0,1)*(np.clip((.092-cup(p,1)[0])/.006,0,1)); c=c*(1-h[...,None])+A((.12,.02,.016))*h[...,None]; return np.clip(c,0,1)
def vcol(o,c):
    a=o.data.color_attributes.new('col','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.concatenate([c,np.ones((len(c),1))],1).astype('f4').ravel())
def flesh(name,col,rough,anis=(60,60,9),amp=.5,dist=.006,crack=0,vc=False,spec=.45):
    m=bl.material(name,col,rough,vcol=vc); t=m.node_tree; N=t.nodes.new; L=t.links.new; b=t.nodes['Principled BSDF']; b.inputs['Specular IOR Level'].default_value=spec; g=N('ShaderNodeNewGeometry'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=anis; L(g.outputs['Position'],mp.inputs[0]); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1; n.inputs['Detail'].default_value=7; n.inputs['Roughness'].default_value=.62; L(mp.outputs[0],n.inputs['Vector']); bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=amp; bp.inputs['Distance'].default_value=dist; L(n.outputs[0],bp.inputs['Height']); out=bp
    if crack:
        v=N('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=crack; ad=N('ShaderNodeVectorMath'); ad.operation='ADD'; w=N('ShaderNodeTexNoise'); w.inputs['Scale'].default_value=14; sc_=N('ShaderNodeVectorMath'); sc_.operation='SCALE'; sc_.inputs[3].default_value=.05; L(w.outputs[1],sc_.inputs[0]); L(g.outputs['Position'],w.inputs['Vector']); L(g.outputs['Position'],ad.inputs[0]); L(sc_.outputs[0],ad.inputs[1]); L(ad.outputs[0],v.inputs['Vector']); r=N('ShaderNodeMapRange'); r.inputs[1].default_value=0; r.inputs[2].default_value=.055; L(v.outputs[0],r.inputs[0]); b2=N('ShaderNodeBump'); b2.inputs['Strength'].default_value=.6; b2.inputs['Distance'].default_value=.004; L(r.outputs[0],b2.inputs['Height']); L(bp.outputs[0],b2.inputs['Normal']); out=b2
        mx=N('ShaderNodeMix'); mx.data_type='RGBA'; L(r.outputs[0],mx.inputs[0]); mx.inputs[6].default_value=(.060,.012,.008,1); z=N('ShaderNodeMapRange'); L(n.outputs[0],z.inputs[0]); z.inputs[1].default_value=.35; z.inputs[2].default_value=.7; z.inputs[3].default_value=.55; z.inputs[4].default_value=1.9; vv=N('ShaderNodeVectorMath'); vv.operation='SCALE'; vv.inputs[0].default_value=col; L(z.outputs[0],vv.inputs[3]); L(vv.outputs[0],mx.inputs[7]); L(mx.outputs[2],b.inputs['Base Color']); rr=N('ShaderNodeMapRange'); L(n.outputs[0],rr.inputs[0]); rr.inputs[1].default_value=.35; rr.inputs[2].default_value=.65; rr.inputs[3].default_value=rough-.16; rr.inputs[4].default_value=rough+.2; L(rr.outputs[0],b.inputs['Roughness'])
    L(out.outputs[0],b.inputs['Normal']); return m
def coil(P,n,rad,r,turn,sides=5): Q=smooth(P,n); return tube([q+A((math.cos(i*turn),math.sin(i*turn)*.3,math.sin(i*turn)))*rad for i,q in enumerate(Q)],r,sides)
def fill(o):       # κλειστό σώμα, αλλιώς το remesh βλέπει μόνο φλούδα
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0); bm.normal_update(); bm.to_mesh(o.data); bm.free()
def build(out):
    bl.clear(); m=Mon(); B=m.B; hd=BONES.index('head'); F=[B['F'][i] for i in np.nonzero(B['M']==0)[0]]; F=[q for q in F if m.W[q,hd].max()<.5]; u=np.unique(np.concatenate(F)); mp=-np.ones(len(m.b),int); mp[u]=range(len(u)); base=bl.mesh('base',m.b[u],[[int(mp[i]) for i in q] for q in F]); m.group(base,m.W[u]); fill(base); d=base.modifiers.new('s','SUBSURF'); d.levels=2; bake.sel([base]); bpy.ops.object.modifier_apply(modifier='s'); t=torso(m,base); L=[]
    # πλευρά, στέρνο, σπόνδυλοι, κλείδες
    cz=.0
    for i in range(9):
        for s in(-1,1):
            P=[]
            for a in np.linspace(.12,2.86-.10*max(0,i-5),22):       # από τη ράχη προς το στέρνο
                y=1.985-i*.052-.085*math.sin(a*.62)-(.02*i*.2 if a>2 else 0); dr=Vector((s*math.sin(a),0,-math.cos(a))); h,_,_,_=t.ray_cast(Vector((0,y,.01))+dr*.6,-dr)
                if h: P.append(A(h)+A(dr)*.0015)
            if len(P)>6: k=len(P); L.append(tube(smooth(P,40),[.0145*(.55+.45*math.sin(math.pi*min(1,.15+j/40))) for j in range(40)],8))
    for i in range(17):
        y=1.33+i*.050; h,_,_,_=t.ray_cast(Vector((0,y,-.6)),Vector((0,0,1)))
        if h: p=A(h); L+=[tube([p+[0,.012,.012],p+[0,-.004,-.014],p+[0,-.018,-.004]],[.013,.012,.006],8)]
    for s in(-1,1): L.append(tube(smooth([(s*.012,2.035,.115),(s*.08,2.065,.118),(s*.15,2.09,.07),(s*.19,2.09,.03)],16),.0115,8)); L.append(tube(smooth([(s*.05,2.02,-.07),(s*.12,1.98,-.085),(s*.10,1.86,-.088),(s*.06,1.92,-.085)],18),.010,8))
    # τένοντες λαιμού που γίνονται καλώδια και μπαίνουν στη λαβή
    N0=HC+A((0,0,-.050))*HK
    for a in np.linspace(0,TAU,8)[:-1]: L.append(tube(smooth([(math.sin(a)*.060,2.05,.045+math.cos(a)*.050),(math.sin(a+.5)*.042,2.20,.085+math.cos(a+.5)*.040),(math.sin(a+1)*.034,2.36,.150+math.cos(a+1)*.034),N0+A((math.sin(a+1.3)*.026,math.cos(a+1.3)*.045,-.004))],24),[.0125]*8+[.0105]*16,7))
    v,f=merge(L); ad=bl.mesh('add',v,f); o=base; bake.sel([base,ad],base); bpy.ops.object.join(); r=base.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=.0048; k=base.modifiers.new('k','SMOOTH'); k.factor=.5; k.iterations=4; bake.sel([base]); [bpy.ops.object.modifier_apply(modifier=x) for x in('r','k')]
    v=bl.verts(base); src=bl.mesh('src',m.b[u],[[int(mp[i]) for i in q] for q in F]); m.group(src,m.W[u]); W=m.near(v[::1],[src]) if len(v)<20000 else None
    base.data.materials.clear(); base.data.materials.append(flesh('skin',(.026,.020,.019),.44,crack=26)); [setattr(p,'use_smooth',True) for p in base.data.polygons]; print('σώμα',len(base.data.polygons))
    low=bake.lower(base,9500); lv=bl.verts(low); W=m.near(lv,[src]); nk=np.clip((lv[:,1]-2.16)/.20,0,1); far=lv[:,1]>2.12; one_=lambda b:one(b,len(lv)); W=np.where(far[:,None],one_('neck')*(1-nk)[:,None]+one_('head')*nk[:,None],W); W/=W.sum(1,keepdims=True); m.group(low,W); pr=[(base,low)]; t2=m.surf(base)
    # καλώδια χωμένα στο δέρμα
    C=[]
    def wrap(P,n,off,r):
        q=[]
        for p in smooth(P,n): h,nn,_,_=t2.find_nearest(Vector(p)); q.append(A(h)+A(nn)*off)
        q=A(q)
        for _ in range(3): q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
        return tube(q,r,6)
    for s in(-1,1):
        arm=[m.J['arm'+('L' if s>0 else 'R')],m.J['fore'+('L' if s>0 else 'R')],m.J['hand'+('L' if s>0 else 'R')]]; P=[]
        for i in range(26): h=i/25*1.96; a=arm[int(h)]; b=arm[int(h)+1]; c=a+(b-a)*(h-int(h)); P.append(c+A((math.cos(i*1.05),0,math.sin(i*1.05)))*.07)
        C.append(wrap(P,150,.003,.0052)); lg=[m.J[x+('L' if s>0 else 'R')] for x in('leg','shin','foot')]; P=[]
        for i in range(16): h=i/15*1.9; a=lg[int(h)]; b=lg[int(h)+1]; c=a+(b-a)*(h-int(h)); P.append(c+A((math.cos(i*.8+s),0,math.sin(i*.8+s)))*.09)
        if s>0: C.append(wrap(P,110,.003,.0058))
    C.append(wrap([(.05,2.02,.13),(-.10,1.86,.15),(-.16,1.66,.05),(-.05,1.50,-.10),(.13,1.44,0),(.02,1.34,.12),(-.14,1.26,.03)],110,.003,.0066)); C.append(wrap([(-.06,2.03,.13),(.09,1.80,.15),(.17,1.60,.03),(0,1.45,-.10),(-.12,1.38,.02),(.03,1.28,.12)],100,.003,.0056))
    v,f=merge(C); cb=bl.mesh('cab',v,f,mat=flesh('cab',(.022,.019,.018),.34,(300,300,300),.25,.002)); lw=bake.lower(cb,2600); m.group(lw,m.near(bl.verts(lw),[src])); pr.append((cb,lw))
    pts=[A((0,2.13,-.02)),A((-.05,1.95,-.19)),A((-.11,1.65,-.25)),A((-.09,1.28,-.26)),A((-.12,.80,-.42)),A((-.08,.30,-.50)),A((0,.045,-.70))]; v,f=coil(pts,210,.030,.0085,.80); co=bl.mesh('coil',v,f,mat=cb.data.materials[0]); W=np.zeros((len(v),len(BONES))); y=v[:,1]; a=np.clip((y-1.5)/.35,0,1); W[:,BONES.index('chest')]=a; W[:,BONES.index('hips')]=1-a; m.group(co,W); lc=bake.lower(co,99999); m.group(lc,W); pr.append((co,lc)); bpy.data.objects.remove(src)
    PV='preview' in sys.argv
    if not PV: bake.unwrap([l for _,l in pr],.003,dict(cab=.55,coil=.5)); bake.bake(pr,1024,out+'/sub',ext=.010,ao=40)
    for h,_ in pr: h.hide_render=not PV
    # κεφάλι
    v,f=grid(handset,(-.13,-.37,-.115),(.13,.37,.15),.0019); f=orient(v,f); hi=bl.mesh('hs',v*HK+HC,simp(v,f,10**9)[1].tolist(),mat=flesh('bk',(.03,.03,.03),.32,(210,210,210),.10,.0015,vc=True,spec=.6)); vcol(hi,hcolor(v,0)); [setattr(p,'use_smooth',True) for p in hi.data.polygons]; print('ακουστικό',len(f)); vl,fl=grid(lambda p:handset(p,True),(-.13,-.37,-.115),(.13,.37,.15),.0034); lo=bl.mesh('hl',vl*HK+HC,orient(vl,fl)); q=bake.lower(lo,4600); bpy.data.objects.remove(lo); q.data.color_attributes.remove(q.data.color_attributes[0]) if q.data.color_attributes else 0; pr=[(hi,q)]
    p,Q,U,uv,*_=mh.proxy('teeth/Teeth_Base',mh.base()['v']); p=(p-p.mean(0))*.1; p-=(p.max(0)+p.min(0))/2; tt,_,_=cup(np.zeros((1,3)),-1); an=.24*-1; R=ex(-an)  # άξονας χοάνης
    p=p*A((2.35,2.35,1.35)); c=A((0,-.232,-.004))+A((0,math.sin(.24),math.cos(.24)))*.050; p=A([A(ex(.24)@Vector(x)) for x in p*A((1,1,1))])*1.0+c; te=bl.mesh('teeth',p*HK+HC,Q,uv,U,gear_teeth()); tl=bake.lower(te,2200); pr.append((te,tl))
    if PV:
        for o in bpy.context.scene.objects:
            if o.name.startswith('low_'): o.hide_render=True
        sys.argv.append('anim'); q=os.environ.get('SH','/tmp/shots'); bl.render(q+'/m1.jpg',(0,0,1.45),(-1.2,-5.6,1.7),(520,1000),58); bl.render(q+'/m2.jpg',(0,0,1.45),(2.4,4.6,1.9),(520,1000),58); bl.render(q+'/m3.jpg',(0,-.2,2.45),(-.55,-1.55,2.35),(1000,1000),60); return
    bake.unwrap([l for _,l in pr],.004,dict(teeth=1.0)); bake.bake(pr,1024,out+'/subhead',ext=.004,ao=40); [m.group(l,'head') for _,l in pr]
    r=lambda v:[round(float(x),4) for x in v]; head=dict(bones=BONES,up=[BONES.index(UP[b]) if UP[b] else -1 for b in BONES],rest=[r(m.J[b]) for b in BONES],tip=[r(m.T[b]) for b in BONES],clips=[]); bake.write(out+'/sub.bin',head,[('sub',bake.surface([low,lw,lc])),('subhead',bake.surface([l for _,l in pr]))])
def gear_teeth():
    p=glob.glob(mh.D+'proxies/teeth/Teeth_Base/textures/teeth.png')[0]; im=A(Image.open(p).convert('RGB'),float)*A((.62,.50,.38)); q=TMP+'/teeth.png'; Image.fromarray(im.astype('u1')).save(q); return cloth('teeth',img=q,rough=.28,dirt=.7,scale=60)
if __name__=='__main__':
    t=time.time(); out=sys.argv[1]
    if 'anim' not in sys.argv: build(out); print(round(time.time()-t),'s')
    if 'preview' in sys.argv: sys.exit()
    import subanim; subanim.make(out+'/sub.bin')
