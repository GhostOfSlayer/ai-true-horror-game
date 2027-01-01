"""Το κρύο φως της ταινίας σε όλο τον όροφο: φεγγίτες και τζαμόπορτες (Mood.OPEN στο scripts/mood.gd), ψημένο πάνω στην ίδια γεωμετρία.
python3 cold.py <φάκελος level> [δείγματα]   Δεν ξαναφτιάχνει τον όροφο: διαβάζει το corridors.bin και γράφει light_cold.webp και ό,τι είναι ανά κορυφή.
Κόκκινο: μαλακό φως από τα ανοίγματα. Πράσινο: η τζαμόπορτα του νότιου διαδρόμου. Μπλε: τα κομμάτια φωτός με τη σκιά από τα κάγκελα."""
import sys,os,re,json,struct,math,time; import numpy as np,bpy,brotli
from PIL import Image
from scipy import ndimage as nd
OUT=sys.argv[1]; SPP=int(sys.argv[2]) if len(sys.argv)>2 else 256; HERE=os.path.dirname(os.path.abspath(__file__)); A=np.array; C=2.6
OPEN=[json.loads(x.strip().rstrip(',')) for x in re.search(r'const OPEN := \[\n(.*?)\n\]',open(HERE+'/../../scripts/mood.gd').read(),re.S)[1].split('\n')]
ALB=dict(floor=.16,plaster=.42,paint=.20,ceil=.45,metal=.22,conc=.25,glow=.5,paper=.6,tile=.38,tfloor=.25,cwall=.28,cfloor=.18,cceil=.28,wood=.12,cloth=.38,card=.22,lit=.3,candle=.5,panel=.3,p_panel=.2,glass=.05)
FMT=(('P',3),('N',3),('T',4),('U',2),('U2',2),('L',4),('Z',4))
def load(p):
    b=open(p,'rb').read(); d=brotli.decompress(b[4:]); n=struct.unpack('<I',d[:4])[0]; h=json.loads(d[4:4+n]); o=4+n; S=[]
    for s in h['surfaces']:
        v,i=int(s[2]),int(s[3]); r={}
        for k,w in FMT: r[k]=np.frombuffer(d,'<f4',v*w,o).reshape(v,w).copy(); o+=v*w*4
        r['I']=np.frombuffer(d,'<i4',i,o).reshape(-1,3).copy(); o+=i*4; r['mat']=s[0]; r['ck']=s[1]; S.append(r)
    return h,S
def save(p,h,S):
    raw=b''.join(s[k].astype('<f4').tobytes() if k!='I' else s['I'].astype('<i4').tobytes() for s in S for k in [f[0] for f in FMT]+['I']); j=json.dumps(h).encode(); j+=b' '*(-len(j)%4); d=struct.pack('<I',len(j))+j+raw
    open(p,'wb').write(struct.pack('<I',len(d))+brotli.compress(d,quality=11,lgwin=24))
def behind(s):
    """Τρίγωνα που θα έκρυβαν μια τζαμόπορτα: το ίδιο κάνει και το Level.blocked."""
    P=s['P']; e=np.zeros(len(P),bool)
    if s['mat'] in('plaster','paint','floor','ceil'): return np.zeros(len(s['I']),bool)
    for z,kind,ax,x,y,zz,sg,hw,hh in OPEN:
        if kind!='door': continue
        d=(P[:,ax*2]-(x,zz)[ax])*sg; a=P[:,2-ax*2]-(zz,x)[ax]; e|=(d<.34)&(d>-.2)&(abs(a)<1.25)&(P[:,1]>.02)&(P[:,1]<2.5)
    return e[s['I']].all(1)
zup=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
h,S=load(OUT+'/corridors.bin'); W,HH=Image.open(OUT+'/light.webp').size; t0=time.time()
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.max_bounces=6; sc.cycles.diffuse_bounces=6; sc.cycles.sample_clamp_indirect=3; sc.cycles.use_denoising=False; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value=(0,0,0,1)
def mat(n,k,em=None,st=1.):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(k,k,k,1); b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=0
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=st
    return m
