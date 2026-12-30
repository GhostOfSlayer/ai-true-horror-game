"""Η μάσκα αερίου: σάρωση από το Poly Haven (old_gas_mask, CC0). Κεφάλι και σύνδεσμος άκαμπτα στο κεφάλι, ο σωλήνας κατεβαίνει στο στήθος, το φίλτρο κρέμεται στη μέση."""
import os,bpy,math
import numpy as np
from PIL import Image
import bl,bake
from people import BONES
from gear import ray,smooth
A=np.array; SRC=os.environ.get('PROPS','/home/user/tools/ph/m')+'/old_gas_mask/'
EYE=A((0,.004,.095))          # ανάμεσα στα τζάμια (Υ πάνω, Ζ μπροστά)
def textures(out):
    t=SRC+'textures/old_gas_mask_'; d=A(Image.open(t+'diff_1k.jpg').convert('RGB'),float)/255; r=A(Image.open(t+'arm_1k.jpg').convert('RGB'),float)/255
    pic=lambda a:Image.fromarray((np.clip(a,0,1)*255).round().astype('u1')); pic(d*(.35+.65*r[...,:1])).save(out+'/mask.webp',quality=90,method=6); Image.open(t+'nor_gl_1k.jpg').convert('RGB').save(out+'/mask_n.webp',quality=92,method=6); pic(np.stack([r[...,1],r[...,2],r[...,1]],-1)).resize((512,512),Image.LANCZOS).save(out+'/mask_r.webp',quality=84,method=6)
def load():
    """Κομμάτια: [(όνομα, κορυφές, τρίγωνα, uv ανά γωνία)]"""
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=SRC+'old_gas_mask.gltf'); o=next(q for q in bpy.data.objects if q not in old and q.type=='MESH'); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT'); L=[]
    for q in [q for q in bpy.data.objects if q not in old and q.type=='MESH']:
        bpy.ops.object.select_all(action='DESELECT'); q.select_set(True); bpy.context.view_layer.objects.active=q; q.data.materials.clear(); n=len(q.data.vertices); lo=A([v.co[2] for v in q.data.vertices]).min(); name={1238:'head',385:'ring',194:'pin',953:'lens',920:'conn',870:'joint',1192:'box',2976:'hose'}[n]
        want=dict(head=2476,ring=160,pin=40,lens=1000,conn=520,joint=260,box=560,hose=1700)[name]; k=sum(len(p.vertices)-2 for p in q.data.polygons); d=q.modifiers.new('d','DECIMATE'); d.ratio=min(1,want/k); d.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d'); q.modifiers.new('t','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t')
        v=A([x.co for x in q.data.vertices],float); v=np.stack([v[:,0],v[:,2],-v[:,1]],1); L.append((name,v,[list(p.vertices) for p in q.data.polygons],A([list(u.uv) for u in q.data.uv_layers[0].data]))); bpy.data.objects.remove(q)
    return L
class Fit:       # από τον χώρο της σάρωσης στο κεφάλι
    def __init__(s,m):
        hd=m.b[:13380]; ok=(np.abs(hd[:,1]-m.eye[1])<.012)&(m.W[:13380,BONES.index('head')]>.8)&(hd[:,2]<m.eye[2]-.05)&(hd[:,2]>m.eye[2]-.16); w=np.sort(np.abs(hd[ok][:,0]))[-4]; s.k=float(np.clip((w+.004)/.090,.88,1.06)); s.o=A((0,m.eye[1]-.002,m.eye[2]+.036)); print('fit',m.k,round(w,4),round(s.k,3))
    def __call__(s,p): return (A(p)-EYE)*s.k+s.o
    def inv(s,p): return (A(p)-s.o)/s.k+EYE
