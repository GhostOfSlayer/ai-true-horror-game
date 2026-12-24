"""Οι άνθρωποι: λείες μορφές από πεδία απόστασης, με ρούχα, πτυχές, σκιά στις εσοχές και οκτώ αρθρώσεις. python3 tools/make_people.py people/"""
import sys,zlib,struct
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification
out=sys.argv[1]; A=np.array
BONES=['hips','chest','head','armL','foreL','armR','foreR','legL','shinL','legR','shinR']
def ln(p,ax=-1): return np.sqrt((p*p).sum(ax))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def cone(p,a,b,ra,rb,flat=(1,1,1)):       # κάψουλα με δύο ακτίνες
    f=A(flat,float); a=A(a,float); b=A(b,float); q=(p-a)/f; d=(b-a)/f; t=np.clip((q@d)/(d@d),0,1); return (ln(q-t[...,None]*d)-(ra+(rb-ra)*t))*min(flat)
def ell(p,c,r): r=A(r,float); q=(p-A(c,float))/r; k=ln(q); return (k-1)*k/np.maximum(ln(q/r),1e-6)
def box(p,c,h,r=.004): q=np.abs(p-A(c,float))-A(h,float)+r; return ln(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
def chain(p,pts,rad,k=.03,flat=(1,1,1)):
    d=None
    for i in range(len(pts)-1): e=cone(p,pts[i],pts[i+1],rad[i],rad[i+1],flat); d=e if d is None else smin(d,e,k)
    return d
def rot(p,c,ax,ang):
    c=A(c,float); q=p-c; s,k=np.sin(ang),np.cos(ang); i,j=[(1,2),(2,0),(0,1)][ax]; o=q.copy(); o[...,i]=q[...,i]*k+q[...,j]*s; o[...,j]=q[...,j]*k-q[...,i]*s; return o+c

def person(S):
    w=S['w']; fem=S['f']; sh=.165*w+(0 if fem else .012); AB=.32
    ar=lambda s:[A((s*sh,1.415,-.012)),A((s*(sh+np.sin(AB)*.275),1.415-np.cos(AB)*.275,-.02)),A((s*(sh+np.sin(AB)*.275+np.sin(AB*.8)*.235),1.415-np.cos(AB)*.275-np.cos(AB*.8)*.235,.03))]
    lg=lambda s:[A((s*.088,.93,0)),A((s*.098,.50,.012)),A((s*.102,.09,-.018))]
    J={'hips':(A((0,.95,0)),A((0,1.08,0))),'chest':(A((0,1.10,0)),A((0,1.44,-.01))),'head':(A((0,1.50,-.01)),A((0,1.70,.01)))}
    for s,n in ((-1,'L'),(1,'R')): a=ar(s); l=lg(s); J['arm'+n]=(a[0],a[1]); J['fore'+n]=(a[1],a[2]+(a[2]-a[1])*.6); J['leg'+n]=(l[0],l[1]); J['shin'+n]=(l[1],l[2])
    def folds(p,c,axis,fq,spread,amp,tw=2.0):       # πτυχές γύρω από άρθρωση
        q=p-A(c,float); al=q@A(axis,float); an=np.arctan2(q[...,0],q[...,2]+1e-6); return amp*np.exp(-(al/spread)**2)*(np.sin(al*fq+an*tw+np.sin(an*3)*.7)+.5*np.sin(al*fq*1.7-an*3+1))
    def lump(p,amp,f=16): return amp*(np.sin(p[...,0]*f+p[...,1]*f*.7)*np.sin(p[...,2]*f*1.1+p[...,1]*f*.5+1)+.6*np.sin(p[...,0]*f*2.1+2)*np.sin(p[...,1]*f*1.7+p[...,2]*f))
    belly=S.get('belly',0)
    def torso(p,g=0):
        hipw=.142*w+(.012 if fem else 0); d=ell(p,(0,.985,-.005),(hipw+g,.12+g,.112*w+g))
        d=smin(d,ell(p,(0,1.13,.004+belly*.4),((.126 if fem else .138)*w+belly*.5+g,.15+g,.098*w+belly+g)),.07)
        d=smin(d,ell(p,(0,1.30,.0),(.158*w+g,.165+g,.112*w+g)),.07)
        d=smin(d,cone(p,(-sh*.86,1.415,-.015),(sh*.86,1.415,-.015),.058+g,.058+g),.07)
        d=smin(d,cone(p,(0,1.42,-.02),(0,1.50,-.012),.075+g,.056+g),.05)
        if fem: d=smin(d,smin(ell(p,(-.062,1.285,.082),(.066+g,.066+g,.05+g)),ell(p,(.062,1.285,.082),(.066+g,.066+g,.05+g)),.05),.05)
        return d
    def sleeve(p,s,g=0,to=1.0):
        a=ar(s); e=a[1]+(a[2]-a[1])*to; d=chain(p,[a[0],a[1],e],[.062*w+g,.05*w+g,(.05-.012*to)*w+g],.03); ax=(a[1]-a[0])/ln(a[1]-a[0]); return d-folds(p,a[1],ax,95,.075,.0045)-folds(p,a[0]+ax*.09,ax,80,.05,.003,1.0)-(folds(p,e,ax,120,.05,.0035) if to>.8 else 0)
    def hem(p,y0,flare,g=0):     # κάτω μέρος μπλούζας
        return np.maximum(ell(p,(0,1.02,-.002),(.165*w+flare+g,.30,.128*w+flare+g)),np.maximum(y0-p[...,1],p[...,1]-1.16))
    def tors_cloth(p,g=.012): return torso(p,g)-folds(p,(0,1.10,0),(0,1,0),62,.09,.0042,1.0)-lump(p,.0022)
    def pants(p,g=0):
        d=None
        for s in (-1,1):
            l=lg(s); e=chain(p,[l[0],l[1],l[2]+A((0,.03,0))],[.092*w+g,.066*w+g,.058*w+g],.04)-folds(p,l[1],(0,1,0),75,.075,.005)-folds(p,l[2]+A((0,.09,0)),(0,1,0),105,.06,.006)-folds(p,l[0]-A((0,.06,0)),(0,1,0),55,.06,.004,1); d=e if d is None else np.where((d<.03)&(e<.03),smin(d,e,.012),np.minimum(d,e))
        return smin(d,np.maximum(ell(p,(0,.965,-.006),(.152*w+g,.115,.12*w+g)),p[...,1]-1.05),.03)
    def boot(p,s):
        a=lg(s)[2]; d=cone(p,a+A((0,.10,0)),a+A((0,-.01,.0)),.054,.05); d=smin(d,cone(p,a+A((s*.004,-.035,.02)),a+A((s*.012,-.05,.135)),.046,.038,(1,.86,1)),.04); d=np.maximum(d,.012-p[...,1]); return np.minimum(d,np.maximum(np.maximum(d-.007,p[...,1]-.028),.0-p[...,1]))
    def hand(p,s,g=0):
        a=ar(s); u=(a[2]-a[1])/ln(a[2]-a[1]); W=a[2]; f=np.cross(u,A((s,0,0.))); f/=ln(f); f=f if f[2]>0 else -f; n=np.cross(u,f); inn=n if n[0]*s<0 else -n
        d=cone(p,W-u*.05,W+u*.01,.027+g,.024+g); d=smin(d,cone(p,W+u*.035+f*.014,W+u*.085+f*.018,.026+g,.022+g,(1,1,1)),.02); d=smin(d,cone(p,W+u*.035-f*.014,W+u*.08-f*.02,.024+g,.02+g),.02)
        for i in range(4):
            o=f*(.031-.021*i); L=[.075,.083,.077,.06][i]; b=W+u*(.09-.004*abs(i-1))+o; m=b+u*L*.5+inn*.012; e=m+u*L*.42+inn*.022; d=smin(d,chain(p,[b,m,e],[.0098+g,.0092+g,.0075+g],.006),.008)
        b=W+u*.03+f*.028; m=b+u*.035+f*.026+inn*.012; return smin(d,chain(p,[b,m,m+u*.032+f*.006+inn*.006],[.0125+g,.0108+g,.0085+g],.008),.014)
    HC=A((0,1.655,.012))
    def skull(p,g=0):
        d=ell(p,(0,1.68,-.012),(.078+g,.098+g,.098+g)); d=smin(d,ell(p,(0,1.605,.03),(.058+g,.072+g,.062+g)),.04); return smin(d,cone(p,(0,1.46,-.018),(0,1.60,-.012),.054+g,.05+g),.03)
    def ears(p): return np.minimum(ell(p,(-.08,1.655,-.012),(.012,.03,.018)),ell(p,(.08,1.655,-.012),(.012,.03,.018)))
    def hairbase(p,g,top): d=skull(p,g); fr=p[...,2]-.045-(p[...,1]-1.70)*.55; low=(1.60 if fem else 1.625)-p[...,1]-np.clip(-p[...,2]-.02,0,.1)*.5; return np.maximum(np.maximum(d,fr*.8),low)
    strands=lambda p,a: a*.6*np.sin(np.arctan2(p[...,0],-(p[...,2]-.02))*26+p[...,1]*30+np.sin(p[...,1]*22)*1.2)
    # ---- μάσκα ολόκληρου προσώπου
    LX,LY=.036,1.672
    def lens(p,s,r,h):
        q=rot(p,(s*LX,LY,.098),1,-s*.30); q=q-A((s*LX,LY,.098)); return np.maximum(ln(q[...,:2])-r,np.abs(q[...,2])-h)
    def facep(p):
        d=skull(p,.0135); d=smin(d,ell(p,(0,1.612,.082),(.05,.052,.045)),.03); edge=.012-p[...,2]+np.abs(p[...,1]-1.65)*.10; return np.maximum(np.maximum(d,edge),np.maximum(1.535-p[...,1],p[...,1]-1.738))
    def mask(p):
        d=facep(p)
        for s in (-1,1): d=smin(d,lens(p,s,.034,.014),.008)
        d=smin(d,cone(p,(0,1.60,.105),(0,1.594,.140),.026,.024),.012)            # βαλβίδα
        band=lambda q,y,sl: np.maximum(np.maximum(skull(q,.021+S.get('hg',.012)),-(skull(q,.008))),np.maximum(np.abs(q[...,1]-y-(q[...,2])*sl)-.0075,q[...,2]-.03))
        d=np.minimum(d,np.minimum(band(p,1.70,.25),band(p,1.622,-.12))); return d
    def can(p): q=rot(p,(.052,1.588,.108),1,.75); return np.maximum(ln((q-A((.052,1.588,.125)))[...,:2])-.033,np.abs(q[...,2]-.128)-.024)
    def canface(p): q=rot(p,(.052,1.588,.108),1,.75); r=ln((q-A((.052,1.588,.125)))[...,:2]); return np.maximum(np.maximum(r-.026,np.abs(q[...,2]-.150)-.006),-(np.maximum(np.abs(((r*230)%2)-1)-.5,.150-q[...,2])*.004))
    on=lambda f,g,cut: (lambda p: np.maximum(f(p)-g,cut(p)))            # κάτι λεπτό πάνω σε ρούχο
    X=lambda p:p[...,0]; Y=lambda p:p[...,1]; Z=lambda p:p[...,2]
    P=[]      # (όνομα, πεδίο, όρια, χρώμα, υλικό, οστά, βήμα, τρίγωνα)
    up=((-.55,.80,-.26),(.55,1.56,.27)); lo=((-.24,.0,-.2),(.24,1.08,.22)); hd=((-.14,1.42,-.20),(.14,1.84,.20))
    BU=['hips','chest','armL','foreL','armR','foreR']; BL=['hips','legL','shinL','legR','shinR']
    kind=S['k']; c=S['c']; both=lambda f:(lambda p: np.minimum(f(p,-1),f(p,1)))
    body=lambda p: smin(tors_cloth(p),both(lambda q,s: sleeve(q,s,.006))(p),.055)
    P.append(('boots',both(boot),((-.2,-.01,-.1),(.2,.26,.2)),S['b'],1,['shinL','shinR'],.007,1300))
    P.append(('pants',lambda p: np.maximum(pants(p,.006),.075-Y(p)),lo,S['p'],0,BL,.0085,2300))
    P.append(('skin',lambda p: np.minimum(skull(p),ears(p)),hd,S['s'],2,['chest','head'],.007,700))
    hg=.010 if kind=='manos' else 0; P.append(('hands',both(lambda p,s: np.maximum(hand(p,s,hg*.35),-1)),((-.44,.72,-.12),(.44,1.0,.14)),S['h'],2 if kind!='manos' else 0,['foreL','foreR'],.0052,2600))
    P.append(('mask',mask,hd,(.030,.027,.025),1,['head'],.0052,2600)); P.append(('can',can,hd,(.055,.060,.047),1,['head'],.006,260)); P.append(('canf',canface,hd,(.10,.09,.07),1,['head'],.005,300))
    H=S['hair']; hh=lambda p: hairbase(p,.012,0)-strands(p,.0022)
    if kind=='manos':
        P.append(('hair',hh,hd,H,2,['head'],.007,600)); cap=lambda p: np.minimum(np.maximum(skull(p,.022)-.002*np.sin(np.arctan2(X(p),Z(p))*6),1.728-Y(p)+Z(p)*.06),np.maximum(np.maximum(ell(p,(0,1.735,.10),(.082,.022,.085)),-(ell(p,(0,1.722,.10),(.082,.020,.085)))),.045-Z(p)))
        P.append(('cap',cap,((-.14,1.68,-.16),(.14,1.84,.22)),tuple(np.array(c)*.55),0,['head'],.006,800))
        jac=lambda p: smin(np.minimum(body(p),hem(p,.93,.0,.004)-lump(p,.002)),body(p),.02); P.append(('top',jac,up,c,0,BU,.0085,3600))
        P.append(('collar',lambda p: np.maximum(np.abs(cone(p,(0,1.44,-.018),(0,1.535,-.006),.088,.074))-.0065,np.maximum(np.maximum(1.45-Y(p)-Z(p)*.12,Y(p)-1.528+Z(p)*.22),np.maximum(Z(p),0)*3-np.abs(X(p))*4)),up,tuple(np.array(c)*.8),0,['chest'],.0055,900))
        bib=lambda p: np.minimum(np.maximum(np.abs(X(p))-.105,np.maximum(Y(p)-1.30,Z(p)*-1)),np.maximum(np.abs(np.abs(X(p))-.088+(Y(p)-1.30)*.12)-.017,1.28-Y(p)))
        P.append(('bib',on(jac,.007,lambda p: np.maximum(np.maximum(np.minimum(bib(p),Y(p)-1.12),1.0-Y(p)),np.abs(X(p))-.2)),up,S['p'],0,['hips','chest'],.007,1500))
        P.append(('belt',on(jac,.016,lambda p: np.maximum(np.abs(Y(p)-1.0+Z(p)*.05)-.022,np.abs(X(p))-.21)),up,(.12,.075,.045),1,['hips'],.0065,700))
        P.append(('pouch',lambda p: np.minimum(box(p,(.165,.945,.06),(.035,.06,.045),.012),np.minimum(box(p,(-.175,.93,.03),(.025,.075,.03),.01),cone(p,(-.18,.84,.03),(-.18,1.03,.03),.011,.011))),up,(.17,.10,.055),1,['hips'],.0065,700))
        P.append(('buckles',on(jac,.013,lambda p: np.maximum(np.maximum(np.abs(np.abs(X(p))-.09)-.012,np.abs(Y(p)-1.285)-.012),-Z(p))),up,(.55,.5,.4),1,['chest'],.0045,200))
    if kind=='sarri':
        P.append(('hair',lambda p: np.minimum(hh(p),smin(ell(p,(0,1.71,-.128),(.044,.042,.036))-.002*np.sin(np.arctan2(X(p),Y(p)-1.71)*9+Z(p)*60),1e3,.01)),hd,H,2,['head'],.006,1000))
        vee=lambda p: np.abs(X(p))-(Y(p)-1.17)*.27
        P.append(('shirt',lambda p: np.maximum(torso(p,.004),np.maximum(1.05-Y(p),Y(p)-1.505)),up,(.075,.15,.16),0,['chest'],.009,700))
        skirt=lambda p: np.maximum(cone(p,(0,1.06,-.004),(0,.52,-.006),.152*w,.205*w,(1,1,.80))-.008*np.sin(np.arctan2(X(p),Z(p))*6+1)*np.clip((1.02-Y(p))/.4,0,1)-lump(p,.002),np.maximum(.50-Y(p),Y(p)-1.10))
        coat=lambda p: np.maximum(np.maximum(smin(np.minimum(body(p)-.006,1e3),skirt(p),.04),-np.maximum(vee(p),np.maximum(-Z(p),1.17-Y(p)))),-np.maximum(np.abs(X(p)-.004)-.006-np.clip(1.0-Y(p),0,1)*.10,np.maximum(-Z(p),Y(p)-1.0)))
        cavity=lambda p: np.maximum(coat(p),-np.maximum(cone(p,(0,1.0,-.004),(0,.44,-.006),.128*w,.186*w,(1,1,.78)),Y(p)-.86)); bc=((-.55,.48,-.26),(.55,1.56,.27))
        P.append(('coat',cavity,bc,c,0,BU+['legL','legR'],.0085,5200))
        P.append(('lapel',on(lambda p: body(p)-.006,.009,lambda p: np.maximum(np.abs(np.abs(X(p))-(Y(p)-1.17)*.27-.020)-.021+np.clip(1.24-Y(p),0,1)*.25,np.maximum(np.maximum(1.17-Y(p),Y(p)-1.47),-Z(p)-.02))),up,tuple(np.array(c)*.93),0,['chest'],.0065,900))
        P.append(('pockets',on(lambda p: smin(body(p)-.006,skirt(p),.04),.008,lambda p: np.maximum(np.maximum(np.abs(np.abs(X(p))-.115)-.05,np.abs(Y(p)-.90)-.062),-Z(p))),bc,tuple(np.array(c)*.95),0,['hips'],.007,600))
        tube=lambda p: chain(p,[A(q) for q in ((-.045,1.21,.155),(-.075,1.33,.142),(-.078,1.45,.06),(-.045,1.485,-.075),(.045,1.485,-.075),(.078,1.45,.06),(.07,1.30,.146),(.055,1.18,.150))],[.0062]*8,.01)
        P.append(('steth',tube,up,(.05,.05,.055),1,['chest'],.005,900)); P.append(('bell',lambda p: ell(p,(.055,1.155,.152),(.021,.021,.009)),up,(.6,.6,.58),1,['chest'],.005,160))
        P.append(('buttons',lambda p: np.minimum.reduce([ell(p,(.018,y,.135-(.01 if y<1.05 else 0)),(.009,.009,.007)) for y in (1.02,1.10)]),up,(.35,.32,.27),1,['chest','hips'],.0042,100))
    if kind=='vergou':
        P.append(('hair',lambda p: np.minimum(hh(p),chain(p,[A(q) for q in ((0,1.735,-.105),(0,1.70,-.150),(.012,1.60,-.150),(.02,1.50,-.128))],[.026,.034,.030,.010],.02)-strands(p,.002)*1.3),((-.14,1.45,-.21),(.14,1.84,.1)),H,2,['head'],.006,1100))
        hood=lambda p: smin(body(p)-.012,np.minimum(hem(p,.90,.012,.012)-lump(p,.003),1e3),.03)
        P.append(('top',lambda p: hood(p),up,c,0,BU,.0085,3700))
        P.append(('hood',lambda p: smin(chain(p,[A(q) for q in ((-.03,1.445,.092),(-.088,1.475,.035),(-.095,1.485,-.045),(0,1.475,-.115),(.095,1.485,-.045),(.088,1.475,.035),(.03,1.445,.092))],[.020,.028,.034,.040,.034,.028,.020],.02),ell(p,(0,1.42,-.128),(.09,.075,.036)),.04)-lump(p,.004,24),up,tuple(np.array(c)*.92),0,['chest'],.0075,1300))
        P.append(('kang',on(hood,.009,lambda p: np.maximum(np.maximum(np.abs(X(p))-.10+np.clip(Y(p)-1.02,0,1)*.6,np.abs(Y(p)-1.02)-.065),-Z(p))),up,tuple(np.array(c)*.95),0,['hips','chest'],.007,500))
        P.append(('rib',on(hood,.004,lambda p: np.maximum(np.abs(Y(p)-.925)-.022,np.abs(X(p))-.19)),up,tuple(np.array(c)*.72),0,['hips'],.0075,500))
        P.append(('cords',lambda p: np.minimum(chain(p,[A((-.03,1.44,.108)),A((-.036,1.36,.142)),A((-.034,1.27,.158))],[.0042]*3,.004),chain(p,[A((.03,1.44,.108)),A((.034,1.38,.138)),A((.036,1.31,.155))],[.0042]*3,.004)),up,(.62,.58,.48),0,['chest'],.0038,360))
        P.append(('strap',on(hood,.010,lambda p: np.maximum(np.abs((X(p)*.80+(Y(p)-1.22)*.60))-.019,np.abs(X(p))-.2)),((-.24,.92,-.24),(.24,1.5,.27)),(.20,.13,.08),1,['chest'],.0065,1000)); P.append(('bag',lambda p: smin(box(p,(.205,.90,-.02),(.034,.095,.115),.02),box(p,(.225,.935,-.02),(.022,.055,.112),.012),.004),((.12,.76,-.2),(.3,1.05,.16)),(.24,.155,.09),0,['hips'],.0075,420))
    if kind=='maria':
        bob=lambda p: smin(hh(p),np.maximum(np.maximum(skull(p,.022),1.545-Y(p)),np.maximum(Z(p)-.012,Y(p)-1.70)),.02)-strands(p,.0026)
        P.append(('hair',bob,hd,H,2,['head'],.006,1200)); shirt=lambda p: np.minimum(body(p),hem(p,.95,-.004,.004)-lump(p,.002))
        P.append(('top',shirt,up,c,0,BU,.0085,3300))
        vb=lambda p: np.maximum(1.045-Y(p),np.minimum(np.maximum(Y(p)-1.375,np.abs(X(p))-(.126+np.clip(1.27-Y(p),0,.13)*.42)),np.maximum(np.abs(np.abs(X(p))-.088)-.024,Y(p)-1.49)))
        vest=on(lambda p: torso(p,.012),.017,vb); P.append(('vest',lambda p: vest(p)-lump(p,.0015),up,(.022,.025,.030),0,['chest'],.0075,1700))
        P.append(('vp',lambda p: np.minimum.reduce([box(p,(x,1.115,.138),(.030,.042,.022),.008) for x in (-.105,-.035,.035,.105)]+[box(p,(x,1.148,.150),(.031,.014,.014),.005) for x in (-.105,-.035,.035,.105)]+[box(p,(-.078,1.30,.142),(.032,.034,.010),.006)]),up,(.032,.035,.040),0,['chest'],.0058,1500))
        P.append(('belt',on(shirt,.015,lambda p: np.maximum(np.abs(Y(p)-.985)-.021,np.abs(X(p))-.195)),up,(.05,.045,.04),1,['hips'],.0065,650)); P.append(('buck',on(shirt,.022,lambda p: np.maximum(np.maximum(np.abs(X(p))-.024,np.abs(Y(p)-.985)-.016),-Z(p))),up,(.5,.46,.36),1,['hips'],.005,150))
        P.append(('radio',lambda p: np.minimum(box(p,(-.092,1.40,.108),(.018,.032,.014),.006),np.minimum(box(p,(.185,.95,.0),(.022,.065,.032),.008),cone(p,(.185,1.0,-.015),(.187,1.115,-.018),.006,.004))),up,(.04,.04,.042),1,['chest','hips'],.0052,560))
        P.append(('coil',lambda p: chain(p,[A((-.112+.008*np.cos(i*1.6)-i*.0004,1.385-.0044*i,.128+.008*np.sin(i*1.6)+min(i,18)*.0014)) for i in range(48)],[.0036]*48,.002),((-.16,1.16,.08),(-.06,1.41,.18)),(.035,.035,.035),1,['chest'],.0036,1500))
        P.append(('collar',lambda p: np.maximum(np.abs(cone(p,(0,1.44,-.018),(0,1.535,-.006),.082,.068))-.006,np.maximum(np.maximum(1.45-Y(p)-Z(p)*.12,Y(p)-1.532+Z(p)*.22),np.maximum(Z(p),0)*3-np.abs(X(p))*4)),up,tuple(np.array(c)*.85),0,['chest'],.0055,900))
    P.sort(key=lambda q:q[4]); V=[];N=[];C=[];F=[];BI=[];BW=[]; off=0; last=-1; nv=[0,0,0]; fields=[(f,b) for _,f,b,*_ in P]
    def near(pts):       # κοντινότερη επιφάνεια από όλα τα κομμάτια, για τη σκιά στις εσοχές
        d=np.full(len(pts),1.)
        for f,b in fields:
            ok=((pts>A(b[0])-.03)&(pts<A(b[1])+.03)).all(1)
            if ok.any(): d[ok]=np.minimum(d[ok],f(pts[ok]))
        return d
    for name,f,(b0,b1),col,m,bones,h,tri in P:
        if m!=last: off=0; last=m
        g=[np.arange(b0[i]-h*2,b1[i]+h*3,h) for i in range(3)]; G=np.stack(np.meshgrid(*g,indexing='ij'),-1); D=np.empty(G.shape[:3])
        for i in range(G.shape[0]): D[i]=f(G[i])
        v,t,_,_=marching_cubes(D,0,spacing=(h,)*3); v=v+A([q[0] for q in g]); t=t[:,::-1]
        if len(t)>tri: v,t=fast_simplification.simplify(v.astype('f4'),t.astype('i4'),target_count=tri,agg=5); v=v.astype(float)
        for _ in range(2): e=1e-3; n=np.stack([f(v+A([e if i==k else 0 for i in range(3)]))-f(v-A([e if i==k else 0 for i in range(3)])) for k in range(3)],-1); n/=np.maximum(ln(n),1e-9)[:,None]; dv=f(v); v=v-n*np.clip(dv,-h*.6,h*.6)[:,None]*.7
        fn=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); 
        if (fn*n[t].mean(1)).sum()<0: t=t[:,::-1]
        t=t[:,::-1]      # το Godot θέλει δεξιόστροφα
        ao=np.ones(len(v))
        for r_,k_ in ((.012,.45),(.035,.40),(.08,.22)): ao-=k_*np.clip(1-near(v+n*r_)/r_,0,1)
        grime=1-.10*(np.sin(v[:,0]*21+v[:,1]*9)*np.sin(v[:,1]*17+v[:,2]*23)*.5+.5); cc=A(col)[None]*(np.clip(ao,.18,1)*grime)[:,None]
        dd=np.stack([cone(v,*J[b],0,0) for b in bones],1)
        for i,b in enumerate(bones):      # χέρια και κορμός ανακατεύονται μόνο στον ώμο
            s=-1 if b.endswith('L') else 1
            if b.startswith(('arm','fore','leg','shin')): dd[:,i]+=np.clip(-(v[:,0]*s),0,1)*3
            if b.startswith('arm') or b.startswith('fore'): dd[:,i]+=np.clip(sh-.055-v[:,0]*s,0,1)*3
            if b in('chest','hips') and 'armL' in bones: dd[:,i]=np.maximum(dd[:,i]-.075,0)+np.clip(np.abs(v[:,0])-(sh-.01),0,1)*(2.2 if b=='chest' else 3)
            if name=='coat' and b.startswith('leg'): dd[:,i]+=.05
        W=np.exp(-(dd-dd.min(1,keepdims=True))/.018)
        if name=='coat':
            low=np.clip((.98-v[:,1])/.3,0,1); hi=bones.index('hips'); W/=W.sum(1,keepdims=True); W=W*(1-low[:,None]*.45); W[:,hi]+=low*.45
        k=min(4,len(bones)); o=np.argsort(-W,1)[:,:k]; ww=np.take_along_axis(W,o,1); ww/=ww.sum(1,keepdims=True); bi=np.zeros((len(v),4),int); bw=np.zeros((len(v),4)); bi[:,:k]=A([BONES.index(b) for b in bones])[o]; bw[:,:k]=ww
        V.append(v);N.append(n);C.append(cc);F.append((m,t+off));BI.append(bi);BW.append(bw); off+=len(v); nv[m]+=len(v)
    V,N,C,BI,BW=map(np.concatenate,(V,N,C,BI,BW)); idx=[np.concatenate([t for m,t in F if m==q]) for q in range(3)]
    q=np.round(BW*255).astype(int); q[:,0]+=255-q.sum(1)
    jt=np.concatenate([J[b][0] for b in BONES]+[J[b][1] for b in BONES]).astype('<f4').tobytes()
    f4=lambda x: x.astype('<f4').tobytes(); i4=lambda x: x.astype('<i4').tobytes(); C4=np.concatenate([np.round(np.sqrt(np.clip(C,0,1))*255)/255,np.ones((len(C),1))],1); raw=struct.pack('<6i',*nv,*[len(i)*3 for i in idx])+jt; o=0
    for m in range(3): z=slice(o,o+nv[m]); o+=nv[m]; raw+=f4(np.round(V[z]*8192)/8192)+f4(np.round(N[z]*64)/64)+f4(C4[z])+i4(BI[z])+f4(q[z]/256.)+i4(idx[m])
    z=zlib.compress(raw,9); open(f"{out}/{kind}.bin",'wb').write(struct.pack('<I',len(raw))+z); print(kind,len(V),'κορυφές',sum(map(len,idx)),'τρίγωνα',len(z)//1024,'KB')

ALL=[dict(k='manos',w=1.13,f=0,belly=.035,c=(.17,.098,.045),p=(.055,.062,.080),b=(.06,.042,.03),s=(.34,.21,.145),h=(.20,.115,.05),hair=(.07,.06,.055)),
 dict(k='sarri',w=.96,f=1,c=(.36,.345,.30),p=(.04,.04,.046),b=(.05,.045,.045),s=(.38,.25,.185),h=(.38,.25,.185),hair=(.10,.06,.04)),
 dict(k='vergou',w=.90,f=1,c=(.062,.125,.10),p=(.045,.055,.085),b=(.30,.28,.24),s=(.41,.27,.205),h=(.41,.27,.205),hair=(.20,.09,.04)),
 dict(k='maria',w=.98,f=1,c=(.055,.075,.115),p=(.026,.029,.038),b=(.03,.028,.028),s=(.33,.205,.145),h=(.33,.205,.145),hair=(.035,.026,.024))]
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as ex: list(ex.map(person,[S for S in ALL if len(sys.argv)<3 or S['k'] in sys.argv[2:]]))
