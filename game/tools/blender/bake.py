"""Ψήσιμο: κάθε άνθρωπος καταλήγει σε ένα ελαφρύ πλέγμα με μία υφή χρώματος, μία αναγλύφου και μία τραχύτητας."""
import sys,os,json,struct,zlib,bpy,time
import numpy as np
from PIL import Image,ImageFilter
import bl
from people import BONES,UP,read
A=np.array
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def sel(L,act=None):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in L]; bpy.context.view_layer.objects.active=act or L[0]
def lower(o,n):
    q=o.copy(); q.data=o.data.copy(); q.name='low_'+o.name; bpy.context.scene.collection.objects.link(q); q.modifiers.clear(); t=tris(q)
    if t>n:
        d=q.modifiers.new('d','DECIMATE'); d.ratio=n/t; d.use_collapse_triangulate=True; sel([q]); bpy.ops.object.modifier_apply(modifier='d')
    q.modifiers.new('t','TRIANGULATE'); sel([q]); bpy.ops.object.modifier_apply(modifier='t'); q.data.materials.clear(); return q
def unwrap(L,margin=.004,boost={}):
    for o in L:
        if not o.data.uv_layers: sel([o]); o.data.uv_layers.new(name='uv'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.002); bpy.ops.object.mode_set(mode='OBJECT')
        while len(o.data.uv_layers)>1: o.data.uv_layers.remove(o.data.uv_layers[-1])
        o.data.uv_layers[0].name='uv'
    sel(L); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    for o in L:
        k=boost.get(o.name.split('.')[0][4:],1)
        if k!=1: u=o.data.uv_layers[0].data; a=np.empty(len(u)*2,'f4'); u.foreach_get('uv',a); u.foreach_set('uv',a*k)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=margin,rotate=True,shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
def img(n,s,col=(0,0,0,1),data=False): i=bpy.data.images.new(n,s,s,alpha=True,float_buffer=False); i.generated_color=col; i.colorspace_settings.name='Non-Color' if data else 'sRGB'; return i
def bake(pairs,size,out,ext=.007,ao=20):
    """pairs: [(λεπτομερές, ελαφρύ)]"""
    s=bl.cycles(1); s.cycles.use_denoising=False; m=bpy.data.materials.new('target'); m.use_nodes=True; nt=m.node_tree; n=nt.nodes.new('ShaderNodeTexImage'); nt.nodes.active=n; I={}
    for h,l in pairs: l.data.materials.append(m); l.hide_render=True
    b=s.render.bake; b.use_selected_to_active=True; b.use_cage=False; b.cage_extrusion=ext; b.max_ray_distance=ext*2.6; b.margin=6; b.use_clear=False; b.use_pass_direct=False; b.use_pass_indirect=False; b.use_pass_color=True
    for kind,data,col,sm in (('DIFFUSE',False,(.05,.05,.05,1),1),('NORMAL',True,(.5,.5,1,1),1),('ROUGHNESS',True,(.8,.8,.8,1),1),('AO',True,(1,1,1,1),ao)):
        i=I[kind]=img(kind,size,col,data); n.image=i; s.cycles.samples=sm
        for h,l in pairs: l.hide_render=False; sel([h,l],l); bpy.ops.object.bake(type=kind); l.hide_render=True
    g=lambda k:np.flipud(A(I[k].pixels[:],'f4').reshape(size,size,4)[...,:3]); al=g('DIFFUSE'); ao_=Image.fromarray((np.clip(g('AO')[...,0],0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.1)); ao_=A(ao_,float)/255; al=al*(.30+.70*np.clip(ao_*1.15,0,1))[...,None]
    pic=lambda a:Image.fromarray((np.clip(a,0,1)*255).round().astype('u1')); pic(al).save(out+'.webp',quality=90,method=6); pic(g('NORMAL')).save(out+'_n.webp',quality=92,method=6); pic(g('ROUGHNESS')[...,0]).resize((size//2,size//2),Image.LANCZOS).save(out+'_r.webp',quality=80,method=6)
def surface(L):
    """Ενώνει ελαφρά πλέγματα σε πίνακες για το Godot (δεξιόστροφα τρίγωνα, εφαπτομένες, βάρη)."""
    R=[]
    for o in L:
        me=o.data; bm_=me; me.calc_loop_triangles(); me.calc_tangents(uvmap=me.uv_layers[0].name); nl=len(me.loops); g=lambda c,a,k:(lambda x:(c.foreach_get(a,x),x.reshape(-1,k))[1])(np.empty(nl*k,'f4')); vi=np.empty(nl,'i4'); me.loops.foreach_get('vertex_index',vi)
        P=bl.verts(o)[vi]; N=g(me.loops,'normal',3); T=g(me.loops,'tangent',3); S=g(me.loops,'bitangent_sign',1); U=g(me.uv_layers[0].data,'uv',2); z=lambda v:np.stack([v[:,0],v[:,2],-v[:,1]],1); W=read(o)[vi]; k=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,k,1); w[w<.02]=0; w/=w.sum(1,keepdims=True); q=np.round(w*255); q[:,0]+=255-q.sum(1)
        t=np.empty(len(me.loop_triangles)*3,'i4'); me.loop_triangles.foreach_get('loops',t); X=np.concatenate([np.round(P*8192)/8192,np.round(z(N)*100)/100,np.round(z(T)*100)/100,S,np.round(np.stack([U[:,0],1-U[:,1]],1)*8192)/8192,k,q/255.],1); R.append((X,t.reshape(-1,3)))
    o=0; V=[];I=[]
    for X,t in R: V.append(X); I.append(t+o); o+=len(X)
    V=np.concatenate(V); I=np.concatenate(I); u,inv=np.unique(V,axis=0,return_inverse=True); I=inv.reshape(-1)[I]; I=I[:,::-1]      # σειρά: κοντινά τρίγωνα μαζί
    o=I.reshape(-1); _,f=np.unique(o,return_index=True); ordr=o[np.sort(f)]; mp=np.empty(len(u),int); mp[ordr]=range(len(ordr)); return u[ordr],mp[I]
def write(path,head,surfs,anims=b''):
    raw=b''; L=[]
    for name,(V,I) in surfs:
        f=lambda a:V[:,a[0]:a[1]].astype('<f4').tobytes(); raw+=f((0,3))+f((3,6))+f((6,10))+f((10,12))+V[:,12:16].astype('<i4').tobytes()+f((16,20))+I.astype('<i4').tobytes(); L.append([name,len(V),I.size])
    head['surfaces']=L; h=json.dumps(head,separators=(',',':')).encode(); h+=b' '*(-len(h)%4); d=struct.pack('<I',len(h))+h+raw+anims; z=zlib.compress(d,9); open(path,'wb').write(struct.pack('<I',len(d))+z); print(path,{n:(v,i//3) for n,v,i in L},len(z)//1024,'KB')
