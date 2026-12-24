from wardrobe import *
def skin(m):
    p=sorted(glob.glob(mh.D+f"skins/{m.S['skin']}/textures/*diffuse.png"))[0]; im=A(Image.open(p).convert('RGB'),float); q=f'{TMP}/{m.k}_skin.png'; Image.fromarray((im*A((.76,.68,.62))).astype('u1')).save(q); return cloth(m.k+'skin',rough=.55,img=q,dirt=.35,bump=260)
def body(m,cover=lambda p:False,tris=2600):
    B=m.B; F=[];U=[]; ix=BONES.index; ex=sum(m.W[:,ix(b+s)] for s in 'LR' for b in('hand','fing','fing2','thumb'))+m.W[:,ix('head')]; ny=m.J['neck'][1]
    vis=(ex>.02)|((m.b[:,1]>ny-.13)&(np.abs(m.b[:,0])<.10)&(m.b[:,2]>m.J['neck'][2]-.02))|((m.b[:,1]>ny-.05)&(np.abs(m.b[:,0])<.10))
    for s in 'LR': vis|=np.linalg.norm(m.b-m.J['hand'+s],axis=1)<(.42 if m.k=='manos' else .09)
    for i in np.nonzero(B['M']==0)[0]:
        q=B['F'][i]
        if not vis[q].any(): continue
        if not(set(q)&m.hide) and not cover(m.b[q].mean(0)): F.append(q); U.append(B['U'][i])
    u=np.unique(np.concatenate(F)); mp=-np.ones(len(m.b),int); mp[u]=range(len(u)); o=m.add('skin',m.b[u],[[int(mp[i]) for i in q] for q in F],m.W[u],skin(m),B['uv'],U,tris,1)
    im=A(Image.open(f'{TMP}/{m.k}_hair.png'),float); c=im[im[...,3]>200][:,:3].mean(0)/255*.6; o.data.materials.append(cloth(m.k+'scalp',tuple(c),dirt=0)); v=m.fit.inv(bl.verts(o))
    for f in o.data.polygons:
        w=v[list(f.vertices)].mean(0)
        if w[1]>1.722 or (w[1]>1.63 and w[2]<-.045): f.material_index=1
    return o
def manos(m):
    r=suit(m,'clothes/male_worksuit01',lambda c,p,q:True,'bib',5200,col=(.235,.27,.36),gain=1.1,dirt=.75); tee_split(m,r,(.50,.335,.17))
    suit(m,'clothes/shoes01',allf,'boots',1100,sub=0,col=(.20,.13,.09),dirt=.8,rough=.55)
def tee_split(m,o,col):
    """Η μπλούζα κάτω από τη φόρμα παίρνει δικό της χρώμα."""
    v=bl.verts(o); F=[list(p.vertices) for p in o.data.polygons]; c=comps(F,len(v)); big=[i for i in np.unique(c) if (c==i).sum()>300 and v[c==i][:,1].min()>.85*m.J['spine'][1]]
    k=dict(nrm=CL+'clothes/male_worksuit01/textures/male_worksuit01_normal.png',dirt=.8); o.data.materials.append(cloth(m.k+'tee',img=recolor(CL+'clothes/male_worksuit01/textures/male_worksuit01_ao.png',col,m.k+'tee',gain=.8),bump=120,**k))
    for p in o.data.polygons:
        if c[p.vertices[0]] in big: p.material_index=1
def tee(m,col,name='tee',tris=1500):
    cc=[]
    return suit(m,'clothes/female_casualsuit01',lambda c,p,q:p[:,1].min()>.885*m.sc*10*.0+m.J['hips'][1]*1.0 and c[1]>m.J['hips'][1]*1.02,name,tris,col=col,wipe=True,bump=140)
def jeans(m,col,keep=0.,tris=2200,**k):
    return suit(m,'clothes/female_casualsuit01',lambda c,p,q:c[1]<m.J['hips'][1]*1.09,'jeans',tris,col=col,keep=keep,**k)
def only(o,f):       # κρατά μόνο τα κομμάτια που περνούν το f(κορυφές)
    v=bl.verts(o); F=[list(p.vertices) for p in o.data.polygons]; c=comps(F,len(v)); bad={i for i in np.unique(c) if not f(v[c==i])}; bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.verts[i] for i in range(len(v)) if c[i] in bad],context='VERTS'); bm.to_mesh(o.data); bm.free(); return o
