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
for s,g in(('L',1),('R',-1)): NJ.update({'clav'+s:(g*.02,2.015,.06),'arm'+s:(g*.192,1.962,.02),'fore'+s:(g*.30,1.42,-.02),'hand'+s:(g*.33,.82,.10),'leg'+s:(g*.095,1.25,.0),'shin'+s:(g*.135,.68,.065),'foot'+s:(g*.125,.105,-.04),'toe'+s:(g*.150,.035,.115)}); NT['toe'+s]=(g*.158,.018,.21)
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
# ---------------------------------------------------------------- θόρυβος και φωτογραφημένες υφές
def nz(p,f,s=0): x,y,z=p[...,0]*f+s,p[...,1]*f+s*2.1,p[...,2]*f-s; return (np.sin(x+np.sin(y*1.3+z))*np.sin(y*1.1+np.sin(z*1.7+x))+np.sin(z*1.2+np.sin(x*1.5+y)))/2
def pn(p,s=0):
    """Θόρυβος Perlin, περίπου -1 ως 1."""
    i=np.floor(p).astype(np.int64); f=p-i; u=f*f*f*(f*(f*6-15)+10); out=0
    for c in range(8):
        o=A([c&1,c>>1&1,c>>2]); q=i+o; h=(q[...,0]*374761393+q[...,1]*668265263+q[...,2]*2147483647+s*974711)&0xffffffff; h=((h^(h>>13))*1274126177)&0xffffffff; h^=h>>16
        g=np.stack([(h&1023)/511.5-1,(h>>10&1023)/511.5-1,(h>>20&1023)/511.5-1],-1); w=np.where(o,u,1-u).prod(-1); out=out+w*(g*(f-o)).sum(-1)
    return out*1.5
def fbm(p,s=0,n=4): return sum(pn(p*2**k,s+k)*.5**k for k in range(n))
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
mixc=lambda a,b,k:a*(1-k[...,None])+b*k[...,None]
PHOTO=os.environ.get('PH','/tmp/ph')      # python3 fetch_ph.py tex /tmp/ph 2k fabric_leather_02 tree_bark_03
def scan(n,f,box):
    """Κομμάτι φωτογραφημένης υφής που επαναλαμβάνεται καθρεφτιστά, χωρίς ραφές."""
    im=Image.open(f'{PHOTO}/{n}/{f}.jpg').convert('L'); w,h=im.size; im=A(im.crop((int(box[0]*w),int(box[1]*h),int(box[2]*w),int(box[3]*h))).resize((1024,1024)),float)
    lo=A(Image.fromarray(im.astype('u1')).filter(__import__('PIL.ImageFilter').ImageFilter.GaussianBlur(90)),float); im=np.clip((im-lo)/max(im.std(),1)*42+128,0,255); im=np.concatenate([im,im[:,::-1]],1); im=np.concatenate([im,im[::-1]],0); q=f'{TMP}/{n}_{f}_s.png'; Image.fromarray(im.astype('u1')).save(q); return q
# ---------------------------------------------------------------- ακουστικό
def cup(p,s):
    """Χοάνη: t στον άξονα, r ακτίνα. s=1 ακουστικό (πάνω), s=-1 μικρόφωνο (κάτω)."""
    a=A((0,s*.232,-.004)); an=.24*s; u=A((0,-math.sin(an),math.cos(an))); q=p-a; t=q@u; o=q-t[...,None]*u; r=ln(o); return t,r,o
def uncup(t,r,an,s):
    u=A((0,-math.sin(.24*s),math.cos(.24*s))); e=A((1.,0,0)); v=np.cross(u,e); return A((0,s*.232,-.004))+u*t+(e*math.cos(an)+v*math.sin(an))*r
def prof(t): k=np.clip(t/.085,0,1); return .046+.066*k*k*(3-2*k)
def cupd(p,s):
    t,r,o=cup(p,s); d=np.maximum((r-prof(t))*.8,np.abs(t-.052)-.066); d=smax(d,(t-.118),.005)
    for g in(.070,.096): d=np.maximum(d,-np.maximum(np.abs(t-g)-.0011,prof(t)-.0024-r))
    lip=np.sqrt((r-.106)**2+(t-.112)**2)-.0085; d=smin(d,lip,.004); return smax(d,-(np.sqrt((r/.100)**2+((t-.124)/.022)**2)-1)*.02,.003)
