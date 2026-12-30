"""Μάσκα, λουριά και εξοπλισμός."""
from wardrobe import *
from skimage.measure import marching_cubes
import fast_simplification
def ln(p): return np.sqrt((p*p).sum(-1))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def cone(p,a,b,ra,rb): a=A(a,float); b=A(b,float); q=p-a; d=b-a; t=np.clip((q@d)/(d@d),0,1); return ln(q-t[...,None]*d)-(ra+(rb-ra)*t)
def cyl(p,a,b,r): a=A(a,float); b=A(b,float); d=b-a; L=np.linalg.norm(d); d/=L; q=p-a; t=q@d; return np.maximum(ln(q-t[...,None]*d)-r,np.abs(t-L/2)-L/2)
def ell(p,c,r): r=A(r,float); q=(p-A(c,float))/r; k=ln(q); return (k-1)*k/np.maximum(ln(q/r),1e-6)
def rotp(p,c,ax,ang): c=A(c,float); q=p-c; s,k=np.sin(ang),np.cos(ang); i,j=[(1,2),(2,0),(0,1)][ax]; o=q.copy(); o[...,i]=q[...,i]*k+q[...,j]*s; o[...,j]=q[...,j]*k-q[...,i]*s; return o+c
def skull(p,g=0): d=ell(p,(0,1.68,-.012),(.078+g,.098+g,.098+g)); return smin(d,ell(p,(0,1.605,.03),(.058+g,.072+g,.062+g)),.04)
LX,LY=.0385,1.672
def lensp(p,s): q=rotp(p,(s*LX,LY,.100),1,-s*.30); q=rotp(q,(s*LX,LY,.100),0,.10); return q-A((s*LX,LY,.100))
def edgef(p): return .006-p[...,2]+np.abs(p[...,1]-1.65)*.12
def face(p):
    d=skull(p,.0125); d=smin(d,ell(p,(0,1.607,.082),(.047,.050,.047)),.03); d=smin(d,cone(p,(0,1.70,.093),(0,1.640,.112),.012,.016),.022)
    e=edgef(p); f=smax(np.maximum(d,-(d+.016)),e,.003); y=np.maximum(1.530-p[...,1],p[...,1]-1.742); f=smax(f,y,.004)
    rim=np.maximum(np.abs(d+.001)-.0035,np.maximum(np.abs(np.maximum(e,y)+.004)-.0045,-9)); return smin(f,rim,.004)
def mask(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; d=face(p); ax=np.abs(x)
    # ραβδώσεις στα μάγουλα και ρυτίδες λάστιχου
    d=d-.0014*np.exp(-((y-1.612)/.020)**2)*np.exp(-((ax-.052)/.016)**2)*np.sin((y+ax*.6)*820)
    d=d+.0005*np.sin(x*310+np.sin(y*140)*2)*np.sin(y*270+z*190)
    for s in (-1,1):
        q=lensp(p,s); r=ln(q[...,:2]); ring=np.maximum(np.maximum(r-.0355,.0268-r),np.abs(q[...,2]-.004)-.0125); d=smin(d,smax(ring,-ring-9,.002),.007); d=np.maximum(d,-np.maximum(r-.0268,np.abs(q[...,2]-.012)-.018))
        lip=np.maximum(np.abs(r-.0315)-.0032,np.abs(q[...,2]-.0165)-.0022); d=smin(d,lip,.0015)
        for k in range(6): a=k*math.pi/3+.3; c=A((.0338*math.cos(a),.0338*math.sin(a),.0165)); d=np.minimum(d,np.maximum(ln((q-c)[...,:2])-.0022,np.abs(q[...,2]-.0165)-.0022))
        # πόρπες
        for (bx,by,bz) in ((.079,1.695,.018),(.066,1.592,.022)): d=np.minimum(d,ell(p,(s*bx,by,bz),(.006,.009,.010)))
    v=cyl(p,(0,1.596,.112),(0,1.588,.150),.0235); d=smin(d,v,.008); w=(p-A((0,1.588,.150)))[...,:2]; g=np.maximum(ln(w)-.019,np.abs(z-.150)-.0035); g=np.maximum(g,np.abs(((x+.0033)%.0066)-.0033)-.0016); d=np.maximum(d,-g)
    d=smin(d,np.maximum(np.abs(ln(w)-.0222)-.0024,np.abs(z-.143)-.006),.001)
    d=np.minimum(d,cyl(p,(.034,1.590,.104),(.062,1.586,.134),.0245)); return d
def canp(p): a=A((.062,1.586,.134)); u=A((.030,-.004,.030)); u=u/np.linalg.norm(u); q=p-a; t=q@u; r=ln(q-t[...,None]*u); return t,r,q-t[...,None]*u
def can(p):
    t,r,q=canp(p); R=.0335-.0012*(np.abs(((t*190)%1)-.5)<.22)*(t>.006)*(t<.034); d=smax(r-R,np.abs(t-.019)-.021,.002); an=np.arctan2(q[...,1],q[...,0]); hole=np.maximum(np.maximum(np.abs(r-.0145)-.0085,np.abs(((an*10/math.pi)%2)-1)*r*.157-.0018*1.2+.0004),.0345-t); return np.maximum(d,-hole)
def grid(f,b0,b1,h):
    g=[np.arange(b0[i]-3*h,b1[i]+3*h,h) for i in range(3)]; X=np.stack(np.meshgrid(g[1],g[2],indexing='ij'),-1); D=np.empty([len(q) for q in g],'f4')
    for i,x in enumerate(g[0]): P=np.concatenate([np.full(X.shape[:2]+(1,),x),X],-1); D[i]=f(P)
    v,t,_,_=marching_cubes(D,0,spacing=(h,)*3); return v+A([q[0] for q in g]),t
def simp(v,t,n):
    if len(t)<=n: return v,t
    v,t=fast_simplification.simplify(v.astype('f4'),t.astype('i4'),target_count=n,agg=4); return v.astype(float),t
MB=((-.105,1.52,-.02),(.105,1.75,.172)); CB=((.015,1.54,.085),(.125,1.63,.19))
def orient(v,t):
    c=v[t]; return t if (np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0])*(c.mean(1)-v.mean(0))).sum()>0 else t[:,::-1]