def sarri(m):
    H=m.J['hips'][1]; P=lambda c,p,q:True
    a=suit(m,'clothes/female_casualsuit01',P,'jeans',2000,col=(.115,.12,.14),gain=.6,dirt=.6); only(a,lambda v:v[:,1].min()<.5*H); ankles(m,a); slim(m,a); b=suit(m,'clothes/female_casualsuit01',P,'tee',700,col=(.16,.36,.36),wipe=True,bump=140); only(b,lambda v:v[:,1].min()>.5*H); suit(m,'clothes/shoes03',allf,'shoes',1000,sub=0,dirt=.6,rough=.45,col=(.10,.09,.09))
    col=bodymesh(m); hem=H+.02; V,F=shell(m,'coat',.017,hem,m.J['neck'][1]+.012,extra=.44,rings=9,flare=.075)
    # άνοιγμα μπροστά: V ως το πρώτο κουμπί και σκίσιμο κάτω
    yb=m.J['chest'][1]+.03; V,F=opening(V,F,lambda y: np.where(y>yb,(y-yb)*.34,np.clip(hem+.04-y,0,1)*.09),lambda y:(y>yb)|(y<hem-.02))
    pin=lambda v:np.clip((v[:,1]-(m.J['chest'][1]+.10))/.10,0,1)*.9*(np.abs(v[:,0])<.2)+.0
    V,F,_=drape(m,V,F,[col,a,b],frames=40,shrink=-.015,pin=pin,stiff=5,name='coat'); bpy.data.objects.remove(col); W=shell_w(m,V,hem); P2,F2=solid(V,F,.004); W2=np.concatenate([W,W]); o=m.add('coat',P2,F2,W2,cloth('sarricoat',(.61,.59,.52),nrm=None,dirt=.85,bump=70,scale=7),tris=5200,sub=1); o['smart']=1
def opening(V,F,half,cut):
    """Σκίζει το ύφασμα στη μέση μπροστά και τραβά τις άκρες ως half(y)."""
    bm=bmesh.new(); vs=[bm.verts.new(p) for p in V]; [bm.faces.new([vs[i] for i in f]) for f in F]; g=bm.verts[:]+bm.edges[:]+bm.faces[:]; bmesh.ops.bisect_plane(bm,geom=g,dist=.004,plane_co=(0.0,0,0),plane_no=(1,0,0))
    zc=np.mean([x.co.z for x in bm.verts]); mid=[e for e in bm.edges if all(abs(x.co.x)<.0045 and x.co.z>zc for x in e.verts) and all(cut(A([x.co.y]))[0] for x in e.verts)]; bmesh.ops.split_edges(bm,edges=mid); bm.normal_update()
    for x in bm.verts:
        if x.co.z>zc:
            h=float(half(A([x.co.y]))[0]); sd=np.sign(np.mean([f.calc_center_median().x for f in x.link_faces]))
            if h>0:
                k=max(0,1-abs(x.co.x)/.13); x.co.x+=sd*h*k
            elif abs(x.co.x)<.0045 and cut(A([x.co.y]))[0]: x.co.x+=sd*.004
    bm.verts.index_update(); P=A([x.co for x in bm.verts]); Q=[[x.index for x in f.verts] for f in bm.faces]; bm.free(); return P,Q
def vergou(m):
    H=m.J['hips'][1]; P=lambda c,p,q:True
    a=suit(m,'clothes/female_casualsuit01',P,'jeans',2300,col=(.20,.25,.36),keep=.25,dirt=.6); only(a,lambda v:v[:,1].min()<.5*H); ankles(m,a); suit(m,'clothes/shoes02',allf,'shoes',1200,sub=0,dirt=.6,rough=.7)
    m.hide|=set(mh.proxy('clothes/female_casualsuit01',m.v)[6]); col=bodymesh(m); hem=H-.075; V,F=shell(m,'hood',.026,hem,m.J['neck'][1]+.008); arm=lambda v:np.abs(v[:,0]); yw=lambda v:np.abs(v[:,0])
    hx=abs(m.J['handL'][0]); tight=lambda v:np.clip((hem+.035-v[:,1])/.02,0,1)*(yw(v)<.28)+np.clip((yw(v)-(hx-.035))/.02,0,1)
    pin=lambda v:np.clip((v[:,1]-(m.J['neck'][1]-.05))/.04,0,1)*(yw(v)<.12)
    V,F,_=drape(m,V,F,[col,a],frames=40,shrink=-.05,pin=pin,stiff=9,name='hood',tight=tight); bpy.data.objects.remove(col); W=shell_w(m,V,hem-.2); P2,F2=solid(V,F,.005); o=m.add('hoodie',P2,F2,np.concatenate([W,W]),cloth('vhood',(.15,.285,.225),dirt=.6,bump=190),tris=4600,sub=1); o['smart']=1