def holes(p):
    t,r,o=cup(p,1); an=np.arctan2(o[...,1],o[...,0]); H=r-.0080
    for n,R in((6,.032),(11,.060),(16,.084)): h=np.sqrt((r*np.cos(np.abs((an*n/TAU)%1-.5)*TAU/n)-R)**2+(r*np.sin(np.abs((an*n/TAU)%1-.5)*TAU/n))**2)-.0068; H=np.minimum(H,h)
    return np.maximum(H,.070-t)
def breach(p):       # σπασμένο μικρόφωνο: δόντια από βακελίτη γύρω από το στόμα
    t,r,o=cup(p,-1); an=np.arctan2(o[...,1],o[...,0]); z=(an/TAU*13)%1; R=.084+.005*np.sin(an*3+1)+.007*(np.abs(z-.35)*2-.6)+.003*np.sin(an*23+2); return np.maximum(r-R+np.clip(.09-t,0,1)*.10,.036-t)
def crackf(p): return np.minimum(np.abs(nz(p,13,1.3)+.30*nz(p,41,.4)-.10),np.abs(nz(p,11,4.1)+.35*nz(p,37,2.2)+.22))
def _strands():
    """Τένοντες που έχουν φυτρώσει πάνω στο ακουστικό: από τον λαιμό στη λαβή και μετά σαν δάχτυλα γύρω από τις χοάνες."""
    r=np.random.RandomState(5); L=[]
    for s in(1,-1):
        n=9
        for i in range(n):
            an=TAU*i/n+r.uniform(-.2,.2); an+=.0; P=[A((r.uniform(-.02,.02),s*r.uniform(.05,.12),-.075+r.uniform(0,.01)))]; end=r.uniform(.045,.112); w=r.uniform(-.35,.35)
            for t in np.linspace(-.012,end,6): P.append(uncup(t,(prof(t) if t>.0 else .034+(t+.012)*1.0)+.0005,an+w*max(0,t)/.1+r.uniform(-.05,.05),s))
            k=r.uniform(.0055,.0095); L.append((P,[k*1.1]+[k*(1-.80*(j/5)**1.5) for j in range(6)]))
    for i in range(7):       # κατά μήκος της λαβής
        a=TAU*i/7+.2; P=[]
        for y in np.linspace(-.20,.20,8): c=-.056+.9*y*y; a+=r.uniform(-.28,.28); P.append(A((math.cos(a)*.036,y,c+math.sin(a)*.036)))
        L.append((P,[r.uniform(.006,.010)*(.75+.5*r.rand()) for _ in P]))
    return L
STR=_strands()
def fleshd(p):
    """Σάρκα πάνω στον βακελίτη."""
    d=np.full(p.shape[:-1],9.)
    for P,R in STR:
        for i in range(len(P)-1):
            a,b=P[i],P[i+1]; lo=np.minimum(a,b)-.03; hi=np.maximum(a,b)+.03; m=((p>lo)&(p<hi)).all(-1)
            if m.any(): e=cone(p[m],a,b,R[i],R[i+1]); d[m]=smin(d[m],e,.007)
    return d
def lips(p):
    t,r,o=cup(p,-1); an=np.arctan2(o[...,1],o[...,0]); R=.0665+.0040*np.sin(an*2+.6)+.003*np.sin(an*5+1.2); T=.070+.005*np.sin(an*3); fold=np.abs(np.sin(an*17+1.7*np.sin(an*5)+nz(p,60)*1.2))**.5*2-1; return (np.sqrt(((r-R)*.62)**2+((t-T)*.85)**2)-.0088-.0011*fold-.0025*np.sin(an*4+1))*.8
def throat(p):       # βαθύ σκοτεινό στόμα
    t,r,o=cup(p,-1); an=np.arctan2(o[...,1],o[...,0]); return np.maximum((np.sqrt((r/.060)**2+((t-.075)/.066)**2)-1)*.055+.0012*np.sin(t*900+3*np.sin(an*3)),-.03-t)
