"""Ο όροφος στο Blender: γεωμετρία των διαδρόμων και ψημένο φως (Cycles, με αναπηδήσεις) σε έναν χάρτη φωτός.
Κάθε λάμπα ψήνεται σε ένα από τα τρία κανάλια, έτσι το παιχνίδι την αναβοσβήνει χωρίς νέο υπολογισμό.
python3 make_level.py <φάκελος level> [δείγματα]        Άξονες παιχνιδιού: Υ πάνω, μέτρα."""
import sys,os,json,struct,zlib,math,re,time; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,bpy
from PIL import Image
from scipy import ndimage as nd
A=np.array; OUT=sys.argv[1]; SPP=int(sys.argv[2]) if len(sys.argv)>2 else 192; HERE=os.path.dirname(os.path.abspath(__file__))
C,H=2.6,2.9; HWD,HWE=.56,.8; RAIL=.95; DADO=1.18; PPM=24      # PPM: στοιχεία χάρτη φωτός ανά μέτρο
src=open(HERE+'/../../scripts/plan.gd').read(); MAP=re.findall(r'\t"([#.A-Z]{19})"',src)
v2=r'Vector2i\((\d+), (\d+)\)'; DOORS={m[0]:((int(m[1]),int(m[2])),(int(m[3]),int(m[4]))) for m in re.findall(r'"(\w)": \['+v2+', '+v2+r'\]',src)}; PHONES=[((int(a),int(b)),(int(c),int(d))) for a,b,c,d in re.findall(r'"c": Vector2i\((\d+), (\d+)\), "s": Vector2i\((-?\d+), (-?\d+)\)',src)]
at=lambda c:MAP[c[1]][c[0]] if 0<=c[1]<len(MAP) and 0<=c[0]<19 else '#'
EDGE={frozenset(v):k for k,v in DOORS.items()}
def edge(a,b): e=EDGE.get(frozenset((a,b))); return e if e else('' if at(a)==at(b)!='#' else '#')
CELLS=[(x,y) for y in range(len(MAP)) for x in range(19) if at((x,y))=='.']; RCELLS=[(x,y) for y in range(len(MAP)) for x in range(19) if at((x,y)) not in '.#']
LAMPS=[(x,4) for x in(2,5,9,13,16)]+[(x,9) for x in(3,6,9,12,15)]+[(x,14) for x in(1,4,7,9,12,15,17)]+[p for y in(7,12) for p in((1,y),(17,y))]+[(9,6),(9,11)]      # ίδια σειρά με το world.gd
alongx=lambda c:edge(c,(c[0]+1,c[1]))==''
#     επιπλέον λάμπες: (κλειδί, κελί, θέση, άξονας 1=x 0=z 2=σημείο). Γράμμα = δωμάτιο, N/S/Y/V = σημάδι πτέρυγας
Q=lambda x,y,h,dx=0.,dz=0.:(x*C+dx,h,y*C+dz); FL=H-.092
EXTRA=[('vN',(9,4),Q(9,4,2.42,0,-1.05),1),('vE',(17,9),Q(17,9,1.25,.35,0),0),('vW',(1,9),Q(1,9,1.20,-.95,0),2),('vS',(9,14),Q(9,14,2.50,0,1.05),1),
    ('L',(2,2),Q(1.75,2,FL),1),('L',(4,2),Q(4.25,2,FL),1),('D',(11,2),Q(10.9,2.1,FL),0),('D',(13,2),Q(13.2,2.1,FL),0),('A',(3,8),Q(3.3,7.95,FL),1),('A',(5,8),Q(5.3,7.95,FL),1),('I',(11,7),Q(11,7,FL),1),('G',(15,7),Q(15.55,7.3,2.45),2),
    ('W',(3,12),Q(2.8,12,2.40),1),('W',(5,12),Q(4.6,12,2.40),1),('K',(12,12),Q(12,12,FL),1),('K',(12,11),Q(12,11,1.17,-.56,-.60),2),('E',(9,15),Q(9,15,FL),1)]
NL=len(LAMPS)
WING=dict(green=(.085,.150,.105),teal=(.070,.145,.165),ochre=(.27,.185,.075),red=(.205,.058,.046))
def wing(c): return {'K':'red','D':'teal','A':'ochre'}.get(at(c)) or('green' if c[1]<=5 else 'teal' if c[0]>=15 else 'ochre' if c[0]<=3 else 'red')
rnd=np.random.RandomState(11); STYLE=dict(L='tile',I='tile',W='conc',G='conc',E='conc'); TILE=dict(L=(.44,.47,.42),I=(.36,.45,.40))
# ---------------------------------------------------------------- λάμπες: κανάλι για την καθεμία
def dists():
    D={}
    for i,l in enumerate(LAMPS+[e[1] for e in EXTRA if e[0][0]=='v']):
        d={l:0}; q=[l]
        for c in q:
            for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                n=(c[0]+dx,c[1]+dy)
                if n not in d and edge(c,n)=='': d[n]=d[c]+1; q.append(n)
        D[i]=d
    return D
ALL=LAMPS+[e[1] for e in EXTRA]
DIST=dists(); CH={}
for i in sorted(DIST,key=lambda i:-sum(1 for j in DIST if DIST[i][ALL[j]]<=5)):
    cost=[sum(1/(max(DIST[i][ALL[j]],.6)**3) for j in CH if CH[j]==k) for k in range(3)]; CH[i]=int(np.argmin(cost))
ROOML={}
for i,e in enumerate(EXTRA):
    if e[0][0]!='v': L_=ROOML.setdefault(e[0],[]); CH[NL+i]=len(L_); L_.append(NL+i)
def lamps_at(c):
    if at(c)!='.': L=ROOML[at(c)]; return [L[min(k,len(L)-1)] for k in range(3)]
    return [min((i for i in DIST if CH[i]==k),key=lambda i:DIST[i][c]) for k in range(3)]
# ---------------------------------------------------------------- γεωμετρία
class Mesh:
    def __init__(s): s.H=[]; s.P=[];s.N=[];s.T=[];s.U=[];s.L=[];s.K=[];s.I=[];s.n=0
