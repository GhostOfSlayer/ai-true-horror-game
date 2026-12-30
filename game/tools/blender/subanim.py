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
    def gait(ph,D,st,L):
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
        return rig.pose(R,T,(.045*math.sin(lag),-.075-.035*math.cos(2*TAU*(ph-.05))-.05*drop-.10*run,-.10*run),G)
    def listen(t):
        R={};T={};G={}; a1=math.sin(TAU*t); a2=math.sin(TAU*2*t+.7); k=tw(t,.45,.03)+tw(t,.52,.02)*.6-tw(t,.88,.03)
        R['hips']=ex(.42,0,.02*a1); R['spine']=ex(.34,.04*a1,0); R['chest']=ex(.40+.02*a2,.05*a1,.03); R['neck']=ex(.05+.05*a2,.22+.10*a1,.10); R['head']=ex(-1.00+.06*a2,.25+.42*a1+.18*k,.28+.30*a2+.22*k)
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.22 if g>0 else -.20,0,0,g*.17); T['shin'+s]=(a,A((g*.9,.7,6)),1); G['foot'+s]=q; j=math.sin(TAU*3*t+g*1.3)*.012; T['fore'+s]=(A((g*(.52+.04*a1*g),1.46+.06*a2*g+j,1.02+j)),A((g*3.,1.2,-.6)),1); hand(R,s,[.12+.30*max(0,math.sin(TAU*(3*t-.12*i)+g))**2 for i in range(4)],.22,.10,-.75,.10)
        return rig.pose(R,T,(.02*a1,-.13,-.20),G)
    def grab(t):
        R={};T={};G={}; j=math.sin(TAU*3*t); R['hips']=ex(.10); R['spine']=ex(.06,.03*j,0); R['chest']=ex(.14,0,.05*j); R['neck']=ex(.18,.04*j,-.05); R['head']=ex(-.30+.05*j,.03,.16+.10*math.sin(TAU*2*t))
        for s in 'LR':
            g=1 if s=='L' else -1; a,q,_=foot(s,.15*g,0,0,g*.15); T['shin'+s]=(a,A((g*.4,.7,6)),1); G['foot'+s]=q; T['fore'+s]=(A((g*(.43+.02*j),2.16+.03*j*g,.70)),A((g*3.,1.2,.2)),1); hand(R,s,[.25+.18*math.sin(TAU*3*t+i) for i in range(4)],.24,.30,-.45,.25)
        return rig.pose(R,T,(0,-.04,0),G)
    C={'stand':(8.,[stand(i/64) for i in range(65)]),'walk':(2.25,[gait(i/28,2.25,.60,0) for i in range(29)]),'hunt':(3.5,[gait(i/28,3.5,.46,1) for i in range(29)]),'listen':(6.,[listen(i/60) for i in range(61)]),'grab':(.9,[grab(i/14) for i in range(15)])}
    L,an=pack(C); H['clips']=L; H['anim_at']=len(body); h=json.dumps(H,separators=(',',':')).encode(); h+=b' '*(-len(h)%4); r=struct.pack('<I',len(h))+h+body+an; z=zlib.compress(r,9); open(path,'wb').write(struct.pack('<I',len(r))+z); print('sub',[c[0] for c in L],len(z)//1024,'KB',[round(math.degrees(x[2].pole_angle)) for x in rig.T.values()])
if __name__=='__main__': make(sys.argv[1]+'/sub.bin')