def parts(p,low=False):
    """(βακελίτης, σάρκα) χωριστά, για να πάρουν άλλο χρώμα."""
    b=None; P=[(0,-.235,.012),(0,-.165,-.022),(0,-.08,-.052),(0,0,-.060),(0,.08,-.052),(0,.165,-.022),(0,.235,.012)]; R=[.046,.037,.033,.033,.033,.037,.046]
    for i in range(6): e=cone(p,P[i],P[i+1],R[i],R[i+1]); b=e if b is None else smin(b,e,.02)
    b=smin(b,smax(np.abs(p[...,0])-.010,b-.0055,.003),.004)         # ράχη στη λαβή
    for y in(-.115,.115): q=np.maximum(np.abs(p[...,1]-y)-.008,b-.0028); b=smin(b,q,.0012)      # μεταλλικά δαχτυλίδια
    for s in(1,-1): b=smin(b,cupd(p,s),.010)
    b=smax(b,-breach(p),.0015)
    if not low:
        b=np.maximum(b,-holes(p)); c=crackf(p); b=b+np.where(b>-.012,.0030*np.exp(-(c/.018)**2),0)
        t,r,_=cup(p,-1); t2,r2,_=cup(p,1); e=np.minimum(np.abs(r-.112)+np.abs(t-.112),np.abs(r2-.112)+np.abs(t2-.112)); b=b+.006*np.clip(nz(p,52,3.)-.45,0,1)*np.exp(-(e/.016)**2)      # φαγωμένα χείλη
    f=np.minimum(fleshd(p),9); f=smin(f,lips(p),.006); f=np.maximum(f,-throat(p)); 
    # το βάθος του στόματος έχει τοίχωμα από σάρκα
    t,r,o=cup(p,-1); wall=np.maximum(np.maximum(-throat(p),throat(p)-.010),np.maximum(r-.088,np.maximum(t-.074,-.034-t))); f=np.minimum(f,wall); b=np.maximum(b,-(throat(p)-.004)); return b,f
def handset(p,low=False):
    b,f=parts(p,low)
    if not low: f=f+.0009*nz(p,210)+.0012*nz(p,95,2.)
    return smin(b,f,.0028)
def hcolor(p):
    b,f=parts(p); k=sst(-.0012,.0016,b-f); t,r,o=cup(p,-1); t2,r2,_=cup(p,1); c=crackf(p)
    # βακελίτης: σχεδόν μαύρος, ξεθωριασμένος στις ακμές, σκόνη και γρατζουνιές
    dust=np.clip(fbm(p*22,3)*.9+.35,0,1); bk=mixc(A((.012,.0105,.010)),A((.050,.041,.032)),dust**2*.75); edge=np.exp(-((np.minimum(np.abs(r-.112),np.abs(r2-.112)))/.006)**2)*np.clip(fbm(p*60,9)+.55,0,1); bk=mixc(bk,A((.115,.052,.026)),edge*.8)
    ring=np.exp(-((np.abs(np.abs(p[...,1])-.115)/.0085)**6))*(p[...,2]<-.004); bk=mixc(bk,A((.20,.15,.095))*(1+.5*fbm(p*90,4)[...,None]),ring*np.clip(1.1-np.clip(fbm(p*50,7)*1.6,0,1),0,1)); bk=mixc(bk,A((.030,.006,.005)),np.exp(-(c/.030)**2)*.8)
    h=sst(.003,-.001,holes(p)); bk=mixc(bk,A((.055,.008,.006)),h)
    # σάρκα: στεγνή έξω, υγρή μέσα
    m=fbm(p*34,11); dry=mixc(A((.105,.048,.036)),A((.030,.014,.013)),np.clip(m*1.1+.5,0,1)); wet=mixc(A((.105,.018,.014)),A((.030,.005,.005)),np.clip(m*1.5+.5,0,1)); wet=mixc(wet,A((.12,.060,.035)),sst(.25,.7,fbm(p*55,17))*.6); into=sst(.105,.070,r)*sst(-.05,.02,t); fl=mixc(dry,wet,into); deep=sst(.055,.005,t)*sst(.09,.05,r); fl=mixc(fl,A((.006,.001,.001)),deep)
    col=mixc(bk,fl,k); ro=.42+.30*dust-.12*edge; ro=ro*(1-ring)+.45*ring; ro=ro*(1-k)+(.62-.40*into)*k; return np.clip(col,0,1),np.clip(ro,.12,1)
def attr(o,name,c,a=None):
    x=np.concatenate([c,(np.ones(len(c)) if a is None else a)[:,None]],1); q=o.data.color_attributes.new(name,'FLOAT_COLOR','POINT'); q.data.foreach_set('color',x.astype('f4').ravel())