G={}; RECT=[]       # (υλικό, κομμάτι) -> πλέγμα, ορθογώνια του χάρτη φωτός
def mesh(mat,c): return G.setdefault((mat,c),Mesh())
def add(mat,c,P,N,U,I,tint=(1,1,1),L=None,T=None):
    m=mesh(mat,c); k=len(P); P=A(P,float); N=A(N,float); U=A(U,float); m.P.append(P); m.N.append(N); m.U.append(U); m.I.append(A(I,int).reshape(-1,3)+m.n); m.n+=k; m.K.append(np.tile(A(tint,float),(k,1)) if np.ndim(tint)==1 else tint); m.L.append(np.full((k,3),-1.) if L is None else L)
    t=A(I,int).reshape(-1,3); e1,e2=P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]; u1,u2=U[t[:,1]]-U[t[:,0]],U[t[:,2]]-U[t[:,0]]; q=np.where(u1[:,0]*u2[:,1]-u2[:,0]*u1[:,1]>=0,1,-1)[:,None]
    if T is None:
        v=(e1*u2[:,1:]-e2*u1[:,1:])*q; v/=np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-9); T=np.zeros((k,3)); [np.add.at(T,t[:,j],v) for j in range(3)]
        T-=N*(T*N).sum(1,keepdims=True); T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-6)
    m.T.append(T); h=np.ones(k); bt=(e2*u1[:,:1]-e1*u2[:,:1])*q        # φορά της υφής, για σωστό ανάγλυφο σε καθρεφτισμένα κομμάτια
    for j in range(3): h[t[:,j]]=np.where((np.cross(N[t[:,0]],T[t[:,0]])*-bt).sum(1)>=0,1,-1)
    m.H.append(h)
def plane(mat,c,o,u,v,uv,tint=(1,1,1),lm=True,nu=1,nv=1):
    """Ορθογώνιο o + a·u + b·v, κάθετος u×v. uv(σημεία) δίνει τις συντεταγμένες υφής."""
    o,u,v=A(o,float),A(u,float),A(v,float); n=np.cross(u,v); n/=np.linalg.norm(n); a,b=[x.ravel() for x in np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1))]; P=o+a[:,None]*u+b[:,None]*v; I=[]
    for j in range(nv):
        for i in range(nu): q=j*(nu+1)+i; I+=[q,q+1,q+nu+2,q,q+nu+2,q+nu+1]
    L=None
    if lm: r=len(RECT); RECT.append((max(3,round(np.linalg.norm(u)*PPM)),max(3,round(np.linalg.norm(v)*PPM)))); L=np.stack([np.full(len(P),r),a,b],1)
    add(mat,c,P,np.tile(n,(len(P),1)),uv(P),I,tint,L)
def sub(L,k=.45): return max(1,int(math.ceil(L/k)))
def box(mat,c,ctr,half,tint=(1,1,1),R=None,s=1.3,skip=(),k=.45):
    R=np.eye(3) if R is None else R; ctr,half=A(ctr,float),A(half,float)
    for ax in range(3):
        for sg in(-1,1):
            if (ax,sg) in skip: continue
            i,j=((1,2),(2,0),(0,1))[ax]; u=np.zeros(3); v=np.zeros(3); u[i]=2*half[i]; v[j]=2*half[j]
            if sg<0: u,v=v,u
            o=np.zeros(3); o[ax]=sg*half[ax]; o-=(u+v)/2; W=ctr+R@o; f=(lambda P,q=(i,j),k=ctr:np.stack([((P-k)@R)[:,q[0]],((P-k)@R)[:,q[1]]],1)/s+k[[0,2]]*.37)
            lu,lv=np.linalg.norm(u),np.linalg.norm(v); plane(mat,c,W,R@u,R@v,f,tint,False,sub(lu,k),sub(lv,k))
def tube(mat,c,P,r,tint=(1,1,1),sides=10,s=1.0,cap=False):
    P=A(P,float); n=len(P); r=np.broadcast_to(A(r,float),(n,)); d=np.gradient(P,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); u=np.cross(d[0],[0,1,0]); u=u if np.linalg.norm(u)>.1 else A([1.,0,0]); V=[];N=[];U=[];I=[]; L=0
    for i in range(n):
        u=u-d[i]*(u@d[i]); u/=np.linalg.norm(u); w=np.cross(d[i],u); L+=np.linalg.norm(P[i]-P[i-1]) if i else 0
        for k in range(sides+1): a=2*math.pi*k/sides; q=u*math.cos(a)+w*math.sin(a); V.append(P[i]+q*r[i]); N.append(q); U.append((k/sides*max(1,round(2*math.pi*r.max()/s*4))/4,L/s+P[0,0]*.31))
    m=sides+1
    for i in range(n-1):
        for k in range(sides): a=i*m+k; I+=[a,a+1,a+m+1,a,a+m+1,a+m]
    add(mat,c,V,N,U,A(I).reshape(-1,3),tint)
    if cap:
        for e,sg in((0,-1),(n-1,1)):
            o=[P[e]]+V[e*m:e*m+m]; k=len(o); add(mat,c,o,np.tile(d[e]*sg,(k,1)),A(o)[:,[0,1]]/s,[[0,i,i+1] if sg>0 else [0,i+1,i] for i in range(1,k-1)],tint)
def rotY(a): return A([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])
def rot(x,y,z): cx,sx,cz,sz=math.cos(x),math.sin(x),math.cos(z),math.sin(z); return rotY(y)@A([[1,0,0],[0,cx,-sx],[0,sx,cx]])@A([[cz,-sz,0],[sz,cz,0],[0,0,1]])
DIRS=[(0,-1),(1,0),(0,1),(-1,0)]; HOLES=[]
DARK=(.045,.038,.034); STEEL=(.30,.29,.27); PIPE=[(.20,.25,.22),(.36,.33,.28),(.34,.12,.07)]
def frame(c,i):
    """Σύστημα του τοίχου i: κέντρο στη βάση, άξονας κατά μήκος, άξονας προς τα μέσα."""
    d=DIRS[i]; n=A((-d[0],0,-d[1]),float); x=np.cross([0,1,0],n); return A((c[0]*C,0,c[1]*C))-n*C/2,x,n
