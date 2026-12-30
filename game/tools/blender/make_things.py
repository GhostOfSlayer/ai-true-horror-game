"""Όσα κινούνται ή αλλάζουν στο παιχνίδι (πόρτες, τηλέφωνα, ρολά, σεντόνια...), με ψημένη μόνο τη σκίαση των εσοχών.
python3 make_things.py <φάκελος level>"""
import sys,os,json,struct,zlib,math; sys.argv=sys.argv[:2]
import make_level as L,rooms,numpy as np,bpy
A=np.array; pi=math.pi; L.G={}; rooms.__dict__.update({k:v for k,v in L.__dict__.items() if not k.startswith('__')}); rooms.rs=np.random.RandomState(8); rnd=np.random.RandomState(3)
from rooms import bx,cyl,ring,lathe,grid,soft,wob,flat,disc
tube=L.tube; box=L.box; rot=L.rot; DARK=L.DARK; STEEL=L.STEEL; I3=np.eye(3)
def frame(n,hw,t):
    for s in(-1,1): bx('metal',n,(s*(hw+.035),1.14,0),(.045,1.14,.135),t,k=.3); bx('metal',n,(s*(hw+.055),1.14,.125),(.075,1.16,.018),t,k=.3); bx('metal',n,(s*(hw+.055),1.14,-.125),(.075,1.16,.018),t,k=.3); bx('metal',n,(s*(hw-.012),1.12,.045),(.012,1.12,.02),t,k=.4)
    bx('metal',n,(0,2.295,0),(hw+.08,.045,.135),t,k=.3); [bx('metal',n,(0,2.315,z),(hw+.13,.075,.018),t,k=.3) for z in(-.125,.125)]; bx('metal',n,(0,.006,0),(hw,.006,.12),(.30,.28,.25),k=.4)
    bx('metal',n,(0,2.57,.012),(.76,.155,.012),(.16,.13,.11)); bx('metal',n,(0,2.57,.026),(.735,.13,.004),(.035,.03,.028)); [cyl('metal',n,(x,y,.02),(x,y,.036),.011,(.40,.37,.30),8) for x in(-.70,.70) for y in(2.48,2.66)]
def door():
    n='door'; t=(.27,.255,.215); w=1.10; T=.024; y0,y1,x0,x1=1.32,1.86,.66,.92       # παράθυρο με συρματόπλεγμα
    for a,b,c,d in((0,w,.012,y0),(0,w,y1,2.23),(0,x0,y0,y1),(x1,w,y0,y1)): box('metal',n,((a+b)/2+.01,(c+d)/2,0),((b-a)/2,(d-c)/2,T),t,s=1.25,k=.22)
    for s in(-1,1):
        for a,b,c,d in((x0,x1,y0,y0),(x0,x1,y1,y1),(x0,x0,y0,y1),(x1,x1,y0,y1)): bx('metal',n,((a+b)/2+.01,(c+d)/2,s*(T+.006)),((b-a)/2+.018,(d-c)/2+.018,.008),(.13,.12,.10),k=.3)
        bx('metal',n,(w/2+.01,.17,s*(T+.003)),(w/2-.04,.13,.003),(.40,.38,.34)); 
        for a,b in((.30,1.12),): [bx('metal',n,(w/2+.01,y,s*(T+.004)),(w/2-.13,.012,.004),t) for y in(a+.08,b)]; [bx('metal',n,(x,(a+b)/2+.04,s*(T+.004)),(.012,(b-a)/2-.04,.004),t) for x in(.14,w-.12)]
        q=(w-.10,1.03); bx('metal',n,(q[0],q[1],s*(T+.004)),(.028,.11,.004),(.42,.38,.28)); cyl('metal',n,(q[0],q[1]+.03,s*T),(q[0],q[1]+.03,s*(T+.055)),.011,(.50,.45,.33),8); tube('metal',n,[(q[0]+.005,q[1]+.03,s*(T+.052)),(q[0]-.06,q[1]+.03,s*(T+.056)),(q[0]-.13,q[1]+.022,s*(T+.050))],[.011,.010,.008],(.50,.45,.33),8); cyl('metal',n,(q[0],q[1]-.05,s*T),(q[0],q[1]-.05,s*(T+.008)),.010,DARK,8)
        for k in range(6): bx('metal',n,(w/2+.01,.50+k*.045,s*(T+.004)),(.20,.006,.007),(.13,.12,.10),R=rot(.5*s,0,0))
    bx('glass',n,((x0+x1)/2+.01,(y0+y1)/2,0),((x1-x0)/2,(y1-y0)/2,.003),(.045,.055,.05)); [bx('metal',n,(x0+.01+(i+.5)*(x1-x0)/7,(y0+y1)/2,0),(.0012,(y1-y0)/2,.004),(.18,.18,.16)) for i in range(7)]; [bx('metal',n,((x0+x1)/2+.01,y0+(i+.5)*(y1-y0)/14,0),((x1-x0)/2,.0012,.004),(.18,.18,.16)) for i in range(14)]
    for y in(.25,1.12,1.98): cyl('metal',n,(.0,y-.05,.0),(.0,y+.05,.0),.013,(.42,.38,.30),8)