def organic(name,skin,dry,sa=5.,sb=3.5,bump=.9,dist=.0022,contrast=.9,spec=.45):
    """Υλικό από χρώμα κορυφής (alpha: τραχύτητα) και φωτογραφημένο ανάγλυφο. Το 'mask' λέει πού το δέρμα είναι ξερό."""
    m=bl.material(name,(.5,.5,.5),.5); t=m.node_tree; N=t.nodes.new; L=t.links.new; b=t.nodes['Principled BSDF']; b.inputs['Specular IOR Level'].default_value=spec; g=N('ShaderNodeNewGeometry')
    def tex(img,sc):
        mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(sc,)*3; L(g.outputs['Position'],mp.inputs[0]); i=N('ShaderNodeTexImage'); i.image=bpy.data.images.load(img,check_existing=True); i.image.colorspace_settings.name='Non-Color'; i.projection='BOX'; i.projection_blend=.35; L(mp.outputs[0],i.inputs[0]); return i.outputs[0]
    c=N('ShaderNodeVertexColor'); c.layer_name='col'; k=N('ShaderNodeVertexColor'); k.layer_name='mask'; sp=N('ShaderNodeSeparateColor'); L(k.outputs[0],sp.inputs[0])
    mx=N('ShaderNodeMix'); L(sp.outputs[0],mx.inputs[0]); L(tex(skin,sa),mx.inputs[2]); L(tex(dry,sb),mx.inputs[3]); h=mx.outputs[0]
    r=N('ShaderNodeMapRange'); L(h,r.inputs[0]); r.inputs[1].default_value=.22; r.inputs[2].default_value=.78; r.inputs[3].default_value=1-contrast*.62; r.inputs[4].default_value=1+contrast*.45; v=N('ShaderNodeVectorMath'); v.operation='SCALE'; L(c.outputs[0],v.inputs[0]); L(r.outputs[0],v.inputs[3]); L(v.outputs[0],b.inputs['Base Color'])
    q=N('ShaderNodeMath'); q.operation='MULTIPLY_ADD'; L(h,q.inputs[0]); q.inputs[1].default_value=-.30; z=N('ShaderNodeMath'); z.operation='ADD'; z.inputs[1].default_value=.15; L(c.outputs[1],z.inputs[0]); L(z.outputs[0],q.inputs[2]); L(q.outputs[0],b.inputs['Roughness'])
    n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=420; n.inputs['Detail'].default_value=3; L(g.outputs['Position'],n.inputs['Vector']); b0=N('ShaderNodeBump'); b0.inputs['Strength'].default_value=.35; b0.inputs['Distance'].default_value=.0009; L(n.outputs[0],b0.inputs['Height'])
    bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=dist; L(h,bp.inputs['Height']); L(b0.outputs[0],bp.inputs['Normal']); L(bp.outputs[0],b.inputs['Normal']); return m
def nearw(v,src,k=6):
    """Βάρη από τις κοντινότερες κορυφές."""
    from scipy.spatial import cKDTree
    d,i=cKDTree(bl.verts(src)).query(v,k); G=PP.read(src); w=1/(d+.004); R=(G[i]*w[...,None]).sum(1); return R/R.sum(1,keepdims=True)
def normals(o):
    n=np.empty(len(o.data.vertices)*3,'f4'); o.data.vertices.foreach_get('normal',n); n=n.reshape(-1,3).astype(float); return np.stack([n[:,0],n[:,2],-n[:,1]],1)
def veins(t,m,seed=3):
    """Φλέβες: μονοπάτια πάνω στο δέρμα που διακλαδίζονται. [(σημεία, πάχος)]"""
    r=np.random.RandomState(seed); out=[]
    def walk(p,d,n,w,dep):
        P=[];R=[]
        for i in range(n):
            h,nn,_,_=t.find_nearest(Vector(p)); 
            if h is None: break
            nn=A(nn); P.append(A(h)); R.append(w*(1-.7*i/n)); d=d+r.normal(0,.34,3); d-=nn*(d@nn); d/=np.linalg.norm(d); p=A(h)+d*.0075
            if dep<2 and r.rand()<.075 and i>4: walk(p,d+r.normal(0,.8,3),int(n*r.uniform(.3,.6)),w*.7,dep+1)
        if len(P)>4: out.append((A(P),A(R)))
    for s in 'LR':
        for a,b,n,c in(('arm','fore',60,4),('fore','hand',60,6),('leg','shin',60,4),('shin','foot',60,4)):
            for _ in range(c): x=m.J[a+s]; y=m.J[b+s]; e=r.normal(0,1,3)*[.05,0,.05]; walk(x+(y-x)*r.uniform(.05,.5)+e,(y-x)/np.linalg.norm(y-x),n,r.uniform(.0022,.0034),0)
    for _ in range(12): walk(A((r.uniform(-.14,.14),r.uniform(1.45,2.0),r.choice([-.2,.2]))),A((r.normal(0,.6),r.choice([-1,1]),0)),40,r.uniform(.0018,.003),0)
    return out