class Fit:       # από τον χώρο της μάσκας στο κεφάλι
    def __init__(s,m):
        B=m.B; hd=m.b[:13380]; ok=(np.abs(hd[:,1]-m.eye[1])<.012)&(m.W[:13380,BONES.index('head')]>.8)&(hd[:,2]<m.eye[2]-.05); w=np.abs(hd[ok][:,0]).max(); s.k=float(np.clip(w/.0775,.9,1.08)); s.o=A((0,m.eye[1],m.eye[2]+.030)); s.c=A((0,LY,.106))
    def __call__(s,p): return (A(p)-s.c)*s.k+s.o
    def inv(s,p): return (A(p)-s.o)/s.k+s.c
def head(m,low=None):
    F=Fit(m); m.fit=F
    def cover(p): q=F.inv(p); return q[2]>.012 and 1.533<q[1]<1.74 and edgef(q[None])[0]<-.006
    return cover
def straps(m):
    t=m.surf(m.hair,*[o for o in m.parts if o.name.startswith('skin')]); F=m.fit; L=[]; K=F((0,1.672,-.13))
    for s in (-1,1):
        L.append(ribbon(t,[F((s*.079,1.700,.022)),F((s*.092,1.708,-.03)),F((s*.075,1.706,-.085)),F((0,1.700,-.14))],.0065,.0035,.0022,40)); L.append(ribbon(t,[F((s*.066,1.592,.026)),F((s*.082,1.600,-.02)),F((s*.070,1.628,-.07)),F((s*.02,1.660,-.13)),F((0,1.665,-.13))],.0065,.0035,.0022,40)); L.append(ribbon(t,[F((s*.028,1.738,.075)),F((s*.034,1.80,.01)),F((s*.026,1.785,-.07)),F((s*.012,1.725,-.125)),F((0,1.69,-.14))],.006,.0035,.0022,44))
    V,Q=merge(L); return m.add('straps',V,Q,'head',cloth(m.k+'strap',(.085,.08,.07),rough=.7,dirt=.3),tris=1100)
