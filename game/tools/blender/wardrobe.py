"""Ρούχα και εξοπλισμός για κάθε άνθρωπο. Ποδιά και φούτερ: προσομοίωση υφάσματος πάνω στο σώμα."""
import glob,os,bpy,bmesh,math
import numpy as np
import mh,bl
from people import *
from PIL import Image
TMP=os.environ.get('WORK','/tmp/work'); os.makedirs(TMP,exist_ok=True); CL=mh.D+'proxies/'
def lin(c): return tuple(np.where(A(c)<=.04045,A(c)/12.92,((A(c)+.055)/1.055)**2.4))
def recolor(path,col,out,keep=.0,gain=1.0,wipe=False):
    """Κρατά φωτεινότητα και φθορά της υφής, αλλάζει χρώμα (sRGB 0..1)."""
    im=A(Image.open(path).convert('RGBA'),float)/255; a=im[...,3:]; L=(im[...,:3]@A([.3,.59,.11]))[...,None]; ok=a[...,0]>.5; mu=max(np.median(L[ok]),.02); r=np.clip(L/mu,.25,2.2)**gain
    if wipe: r=np.ones_like(r)
    o=np.clip(A(col)*r*(1-keep)+im[...,:3]*keep,0,1); p=f'{TMP}/{out}.png'; Image.fromarray((np.concatenate([o,a],-1)*255).astype('u1')).save(p); return p