def rim(p): return -.128+.264*np.clip(-p[...,2]+.062,-.1,.2)      # ύψος του χείλους ανά βάθος
def lenses(L):
    """Κέντρο, άξονες και μισές διαστάσεις κάθε τζαμιού."""
    R=[]
    for n,v,_,_ in L:
        if n!='lens': continue
        c=v.mean(0); u,s,h=np.linalg.svd(v-c); nz=h[2]*np.sign(h[2][2]); y=A((0,1,0))-nz*nz[1]; y/=np.linalg.norm(y); x=np.cross(y,nz); q=(v-c)@np.stack([x,y,nz],1); c=c+x*(q[:,0].max()+q[:,0].min())/2+y*(q[:,1].max()+q[:,1].min())/2; R.append((c,x,y,nz,np.ptp(q[:,0])/2,np.ptp(q[:,1])/2,q[:,2].max()))
    return sorted(R,key=lambda r:r[0][0])
def glass(m,L):
    V=[];F=[]; n=22
    for c,x,y,nz,w,h,top in lenses(L):
        o=len(V); print('lens',c.round(3),round(w,4),round(h,4),round(top,4))
        for r,z in((0,.0045),(.5,.0036),(.86,.001)):
            for i in range(1 if r==0 else n): a=2*math.pi*i/n; V.append(c+x*w*r*math.cos(a)+y*h*r*math.sin(a)+nz*(top-.0055+z))
        F+=[[o,o+1+i,o+1+(i+1)%n] for i in range(n)]+[[o+1+i,o+1+n+i,o+1+n+(i+1)%n,o+1+(i+1)%n] for i in range(n)]
    return m.fit(A(V)),F
def build(m,L,side):
    """Τα κομμάτια φορεμένα στον άνθρωπο. side: από ποια πλευρά κατεβαίνει ο σωλήνας."""
    one=lambda b,n:(lambda W:(W.__setitem__((slice(None),BONES.index(b)),1),W)[1])(np.zeros((n,len(BONES)))); t=m.surf(*[o for o in m.parts if not o.name.startswith('cap')]); F=m.fit; k=F.k; hs=next(q for q in L if q[0]=='hose')[1]; top=hs[hs[:,1]>-.215].mean(0); ch=m.J['chest'][1]; hp=m.J['hips'][1]
    def on(x,y,g):
        p,_=ray(t,x,y); return A((x,y,.12)) if p is None else p+A((0,0,g))
    s=side; a=F(top); yb=hp+.215; b=on(s*.115,yb,.034)
    P=smooth([a,a+A((s*.004,-.055,.014)),on(s*.030,a[1]-.15,.040),on(s*.075,(a[1]+yb)/2-.03,.034),b+A((0,.05,.0)),b],60); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; ln=d[-1]
    yy=np.linspace(-.199,-.726,40); cz=A([hs[np.abs(hs[:,1]-y)<.012][:,[0,2]].mean(0) if (np.abs(hs[:,1]-y)<.012).any() else (0,.15) for y in yy]); O=[]
    for n,v,f,u in L:
        if n=='hose':
            q=np.clip((-.199-v[:,1])/.527,0,1)*ln; C=np.stack([np.interp(q,d,P[:,i]) for i in range(3)],1); T=np.stack([np.interp(q,d,np.gradient(P[:,i],d)) for i in range(3)],1); T/=np.linalg.norm(T,axis=1,keepdims=True); off=np.stack([v[:,0]-np.interp(-v[:,1],-yy,cz[:,0]),v[:,2]-np.interp(-v[:,1],-yy,cz[:,1])],1)*.92; X=A((1.,0,0))-T*T[:,:1]; X/=np.linalg.norm(X,axis=1,keepdims=True); V=C+X*off[:,:1]+np.cross(T,X)*off[:,1:]; e=q/ln
            W=one('head',len(v))*0; st=lambda a,b:np.clip((e-a)/(b-a),0,1)**2*(3-2*np.clip((e-a)/(b-a),0,1)); h=1-st(.02,.42); lo=st(.55,1.); W[:,BONES.index('head')]=h; W[:,BONES.index('chest')]=(1-h)*(1-lo); W[:,BONES.index('spine')]=(1-h)*lo
        elif n in('joint','box'): g=.74; e=A((0,-.722,.150)); V=(v-e)*A((g,g,g))+b; W=one('spine',len(v))
        else: V=F(v); W=one('head',len(v))
        O.append((n,V,f,u,W))
    return O