def wall(c,i):
    o,x,n=frame(c,i); e=edge(c,(c[0]+DIRS[i][0],c[1]+DIRS[i][1])); w=WING[wing(c)]; up=A((0,1.,0)); al=lambda P:P@np.abs(x); room=at(c)!='.'; st=STYLE.get(at(c),'')
    if e=='': return
    if room: o=o+n*.014
    fl=1 if (c[0]*5+c[1]*3+i*7)%4<2 else -1; vo=((c[0]*7+c[1]*11+i*3)%5)*.2; uvp=lambda P:np.stack([al(P)*fl/C+.19,-P[:,1]/C+vo],1); uvd=lambda P:np.stack([(al(P)*(1 if x.sum()>0 else -1))/1.55,-P[:,1]/1.55],1)
    spans=[(-1.3,1.3,0)] if e=='#' else [(-1.3,-(HWE if e=='E' else HWD),0),((HWE if e=='E' else HWD),1.3,0),(-(HWE if e=='E' else HWD),(HWE if e=='E' else HWD),2.25)]
    if e=='#' and c==(11,14) and i==0: spans=[(-1.3,-.8,0),(.8,1.3,0),(-.8,.8,-1.0),(-.8,.8,2.0)]      # τζάμι του κέντρου
    if e=='#' and c==(11,13) and i==2: spans=[(-1.3,-.8,0),(.8,1.3,0),(-.8,.8,-1.0),(-.8,.8,2.0)]
    for a,b,y0 in spans:
        y1=H
        if y0<0: y0,y1=0,-y0
        if st:
            if st=='tile':
                T_=2.02; ut=lambda P:np.stack([al(P),-P[:,1]],1)/1.3
                if y0<T_: plane('tile',c,o+x*a+up*y0,x*(b-a),up*(min(T_,y1)-y0),ut,TILE[at(c)])
                if y1>T_: plane('plaster',c,o+x*a+up*max(y0,T_),x*(b-a),up*(y1-max(y0,T_)),uvp); box('metal',c,o+x*(a+b)/2+up*(T_+.01)+n*.01,((b-a)/2,.018,.012),(.13,.14,.12),np.stack([x,up,n],1),skip=((2,-1),))
            else: plane('cwall',c,o+x*a+up*y0,x*(b-a),up*(y1-y0),lambda P:np.stack([al(P),-P[:,1]],1)/1.6)
            if y0==0 and st!='metal': box('metal' if st=='tile' else 'conc',c,o+x*(a+b)/2+up*.06+n*.012,((b-a)/2,.06,.012),DARK if st=='tile' else (.35,.33,.30),np.stack([x,up,n],1),skip=((1,-1),(2,-1)))
            continue
        if y0<DADO: plane('paint',c,o+x*a+up*y0,x*(b-a),up*(min(DADO,y1)-y0),uvd,w)
        if y1>DADO: plane('plaster',c,o+x*a+up*max(y0,DADO),x*(b-a),up*(y1-max(y0,DADO)),uvp)
        if y0==0:
            m=(a+b)/2; hw=(b-a)/2-(0 if e=='#' else .06); m+=0 if e=='#' else(-.06 if a<0 else .06)
            if hw>.04:
                R=np.stack([x,up,n],1); box('metal',c,o+x*m+up*.065+n*.010,(hw,.065,.010),DARK,R,skip=((1,-1),(2,-1))); box('metal',c,o+x*m+up*(DADO+.012)+n*.011,(hw,.022,.011),(.10,.075,.055),R,skip=((2,-1),))
                if hw>.35 and y1==H and not room: # προστατευτική κουπαστή
                    h2=hw-(.0 if e=='#' else .05); m2=m if e=='#' else m+(-.05 if a<0 else .05); box('metal',c,o+x*m2+up*RAIL+n*.060,(h2,.062,.016),(.115,.062,.038),R); 
                    for k in(-.6,.6): box('metal',c,o+x*(m2+k*h2)+up*RAIL+n*.025,(.025,.03,.024),DARK,R,skip=((2,-1),(2,1)))
    # χοντρές κολόνες κάθε δεύτερο κελί
def ribs():
    for c in CELLS:
        for i,(ax) in((1,(1,0)),(2,(0,1))):
            n=(c[0]+ax[0],c[1]+ax[1])
            if edge(c,n)!='' or (c[0]+c[1])%2: continue
            side=(0,2) if ax[0] else(1,3); ok=[s for s in side if edge(c,(c[0]+DIRS[s][0],c[1]+DIRS[s][1]))=='#' and edge(n,(n[0]+DIRS[s][0],n[1]+DIRS[s][1]))=='#']
            if len(ok)<2: continue
            mid=A(((c[0]+n[0])/2*C,0,(c[1]+n[1])/2*C)); w=WING[wing(c)]; R=np.eye(3) if ax[0] else rotY(math.pi/2)
            for s in side:
                d=A((DIRS[s][0],0,DIRS[s][1]),float); p=mid+d*(C/2-.045); box('paint',c,p+A((0,DADO/2,0)),(.17,DADO/2,.045),w,R,1.55,((1,-1),(1,1)),.12); box('plaster',c,p+A((0,(H+DADO)/2,0)),(.17,(H-DADO)/2,.045),(1,1,1),R,2.6,((1,-1),(1,1)),.2); box('metal',c,p-d*.047+A((0,.065,0)),(.172,.065,.008),DARK,R); box('metal',c,p-d*.050+A((0,DADO+.012,0)),(.174,.022,.010),(.10,.075,.055),R)
                for q in(-1,1): box('metal',c,p-d*.048+R@A((q*.168,.72,0))+A((0,0,0)),(.012,.72,.006),(.13,.12,.11),R)
            box('plaster',c,mid+A((0,H-.055,0)),(.17,.055,C/2),(1,1,1),R,2.6,((1,1),(2,1),(2,-1)))
def slab(c):
    """Γυμνή τσιμεντένια οροφή με δοκάρια."""
    o=A((c[0]*C,H,c[1]*C)); plane('cceil',c,o+A((-C/2,0,-C/2)),(C,0,0),(0,0,C),lambda P:P[:,[0,2]]/2.0)
    if at(c)!='E': box('conc',c,o+A((0,-.09,0)),(.11,.09,C/2),(.48,.46,.43),s=2.,skip=((1,1),))
def ceiling(c):
    o=A((c[0]*C,H,c[1]*C)); t=C/4; k=0
    uv=lambda P:np.stack([P[:,0],P[:,2]],1)/C+.5
    busy=c in LAMPS or at(c)!='.'
    for i in range(4):
        for j in range(4):
            p=o+A(((i-1.5)*t,.014,(j-1.5)*t)); q=rnd.rand(); mid=busy and(1<=i<=2 or 1<=j<=2)
            if q<.045 and not mid:       # λείπει: φαίνεται το κενό πάνω από την ψευδοροφή
                HOLES.append((c,p)); D=.55
                for a,(dx,dz) in enumerate(((1,0),(-1,0),(0,1),(0,-1))): n=A((-dx,0,-dz),float); x=np.cross([0,1.,0],n); plane('conc',c,p-n*t/2-x*t/2,x*t,A((0,D,0)),lambda P:np.stack([P[:,0]+P[:,2],P[:,1]],1)/2,(.35,.33,.30),False,1,2)
                plane('conc',c,p+A((-t/2,D,-t/2)),(t,0,0),(0,0,t),lambda P:P[:,[0,2]]/2,(.35,.33,.30),False); tube('metal',c,[p+A((-t/2,.22,.08)),p+A((t/2,.22,.08))],.045,PIPE[2],8); continue
            dy=[0,0,0,0]
            if .045<=q<.10 and not mid: a=rnd.randint(4); dy[a]=-rnd.uniform(.02,.07); dy[(a+1)%4]=-rnd.uniform(0,.03)
            P=A([p+A((-t/2,dy[0],-t/2)),p+A((t/2,dy[1],-t/2)),p+A((t/2,dy[2],t/2)),p+A((-t/2,dy[3],t/2))]); n=np.cross(P[1]-P[0],P[3]-P[0]); n/=np.linalg.norm(n); L=A([[len(RECT),i/4,j/4],[len(RECT),(i+1)/4,j/4],[len(RECT),(i+1)/4,(j+1)/4],[len(RECT),i/4,(j+1)/4]]); add('ceil',c,P,np.tile(n,(4,1)),uv(P),[0,1,2,0,2,3],(1,1,1),L)
    RECT.append((48,48))
    for i in range(4):
        x=(i-2)*t; box('metal',c,o+A((x,.004,0)),(.012,.006,C/2),(.42,.40,.36),skip=((1,1),(2,1),(2,-1))); box('metal',c,o+A((0,.004,x)),(C/2,.006,.012),(.42,.40,.36),skip=((1,1),(0,1),(0,-1)))