def cloth(name,col=(.5,.5,.5),rough=.9,img=None,nrm=None,nk=1.0,dirt=.5,scale=9,bump=0):
    """Υλικό με λέρα που μαζεύει χαμηλά και σε κηλίδες. Το χρώμα βγαίνει σε κόμβο «out» για το ψήσιμο."""
    m=bl.material(name,lin(col),rough,img,nrm,nk); t=m.node_tree; N=t.nodes.new; L=t.links.new; b=t.nodes['Principled BSDF']; g=N('ShaderNodeNewGeometry'); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=9; n.inputs['Roughness'].default_value=.68; L(g.outputs['Position'],n.inputs['Vector'])
    s=N('ShaderNodeSeparateXYZ'); L(g.outputs['Position'],s.inputs[0]); h=N('ShaderNodeMapRange'); h.inputs[1].default_value=0; h.inputs[2].default_value=.75; h.inputs[3].default_value=.30; h.inputs[4].default_value=0; L(s.outputs[2],h.inputs[0]); a=N('ShaderNodeMath'); a.operation='ADD'; L(n.outputs[0],a.inputs[0]); L(h.outputs[0],a.inputs[1])
    r=N('ShaderNodeMapRange'); r.inputs[1].default_value=.52; r.inputs[2].default_value=.80; r.inputs[4].default_value=dirt; L(a.outputs[0],r.inputs[0]); mx=N('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.name='out'; L(r.outputs[0],mx.inputs[0]); mx.inputs[7].default_value=(.20,.13,.08,1)
    src=b.inputs['Base Color']
    if src.is_linked: L(src.links[0].from_socket,mx.inputs[6])
    else: mx.inputs[6].default_value=(*lin(col),1)
    L(mx.outputs[2],src)
    if bump:
        w=N('ShaderNodeTexNoise'); w.inputs['Scale'].default_value=bump; w.inputs['Detail'].default_value=4; L(g.outputs['Position'],w.inputs['Vector']); bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=.35; bp.inputs['Distance'].default_value=.004; L(w.outputs[0],bp.inputs['Height'])
        if b.inputs['Normal'].is_linked: L(b.inputs['Normal'].links[0].from_socket,bp.inputs['Normal'])
        L(bp.outputs[0],b.inputs['Normal'])
    return m
def suit(m,path,sel,name,tris,sub=1,wear=True,**k):
    n=os.path.basename(path); t=CL+path+'/textures/'+n
    if k.get('col'): k['img']=recolor(t+'_diffuse.png',k.pop('col'),m.k+name,wipe=k.pop('wipe',False),gain=k.pop('gain',1.0),keep=k.pop('keep',0.))
    else: k['img']=t+'_diffuse.png'
    nn=t+'_normal.png'; return m.wear(path,sel,cloth(m.k+name,nrm=nn if os.path.exists(nn) else None,**k),name,tris,sub)
allf=lambda c,p,q:True
# ---------------------------------------------------------------- κέλυφος γύρω από το σώμα και ύφασμα
def shell(m,name,off,hem,neck,extra=0,flare=0,wrist=.93,mat=None,tris=5000,rings=0,sub=1):
    """Κορμός και μανίκια από τα βοηθητικά του σώματος, προς τα έξω off, με ουρά extra μέτρα κάτω από το hem."""
    B=m.B; gi=B['names'].index('helper-tights'); F=[B['F'][i] for i in np.nonzero(B['M']==gi)[0]]; W=m.W; v=m.b; ix=BONES.index
    armw=sum(W[:,ix(b+s)] for s in 'LR' for b in('arm','fore','hand','fing','fing2','thumb')); hand=sum(W[:,ix(b+s)] for s in 'LR' for b in('hand','fing','fing2','thumb'))
    bm=bmesh.new(); u=np.unique(np.concatenate(F)); lay=bm.verts.layers.int.new('src'); mp={int(i):bm.verts.new(v[i]) for i in u}
    for i in u: mp[int(i)][lay]=int(i)
    for q in F:
        if max(hand[q])>1-wrist+.5: continue
        bm.faces.new([mp[int(i)] for i in q])
    for x in [x for x in bm.verts if not x.link_faces]: bm.verts.remove(x)
    bm.normal_update()
    # κόψιμο στον γοφό μόνο στον κορμό, και στον λαιμό
    tor=[f for f in bm.faces if np.mean([armw[x[lay]] for x in f.verts])<.5]; g=list({e for f in tor for e in f.edges}|{x for f in tor for x in f.verts})+tor
    bmesh.ops.bisect_plane(bm,geom=g,plane_co=(0,hem,0),plane_no=(0,-1,0),clear_outer=True)
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,neck,0),plane_no=(0,1,-.45),clear_outer=True)
    for x in [x for x in bm.verts if not x.link_faces]: bm.verts.remove(x)
    bm.normal_update(); nr={x:x.normal.copy() for x in bm.verts}
    for x in bm.verts: x.co+=nr[x]*off
    if extra:
        ed=[e for e in bm.edges if e.is_boundary and all(abs(x.co.y-hem)<off+.02 and abs(x.co.x)<.32 for x in e.verts)]
        c=Vector((0,0,np.mean([x.co.z for e in ed for x in e.verts])))
        for k in range(rings):
            r=bmesh.ops.extrude_edge_only(bm,edges=ed); nv=[x for x in r['geom'] if isinstance(x,bmesh.types.BMVert)]; ed=[e for e in r['geom'] if isinstance(e,bmesh.types.BMEdge)]
            for x in nv: d=Vector((x.co.x,0,x.co.z-c.z)); x.co+=d*(flare/rings/ max(d.length,.01)); x.co.y-=extra/rings
    bm.verts.ensure_lookup_table(); bm.normal_update()
    V=A([x.co for x in bm.verts]); FF=[[x.index for x in f.verts] for f in (bm.verts.index_update() or bm.faces)]; bm.free(); return V,FF