def maria(m):
    o=suit(m,'clothes/male_casualsuit01',allf,'uniform',7000,sub=0,dirt=.55); T=CL+'clothes/male_casualsuit01/textures/male_casualsuit01_'; im=A(Image.open(T+'diffuse.png').convert('RGB'),float); L=im.mean(-1,keepdims=True); q=f'{TMP}/mpants.png'; Image.fromarray(np.clip(L*A((.50,.52,.58)),0,255).astype('u1')).save(q); o.data.materials.append(cloth('mpants',img=q,nrm=T+'normal.png',dirt=.6)); v=bl.verts(o); y=m.J['hips'][1]+.045
    for f in o.data.polygons:
        if v[list(f.vertices)][:,1].mean()<y and np.abs(v[list(f.vertices)][:,0]).max()<.27: f.material_index=1
    suit(m,'clothes/shoes03',allf,'boots',1100,sub=0,dirt=.6,rough=.45,col=(.075,.07,.07))
def ankles(m,o,k=.013):       # το μπατζάκι πέφτει πάνω από το παπούτσι
    v=bl.verts(o); 
    for s in (-1,1):
        c=m.J['foot'+('L' if s>0 else 'R')]; q=(v[:,0]*s>0)&(v[:,1]<.30); d=v-c; d[:,1]=0; d/=np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-6); v[q]+=(d*(k*np.clip((.30-v[:,1])/.12,0,1))[:,None])[q]
    v[:,1]-=.035*np.clip((.22-v[:,1])/.13,0,1); bl.setverts(o,v)
def slim(m,o,k=.86):       # πιο στενό πόδι κάτω από την ποδιά
    v=bl.verts(o)
    for s in (-1,1):
        a,b=m.J['leg'+('L' if s>0 else 'R')],m.J['shin'+('L' if s>0 else 'R')]; q=(v[:,0]*s>0)&(v[:,1]>b[1]-.10)&(v[:,1]<a[1]+.02); t=((v-a)@(b-a)/((b-a)@(b-a)))[:,None]; c=a+(b-a)*t; w=np.clip((v[:,1]-b[1]+.10)/.12,0,1)[:,None]; v[q]=(v+(c-v)*(1-k)*w)[q]
    bl.setverts(o,v)
FN=dict(manos=manos,sarri=sarri,vergou=vergou,maria=maria)
def hair(m):
    n=m.S['hair']; b=os.path.basename(n); p,F,U,uv,r,w,_=mh.proxy(n,m.v); im=A(Image.open(CL+n+f'/textures/{b}_diffuse.png').convert('RGBA'),float); im[...,:3]=np.clip(im[...,:3]*A(m.S['hairc']),0,255); q=f'{TMP}/{m.k}_hair.png'; Image.fromarray(im.astype('u1')).save(q); W=np.zeros((len(p),len(BONES))); W[:,BONES.index('head')]=1
    if 'ponytail' in n: P=m.f(p); k=np.clip((m.eye[1]-.03-P[:,1])/.12,0,1)*(P[:,2]<m.J['head'][2]-.05); W[:,BONES.index('head')]=1-k*.6; W[:,BONES.index('chest')]=k*.6
    import gear; F_=gear.Fit(m); P=m.f(p); z=F_.inv(P); c=A((0,1.67,-.012)); ins=(z[:,1]<1.752)&(z[:,1]>1.53)&(z[:,2]>.002)&(gear.edgef(z)<.012)      # όσα μαλλιά πέφτουν μπροστά χώνονται κάτω από τη μάσκα
    for i in np.nonzero(ins)[0]:
        lo,hi=0.,1.
        if gear.skull(z[i][None],.005)[0]<0: continue
        for _ in range(14): k=(lo+hi)/2; lo,hi=(k,hi) if gear.skull((c+(z[i]-c)*k)[None],.005)[0]<0 else (lo,k)
        z[i]=c+(z[i]-c)*lo
    P=F_(z)
    o=bl.mesh('hair',P,F,uv,U,bl.material(m.k+'hair',rough=.6,img=q,alpha=True)); m.group(o,W); m.hair=o; return o
def dress(k):
    import gear
    m=Man(k); FN[k](m); hair(m); c=gear.head(m); hs=lambda p:False
    if k=='manos': gear.gloves(m); hw=m.J['handL'][0]; m.hide|={i for i in range(13380) if m.W[i,[BONES.index(b+s) for s in 'LR' for b in('hand','fing','fing2','thumb')]].sum()>.8}
    body(m,c); gear.straps(m); gear.EX[k](m); return m