def patch(t,cx,cy,w,h,off,th,n=9,shape=None,back=False,round_=.25):
    """Κομμάτι ύφασμα (τσέπη) ραμμένο πάνω στην επιφάνεια."""
    G=np.linspace(-1,1,n); V=[];N=[]
    for a in G:
        for b in G:
            k=1-round_*.5*(a*a*b*b); x=cx+b*w*k*(shape(a) if shape else 1); y=cy+a*h*k; p,nn=ray(t,x,y,back); V.append(p if p is not None else [x,y,0]); N.append(nn if nn is not None else [0,0,1])
    V=A(V).reshape(n,n,3); N=A(N).reshape(n,n,3)
    for _ in range(3): V[1:-1,1:-1]=(V[1:-1,1:-1]*2+V[:-2,1:-1]+V[2:,1:-1]+V[1:-1,:-2]+V[1:-1,2:])/6; N[1:-1,1:-1]=(N[:-2,1:-1]+N[2:,1:-1]+N[1:-1,:-2]+N[1:-1,2:])/4
    bulge=np.outer(1-np.abs(G)**4,1-np.abs(G)**4)[...,None]; P=(V+N*(off+th*bulge)).reshape(-1,3); F=[[i*n+j,i*n+j+1,(i+1)*n+j+1,(i+1)*n+j] for i in range(n-1) for j in range(n-1)]; return solid(P,F if not back else [q[::-1] for q in F],th+off+.004)
def gloves(m):
    B=m.B; hi=[BONES.index(b+s) for s in 'LR' for b in('hand','fing','fing2','thumb')]; h=m.W[:,hi].sum(1); F=[];U=[]
    for i in np.nonzero(B['M']==0)[0]:
        q=B['F'][i]
        if h[q].max()>.30: F.append(q); U.append(B['U'][i])
    u=np.unique(np.concatenate(F)); mp=-np.ones(len(m.b),int); mp[u]=range(len(u)); o=bl.mesh('t',m.b[u],[[int(mp[i]) for i in q] for q in F]); n=np.empty(len(u)*3); o.data.vertices.foreach_get('normal',n); n=n.reshape(-1,3); n=np.stack([n[:,0],n[:,2],-n[:,1]],1); bpy.data.objects.remove(o)
    V=m.b[u]+n*(.0035+.007*np.clip(1-h[u]*1.4,0,1))[:,None]; f=[q for q in F]; m.gl=lambda q:h[q].max()>.62
    return m.add('gloves',V,[[int(mp[i]) for i in q] for q in F],m.W[u],cloth(m.k+'glove',(.20,.145,.095),rough=.75,dirt=.8,bump=150),B['uv'],U,1900,1)
def flat(m,name,L,bone,col,rough=.6,tris=400,sub=0,dirt=.4,near=None,bump=0,**k):
    V,F=merge(L); W=bone if isinstance(bone,str) else m.near(V,bone); return m.add(name,V,F,W,cloth(m.k+name,col,rough=rough,dirt=dirt,bump=bump),tris=tris,sub=sub)
def P_(m,n): return next(o for o in m.parts if o.name.split('.')[0]==n)
def belt(m,t,y,w,col,name='belt',tilt=0):
    a=np.linspace(0,2*math.pi,41); R=[]
    for x in a: d=Vector((-math.sin(x),0,-math.cos(x))); p,_,_,_=t.ray_cast(Vector((0,y,0.03))-d*.5,d); R.append(A(p)+A((0,tilt*math.cos(x),0)) if p else A((-d.x*.17,y,-d.z*.12)))
    V=[];F=[]; R=A(R[:-1]); 
    for _ in range(2): R=(np.roll(R,1,0)+2*R+np.roll(R,-1,0))/4
    c=R.mean(0); n=len(R)
    for p in R: d=p-c; d[1]=0; d/=np.linalg.norm(d); V+=[p-d*.004-[0,w,0],p+d*.009-[0,w*.92,0],p+d*.009+[0,w*.92,0],p-d*.004+[0,w,0]]
    for i in range(n):
        for k in range(3): x=i*4+k; y_=((i+1)%n)*4+k; F.append([x,y_,y_+1,x+1])
    return (A(V),F),R