def shell_w(m,V,hem):
    B=m.B; u=np.unique(np.concatenate([B['F'][i] for i in np.nonzero(B['M']==B['names'].index('helper-tights'))[0]])); t=kdtree.KDTree(len(u)); [t.insert(m.b[i],k) for k,i in enumerate(u)]; t.balance(); R=np.zeros((len(V),len(BONES))); ix=BONES.index
    for i,p in enumerate(V):
        for _,q,d in t.find_n(p,5): R[i]+=m.W[u[q]]/(d+.006)
    R/=R.sum(1,keepdims=True); lo=np.clip((hem+.05-V[:,1])/.45,0,1)*(np.abs(V[:,0])<.36); L=1/(1+np.exp(-V[:,0]/.030)); Q=np.zeros_like(R); k=.15+.80*np.clip(lo*1.7,0,1); Q[:,ix('hips')]=1-k; Q[:,ix('legL')]=k*L; Q[:,ix('legR')]=k*(1-L); z=np.clip((hem+.05-V[:,1])/.10,0,1)*(np.abs(V[:,0])<.36); z*=(R[:,[ix(b+s) for s in 'LR' for b in('arm','fore','hand','fing','fing2','thumb')]].sum(1)<.4); return R*(1-z[:,None])+Q*z[:,None]
def drape(m,V,F,cols,frames=45,shrink=0,pin=None,sub=1,stiff=6,name='c',tight=None):
    """Αφήνει το ύφασμα να πέσει πάνω στο σώμα. Κρατά τη σειρά των κορυφών του υποδιαιρεμένου πλέγματος."""
    sc=bpy.context.scene; o=bl.mesh(name,V,F)
    if sub:
        md=o.modifiers.new('s','SUBSURF'); md.levels=sub; md.render_levels=sub; me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=me
    n=len(o.data.vertices); v=bl.verts(o); c=o.modifiers.new('c','CLOTH'); st=c.settings; st.quality=7; st.mass=.35; st.tension_stiffness=18; st.compression_stiffness=14; st.shear_stiffness=6; st.bending_stiffness=stiff*.05; st.air_damping=2; st.shrink_min=shrink
    if pin is not None:
        g=o.vertex_groups.new(name='pin'); w=pin(v)
        for i in np.nonzero(w>.01)[0]: g.add([int(i)],float(w[i]),'REPLACE')
        st.vertex_group_mass='pin'
    if tight is not None:
        g=o.vertex_groups.new(name='sh'); w=tight(v)
        for i in np.nonzero(w>.01)[0]: g.add([int(i)],float(w[i]),'REPLACE')
        st.vertex_group_shrink='sh'; st.shrink_min=shrink; st.shrink_max=.42
    k=c.collision_settings; k.use_collision=True; k.collision_quality=3; k.distance_min=.004; k.use_self_collision=False
    for q in cols:
        if not any(x.type=='COLLISION' for x in q.modifiers): x=q.modifiers.new('col','COLLISION'); q.collision.thickness_outer=.004; q.collision.cloth_friction=12
    c.point_cache.frame_start=1; c.point_cache.frame_end=frames+1; sc.frame_start=1; sc.frame_end=frames+1
    for f in range(1,frames+1): sc.frame_set(f)
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); r=bpy.data.objects.new(name+'_',me); sc.collection.objects.link(r); bpy.data.objects.remove(o); sc.frame_set(1); return bl.verts(r),[list(p.vertices) for p in r.data.polygons],bpy.data.objects.remove(r)
def bodymesh(m,skirt=False):       # στερεό σώμα για σύγκρουση
    B=m.B; F=[B['F'][i] for i in np.nonzero(B['M']==0)[0]]; return bl.mesh('col'+m.k,m.b,F)
def thick(o,t): md=o.modifiers.new('t','SOLIDIFY'); md.thickness=t; md.offset=-1; md.use_rim=True; return o
def solid(V,F,t):     # πάχος χωρίς modifier: μέσα πλευρά και ρέλι
    bm=bmesh.new(); vs=[bm.verts.new(p) for p in V]; [bm.faces.new([vs[i] for i in f]) for f in F]; bm.normal_update(); inn=[bm.verts.new(x.co-x.normal*t) for x in vs]; be=[e for e in bm.edges if e.is_boundary]; q=[]; vi={x:i for i,x in enumerate(vs)}
    for e in be:
        l=e.link_loops[0]; a,b=l.vert,l.link_loop_next.vert; q.append((vi[b],vi[a],len(vs)+vi[a],len(vs)+vi[b]))
    P=A([x.co for x in bm.verts]); bm.free(); return P,[list(f) for f in F]+[list(x) for x in q]