def flay(o,m,src):
    """Λεπτομέρεια στο δέρμα: μυϊκές ίνες κατά μήκος των οστών, ζάρες στις κλειδώσεις, φλέβες, μελανιές, νεκρά άκρα."""
    from scipy.spatial import cKDTree
    v=bl.verts(o); n=normals(o); W=nearw(v,src); fib=np.zeros(len(v)); wr=np.zeros(len(v)); far=np.zeros(len(v)); big=fbm(v*7,2)
    for i,b in enumerate(BONES):
        w=W[:,i]; q=w>.02
        if not q.any(): continue
        a=m.J[b]; d=m.T[b]-a; Lb=np.linalg.norm(d); d=d/Lb; p=v[q]-a; al=p@d; pe=p-al[:,None]*d; limb=b[:-1] in('arm','fore','hand','leg','shin','foot') or b[:-2] in('ix','md','rg','pk','tb') or b=='neck'; f=105 if limb else 62
        x=pe*f+(d*al[:,None])*(7 if limb else 16); fib[q]+=w[q]*(1-2*np.abs(pn(x+i*3.7,i)))*(1.0 if limb else .55); wr[q]+=w[q]*np.exp(-(al/.045)**2)*np.sin(al*430+3*pn(p*30,i))*(1 if limb else 0)
        g={'hand':.80,'foot':.75,'toe':1.,'fore':.0,'shin':.0}.get(b[:-1],1. if b[:-2] in('ix','md','rg','pk','tb') else 0.); e=np.clip(al/Lb,0,1); far[q]+=w[q]*(g if b[:-1] not in('fore','shin') else sst(.35,1.05,e)*.80)
    far=np.maximum(far,sst(2.02,2.24,v[:,1])*.95); m1=fbm(v*9,21); m2=fbm(v*26,31); far=np.clip(far+m1*.35*(far>.04),0,1)
    V=veins(m.surf(o),m); P=np.concatenate([a for a,_ in V]); R=np.concatenate([b for _,b in V]); d,i=cKDTree(P).query(v); vn=np.exp(-(d/(R[i]*1.05))**2)*(1-.6*far)
    h=fib*(.0019+.0013*far)+wr*.0011+big*.0022+vn*R[i]*.85; v2=v+n*h[:,None]; bl.setverts(o,v2); hole=np.clip(-fib,0,1)
    pale=mixc(A((.165,.132,.106)),A((.098,.076,.066)),np.clip(m1*1.2+.45,0,1)); liv=sst(.05,.55,fbm(v*5.5,41)+.25*m2); c=mixc(pale,A((.060,.030,.036)),liv*.9); c=mixc(c,A((.140,.110,.060)),sst(.25,.7,fbm(v*8,51))*.5); red=sst(.35,.75,fbm(v*13,61)+.2*m2); c=mixc(c,A((.105,.022,.016)),red*.75)
    c=mixc(c,A((.040,.030,.045)),vn*.75); c=mixc(c,c*.40,hole*.75); dead=mixc(A((.030,.022,.019)),A((.011,.009,.009)),np.clip(m2+.5,0,1)); c=mixc(c,dead,sst(.22,.78,far)); c=mixc(c,A((.055,.040,.028)),sst(.10,.65,-v[:,1]*.9+.62+m1*.3)*.7)      # βρωμιά προς τα πόδια
    ro=.56+.12*m2-.20*red+.10*far-.10*vn; attr(o,'col',np.clip(c,.004,1),np.clip(ro,.22,.95)); attr(o,'mask',np.repeat(sst(.15,.7,far)[:,None],3,1)); return W
def coil(P,n,rad,r,turn,sides=5): Q=smooth(P,n); return tube([q+A((math.cos(i*turn),math.sin(i*turn)*.3,math.sin(i*turn)))*rad for i,q in enumerate(Q)],r,sides)
def fill(o):       # κλειστό σώμα, αλλιώς το remesh βλέπει μόνο φλούδα
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0); bm.normal_update(); bm.to_mesh(o.data); bm.free()
def build(out):
    bl.clear()
    if 'head' not in sys.argv: body(out)
    skull(out)