def e_manos(m):
    t=m.surf(P_(m,'bib')); H=m.J['hips'][1]; b,R=belt(m,t,H+.075,.021,0); flat(m,'belt',[b],[P_(m,'bib')],(.17,.105,.06),tris=520,dirt=.6)
    p,_=ray(t,0,H+.075); q=[box(p+A((0,0,.012)),(.024,.019,.004),.003)]; flat(m,'buckle',q,'hips',(.50,.46,.38),rough=.4,tris=100)
    s=R[np.argmax(R[:,0])]; r=R[np.argmin(R[:,0])]; L=[box(s+A((.018,-.055,.02)),(.020,.058,.042),.008),box(s+A((.030,-.012,.02)),(.012,.022,.044),.005),box(r+A((-.014,-.05,-.01)),(.014,.055,.030),.006)]; flat(m,'pouch',L,'hips',(.23,.145,.08),tris=420,dirt=.6)
    w=r+A((-.034,-.02,-.01)); flat(m,'tools',[tube([w+[0,.05,0],w-[0,.12,0]],.0085,8),box(w+A((0,.062,0)),(.008,.018,.018),.004),tube([w+[.004,.04,.022],w+[.004,-.09,.022]],.0065,8)],'hips',(.34,.33,.31),rough=.4,tris=220,dirt=.7)
    # καπέλο εργασίας
    F=m.fit; crown=lambda p:np.maximum(np.minimum(np.maximum(skull(p,.0235)-.0012*np.sin(np.arctan2(p[...,0],p[...,2]+.012)*6),1.708-p[...,1]+p[...,2]*.16),9),-skull(p,.018)); peak=lambda p:np.maximum(np.maximum(np.maximum(ell(p,(0,1.728,.080),(.090,.030,.108)),-ell(p,(0,1.7225,.080),(.092,.030,.110))),.062-p[...,2]),1.716-p[...,1]); band=lambda p:np.maximum(np.abs(skull(p,.0245))-.0022,np.abs(p[...,1]-1.721-p[...,2]*.16)-.010)
    f=lambda p:smin(smin(crown(p),peak(p),.004),band(p),.002); v,t_=grid(f,((-.115,1.68,-.135)),(.115,1.82,.20),.0019); v,t_=simp(v,orient(v,t_),9000); m.add('cap',F(v),t_.tolist(),'head',cloth('mcap',(.20,.155,.10),dirt=.8,bump=170),tris=1000)
def e_sarri(m):
    c=P_(m,'coat'); t=outer(c); H=m.J['hips'][1]; ch=m.J['chest'][1]; yb=ch+.03; nk=m.J['neck'][1]
    # πέτα
    L=[]
    for s in (-1,1):
        pts=[(s*.004,yb+.002),(s*(.028+.012),yb+.10),(s*.075,yb+.20),(s*.082,nk-.045)]; P=[]
        for x,y in pts: p,_=ray(t,x+s*.018,y); P.append(p if p is not None else A((x,y,.1)))
        P.append(A((s*.060,nk+.022,m.J['neck'][2]+.0))); P.append(A((s*.028,nk+.030,m.J['neck'][2]-.055))); L.append(ribbon(t,P,.021,.0035,.004,34))
    flat(m,'lapel',L,[c],(.42,.40,.355),tris=520,dirt=.5,rough=.9)
    L=[patch(t,s*.105,H-.055,.055,.068,.002,.004) for s in(-1,1)]+[patch(t,.085,ch+.135,.038,.045,.002,.003)]; flat(m,'pockets',L,[c],(.39,.375,.33),tris=560,dirt=.75,rough=.9)
    B=[]
    for i in range(4):
        p,n=ray(t,.014,yb-.02-.085*i)
        if p is not None: B.append(tube([p-n*.002,p+n*.004],.0085,10))
    flat(m,'buttons',B,[c],(.30,.27,.22),rough=.4,tris=130)
    z=lambda x,y:(lambda p:p+A((0,0,.012)) if p is not None else A((x,y,.12)))(ray(t,x,y)[0]); nz=m.J['neck'][2]
    P=[z(-.052,ch+.055),z(-.070,ch+.16),z(-.078,nk-.07),A((-.073,nk+.022,nz+.015)),A((-.045,nk+.040,nz-.060)),A((.045,nk+.040,nz-.060)),A((.073,nk+.022,nz+.015)),z(.078,nk-.07),z(.066,ch+.15),z(.050,ch+.01)]; flat(m,'steth',[tube(smooth(P,64),.0048,6)],[c],(.055,.055,.06),rough=.35,tris=760,dirt=.1)
    e=P[-1]; f=P[0]; flat(m,'bell',[tube([e+[0,.004,-.004],e+[0,-.006,.010]],[.019,.021],14),tube([f+[0,.01,0],f+[-.014,-.05,.004]],.0032,6),tube([f+[0,.01,0],f+[.014,-.05,.004]],.0032,6),tube([z(.078,ch+.21),z(.078,ch+.15)],.004,6)],'chest',(.62,.62,.60),rough=.25,tris=200,dirt=.1)