def tube(pts,r,n=8,cap=True):
    pts=A(pts,float); k=len(pts); r=np.broadcast_to(r,(k,)); V=[];F=[]; u=A([1.,.02,.03])
    for i in range(k):
        d=pts[min(i+1,k-1)]-pts[max(i-1,0)]; d/=np.linalg.norm(d); u=u-d*(u@d); u/=np.linalg.norm(u); w=np.cross(d,u)
        for j in range(n): a=2*math.pi*j/n; V.append(pts[i]+(u*math.cos(a)+w*math.sin(a))*r[i])
    for i in range(k-1):
        for j in range(n): a=i*n+j; b=i*n+(j+1)%n; F.append([a,b,b+n,a+n])
    if cap: F+= [list(range(n))[::-1],[(k-1)*n+j for j in range(n)]]
    return A(V),F
def smooth(P,n):       # Catmull-Rom
    P=A(P,float); Q=np.concatenate([P[:1],P,P[-1:]]); o=[]
    for t in np.linspace(0,len(P)-1-1e-6,n): i=int(t); f=t-i; a,b,c,d=Q[i:i+4]; o.append(.5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3))
    return A(o)
def box(c,h,bev=.004,rot=None,seg=2):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=2)
    for x in bm.verts: x.co=Vector([x.co[i]*h[i] for i in range(3)])
    bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bev,segments=seg,affect='EDGES',profile=.6); V=A([x.co for x in bm.verts]); bm.verts.index_update(); F=[[x.index for x in f.verts] for f in bm.faces]; bm.free()
    if rot is not None: V=V@A(rot).T
    return V+A(c),F
def yaw(a): c,s=math.cos(a),math.sin(a); return A([[c,0,s],[0,1,0],[-s,0,c]])
def merge(L):
    V=[];F=[];o=0
    for v,f in L: V.append(v); F+=[[i+o for i in q] for q in f]; o+=len(v)
    return np.concatenate(V),F
def ray(t,x,y,back=False,side=0):      # σημείο και κάθετος στην επιφάνεια, από μπρος, πίσω ή πλάι
    if side: p,n,_,_=t.ray_cast(Vector((side*1.0,y,x)),Vector((-side,0,0)))
    else: p,n,_,_=t.ray_cast(Vector((x,y,-1 if back else 1)),Vector((0,0,1 if back else -1)))
    return (A(p),A(n)) if p else (None,None)
def ribbon(t,P,w,off,th,n=48,flip=True):
    """Λουρί πάνω σε επιφάνεια: P σημεία, w μισό πλάτος. Κάθε σημείο κολλά στην κοντινότερη επιφάνεια."""
    Q=smooth(P,n); C=[];N=[]
    for p in Q: q,nn,_,_=t.find_nearest(Vector(p)); q,nn=A(q),A(nn); d=A(p)-q; nn=nn if not flip or nn@d>=-1e-4 or np.linalg.norm(d)<.004 else -nn; C.append(q); N.append(nn)
    C=A(C);N=A(N)
    for _ in range(4): N[1:-1]=(N[:-2]+2*N[1:-1]+N[2:])/4; C[1:-1]=(C[:-2]+2*C[1:-1]+C[2:])/4
    N/=np.linalg.norm(N,axis=1,keepdims=True); V=[];F=[]
    for i in range(n):
        d=C[min(i+1,n-1)]-C[max(i-1,0)]; d/=np.linalg.norm(d); s=np.cross(d,N[i]); s/=np.linalg.norm(s); c=C[i]+N[i]*off
        V+=[c-s*w,c-s*w*.86+N[i]*th,c+s*w*.86+N[i]*th,c+s*w]
    for i in range(n-1):
        for k in range(3): a=i*4+k; F.append([a,a+1,a+5,a+4])
    return A(V),F