def body(out):
    m=Mon(); B=m.B; hd=BONES.index('head'); F=[B['F'][i] for i in np.nonzero(B['M']==0)[0]]; F=[q for q in F if m.W[q,hd].max()<.5]; u=np.unique(np.concatenate(F)); mp=-np.ones(len(m.b),int); mp[u]=range(len(u)); base=bl.mesh('base',m.b[u],[[int(mp[i]) for i in q] for q in F]); m.group(base,m.W[u]); fill(base); d=base.modifiers.new('s','SUBSURF'); d.levels=2; bake.sel([base]); bpy.ops.object.modifier_apply(modifier='s'); t=torso(m,base); L=[]
    # πλευρά, στέρνο, σπόνδυλοι, κλείδες
    cz=.0
    rr=np.random.RandomState(2)
    for i in range(10):
        for s in(-1,1):
            P=[]; end=2.80-.03*i-.20*max(0,i-5)-rr.uniform(0,.10); of=rr.uniform(-.006,.006)
            for a in np.linspace(.12,end,26):       # από τη ράχη, κάτω και μπροστά, και μετά ο χόνδρος ανεβαίνει προς το στέρνο
                q_=a/math.pi; y=1.992-i*.050+of-.115*math.sin(min(q_,.72)/.72*math.pi/2)*(.75+.03*i)+(.060+.012*i)*max(0,(q_-.62)/.38)**1.4; dr=Vector((s*math.sin(a),0,-math.cos(a))); h,_,_,_=t.ray_cast(Vector((0,y,.01))+dr*.6,-dr)
                if h: P.append(A(h)-A(dr)*.0002)
            if len(P)>6: L.append(tube(smooth(P,44),[.0138*min(1,.35+j/7)*(1-.70*(j/43)**3) for j in range(44)],8))
    for i in range(17):
        y=1.33+i*.050; h,_,_,_=t.ray_cast(Vector((0,y,-.6)),Vector((0,0,1)))
        if h: p=A(h); L+=[tube([p+[0,.012,.012],p+[0,-.004,-.014],p+[0,-.018,-.004]],[.013,.012,.006],8)]
    def on(P,off,b=False): return [(lambda h:A(h[0])+A(h[1])*off if h[0] else A(q))(t.find_nearest(Vector(q))) for q in smooth(P,20)]
    for s in(-1,1): L.append(tube(smooth(on([(s*.014,2.00,.12),(s*.060,2.012,.125),(s*.115,2.020,.085),(s*.165,2.005,.045)],.001)[::4]+[A((s*.178,1.990,.030))],20),[.0105*(.75+.45*abs(j/19-.45)) for j in range(20)],8)); L.append(tube(smooth([(s*.05,2.02,-.07),(s*.12,1.98,-.085),(s*.10,1.86,-.088),(s*.06,1.92,-.085)],18),.010,8))
    # τένοντες λαιμού που γίνονται καλώδια και μπαίνουν στη λαβή
    N0=HC+A((0,0,-.050))*HK
    for a in np.linspace(0,TAU,8)[:-1]: L.append(tube(smooth([(math.sin(a)*.060,2.05,.045+math.cos(a)*.050),(math.sin(a+.5)*.042,2.20,.085+math.cos(a+.5)*.040),(math.sin(a+1)*.034,2.36,.150+math.cos(a+1)*.034),N0+A((math.sin(a+1.3)*.026,math.cos(a+1.3)*.045,-.004))],24),[.0125]*8+[.0105]*16,7))
    for q in 'LR':       # κόμποι στα δάχτυλα και μακριά νύχια
        for f_ in('ix','md','rg','pk','tb'):
            a=m.J[f_+'1'+q]; b=m.J[f_+'2'+q]; c=m.T[f_+'2'+q]; e=(c-b)/np.linalg.norm(c-b); k_=.0092 if f_!='pk' else .0078
            for z,g_ in((a,1.15),(b,1.0),(b+(c-b)*.52,.86)): d_=(b-a)/np.linalg.norm(b-a); L.append(tube([z-d_*.011,z-d_*.004,z+d_*.004,z+d_*.011],[k_*g_*.6,k_*g_,k_*g_,k_*g_*.6],8))
            L.append(tube([b,b+(c-b)*.5,c-e*.004,c+e*.020+A((0,-.002,.004)),c+e*.040+A((0,-.004,.012))],[k_*.78,k_*.68,k_*.66,.0048,.0016],8))
    v,f=merge(L); ad=bl.mesh('add',v,f); o=base; bake.sel([base,ad],base); bpy.ops.object.join(); r=base.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=.0033; k=base.modifiers.new('k','SMOOTH'); k.factor=.5; k.iterations=9; bake.sel([base]); [bpy.ops.object.modifier_apply(modifier=x) for x in('r','k')]
    v=bl.verts(base); src=bl.mesh('src',m.b[u],[[int(mp[i]) for i in q] for q in F]); m.group(src,m.W[u]); SK=organic('skin',scan('fabric_leather_02','h',(.46,0,1,1)),scan('tree_bark_03','h',(.36,.1,.80,.9)))
    base.data.materials.clear(); base.data.materials.append(SK); flay(base,m,src); [setattr(p,'use_smooth',True) for p in base.data.polygons]; print('σώμα',len(base.data.polygons))
    low=bake.lower(base,24000); lv=bl.verts(low); W=nearw(lv,src); nk=np.clip((lv[:,1]-2.16)/.20,0,1); far=lv[:,1]>2.12; one_=lambda b:one(b,len(lv)); W=np.where(far[:,None],one_('neck')*(1-nk)[:,None]+one_('head')*nk[:,None],W); W/=W.sum(1,keepdims=True); m.group(low,W); pr=[(base,low)]; t2=m.surf(base)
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
        for i in range(16): h=i/15*1.9; a=lg[int(h)]; b=lg[int(h)+1]; c=a+(b-a)*(h-int(h)); P.append(c+A((math.cos(i*.8+s),0,math.sin(i*.8+s)))*.05)
        if s>0: C.append(wrap(P,110,.003,.0058))
    C.append(wrap([(.05,2.02,.13),(-.10,1.86,.15),(-.16,1.66,.05),(-.05,1.50,-.10),(.13,1.44,0),(.02,1.34,.12),(-.14,1.26,.03)],110,.003,.0066)); C.append(wrap([(-.06,2.03,.13),(.09,1.80,.15),(.17,1.60,.03),(0,1.45,-.10),(-.12,1.38,.02),(.03,1.28,.12)],100,.003,.0056))
    v,f=merge(C); cb=bl.mesh('cab',v,f,mat=bl.material('cab',(.014,.0125,.012),.40)); lw=bake.lower(cb,3200); m.group(lw,m.near(bl.verts(lw),[src])); pr.append((cb,lw))
    pts=[A((0,2.13,-.02)),A((-.05,1.95,-.19)),A((-.11,1.65,-.25)),A((-.09,1.28,-.26)),A((-.12,.80,-.42)),A((-.08,.30,-.50)),A((0,.045,-.70))]; v,f=coil(pts,210,.030,.0085,.80); co=bl.mesh('coil',v,f,mat=cb.data.materials[0]); W=np.zeros((len(v),len(BONES))); y=v[:,1]; a=np.clip((y-1.5)/.35,0,1); W[:,BONES.index('chest')]=a; W[:,BONES.index('hips')]=1-a; m.group(co,W); lc=bake.lower(co,99999); m.group(lc,W); pr.append((co,lc)); bpy.data.objects.remove(src)
    PV='preview' in sys.argv
    if not PV: bake.unwrap([l for _,l in pr],.003,dict(cab=.55,coil=.5)); bake.bake(pr,2048,out+'/sub',ext=.010,ao=32)
    for h,_ in pr: h.hide_render=not PV
    globals().update(MO=m,LOW=[low,lw,lc])