def e_vergou(m):
    o=P_(m,'hoodie'); t=outer(o); H=m.J['hips'][1]; ch=m.J['chest'][1]; nk=m.J['neck'][1]; nz=m.J['neck'][2]; g=(.082,.112,.097)
    hd=lambda p:smin(chain(p,[A(q) for q in((-.028,-.055,.092),(-.074,-.018,.055),(-.092,.012,-.005),(-.070,.020,-.065),(0,.016,-.098),(.070,.020,-.065),(.092,.012,-.005),(.074,-.018,.055),(.028,-.055,.092))],[.014,.021,.026,.032,.038,.032,.026,.021,.014],.02),ell(p,(0,-.055,-.098),(.092,.088,.034)),.045)-.0028*(np.sin(p[...,0]*70+p[...,1]*90+np.sin(p[...,1]*40)*2)+.6*np.sin(p[...,0]*130-p[...,1]*60+p[...,2]*90))
    v,f=grid(hd,(-.14,-.17,-.16),(.14,.08,.14),.004); v,f=simp(v,orient(v,f),9000); V=v+A((0,nk,nz)); m.add('hood',V,f.tolist(),m.near(V,[o])*.6+one('chest',len(V))*.4,cloth('vh',g,dirt=.5,bump=190),tris=1300)
    flat(m,'kang',[patch(t,0,H+.115,.105,.062,.002,.007,11,shape=lambda a:1-.32*max(a,0))],[o],(.078,.106,.092),tris=260,dirt=.7,rough=.95,bump=190)
    L=[]
    for s,e in((-1,.17),(1,.13)):
        P=[A((s*.026,nk-.048,nz+.112))]+[(lambda p:p+A((0,0,.006)) if p is not None else A((s*.03,y,.13)))(ray(t,s*x,y)[0]) for x,y in((.030,nk-.075),(.033,nk-.12),(.031,nk-e-.02))]; L.append(tube(smooth(P,18),.0035,6)); L.append(tube([P[-1]+[0,.004,0],P[-1]-[0,.018,0]],.0046,6))
    flat(m,'cords',L,[o],(.42,.40,.35),tris=420,dirt=.3)
    k=H+.02; sx=lambda x,y,b=False:(lambda p:p if p is not None else A((x,y,.0)))(ray(t,x,y,b)[0]); r=max(bl.verts(o)[np.abs(bl.verts(o)[:,1]-k)<.03][:,0].clip(-1,.26))
    P=[A((r+.01,k+.03,.03)),sx(.13,ch+.0),sx(.02,ch+.10),sx(-.07,ch+.20),A((-.105,nk-.022,nz+.0)),sx(-.075,ch+.20,True),sx(.02,ch+.10,True),sx(.13,ch+.0,True),A((r+.01,k+.03,-.02))]
    flat(m,'strap',[ribbon(outer(o,P_(m,'hood')),P,.017,.007,.004,84,flip=False)],[o],(.15,.105,.07),tris=640,dirt=.5); b=A((r+.045,k-.055,.005)); flat(m,'bag',[box(b,(.030,.088,.118),.014,seg=3),box(b+A((.027,.022,0)),(.008,.070,.121),.006),box(b+A((.036,-.03,0)),(.004,.014,.012),.002)],'hips',(.17,.12,.08),tris=330,dirt=.7,bump=60)
def outer(*L):       # μόνο η έξω όψη του υφάσματος
    V=[];F=[];o=0
    for q in L:
        v=bl.verts(q); n=len(v)//2 if q.name.startswith(('hoodie','coat')) else len(v); V+=v.tolist(); F+=[[x+o for x in p.vertices] for p in q.data.polygons if max(p.vertices)<n]; o+=len(v)
    return bvhtree.BVHTree.FromPolygons(V,F)
def pushout(V,t,gap,c):      # τίποτα δεν χάνεται κάτω από το ρούχο
    V=V.copy()
    for i,p in enumerate(V):
        d=p-c; d[1]=0; L=np.linalg.norm(d); d/=L; h,_,_,_=t.ray_cast(Vector((c[0],p[1],c[2]))+Vector(d)*.6,Vector(-d))
        if h: r=np.linalg.norm((A(h)-c)[[0,2]]); V[i]=p+d*max(0,r+gap-L)
    return V
def torso(m,o):
    v=bl.verts(o); w=read(o); a=w[:,[BONES.index(b+s) for s in 'LR' for b in('arm','fore','hand')]].sum(1); return bvhtree.BVHTree.FromPolygons(v.tolist(),[list(p.vertices) for p in o.data.polygons if a[list(p.vertices)].max()<.35])
def chain(p,P,R,k):
    d=None
    for i in range(len(P)-1): e=cone(p,P[i],P[i+1],R[i],R[i+1]); d=e if d is None else smin(d,e,k)
    return d
