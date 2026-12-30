"""Κινήσεις του Συνδρομητή."""
from anim import *
def make(path):
    d=open(path,'rb').read(); raw=zlib.decompress(d[4:]) if d[4]==0x78 else __import__('brotli').decompress(d[4:]); n=struct.unpack('<I',raw[:4])[0]; H=json.loads(raw[4:4+n]); body=raw[4+n:]
    if H.get('anim_at'): body=body[:H['anim_at']]
    N=H['bones']; J={b:A(p) for b,p in zip(N,H['rest'])}; TP={b:A(p) for b,p in zip(N,H['tip'])}; bl.clear(); rig=Rig(N,H['up'],H['rest'],H['tip'],{'shinL':(0,0),'shinR':(0,0),'foreL':(0,0),'foreR':(0,0)}); FI=('ix','md','rg','pk')
    def foot(s,z,lift,pitch,x,y=0):
        a=J['foot'+s]; ball=A((0,0,.17)); heel=A((0,0,-.05)); p=ball if pitch>0 else heel; r=ex(pitch); o=A(r@Vector(A((0,a[1],0))-p))+p; return A((x,o[1]+lift,z+o[2])),ex(pitch,.12 if s=='L' else -.12,0),max(0,pitch)
    def hand(R,s,c,spread=0,th=.2,wr=0,side=0):
        """c: λύγισμα για κάθε δάχτυλο"""
        g=1 if s=='L' else -1; R['hand'+s]=ex(wr,0,-g*side)
        for i,f in enumerate(FI): R[f+'1'+s]=ex((1.5-i)*spread,0,-g*c[i]); R[f+'2'+s]=ex(0,0,-g*c[i]*1.35)
        R['tb1'+s]=ex(-.2-spread,0,-g*th); R['tb2'+s]=ex(0,0,-g*th)
    tw=lambda t,p,w:max(0,1-abs(((t-p+.5)%1)-.5)/w)       # σύντομο τίναγμα γύρω από τη στιγμή p
    def stand(t):
        R={};T={};G={}; b=math.sin(TAU*2*t); s1=math.sin(TAU*t); k=tw(t,.31,.02)-tw(t,.34,.02)*.7+tw(t,.78,.015)
        R['hips']=ex(.04,.05,.05+.015*s1); R['spine']=ex(.10+.02*b,0,-.06); R['chest']=ex(.16-.02*b,-.05+.04*s1,-.05+.05*k); R['neck']=ex(.05,.40+.05*s1,.10+.20*k); R['head']=ex(-.05,.80+.07*math.sin(TAU*t+1)+.35*k,.18+.08*s1+.30*k)
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.09*g,0,0,g*(.12+(.03 if g>0 else 0))); T['shin'+s]=(a,A((g*.35,.7,6)),1); G['foot'+s]=q; R['arm'+s]=ex(-.05+.03*math.sin(TAU*t+g),0,g*.05); R['fore'+s]=ex(-.16-.05*b,0,0); hand(R,s,[.18+.30*max(0,math.sin(TAU*(2*t-.09*i)+g))**3 for i in range(4)],.05)
        return rig.pose(R,T,(.03*s1,-.035,0),G)
    def gait(ph,D,st,L): return rig.pose(*gait_p(ph,D,st,L))
    def gait_p(ph,D,st,L):
        R={};T={};G={}; run=L; c=math.cos(TAU*ph); lag=TAU*(ph-.07)
        for s,o in(('L',0.),('R',.52)):
            q=(ph+o)%1; g=1 if s=='L' else -1; h=D*st/2; x=g*(.10-.02*run); lame=0 if s=='L' else 1
            if q<st: u=q/st; z=h-2*h*u; pit=-.25*max(0,1-u/.15) if u<.15 else .75*ease(max(0,(u-.6)/.4)); a,w,b=foot(s,z,0,pit,x)
            else:
                u=(q-st)/(1-st); v=ease(min(1,u*1.18)); z=-h+2*h*v; pit=.75*(1-ease(min(1,u*1.6)))-.25*ease(max(0,(u-.5)/.5)); a,w,b=foot(s,z,(.16-.10*lame*(1-run)+.10*run)*math.sin(math.pi*u),pit,x+g*.05*lame*math.sin(math.pi*u))
            T['shin'+s]=(a,A((x+g*.25,.7,6)),1); G['foot'+s]=w; R['toe'+s]=ex(-b*.7)
        lean=.10+.62*run; roll=.075*math.sin(lag); drop=max(0,math.sin(TAU*(ph+.55)))**2
        R['hips']=ex(lean*.40,-.13*c,roll); R['spine']=ex(lean*.30+.05*drop,.10*c,-roll*.6); R['chest']=ex(lean*.35+.08+.06*drop,.17*c,-roll*.9); R['neck']=ex(.05-lean*.35,.40-.25*run,.08+roll); R['head']=ex(-lean*.75+.10*drop,.78-.55*run+.10*c,.20-.05*run+.16*drop)
        for s in 'LR':
            g=1 if s=='L' else -1; sw=-g*math.cos(TAU*(ph-.08))
            if run: T['fore'+s]=(A((g*(.30+.05*sw),1.50+.22*sw,.92+.30*sw)),A((g*2.2,.6,-1.5)),1); hand(R,s,[.30-.15*sw+.10*math.sin(TAU*(2*ph)+i) for i in range(4)],.16,.15,-.6)
            else: R['arm'+s]=ex(-.10-.24*sw,0,g*.07); R['fore'+s]=ex(-.20-.14*max(0,sw),0,0); hand(R,s,[.25+.22*math.sin(TAU*(ph*2)-i*.8+g) for i in range(4)],.05)
            R['clav'+s]=ex(0,-g*.10*sw,0)
        return R,T,(.045*math.sin(lag),-.075-.035*math.cos(2*TAU*(ph-.05))-.05*drop-.10*run,-.10*run),G
    def listen(t):
        R={};T={};G={}; a1=math.sin(TAU*t); a2=math.sin(TAU*2*t+.7); k=tw(t,.45,.03)+tw(t,.52,.02)*.6-tw(t,.88,.03)
        R['hips']=ex(.42,0,.02*a1); R['spine']=ex(.34,.04*a1,0); R['chest']=ex(.40+.02*a2,.05*a1,.03); R['neck']=ex(.05+.05*a2,.22+.10*a1,.10); R['head']=ex(-1.00+.06*a2,.25+.42*a1+.18*k,.28+.30*a2+.22*k)
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.22 if g>0 else -.20,0,0,g*.17); T['shin'+s]=(a,A((g*.9,.7,6)),1); G['foot'+s]=q; j=math.sin(TAU*3*t+g*1.3)*.012; T['fore'+s]=(A((g*(.52+.04*a1*g),1.46+.06*a2*g+j,1.02+j)),A((g*3.,1.2,-.6)),1); hand(R,s,[.12+.30*max(0,math.sin(TAU*(3*t-.12*i)+g))**2 for i in range(4)],.22,.10,-.75,.10)
        return rig.pose(R,T,(.02*a1,-.13,-.20),G)
    def crawl(ph): return rig.pose(*crawl_p(ph))
    def crawl_p(ph):
        """Κυνηγάει στα τέσσερα: χέρια και πόδια χτυπούν διαγώνια το πάτωμα, το κεφάλι μένει σηκωμένο προς εσένα."""
        R={};T={};G={}; D=3.5; st=.5; c=math.cos(TAU*ph); lag=TAU*(ph-.07); bounce=math.cos(2*TAU*ph)
        for s,o in(('L',0.),('R',.5)):
            g=1 if s=='L' else -1
            q=(ph+o)%1; h=D*st*.16
            if q<st: z=h-2*h*q/st; y=0
            else: u=(q-st)/(1-st); z=-h+2*h*ease(u); y=.34*math.sin(math.pi*u)
            a,w,b=foot(s,z-.42,y,.5,g*.30); T['shin'+s]=(a,A((g*1.6,1.6,4)),1); G['foot'+s]=w; R['toe'+s]=ex(-b*.7)
            q=(ph+o+.5)%1; h=.62
            if q<st: z=h-2*h*q/st; y=0
            else: u=(q-st)/(1-st); z=-h+2*h*ease(u); y=.55*math.sin(math.pi*u)
            T['fore'+s]=(A((g*.55,.14+y,1.02+z*.8)),A((g*2.6,1.9,-.4)),1); hand(R,s,[.10+.5*(y>0) for i in range(4)],.30,.2,-1.0)
            R['clav'+s]=ex(0,-g*.16*math.cos(TAU*(ph+o)),-g*.10)
        R['hips']=ex(1.05+.06*bounce,-.10*c,.07*math.sin(lag)); R['spine']=ex(.30-.08*bounce,.08*c,0); R['chest']=ex(.22-.05*bounce,.14*c,-.08*math.sin(lag)); R['neck']=ex(-.55,.20,.05); R['head']=ex(-1.05+.08*bounce,.10*c,.28*math.sin(TAU*ph))
        return R,T,(.04*math.sin(lag),-.92+.07*bounce,-.30),G
    def rise(t):
        """Η εναλλαγή, ένας συνεχής διασκελισμός 3,5 μ: ξεκινά ακριβώς από το τρέξιμο στα τέσσερα και τελειώνει ακριβώς στο όρθιο.
        Καρφώνει τα χέρια, σπρώχνει, σηκώνει στήθος και κεφάλι ανοίγοντας τα χέρια, και περνά στο τρέξιμο. Τα πόδια δεν σταματούν."""
        R0,T0,o0,G0=crawl_p(t%1); R1,T1,o1,G1=gait_p(t%1,3.5,.46,1)
        cl=lambda x:min(1,max(0,x)); mix=lambda a,b,k:a+(b-a)*k; w=lambda a,b:ease(cl((t-a)/(b-a))); bell=lambda a,b:math.sin(math.pi*cl((t-a)/(b-a)))**2
        push=bell(.04,.42); roar=bell(.36,.90); kl=w(.15,.70); kt=w(.24,.72); ka=w(.30,.62); kh=w(.34,.80); ke=w(.62,.97)
        def part(n):
            if n.startswith(('shin','foot','toe')): return kl
            if n in('hips','spine','chest'): return kt
            if n in('neck','head'): return kh
            return ka
        one=ex()
        R={n:R0.get(n,one).slerp(R1.get(n,one),part(n)) for n in set(R0)|set(R1)}; G={n:G0[n].slerp(G1[n],kl) for n in G0}
        V=lambda x:Vector((float(x[0]),float(x[1]),float(x[2])))
        T={}
        for n in T0:
            a,b=V(T0[n][0]),V(T1[n][0]); pa,pb=V(T0[n][1]),V(T1[n][1]); g=1 if n.endswith('L') else -1
            if n.startswith('fore'):
                h=a.lerp(Vector((g*.52,.12,1.05)),push)                 # και τα δύο χέρια καρφωμένα μπροστά
                h=h.lerp(b,ka); h=h.lerp(Vector((g*1.20,2.20,.55)),roar*(1-ke)); pole=pa.lerp(pb,ka)
            else: h=a.lerp(b,kl); pole=pa.lerp(pb,kl)
            T[n]=(A((h.x,h.y,h.z)),A((pole.x,pole.y,pole.z)),1)
        R['chest']=R['chest']@ex(.22*push-.42*roar,0,0); R['spine']=R['spine']@ex(.10*push-.25*roar,0,0); R['head']=R['head']@ex(-.20*roar,0,.55*roar)
        o=[mix(float(o0[i]),float(o1[i]),kt) for i in range(3)]; o[1]+=-.10*push+.06*roar
        return rig.pose(R,T,tuple(o),G)
    def rear(t):
        """Σε άκουσε: τινάζεται ψηλά, ανοίγει χέρια και δάχτυλα, το κεφάλι στραβώνει."""
        R={};T={};G={}; e=ease(min(1,t/.3))*ease(min(1,max(0,(1-t)/.3))); j=math.sin(TAU*9*t)*e
        R['hips']=ex(-.18*e,0,0); R['spine']=ex(.10-.45*e,0,.04*j); R['chest']=ex(.16-.55*e,0,0); R['neck']=ex(.05-.30*e,.4-.4*e,.1+.2*j); R['head']=ex(-.05-.50*e,.8-.8*e+.1*j,.18+.75*e+.12*j)
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.09*g,0,0,g*(.12+.10*e)); T['shin'+s]=(a,A((g*.35,.7,6)),1); G['foot'+s]=q; R['arm'+s]=ex(-.05-.35*e,0,g*(.05+1.45*e)); R['fore'+s]=ex(-.16-.55*e,0,g*.3*e); hand(R,s,[.15+.1*j for i in range(4)],.05+.35*e,.2-.3*e,-.4*e)
        return rig.pose(R,T,(0,-.035+.05*e,0),G)
    def search(t):
        """Ψάχνει: σκύβει ως το πάτωμα και σαρώνει με το κεφάλι δεξιά αριστερά."""
        R={};T={};G={}; a1=math.sin(TAU*t); a2=math.sin(TAU*3*t+.4)
        R['hips']=ex(.62,.30*a1,0); R['spine']=ex(.45,.30*a1,0); R['chest']=ex(.40,.28*a1,.04*a2); R['neck']=ex(-.15,.35*a1,.1); R['head']=ex(-.55+.12*a2,.55*a1,.45*math.sin(TAU*t+1.6))
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.20*g,0,0,g*.26); T['shin'+s]=(a,A((g*1.1,.9,6)),1); G['foot'+s]=q
            reach=max(0,math.sin(TAU*t*1+ (0 if g>0 else math.pi))); T['fore'+s]=(A((g*(.55+.1*reach)+.35*a1,.35+.55*(1-reach),.85+.35*reach)),A((g*3.,1.6,-1.)),1); hand(R,s,[.1+.25*max(0,math.sin(TAU*(4*t-.1*i)))**2 for i in range(4)],.28,.2,-.8)
        return rig.pose(R,T,(.20*a1,-.45,-.22),G)
    def grab(t):
        R={};T={};G={}; j=math.sin(TAU*3*t); R['hips']=ex(.10); R['spine']=ex(.06,.03*j,0); R['chest']=ex(.14,0,.05*j); R['neck']=ex(.18,.04*j,-.05); R['head']=ex(-.30+.05*j,.03,.16+.10*math.sin(TAU*2*t))
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.15*g,0,0,g*.15); T['shin'+s]=(a,A((g*.4,.7,6)),1); G['foot'+s]=q; T['fore'+s]=(A((g*(.43+.02*j),2.16+.03*j*g,.70)),A((g*3.,1.2,.2)),1); hand(R,s,[.25+.18*math.sin(TAU*3*t+i) for i in range(4)],.24,.30,-.45,.25)
        return rig.pose(R,T,(0,-.04,0),G)
    C={'stand':(8.,[stand(i/64) for i in range(65)]),'walk':(2.25,[gait(i/28,2.25,.60,0) for i in range(29)]),'hunt':(3.5,[gait(i/28,3.5,.46,1) for i in range(29)]),'crawl':(3.5,[crawl(i/28) for i in range(29)]),'rise':(3.5,[rise(i/40) for i in range(41)]),'rear':(1.1,[rear(i/28) for i in range(29)]),'search':(5.,[search(i/50) for i in range(51)]),'listen':(6.,[listen(i/60) for i in range(61)]),'grab':(.9,[grab(i/14) for i in range(15)])}
    L,an=pack(C); H['clips']=L; H['anim_at']=len(body); h=json.dumps(H,separators=(',',':')).encode(); h+=b' '*(-len(h)%4); r=struct.pack('<I',len(h))+h+body+an; z=zlib.compress(r,9); open(path,'wb').write(struct.pack('<I',len(r))+z); print('sub',[c[0] for c in L],len(z)//1024,'KB',[round(math.degrees(x[2].pole_angle)) for x in rig.T.values()])
if __name__=='__main__': make(sys.argv[1]+'/sub.bin')