def obj(n,P,I,m):
    me=bpy.data.meshes.new(n); me.from_pydata([],[],[]); me.vertices.add(len(P)); me.vertices.foreach_set('co',zup(A(P,float)).astype('f4').ravel()); I=A(I); me.loops.add(I.size); me.loops.foreach_set('vertex_index',I.ravel().astype('i4')); me.polygons.add(len(I)); me.polygons.foreach_set('loop_start',np.arange(0,I.size,3,dtype='i4')); me.update(calc_edges=True); me.materials.append(m); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o); return o
im=bpy.data.images.new('lm',W,HH,float_buffer=True,is_data=True); im.pixels.foreach_set(np.tile(A([-1,-1,-1,0],'f4'),W*HH)); mats={}
def mt(k):
    if k not in mats: m=mats[k]=mat(k,ALB.get(k,.18)); t=m.node_tree; n=t.nodes.new('ShaderNodeTexImage'); n.image=im; t.nodes.active=n
    return mats[k]
objs=[]; vo=[]
for k in sorted({s['mat'] for s in S}):
    L=[[],[],[]]; V=[[],[]]; n=m=0; own=[]
    for si,s in enumerate(S):
        if s['mat']!=k: continue
        I=s['I'][~behind(s)]; mp=s['U2'][I[:,0],0]>=0 if len(I) else np.zeros(0,bool)
        if mp.any(): L[0].append(s['P']);L[1].append(I[mp][:,::-1]+n);L[2].append(s['U2']);n+=len(s['P'])
        if (~mp).any() and k not in('glow','lit','candle','panel'): V[0].append(s['P']);V[1].append(I[~mp][:,::-1]+m);own.append((si,m,len(s['P'])));m+=len(s['P'])
    if L[0]: I=np.concatenate(L[1]); o=obj('L_'+k,np.concatenate(L[0]),I,mt(k)); o.data.uv_layers.new(name='uv').data.foreach_set('uv',np.concatenate(L[2])[I.ravel()].astype('f4').ravel()); objs.append(o)
    if V[0]: o=obj('V_'+k,np.concatenate(V[0]),np.concatenate(V[1]),mt(k)); o.data.color_attributes.new('light','FLOAT_COLOR','POINT'); vo.append((o,own))
def box(c,s,m): bpy.ops.mesh.primitive_cube_add(size=2,location=(c[0],-c[2],c[1])); o=bpy.context.object; o.scale=(s[0],s[2],s[1]); o.data.materials.append(m); return o
D={m[0]:((int(m[1]),int(m[2])),(int(m[3]),int(m[4]))) for m in re.findall(r'"(\w)": \[Vector2i\((\d+), (\d+)\), Vector2i\((\d+), (\d+)\)\]',open(HERE+'/../../scripts/plan.gd').read())}; dk=mat('dk',.15)
for d,(a,b) in D.items(): q=(A(a)+A(b))/2*C; hw=.82 if d=='E' else .58; box((q[0],1.12,q[1]),(.03,1.13,hw) if a[0]!=b[0] else(hw,1.13,.03),dk)
box((11*C,1.5,13.5*C),(.82,.52,.02),dk)
e0=[mat('e%d'%i,0,[float(j==i) for j in range(3)],1.) for i in range(3)]; esk=mat("esk",0,[1.,0.,0.],6.)
for zn,kind,ax,x,y,z,sg,hw,hh in OPEN:
    n=A((1.,0,0) if ax==0 else(0,0,1.))*sg; a=A((0,0,1.) if ax==0 else(1.,0,0)); u=A((0,1.,0)); c=A((x,y,z),float)
    def quad(c,hw,hh,m): obj('q',[c-a*hw-u*hh,c+a*hw-u*hh,c+a*hw+u*hh,c-a*hw+u*hh],[[0,1,2],[0,2,3]],m)
    i=1 if zn=='S' else 0
    if kind=='door': [quad(c+n*.05+a*s*.46,.37,hh,e0[i]) for s in(-1,1)]
    else:
        quad(c+n*.05,hw,hh,esk); dr=n*math.cos(.72)-u*math.sin(.72); rr=a; up=np.cross(rr,dr); up=up*np.sign(up[1]); o=c+n*.09-u*.05; f=.15; k=f/.95; w2,h2=hw*k,hh*1.15*k        # το «παράθυρο» μικρό μπροστά στη λάμπα: ρίχνει τη σκιά από τα κάγκελα
        g=o+dr*f; G=lambda p,q,r,s:obj('g',[g+rr*p+up*r,g+rr*q+up*r,g+rr*q+up*s,g+rr*p+up*s],[[0,1,2],[0,2,3]],dk); B=.6; G(-B,-w2,-B,B); G(w2,B,-B,B); G(-w2,w2,-B,-h2); G(-w2,w2,h2,B); b=.0032
        [G(j*w2/2-b,j*w2/2+b,-h2,h2) for j in(-1,0,1)]; G(-w2,w2,-b,b)
        for ob in list(sc.collection.objects)[-9:]: ob.visible_diffuse=False; ob.visible_glossy=False
        li=bpy.data.lights.new('s','SPOT'); li.energy=34; li.color=(0,0,1); li.spot_size=1.6; li.spot_blend=0; li.shadow_soft_size=.0045; lo=bpy.data.objects.new('s',li); sc.collection.objects.link(lo); lo.location=(o[0],-o[2],o[1]); import mathutils; lo.rotation_euler=mathutils.Vector((dr[0],-dr[2],dr[1])).to_track_quat('-Z','Y').to_euler()