def one(b,n): W=np.zeros((n,len(BONES))); W[:,BONES.index(b)]=1; return W
def e_maria(m):
    u=P_(m,'uniform'); H=m.J['hips'][1]; ch=m.J['chest'][1]; nk=m.J['neck'][1]; V,F=shell(m,'vest',.030,ch-.055,nk-.02); aw=m.J['armL'][0]; k=[]
    for q in F:
        c=V[q].mean(0); y=c[1]; lim=aw*.80 if y>ch+.17 else aw*.93; sc=(y>nk-.115-(0 if c[2]>.02 else -.05)) and abs(c[0])<.062
        if abs(c[0])<lim and not sc: k.append(q)
    us=np.unique(np.concatenate(k)); mp={int(i):j for j,i in enumerate(us)}; V=V[us]; F=[[mp[int(i)] for i in q] for q in k]; V=relax(V,F,6); V=relax(pushout(V,torso(m,u),.020,A((0,0,m.J['chest'][2]))),F,2); P,Q=solid(V,F,.014); m.add('vest',P,Q,m.near(P,[u])*.35+one('chest',len(P))*.65,cloth('mvest',(.105,.115,.125),dirt=.5,bump=120,rough=.95),tris=1700,sub=1); t=m.surf(P_(m,'vest'),u)
    L=[]
    for x in(-.108,-.036,.036,.108):
        p,n=ray(t,x,ch+.005)
        if p is None: continue
        a=math.atan2(n[0],n[2]); R=yaw(a); L+=[box(p+R@A((0,0,.012)),(.030,.045,.017),.006,R),box(p+R@A((0,.034,.018)),(.031,.017,.015),.004,R)]
    p,n=ray(t,-.075,ch+.155); L.append(box(p+A((0,0,.006)),(.036,.036,.010),.005,yaw(math.atan2(n[0],n[2])))); flat(m,'pouches',L,'chest',(.12,.13,.135),tris=900,dirt=.55,bump=120,rough=.95)
    b,R=belt(m,m.surf(u),H+.075,.021,0); flat(m,'belt',[b],[u],(.065,.06,.055),tris=520,dirt=.3,rough=.5); p,_=ray(m.surf(u),0,H+.075); s=R[np.argmax(R[:,0])]; r=R[np.argmin(R[:,0])]; flat(m,'buckle',[box(p+A((0,0,.012)),(.024,.018,.004),.003)],'hips',(.5,.46,.36),rough=.35,tris=90,dirt=.2)
    p,n=ray(t,-.085,ch+.235); p=p if p is not None else A((-.085,ch+.235,.12)); flat(m,'radio',[box(p+A((0,0,.012)),(.019,.033,.013),.005),box(s+A((.020,-.015,.01)),(.018,.066,.032),.006),tube([s+[.02,.04,-.012],s+[.022,.17,-.016]],[.0062,.0040],7),box(r+A((-.012,-.02,.02)),(.013,.040,.024),.005),tube([r+[-.02,-.01,-.035],r+[-.02,-.15,-.035]],.012,8)],'hips',(.060,.060,.064),rough=.4,tris=640,dirt=.2)
    o=P_(m,'radio'); v=bl.verts(o); g=(v[:,1]>ch+.15); m.group(o,np.where(g[:,None],one('chest',len(v)),one('hips',len(v))))
    q=[]; 
    for i in range(110): h=i/109; c=p+A((-.026-h*.030,-.03-.21*h,.010-.022*h*h)); x,_=ray(t,c[0],c[1]); c[2]=(x[2] if x is not None else c[2])+.012; q.append(c+A((math.cos(i*.9)*.0065,0,math.sin(i*.9)*.0065)))
    flat(m,'coil',[tube(q,.0021,4)],'chest',(.05,.05,.05),rough=.4,tris=800,dirt=0)
def relax(V,F,n):
    N=[set() for _ in V]
    for q in F:
        for a,b in zip(q,q[1:]+q[:1]): N[a].add(b); N[b].add(a)
    ec={}
    for q in F:
        for a,b in zip(q,q[1:]+q[:1]): e=(min(a,b),max(a,b)); ec[e]=ec.get(e,0)+1
    bd=[set() for _ in V]
    for (a,b),c in ec.items():
        if c==1: bd[a].add(b); bd[b].add(a)
    N=[list(b) if b else list(a) for a,b in zip(N,bd)]
    for _ in range(n): V=A([V[i]*.4+V[N[i]].mean(0)*.6 for i in range(len(V))])
    return V
EX=dict(manos=e_manos,sarri=e_sarri,vergou=e_vergou,maria=e_maria)