EMIT=[]
def fixture(i,c,o=None,ax=None):
    R=np.eye(3) if (alongx(c) if ax is None else ax) else rotY(math.pi/2); o=A((c[0]*C,H,c[1]*C)) if o is None else A(o,float); f=lambda x,y,z:o+R@A((x,y,z)); W=(.55,.54,.50)
    box('metal',c,f(0,-.028,0),(.66,.028,.055),W,R); box('metal',c,f(0,-.060,0),(.655,.006,.115),W,R)
    for s in(-1,1): Q=R@A([[1,0,0],[0,math.cos(.5*s),-math.sin(.5*s)],[0,math.sin(.5*s),math.cos(.5*s)]]); box('metal',c,f(0,-.075,s*.135),(.655,.003,.035),W,Q); box('metal',c,f(s*.645,-.082,0),(.012,.026,.10),(.30,.29,.27),R)
    dead=i%5==3
    for z in(-.05,.05):
        tube('glow' if not(dead and z>0) else 'metal',c,[f(x,-.092,z) for x in np.linspace(-.63,.63,4)],.0165,(1,1,1) if not(dead and z>0) else(.25,.24,.22),8); EMIT.append((i,f(0,-.092,z),(.62,.018,.004) if abs(R[0,0])>.5 else(.018,.62,.004),not(dead and z>0)))
    if i%4==1:       # το κάλυμμα κρέμεται από τη μία άκρη
        Q=R@rot(0,0,-.42); box('metal',c,f(.10,-.36,.0),(.62,.003,.12),(.46,.45,.40),Q)
def runs():
    """Σωλήνες, καλώδια, κουτιά. Τρέχουν κατά μήκος του διαδρόμου κάτω από την οροφή."""
    for c in CELLS:
        ax=alongx(c) or edge(c,(c[0]-1,c[1]))==''; vert=edge(c,(c[0],c[1]+1))=='' or edge(c,(c[0],c[1]-1))==''
        if ax: R=np.eye(3)
        elif vert: R=rotY(-math.pi/2)
        else: continue
        o=A((c[0]*C,0,c[1]*C)); f=lambda x,y,z:o+R@A((x,y,z)); xs=np.linspace(-1.3,1.3,7)
        for z,y,r,k in((-1.05,2.655,.072,0),(-.885,2.69,.036,2),(1.08,2.67,.048,1)):
            tube('metal',c,[f(x,y,z) for x in xs],r,PIPE[k],12 if r>.05 else 8); 
            for x in((-.65,) if r<.05 else(-.65,.65)): tube('metal',c,[f(x-.016,y,z),f(x+.016,y,z)],r*1.22,DARK,12); box('metal',c,f(x,(y+H)/2+.02,z),(.012,(H-y)/2-.02,.004),STEEL,R)
            if (c[0]*3+c[1]*5+k)%4==0: tube('metal',c,[f(.24,y,z),f(.262,y,z)],r*1.65,PIPE[k],14,cap=True); tube('metal',c,[f(.270,y,z),f(.292,y,z)],r*1.65,PIPE[k],14,cap=True)
        for k in range(3):
            g=.05+.03*k; tube('metal',c,[f(x,2.735-g*math.sin((x+1.3)/2.6*math.pi)*(1+.5*math.sin(c[0]*3+k)),.86+k*.035) for x in np.linspace(-1.3,1.3,11)],.0085,((.02,.018,.017),(.025,.02,.018),(.12,.03,.02))[k],5)
def wallbits():
    """Κατακόρυφοι σωλήνες με βάνα, κουτιά καλωδίων, σωληνώσεις στον τοίχο."""
    P=set((p[0],p[1]) for p in PHONES)
    for c in CELLS:
        for i in range(4):
            if edge(c,(c[0]+DIRS[i][0],c[1]+DIRS[i][1]))!='#' or (c,DIRS[i]) in P or c==(11,14) or (c,i) in(((8,14),2),((9,10),3),((9,12),1),((12,4),2),((5,4),2),((17,10),1),((1,5),3),((11,9),0),((15,9),2),((8,4),0),((9,6),3),((9,11),3)): continue
            o,x,n=frame(c,i); f=lambda a,y,z:o+x*a+A((0,y,0))+n*z; R=np.stack([x,A((0,1.,0)),n],1); q=(c[0]*7+c[1]*13+i*5)%11
            if q in(0,5):
                a=.62; r=.045; tube('metal',c,[f(a,y,.085) for y in np.linspace(0,2.62,7)],r,PIPE[1 if q else 0],12)
                for y in(.35,1.55,2.35): tube('metal',c,[f(a,y-.014,.085),f(a,y+.014,.085)],r*1.3,DARK,12); box('metal',c,f(a,y,.03),(.02,.012,.035),DARK,R)
                tube('metal',c,[f(a,.02,.085),f(a,.05,.085)],r*1.9,DARK,14,cap=True)
                for y in(1.12,1.32): tube('metal',c,[f(a,y-.012,.085),f(a,y+.012,.085)],r*1.7,PIPE[2],14,cap=True)
                tube('metal',c,[f(a,1.22,.085),f(a,1.22,.17)],.014,STEEL,8); t=[f(a+.075*math.cos(z),1.22+.075*math.sin(z),.172) for z in np.linspace(0,2*math.pi,17)]; tube('metal',c,t,.009,(.36,.045,.03),6); box('metal',c,f(a,1.22,.172),(.074,.008,.005),(.36,.045,.03),R); box('metal',c,f(a,1.22,.172),(.008,.074,.005),(.36,.045,.03),R)
            elif q in(2,7,9):
                a=-.55 if q==2 else .35; tube('metal',c,[f(a,y,.022) for y in np.linspace(1.72,2.86,4)],.011,STEEL,7); box('metal',c,f(a,1.60,.035),(.085,.12,.035),(.24,.25,.23),R,skip=((2,-1),)); box('metal',c,f(a,1.60,.073),(.075,.108,.003),(.28,.29,.27),R)
                if q==9: tube('metal',c,[f(z,2.30+.006*math.sin(z*9),.016) for z in np.linspace(-1.3,1.3,7)],.009,(.03,.027,.025),6)