def handset(n,k,t):
    P=A([(0,-.105,.030),(0,-.085,.004),(0,-.05,-.012),(0,0,-.016),(0,.05,-.012),(0,.085,.004),(0,.105,.030)])*k; tube('bake',n,P,A([.017,.018,.0165,.0155,.0165,.018,.017])*k,t,12)
    for s in(-1,1): lathe('bake',n,A((0,s*.115,.018))*k,[(0,-.008*k),(.026*k,-.006*k),(.031*k,.006*k),(.031*k,.020*k),(.026*k,.026*k),(.0,.022*k)],t,14,2)
    tube('bake',n,A([(0,-.135,.02),(0,-.16,.015),(0,-.18,.0)])*k,.006*k,DARK,6)
BK=(.030,.026,.025)
def phone():
    n='phone'; bx('bake',n,(0,1.48,-.005),(.155,.225,.045),BK,k=.08); bx('bake',n,(.04,1.47,.045),(.105,.20,.012),BK,k=.08); bx('metal',n,(0,1.48,-.053),(.18,.25,.006),(.34,.32,.28)); [cyl('metal',n,(x,y,-.05),(x,y,-.042),.010,(.45,.42,.34),8) for x in(-.165,.165) for y in(1.25,1.71)]
    for y in(1.60,1.395): bx('bake',n,(-.1,y,.05),(.026,.012,.028),BK); [bx('bake',n,(-.1+s*.030,y,.072),(.006,.014,.018),BK) for s in(-1,1)]
    bx('metal',n,(.05,1.455,.058),(.077,.092,.003),(.40,.38,.33))
    for i in range(12): soft('card',n,(.05+(i%3-1)*.048,1.518-(i//3)*.042,.063),(.018,.007,.014),(.66,.62,.52),R=rot(pi/2,0,0),amp=0,n=5,e=.4)
    bx('paper',n,(.05,1.585,.0585),(.07,.016,.001),(.68,.62,.48)); bx('paper',n,(.05,1.31,.0575),(.05,.024,.001),(.68,.62,.48)); [bx('metal',n,(-.10+k*.0,1.48-.03+k*.015,.041),(.03,.003,.002),DARK) for k in range(5)]
    a=np.linspace(0,1,150); c=A([-.10+.14*np.sin(a*pi)*0-.0*a,1.255-.30*np.sin(a*pi),.03+0*a]).T; c[:,0]=-.13+.16*a; th=a*2*pi*30; r=.011; tube('bake',n,c+np.stack([np.cos(th)*r*.4,np.cos(th)*r*.4,np.sin(th)*r],1),.0028,BK,4)
def deskphone():
    n='deskphone'; pr=[(.13,.115,0),(.132,.117,.012),(.122,.108,.045),(.098,.080,.085),(.080,.052,.105),(.070,.040,.108)]; u=np.linspace(0,-2*pi,33); f=lambda x:np.sign(x)*np.abs(x)**.45
    V=np.stack([np.stack([f(np.cos(u))*a,np.full(33,h),f(np.sin(u))*b-.35*h],1) for a,b,h in pr]); grid('bake',n,V,BK,.5); 
    for s in(-1,1): bx('bake',n,(s*.055,.118,-.038),(.014,.016,.040),BK); [bx('bake',n,(s*.055,.134,-.038+z*.034),(.014,.010,.006),BK) for z in(-1,1)]
    R=rot(.62,0,0); o=A((0,.068,.052)); q=lambda x,y,z:o+R@A((x,y,z)); lathe_(n,q,R)
def lathe_(n,q,R):
    k=30; a=np.linspace(0,2*pi,k+1)[:-1]; disc_=lambda r,y,t,m:L.add(m,n,A([q(0,y,0)]+[q(r*math.cos(x),y,r*math.sin(x)) for x in a]),np.tile(R@A((0,1.,0)),(k+1,1)),A([[0,0]]+[[math.cos(x)*.1,math.sin(x)*.1] for x in a]),[[0,(i+1)%k+1,i+1] for i in range(k)],t)
    disc_(.067,.014,(.42,.39,.32),'metal'); disc_(.062,.0165,BK,'bake'); disc_(.022,.019,(.62,.58,.46),'paper')
    for i in range(10): x=1.0+i*.50; c=q(.044*math.cos(x),.0175,.044*math.sin(x)); L.add('paper',n,A([c]+[c+R@A((.0085*math.cos(y),0,.0085*math.sin(y))) for y in np.linspace(0,2*pi,9)[:-1]]),np.tile(R@A((0,1.,0)),(9,1)),np.zeros((9,2))+rnd.rand((9))[:,None]*.01,[[0,(j+1)%8+1,j+1] for j in range(8)],(.62,.58,.46))
def torch():
    n='torch'; lathe('metal',n,(-.10,0,0),[(0,0),(.022,0),(.024,.006),(.024,.02),(.021,.024),(.021,.10),(.0225,.102),(.0225,.106),(.021,.108),(.021,.160),(.026,.170),(.038,.195),(.040,.200),(.040,.232),(.037,.236),(.034,.234)],(.34,.33,.30),18,0); lathe('glass',n,(.128,0,0),[(.034,0),(.02,.003),(0,.004)],(.5,.48,.40),18,0); bx('bake',n,(.0,.024,0),(.018,.005,.008),(.36,.045,.03))
    for k in range(14): a=2*pi*k/14; bx('metal',n,(-.03,.0215*math.cos(a),.0215*math.sin(a)),(.032,.0012,.0016),(.12,.12,.11),R=rot(a,0,0))
    o=A((-.02,-.008,.17)); bx('bake',n,o,(.036,.018,.095),(.05,.052,.048),k=.06); [bx('bake',n,o+A((0,.019,-.06+i*.012)),(.024,.002,.0025),(.015,.015,.015)) for i in range(6)]; [bx('card',n,o+A(((i%3-1)*.018,.0195,.02+(i//3)*.018)),(.006,.002,.005),(.5,.47,.4)) for i in range(9)]; tube('bake',n,[o+A((.024,0,-.09)),o+A((.024,0,-.15)),o+A((.024,.002,-.21))],[.006,.005,.004],BK,8); bx('lit',n,o+A((-.018,.019,.075)),(.004,.002,.004),(.9,.1,.04))
def key():
    n='key'; t=(.50,.36,.13); ring('metal',n,(0,0,0),.024,.0055,(0,1,0),t,18,8); cyl('metal',n,(.022,0,0),(.115,0,0),.0052,t,10); [bx('metal',n,(x,0,.014),(.005,.0035,.012),t) for x in(.092,.108)]; ring('metal',n,(-.036,.001,0),.016,.0016,(0,1,0),STEEL,14,5)
    bx('card',n,(-.085,-.003,.004),(.036,.0018,.020),(.40,.06,.045),.25); bx('paper',n,(-.085,-.0008,.004),(.027,.0006,.012),(.72,.68,.56),.25)
def gate():
    n='gate'; k=30; y=np.linspace(0,2.88,k*3+1); z=.028*np.abs(np.sin(y/2.88*k*pi))
    for s in(1,-1): V=np.stack([np.stack([x*s*np.ones(len(y)),y,z*s+.012*s],1) for x in np.linspace(-1.3,1.3,7)],1); grid('shutter',n,V,(.62,.58,.50),1.6)
    bx('metal',n,(0,.05,0),(1.29,.05,.055),(.36,.10,.05)); [bx('metal',n,(s*1.27,1.44,0),(.03,1.44,.07),(.22,.21,.19)) for s in(-1,1)]; [bx('metal',n,(x,.12,.075),(.09,.02,.012),(.40,.38,.32)) for x in(-.5,.5)]
def lever():
    n='lever'; bx('metal',n,(0,-.13,-.055),(.014,.17,.010),(.34,.33,.30),R=rot(-.30,0,0)); cyl('bake',n,(-.05,-.31,-.13),(.05,-.31,-.13),.020,(.38,.035,.025),12); cyl('metal',n,(-.03,0,0),(.03,0,0),.028,DARK,12)
def sign():
    n='sign'; bx('metal',n,(0,0,0),(1.0,.135,.032),(.11,.10,.09),k=.3); [bx('bake',n,(0,0,s*.034),(.975,.112,.002),(.030,.026,.024),k=.3) for s in(-1,1)]; [cyl('metal',n,(x,.13,0),(x,.48,0),.006,STEEL,6) for x in(-.8,.8)]
def sheet(i):
    n='sheet%d'%i; nx,ny=34,22; x=np.linspace(-.95,.95,nx+1); v=np.linspace(0,1,ny+1); X,Q=np.meshgrid(x,v); r=np.random.RandomState(50+i); pin=A([-.93,-.45,.1,.52,.93]); d=np.min(np.abs(X[...,None]-pin),-1); sagt=-.05*np.clip(d*4,0,1)*(1-Q*.6); w=wob(X*.9,Q*.25,7.5,20+i)*(.018+.055*Q)+wob(X*1.7,Q*.4,9,30+i)*(.006+.022*Q); hem=.05*wob(X,Q*0,3,40+i)-(.16 if i==1 else 0)*np.clip(X,0,1)
    V=np.stack([X*(1-.05*Q),(1-Q)*1.95-.975+sagt+hem*Q,w],2); V=V[::-1]; grid('sheet',n,V,(1,1,1),2.2,False,(.5,.02)); [bx('wood',n,(p,.965,0),(.008,.035,.010),(.42,.32,.2)) for p in pin]
def plate():
    n='plate'; bx('metal',n,(0,0,0),(.18,.26,.035),(.26,.25,.23)); [cyl('metal',n,(x,y,-.03),(x,y,-.042),.010,(.42,.4,.34),8) for x in(-.155,.155) for y in(-.235,.235)]; bx('metal',n,(0,-.04,-.036),(.150,.185,.004),DARK)
frame('frame',L.HWD,(.20,.165,.135)); frame('frameE',L.HWE,(.24,.23,.21)); door(); handset('handset',.95,BK); phone(); deskphone(); handset('deskset',1.05,BK); torch(); key(); gate(); lever(); sign(); plate(); [sheet(i) for i in range(4)]
# ---------------------------------------------------------------- σκίαση εσοχών ανά κορυφή και εγγραφή
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=48; s.cycles.device='CPU'; w=bpy.data.worlds.new('w'); s.world=w; w.light_settings.distance=.18; b=s.render.bake; b.target='VERTEX_COLORS'
head=[]; raw=b''; m0=L.matg('m',.5)
for k,((mat,n),m) in enumerate(sorted(L.G.items())):
    P,N,T,U,K,ii,hh=[np.concatenate(x) for x in(m.P,m.N,m.T,m.U,m.K,m.I,m.H)]; v=len(P); o=L.obj('o%d'%k,P,ii,m0); o['n']=n; o.data.color_attributes.new('light','FLOAT_COLOR','POINT'); head.append([n,mat,v,int(ii.size),(P,N,T,U,K,ii,hh,o)])
for n in sorted({h[0] for h in head}):
    for h in head: h[4][7].hide_render=h[0]!=n
    for h in head:
        if h[0]!=n: continue
        o=h[4][7]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
for h in head:
    P,N,T,U,K,ii,hh,o=h.pop(); x=np.empty(len(P)*4,'f4'); o.data.color_attributes['light'].data.foreach_get('color',x); ao=x.reshape(-1,4)[:,:1]; f=lambda a:np.ascontiguousarray(a).astype('<f4').tobytes(); q8=np.round(np.sqrt(np.clip(K/1.3,0,1))*255); z=np.concatenate([np.zeros((len(P),3)),(q8@A([1,256,65536]))[:,None]],1)
    raw+=f(P)+f(N)+f(np.concatenate([T,hh[:,None]],1))+f(U)+f(np.repeat(ao,4,1))+f(z)+ii[:,::-1].astype('<i4').tobytes()
j=json.dumps(dict(things=head)).encode(); j+=b' '*(-len(j)%4); d=struct.pack('<I',len(j))+j+raw; z=zlib.compress(d,9); open(sys.argv[1]+'/things.bin','wb').write(struct.pack('<I',len(d))+z); print(len(head),'κομμάτια',sum(h[3] for h in head)//3,'τρίγωνα',len(z)//1024,'KB')