b=sc.render.bake; b.use_pass_color=False; b.use_pass_direct=True; b.use_pass_indirect=True; b.margin=0; b.use_clear=False
def go(os_,target,spp): sc.cycles.samples=spp; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os_]; bpy.context.view_layer.objects.active=os_[0]; bpy.ops.object.bake(type='DIFFUSE',target=target,pass_filter={'DIRECT','INDIRECT'})
go(objs,'IMAGE_TEXTURES',SPP); q=np.empty(W*HH*4,'f4'); im.pixels.foreach_get(q); q=q.reshape(HH,W,4)[...,:3]; print('χάρτης',round(time.time()-t0),'s')
for o,_ in vo: go([o],'VERTEX_COLORS',max(24,SPP//3))
print('κορυφές',round(time.time()-t0),'s')
ok=q[...,0]>=0; np.save('/tmp/cold_raw.npy',q); q=np.where(ok[...,None],q,0)
med=np.stack([nd.median_filter(q[...,i],3) for i in range(3)],2); e=nd.binary_erosion(ok,np.ones((3,3))); q=np.where(e[...,None],med,q); sg=(1.25,1.25,.55); g=lambda x,s:nd.gaussian_filter(x.astype('f4'),s,truncate=2.2); F=np.stack([g(q[...,i],sg[i])/np.maximum(g(ok,sg[i]),1e-4) for i in range(3)],2); ix=nd.distance_transform_edt(~ok,return_distances=False,return_indices=True); F=F[ix[0],ix[1]]
k=[float(np.percentile(F[...,i][ok],p)) for i,p in((0,99.6),(1,99.9),(2,99.8))]; print('μέγιστο',k); enc=lambda x:np.sqrt(np.clip(x/A(k),0,1))
im8=(np.clip(enc(F)+(np.random.RandomState(1).rand(HH,W,3)-.5)/255,0,1)*255).round().astype(int); im8=np.minimum((im8+1)//3*3,255).astype('u1'); Image.fromarray(im8,'RGB').save(OUT+'/light_cold.webp',lossless=True,quality=100,method=6,exif=b'slim')
for s in S: s['U2'][s['U2'][:,0]<0,1]=0
for o,own in vo:
    x=np.empty(len(o.data.vertices)*4,'f4'); o.data.color_attributes['light'].data.foreach_get('color',x); x=(enc(x.reshape(-1,4)[:,:3])*255).round()@A([1,256,65536.])
    for si,n,c in own: s=S[si]; m=s['U2'][:,0]<0; s['U2'][m,1]=x[n:n+c][m]
h['cold']=k; save(OUT+'/corridors.bin',h,S); print('έτοιμο',round(time.time()-t0),'s',os.path.getsize(OUT+'/corridors.bin')//1024,os.path.getsize(OUT+'/light_cold.webp')//1024,'KB')