def debris():
    for c in CELLS:
        o=A((c[0]*C,0,c[1]*C)); k=rnd.randint(5,13)
        for _ in range(k):
            s=rnd.choice([-1,1]); e=C/2-.04-abs(rnd.normal(0,.16)); a=rnd.uniform(-1.2,1.2); p=o+(A((a,0,s*e)) if alongx(c) else A((s*e,0,a))); z=rnd.uniform(.008,.034); chunk(c,p+A((0,z*.35,0)),z)
    for _ in range(120):
        c=CELLS[rnd.randint(len(CELLS))]; paper(c,A((c[0]*C+rnd.uniform(-1.1,1.1),rnd.uniform(0,.003),c[1]*C+rnd.uniform(-1.1,1.1))),rnd.uniform(0,6.3),rnd.choice([0,.004,.02,.05]))
    for c,p in HOLES:       # κομμάτια πλακιδίου κάτω από κάθε τρύπα
        for _ in range(5):
            q=A((p[0]+rnd.uniform(-.35,.35),0,p[2]+rnd.uniform(-.35,.35))); s=rnd.uniform(.05,.17); box('ceil',c,q+A((0,.012+rnd.uniform(0,.02),0)),(s,.007,s*rnd.uniform(.5,1)),(1,1,1),rot(rnd.uniform(-.10,.10),rnd.uniform(0,6),rnd.uniform(-.10,.10)),2.6)
        for _ in range(16): chunk(c,A((p[0]+rnd.normal(0,.3),.006,p[2]+rnd.normal(0,.3))),rnd.uniform(.006,.022))
def paper(c,p,yaw,curl):
    u=np.linspace(-1,1,5); R_=rotY(yaw); P=[];N=[];U=[];I=[]
    for j in(0,1):
        for a in u: P.append(p+R_@A((a*.105,.004+curl*abs(a)**2.2*(1 if a>0 else .35),(j-.5)*.297))); N.append((0,1,0)); U.append((a*.1+yaw,j*.2))
    for i in range(4): I+=[i,i+5,i+6,i,i+6,i+1]
    v=rnd.choice([.72,.88,1.02]); add('paper',c,P,N,U,I,(.80*v,.74*v,.62*v))
# ---------------------------------------------------------------- αντικείμενα του Poly Haven (CC0)
PROPS=os.environ.get('PROPS','/tmp/props'); SOLID=[]
#     όνομα: (τρίγωνα, μεγέθυνση, κομμάτια που κρατάμε)
PICK=dict(metal_office_desk=(2200,1,None),SchoolChair_01=(1700,1,None),metal_stool_01=(1300,1,None),wall_clock=(1200,1.3,None),vintage_radio_transceiver=(3800,1,'img:transceiver_diff'),binder_notebook=(900,1,None),office_notepads=(660,1,None),vintage_electric_kettle=(1400,1,None),
    hand_truck=(2600,1,None),industrial_storage_cart=(3200,1,None),multi_cleaner_5_litre=(500,1,('plastic_bottle_01',)),wicker_basket_01=(2600,1.4,None),Barrel_01=(1100,1,None),metal_tool_chest=(2600,1,None),metal_jerrycan=(1200,1,None),
    vintage_crutches_01=(1100,.8,None),vintage_microscope=(2200,1,None),painted_wooden_nightstand=(470,1,None),painted_wooden_cabinet=(1500,1,None),tool_cart=(3000,.9,None),vintage_suitcase=(2400,1,'img:suitcase_01'),Television_01=(1300,1,None),plastic_broom=(1100,1,None),chemistry_set=(5000,1,None),small_lpg_tank=(1300,1,None),
    metal_toolbox=(2200,1,None),utility_box_01=(1500,1.5,None),utility_box_02=(1800,1.5,None),medical_box=(1000,.8,None),clipboard=(500,1,None),old_gas_mask=(2600,1,None),WetFloorSign_01=(228,1,None),
    wheelchair_01=(9000,1,None),trashbag=(1300,1.15,None),cardboard_box_01=(1500,1.1,None),fire_alarm=(700,1.5,None),security_camera_01=(1300,1,None),korean_fire_extinguisher_01=(1900,1,None),old_bed_frame=(8000,1,None),power_box_01=(1700,1,None),metal_trash_can=(2600,1,('metal_trash_can_rust','metal_trash_can_rust_handle_left','metal_trash_can_rust_handle_right')))