def skull(out):
    PV='preview' in sys.argv; m=globals().get('MO') or Mon()
    B0,B1=(-.135,-.375,-.125),(.135,.375,.155); v,f=grid(handset,B0,B1,.0018); f=orient(v,f); v,f=simp(v,f,700000); col,ro=hcolor(v); fl=np.zeros((len(v),3)); b_,f_=parts(v); fl[:]=sst(-.001,.002,b_-f_)[:,None]
    hi=bl.mesh('hs',v*HK+HC,f.tolist(),mat=organic('bk',scan('fabric_leather_02','h',(.46,0,1,1)),scan('tree_bark_03','h',(.36,.1,.80,.9)),9.,7.,.55,.0012,.55,.55)); attr(hi,'col',col,ro); attr(hi,'mask',fl); print('ακουστικό',len(f))
    vl,g_=grid(lambda p:handset(p,True),B0,B1,.0030); lo=bl.mesh('hl',vl*HK+HC,orient(vl,g_).tolist()); q=bake.lower(lo,9500); q.name='low_hs'; bpy.data.objects.remove(lo); pr=[(hi,q)]
    # ανθρώπινα δόντια, ανοιχτά, με κλωστές σάλιου ανάμεσα
    p,Q,U,uv,*_=mh.proxy('teeth/Teeth_Base',mh.base()['v']); p=(p-p.mean(0))*.1; p-=(p.max(0)+p.min(0))/2; cc=PP.comps(Q,len(p)); an=.24; bite=p[:,1]-np.interp(p[:,2],[-.030,.036],[.0108,-.0002]); big_=np.argmax(np.bincount(cc)); up=np.where(cc==big_,sst(-.0035,.0035,bite),0.)
    for c in set(cc)-{big_}: up[cc==c]=float(bite[cc==c].mean()>0)
    p=p*A((2.95,2.60,1.75))
    h=A((0,.012,-.050)); jaw=lambda rt,dy:(p-h)@A(ex(rt).to_matrix()).T+h+A((0,dy,0))
    p=jaw(-.14,.0125)*up[:,None]+jaw(.21,-.002)*(1-up[:,None])
    def seat(x): return A([A(ex(an)@Vector(y)) for y in x])+A((0,-.232,-.004))+A((0,math.sin(an),math.cos(an)))*.040
    te=bl.mesh('teeth',seat(p)*HK+HC,Q,uv,U,gear_teeth()); tl=bake.lower(te,3000); pr.append((te,tl)); r_=np.random.RandomState(8); S=[]
    for i in range(7):
        x=r_.uniform(-.036,.036); z=.036-x*x*11; a=A((x,.018,z)); c=A((x+r_.uniform(-.012,.012),-.022,z-.002)); L_=[a+(c-a)*k+A((0,-.003*math.sin(k*3.14),.003*math.sin(k*3.14))) for k in np.linspace(0,1,7)]; w=r_.uniform(.0006,.0016); S.append(tube(seat(A(L_)),[w*(1+1.6*abs(k*2-1)**3) for k in np.linspace(0,1,7)],6))
    v,f=merge(S); sg=bl.mesh('spit',v*HK+HC,f,mat=bl.material('spit',(.20,.055,.040),.12)); sl=bake.lower(sg,700); pr.append((sg,sl))
    if PV:
        for o in bpy.context.scene.objects:
            if o.name.startswith('low_'): o.hide_render=True
        sys.argv.append('anim'); q=os.environ.get('SH','/tmp/shots'); 'head' in sys.argv or bl.render(q+'/m1.jpg',(0,0,1.45),(-1.2,-5.6,1.7),(520,1000),58); 'head' in sys.argv or bl.render(q+'/m2.jpg',(0,0,1.45),(2.4,4.6,1.9),(520,1000),58); bl.render(q+'/m3.jpg',(0,-.2,2.45),(-.55,-1.55,2.35),(1000,1000),60); 'head' in sys.argv or bl.render(q+'/m4.jpg',(0,0,1.75),(-.6,-2.2,1.9),(1000,1000),55); return
    bake.unwrap([l for _,l in pr],.003,dict(teeth=1.0,spit=.5)); bake.bake(pr,2048,out+'/subhead',ext=.005,ao=32); [m.group(l,'head') for _,l in pr]
    r=lambda v:[round(float(x),4) for x in v]; head=dict(bones=BONES,up=[BONES.index(UP[b]) if UP[b] else -1 for b in BONES],rest=[r(m.J[b]) for b in BONES],tip=[r(m.T[b]) for b in BONES],clips=[]); bake.write(out+'/sub.bin',head,[('sub',bake.surface(LOW)),('subhead',bake.surface([l for _,l in pr]))])
def gear_teeth():
    p=glob.glob(mh.D+'proxies/teeth/Teeth_Base/textures/teeth.png')[0]; im=A(Image.open(p).convert('RGB'),float); gum=np.clip((im[...,0]-im[...,1]-35)/40,0,1)[...,None]; im=im*(A((.50,.37,.23))*(1-gum)+A((.26,.11,.10))*gum); q=TMP+'/teeth.png'; Image.fromarray(im.astype('u1')).save(q); return cloth('teeth',img=q,rough=.30,dirt=.9,scale=60)
if __name__=='__main__':
    t=time.time(); out=sys.argv[1]
    if 'anim' not in sys.argv: build(out); print(round(time.time()-t),'s')
    if 'preview' in sys.argv: sys.exit()
    import subanim; subanim.make(out+'/sub.bin')
