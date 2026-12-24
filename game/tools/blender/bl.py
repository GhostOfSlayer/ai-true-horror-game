"""Κοινά για Blender: πλέγματα, υλικά, δοκιμαστικές εικόνες."""
import bpy,math
import numpy as np
from mathutils import Vector
A=np.array
def clear(): bpy.ops.wm.read_factory_settings(use_empty=True)
def zup(v): v=np.asarray(v); return np.stack([v[:,0],-v[:,2],v[:,1]],1)
def mesh(name,v,F,uv=None,U=None,mat=None,smooth=True):
    """v σε άξονες παιχνιδιού (Υ πάνω), μέτρα."""
    me=bpy.data.meshes.new(name); me.from_pydata(zup(v).tolist(),[],[list(map(int,f)) for f in F]); 
    if uv is not None:
        l=me.uv_layers.new(name='uv'); l.data.foreach_set('uv',np.concatenate([uv[u] for u in U]).astype('f4').ravel())
    me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons)); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    if mat: me.materials.append(mat)
    me.validate(); return o
def verts(o):
    v=np.empty(len(o.data.vertices)*3,'f4'); o.data.vertices.foreach_get('co',v); v=v.reshape(-1,3).astype(float); return np.stack([v[:,0],v[:,2],-v[:,1]],1)
def setverts(o,v): o.data.vertices.foreach_set('co',zup(v).astype('f4').ravel()); o.data.update()
def material(name,col=(.5,.5,.5),rough=.8,img=None,nrm=None,nk=1.0,alpha=False,tint=None,vcol=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Base Color'].default_value=(*col,1); L=t.links.new
    b.inputs['Specular IOR Level'].default_value=.3
    if img:
        i=t.nodes.new('ShaderNodeTexImage'); i.image=img if not isinstance(img,str) else bpy.data.images.load(img,check_existing=True); L(i.outputs[0],b.inputs['Base Color'])
        if alpha: L(i.outputs[1],b.inputs['Alpha'])
    if vcol: a=t.nodes.new('ShaderNodeVertexColor'); a.layer_name='col'; L(a.outputs[0],b.inputs['Base Color'])
    if nrm:
        i=t.nodes.new('ShaderNodeTexImage'); i.image=nrm if not isinstance(nrm,str) else bpy.data.images.load(nrm,check_existing=True); i.image.colorspace_settings.name='Non-Color'; n=t.nodes.new('ShaderNodeNormalMap'); n.inputs[0].default_value=nk; L(i.outputs[0],n.inputs[1]); L(n.outputs[0],b.inputs['Normal'])
    return m
def cycles(samples=16):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=samples; s.cycles.use_denoising=True; s.render.threads_mode='AUTO'; s.view_settings.view_transform='Standard'; return s
def render(path,at=(0,0,1),frm=(0,-4,1.2),size=(800,800),lens=50,samples=16):
    s=cycles(samples); s.render.resolution_x,s.render.resolution_y=size; s.render.image_settings.file_format='JPEG'
    c=bpy.data.objects.get('cam')
    if not c:
        c=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); s.collection.objects.link(c); s.camera=c; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.17,.2,1)
        for p,e,sz in (((-2.2,-3,3.2),160,.6),((2.8,1.8,2.6),120,.5)):
            l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=sz; o=bpy.data.objects.new('l',l); o.location=p; o.rotation_euler=(Vector((0,0,1.1))-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
    c.data.lens=lens; c.location=frm; c.rotation_euler=(Vector(at)-Vector(frm)).to_track_quat('-Z','Y').to_euler(); s.render.filepath=path; bpy.ops.render.render(write_still=True)