LOADED={}
def load_props():
    """Φορτώνει, ελαφραίνει και κεντράρει (πάτος στο 0) κάθε αντικείμενο. Οι υφές πάνε στο level/."""
    for n,(tris,k,keep) in PICK.items():
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{PROPS}/{n}/{n}.gltf'); O=[o for o in bpy.data.objects if o.type=='MESH' and(keep is None or(keep[4:] in ' '.join(i.image.name for m in o.data.materials for i in m.node_tree.nodes if i.type=='TEX_IMAGE' and i.image) if isinstance(keep,str) else o.name in keep or o.data.name in keep))]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in O]; bpy.context.view_layer.objects.active=O[0]; O[0].select_set(True); bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        if len(O)>1: bpy.ops.object.join()
        o=bpy.context.object; t=sum(len(p.vertices)-2 for p in o.data.polygons)
        if t>tris: d=o.modifiers.new('d','DECIMATE'); d.ratio=tris/t; bpy.ops.object.modifier_apply(modifier='d')
        d=o.modifiers.new('t','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t'); me=o.data; me.calc_loop_triangles(); nl=len(me.loops); g=lambda c,a,q:(lambda x:(c.foreach_get(a,x),x.reshape(-1,q))[1])(np.empty(nl*q,'f4')); vi=np.empty(nl,'i4'); me.loops.foreach_get('vertex_index',vi); co=np.empty(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
        y=lambda v:np.stack([v[:,0],v[:,2],-v[:,1]],1); P=y(co)[vi].astype(float); N=y(g(me.loops,'normal',3)); U=g(me.uv_layers[0].data,'uv',2); U=np.stack([U[:,0],1-U[:,1]],1); X=np.round(np.concatenate([P,N,U],1),4)
        if n.startswith('korean'): cut=P[:,1].min()+.205; q=(P[:,1].reshape(-1,3)>cut).all(1); X=X.reshape(-1,3,8)[q].reshape(-1,8)
        u,inv=np.unique(X,axis=0,return_inverse=True); P=u[:,:3]*k; lo,hi=P.min(0),P.max(0); P-=A(((lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2)); LOADED[n]=(P,u[:,3:6],u[:,6:8],inv.reshape(-1,3),P.max(0)-P.min(0)); print(n,[round(float(x),2) for x in LOADED[n][4]],len(inv)//3)
        f=json.load(open(f'{PROPS}/{n}/{n}.gltf')); im=[i['uri'] for i in f['images']]; pic=lambda w:next((f'{PROPS}/{n}/{q}' for q in im if w in q.lower()),None); d=Image.open(pic('_diff')).convert('RGB').resize((512,512),Image.LANCZOS); nn=A(Image.open(pic('_nor')).convert('RGB').resize((512,512),Image.LANCZOS)); ar=A(Image.open(pic('_arm') or pic('_rough')).convert('RGB').resize((512,512),Image.LANCZOS)); d.save(f'{OUT}/{n}_d.webp',quality=86,method=6); Image.fromarray(np.dstack([nn[...,0],nn[...,1],ar[...,1]])).save(f'{OUT}/{n}_m.webp',quality=88,method=6)
def put(n,c,p,yaw=0.,tint=(1,1,1),solid=True,R=None,k=1.):
    P,N,U,I,sz=LOADED[n]; R=rotY(yaw) if R is None else R; Q=P*k@R.T+A(p,float); add('p_'+n,c,Q,N@R.T,U,I,tint)
    if solid: lo,hi=Q.min(0),Q.max(0); SOLID.append([round(float(x),3) for x in((lo[0]+hi[0])/2,(lo[2]+hi[2])/2,hi[0]-lo[0]-.06,hi[2]-lo[2]-.06)])
def on(n,c,i,a,y,z=.0,tint=(1,1,1),turn=0.):
    """Στον τοίχο i του κελιού c, a μέτρα πλάι, σε ύψος y."""
    o,x,nn=frame(c,i); yaw=math.atan2(nn[0],nn[2])+turn; put(n,c,o+x*a+A((0,y,0))+nn*(LOADED[n][4][2]/2+z),yaw,tint,False)
def furnish():
    w=lambda x,y,dx=0,dz=0:A((x*C+dx,0,y*C+dz)); n=0
    put('wheelchair_01',(9,11),w(9,11,-.78,.35),2.35,(.62,.62,.62)); put('old_bed_frame',(9,6),w(9,6,-.80,.1),.03,(.55,.53,.50))
    for c,dx,dz in(((7,14),-.6,-1.0),((7,14),-.05,-1.04),((16,4),.4,-1.0),((2,9),.2,1.0),((17,8),1.0,.5)): put('trashbag',c,w(*c,dx,dz),n*1.7,(.5,.5,.5)); n+=1
    for c,dx,dz,y in(((3,9),-.5,-1.0,0),((3,9),.0,-1.03,0),((3,9),-.3,-1.02,.37),((5,9),1.0,-1.0,0),((12,9),.2,-1.0,0),((1,11),-1.02,.6,0)): put('cardboard_box_01',c,w(*c,dx,dz)+A((0,y,0)),n*.9,(.62,.58,.52),y==0); n+=1
    for c,dx,dz in(((10,14),.9,-1.0),((6,4),0.,1.0),((17,5),-1.0,.2)): put('metal_trash_can',c,w(*c,dx,dz),n,(.7,.7,.7)); n+=1
    for c,i,a in(((8,14),2,.35),((9,10),3,-.75),((12,4),2,.5),((5,4),2,.3),((17,10),1,-.2),((1,5),3,.2),((11,9),0,.6)): on('korean_fire_extinguisher_01',c,i,a,.62,.02,(.62,.55,.55)); on('fire_alarm',c,i,a+.42 if a<.4 else a-.42,1.36,0,(.65,.6,.6))
    for c,i,a in(((9,9),0,1.12),((9,14),2,-1.15),((1,9),3,.2),((17,14),1,0),((14,4),0,.9)):
        if edge(c,(c[0]+DIRS[i][0],c[1]+DIRS[i][1]))=='#': on('security_camera_01',c,i,a,2.30,0,(.6,.58,.52),.35)
    for c,i,a in(((9,12),1,.1),((15,9),2,0),((8,4),0,0)): on('power_box_01',c,i,a,1.32,0,(.6,.62,.6))
def chunk(c,p,s):
    V=A([[1,0,0],[-1,0,0],[0,0,1],[0,0,-1],[0,.8,0],[0,-.8,0]],float)*s*rnd.uniform(.6,1.3,(6,3))+rnd.uniform(-.2,.2,(6,3))*s; V=V@rotY(rnd.uniform(0,6)).T+p
    P=[];N=[];I=[]
    for a,b,d in((0,4,2),(2,4,1),(1,4,3),(3,4,0)):
        n=np.cross(V[b]-V[a],V[d]-V[a]); n/=max(np.linalg.norm(n),1e-9); n=n if n[1]>0 else -n; t=[a,b,d] if np.cross(V[b]-V[a],V[d]-V[a])@n>0 else [a,d,b]; I+=[len(P),len(P)+1,len(P)+2]; P+=[V[x] for x in t]; N+=[n]*3
    add('conc',c,P,N,A(P)[:,[0,2]]*2,I,(.50,.48,.44))
def build():
    for c in CELLS:
        o=A((c[0]*C,0,c[1]*C)); plane('floor',c,o+A((-C/2,0,C/2)),(C,0,0),(0,0,-C),lambda P:P[:,[0,2]]/C+.5,WING[wing(c)]); ceiling(c); [wall(c,i) for i in range(4)]
    import rooms; rooms.run(globals())
    ribs(); [fixture(i,c) for i,c in enumerate(LAMPS)]; runs(); wallbits(); debris(); furnish()
# ---------------------------------------------------------------- χάρτης φωτός
def pack(pad=2):
    W=2048; o=sorted(range(len(RECT)),key=lambda i:-RECT[i][1]); x=y=h=0; pos={}
    for i in o:
        w,q=RECT[i][0]+pad*2,RECT[i][1]+pad*2
        if x+w>W: x=0; y+=h; h=0
        pos[i]=(x+pad,y+pad); x+=w; h=max(h,q)
    Hh=y+h; HH=256*math.ceil(Hh/256); print('χάρτης φωτός',W,HH,'ορθογώνια',len(RECT)); return pos,W,HH
zup=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
def obj(name,P,I,mat):
    me=bpy.data.meshes.new(name); me.vertices.add(len(P)); me.vertices.foreach_set('co',zup(P).astype('f4').ravel()); I=A(I); me.loops.add(I.size); me.loops.foreach_set('vertex_index',I.ravel().astype('i4')); me.polygons.add(len(I)); me.polygons.foreach_set('loop_start',np.arange(0,I.size,3,dtype='i4')); me.update(calc_edges=True); me.materials.append(mat); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def matg(n,k,em=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(k,k,k,1); b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=0
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=60
    return m
def bake():
    t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=SPP; s.cycles.max_bounces=5; s.cycles.diffuse_bounces=5; s.cycles.sample_clamp_indirect=4; s.cycles.use_denoising=False; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0,0,0,1)
    pos,W,HH=pack(); alb=dict(floor=.16,plaster=.42,paint=.20,ceil=.45,metal=.22,conc=.25,glow=.5,paper=.6,tile=.38,tfloor=.25,cwall=.28,cfloor=.18,cceil=.28,wood=.12,cloth=.38,card=.22,lit=.3,candle=.5,panel=.3,p_panel=.2,glass=.05,**{'p_'+n:.18 for n in PICK}); L=[];V=[]
    for (mat,c),m in G.items():
        P=np.concatenate(m.P); I=np.concatenate(m.I); lm=np.concatenate(m.L); isl=lm[:,0]>=0; tl=isl[I[:,0]]; (L if tl.any() else V).append((mat,c,P,I,lm)) if tl.all() or not tl.any() else (L.append((mat,c,P,I[tl],lm)),V.append((mat,c,P,I[~tl],lm)))
    mats={k:matg(k,v) for k,v in alb.items()}; im=bpy.data.images.new('lm',W,HH,float_buffer=True,is_data=True)
    for k in alb: t=mats[k].node_tree; n=t.nodes.new('ShaderNodeTexImage'); n.image=im; t.nodes.active=n
    objs=[]
    for k in alb:       # χαρτογραφημένα: ένα αντικείμενο ανά υλικό
        q=[x for x in L if x[0]==k]
        if not q: continue
        n=0;P=[];I=[];U=[]
        for _,_,p,i,lm in q:
            uv=np.zeros((len(p),2)); 
            for r in np.unique(lm[:,0][lm[:,0]>=0]).astype(int): e=lm[:,0]==r; x,y=pos[r]; w_,h_=RECT[r]; uv[e]=np.stack([(x+lm[e,1]*w_)/W,(y+lm[e,2]*h_)/HH],1)
            P.append(p);I.append(i+n);U.append(uv);n+=len(p)
        P,I,U=np.concatenate(P),np.concatenate(I),np.concatenate(U); o=obj('L_'+k,P,I,mats[k]); u=o.data.uv_layers.new(name='uv'); u.data.foreach_set('uv',U[I.ravel()].astype('f4').ravel()); objs.append(o)
    vo=[]
    for k in alb:
        q=[x for x in V if x[0]==k and k not in('glow','lit','candle','panel')]
        if not q: continue
        n=0;P=[];I=[]
        for _,_,p,i,_ in q: P.append(p);I.append(i+n);n+=len(p)
        o=obj('V_'+k,np.concatenate(P),np.concatenate(I),mats[k]); o.data.color_attributes.new('light','FLOAT_COLOR','POINT'); vo.append((o,q))
    for d,(a,b) in DOORS.items():       # κλειστές πόρτες, να μη χάνεται φως
        m=(A(a)+A(b))/2*C; hw=HWE if d=='E' else HWD; P=[]; ax=a[0]!=b[0]; bpy.ops.mesh.primitive_cube_add(size=2,location=(m[0],-m[1],1.12)); q=bpy.context.object; q.scale=(.03,hw+.02,1.13) if ax else(hw+.02,.03,1.13); q.data.materials.append(mats['metal'])
    bpy.ops.mesh.primitive_cube_add(size=2,location=(11*C,-13.5*C,1.5)); q=bpy.context.object; q.scale=(.82,.02,.52); q.data.materials.append(mats['conc'])
    em=[matg('e%d'%k,0,[1. if j==k else 0. for j in range(3)]) for k in range(3)]
    for i,p,sc,on in EMIT:
        if not on: continue
        bpy.ops.mesh.primitive_cube_add(size=2,location=(p[0],-p[2],p[1]-.02)); q=bpy.context.object; q.scale=sc; q.data.materials.append(em[CH[i]]); q.visible_shadow=False
    b=s.render.bake; b.use_pass_color=False; b.use_pass_direct=True; b.use_pass_indirect=True; b.margin=0; b.use_clear=False; b.use_selected_to_active=False
    def go(os_,kind,target,spp): s.cycles.samples=spp; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os_]; bpy.context.view_layer.objects.active=os_[0]; bpy.ops.object.bake(type=kind,target=target,**(dict(pass_filter={'DIRECT','INDIRECT'}) if kind=='DIFFUSE' else {}))
    s.world.light_settings.distance=.9
    go(objs,'DIFFUSE','IMAGE_TEXTURES',SPP); rgb=A(im.pixels[:],'f4').reshape(HH,W,4)[...,:3].copy(); print('φως',round(time.time()-t0),'s'); go(objs,'AO','IMAGE_TEXTURES',48); ao=A(im.pixels[:],'f4').reshape(HH,W,4)[...,0].copy()
    VL={}
    for o,q in vo: go([o],'DIFFUSE','VERTEX_COLORS',max(16,SPP//2))
    get=lambda o:(lambda x:(o.data.color_attributes['light'].data.foreach_get('color',x),x.reshape(-1,4))[1])(np.empty(len(o.data.vertices)*4,'f4')); col=[get(o)[:,:3].copy() for o,_ in vo]
    for o,q in vo: go([o],'AO','VERTEX_COLORS',32)
    for (o,q),cl in zip(vo,col):
        a=get(o)[:,0]; n=0
        for mat,c,p,i,_ in q: VL[(mat,c)]=np.concatenate([cl[n:n+len(p)],a[n:n+len(p),None]],1); n+=len(p)
    print('κορυφές',round(time.time()-t0),'s')
    # καθάρισμα θορύβου μέσα σε κάθε ορθογώνιο και γέμισμα των άκρων
    F=np.zeros((HH,W,4),'f4'); full=np.dstack([rgb,ao])
    for r,(x,y) in pos.items():
        w_,h_=RECT[r]; q=full[y:y+h_,x:x+w_]; q=nd.median_filter(q,(3,3,1),mode='nearest') if min(w_,h_)>4 else q; q=nd.gaussian_filter(q,(1.1,1.1,0),mode='nearest'); F[y-2:y+h_+2,x-2:x+w_+2]=np.pad(q,((2,2),(2,2),(0,0)),mode='edge')
    k=np.percentile(F[...,:3].max(2)[F[...,3]>0],99.7); print('μέγιστο φως',k); F[...,:3]=np.sqrt(np.clip(F[...,:3]/k,0,1)); d=(np.random.RandomState(1).rand(HH,W,4)-.5)/255; im8=(np.clip(F+d,0,1)*255).round().astype('u1')
    Image.fromarray(im8[...,:3],'RGB').save(OUT+'/light.webp',lossless=True,quality=100,method=5); Image.fromarray(im8[...,3],'L').resize((W//2,HH//2),Image.LANCZOS).save(OUT+'/light_ao.webp',quality=80); return pos,W,HH,VL,k
CK=lambda c:'%d|%d'%(c[0]//3,c[1]//3) if at(c)=='.' else at(c)+'|0'
def pvs():
    """Από κάθε κελί, ποια κομμάτια φαίνονται με ανοιχτές πόρτες. Ακτίνες στο πλέγμα."""
    E=CELLS+RCELLS; out={}; g=np.random.RandomState(5); n=24000; op=np.zeros((19,19,4)); 
    for c in E:
        for i,d in enumerate(DIRS): e=edge(c,(c[0]+d[0],c[1]+d[1])); op[c[0],c[1],i]=2 if e=='' else 0 if e=='#' else(HWE if e=='E' else HWD)/C+.02
    for c in E:
        a=g.rand(n)*2*np.pi; d=np.stack([np.cos(a),np.sin(a)],1); p=g.uniform(-.499,.499,(n,2)); q=np.tile(A(c),(n,1)); seen={CK(c)}
        for _ in range(26):
            t=np.where(d>0,(.5-p)/np.maximum(d,1e-9),(-.5-p)/np.minimum(d,-1e-9)); ax=(t[:,1]<t[:,0]).astype(int); k=np.arange(len(p)); s=t[k,ax]; p=p+d*s[:,None]; sg=np.sign(d[k,ax]).astype(int); i=np.where(ax==0,np.where(sg>0,1,3),np.where(sg>0,2,0)); ok=np.abs(p[k,1-ax])<op[q[:,0],q[:,1],i]
            q=q.copy(); q[k,ax]+=sg; p[k,ax]=-.5*sg; p,d,q=p[ok],d[ok],q[ok]
            if not len(p): break
            seen|={CK((int(x),int(y))) for x,y in np.unique(q,axis=0)}
        out['%d,%d'%c]=sorted(seen)
    return out
QU=A([4096]*3+[128]*7+[4096]*2+[8192]*2+[256]*4,float)       # στρογγύλεμα σε δυαδικά κλάσματα, για μικρότερο αρχείο
def write(pos,W,HH,VL,k):
    """Κομμάτια των 3×3 κελιών. Κάθε κορυφή: θέση, κάθετος, εφαπτομένη, υφή, χάρτης φωτός, φως, λάμπες, χρώμα."""
    S={}
    for (mat,c),m in G.items(): S.setdefault((mat,(c[0]//3,c[1]//3) if at(c)=='.' else(at(c),0)),[]).append((c,m))
    raw=b''; head=[]; tot=0
    for (mat,ck),L in sorted(S.items(),key=str):
        n=0; R=[];I=[]
        for c,m in L:
            P,N,T,U,K,lm,ii,hh=[np.concatenate(x) for x in(m.P,m.N,m.T,m.U,m.K,m.L,m.I,m.H)]; v=len(P); u2=np.zeros((v,2)); mp=lm[:,0]>=0
            for r in np.unique(lm[mp,0]).astype(int): e=lm[:,0]==r; x,y=pos[r]; w_,h_=RECT[r]; u2[e]=np.stack([(x+.5+lm[e,1]*(w_-1))/W,(y+.5+lm[e,2]*(h_-1))/HH],1)
            u2[~mp]=-1; li=VL.get((mat,c)); li=np.concatenate([np.sqrt(np.clip(li[:,:3]/k,0,1)),li[:,3:]],1) if li is not None else np.ones((v,4)); b=np.cross(N,T); R.append(np.concatenate([P,N,T,hh[:,None],U,u2,li],1).astype('<f4')); z=np.zeros((v,4),'u1'); z[:,:3]=lamps_at(c); q8=np.round(np.sqrt(np.clip(K/1.3,0,1))*255); z=z.astype('f4'); z[:,3]=q8@A([1,256,65536]); I.append((ii+n,z)); n+=v
        V=np.concatenate(R).astype(float); V=(np.round(V*QU)/QU).astype('<f4'); ii=np.concatenate([x[0] for x in I])[:,::-1]; z=np.concatenate([x[1] for x in I]); f=lambda a,b:V[:,a:b].tobytes(); raw+=f(0,3)+f(3,6)+f(6,10)+f(10,12)+f(12,14)+f(14,18)+z.astype('<f4').tobytes()+ii.astype('<i4').tobytes(); head.append([mat,list(ck),n,int(ii.size)]); tot+=ii.size//3
    h=json.dumps(dict(surfaces=head,lamps=[[l[0]*C,FL,l[1]*C,int(alongx(l)),'']for l in LAMPS]+[[*e[2],e[3],e[0]] for e in EXTRA],see=pvs(),solids=SOLID)).encode(); h+=b' '*(-len(h)%4); d=struct.pack('<I',len(h))+h+raw; z=zlib.compress(d,9); open(OUT+'/corridors.bin','wb').write(struct.pack('<I',len(d))+z); print('τρίγωνα',tot,'κομμάτια',len(head),len(z)//1024,'KB')
if __name__=='__main__':
    import pickle; q=os.environ.get('KEEP','/tmp/level_bake.pkl'); pc='/tmp/props.pkl'
    if 'props' in sys.argv or not os.path.exists(pc): load_props(); pickle.dump(LOADED,open(pc,'wb'))
    else: LOADED.update(pickle.load(open(pc,'rb')))
    build(); print('κελιά',len(CELLS),'κορυφές',sum(m.n for m in G.values()))
    if 'keep' in sys.argv: r=pickle.load(open(q,'rb'))      # ίδια γεωμετρία, χωρίς νέο ψήσιμο
    else: r=bake(); pickle.dump(r,open(q,'wb'))
    write(*r)
