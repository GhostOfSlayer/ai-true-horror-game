"""Ζωγραφισμένες επιφάνειες σε μία υφή: βιτρίνα αναψυκτικών, πινακίδες, εικόνα, παλιές φωτογραφίες. python3 make_panel.py <φάκελος level>"""
import sys,math,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
A=np.array; K=2; S=1024*K; rs=np.random.RandomState(8); im=Image.new('RGB',(S,S),(0,0,0))
def new(w,h,c=(0,0,0)): q=Image.new('RGB',(w*K,h*K),c); return q,ImageDraw.Draw(q)
sc=lambda P:[(x*K,y*K) for x,y in P]
def nz(w,h,f,seed,o=4):
    r=np.random.RandomState(seed); z=0
    for i in range(o): z=z+nd.zoom(r.rand(max(2,int(f*2**i*h/w))+3,int(f*2**i)+3),(h/(max(2,int(f*2**i*h/w))+0.),w/(int(f*2**i)+0.)),order=3)[:h,:w]*.5**i
    return (z-z.min())/(z.max()-z.min())
def grime(q,seed,k=.5,col=(.18,.12,.07)):
    a=A(q,float)/255; h,w=a.shape[:2]; n=nz(w//4,h//4,4,seed); n=nd.zoom(n,(h/(h//4),w/(w//4)),order=1)[:h,:w]; y,x=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(x,w-x)/w,np.minimum(y,h-y)/h); m=np.clip((n-.45)*2.2,0,1)*k+np.clip(1-e/.10,0,1)**2*k; m=np.clip(m,0,1)[...,None]; st=nd.gaussian_filter1d(np.random.RandomState(seed).rand(h,w),h/6,axis=0); st=np.clip((st-st.mean())/st.std()*.12,-.2,.2)[...,None]; a=a*(1-m)+a*A(col)*2.0*m; return Image.fromarray((np.clip(a*(1+st),0,1)*255).astype('u1'))
def bottle(d,x,y,h,c,kind):
    w=h*(.17 if kind else .22)
    if kind: P=[(x-w,y),(x-w,y-h*.55),(x-w*.38,y-h*.78),(x-w*.38,y-h*.97),(x+w*.38,y-h*.97),(x+w*.38,y-h*.78),(x+w,y-h*.55),(x+w,y)]
    else: P=[(x-w,y-h*.03),(x-w,y-h*.62),(x-w*.8,y-h*.68),(x+w*.8,y-h*.68),(x+w,y-h*.62),(x+w,y-h*.03),(x+w*.8,y),(x-w*.8,y)]
    d.polygon(sc(P),fill=c); hi=tuple(min(255,int(v*1.6+30)) for v in c); d.rectangle([(x-w*.65)*K,(y-h*(.55 if kind else .6))*K,(x-w*.42)*K,(y-h*.06)*K],fill=hi); d.rectangle([(x-w)*K,(y-h*.42)*K,(x+w)*K,(y-h*.20)*K],fill=tuple(int(v*.45+120) for v in c))
    if kind: d.rectangle([(x-w*.42)*K,(y-h)*K,(x+w*.42)*K,(y-h*.94)*K],fill=(200,190,160))
def vend():
    q,d=new(512,704,(150,176,186)); y,x=np.mgrid[0:704*K,0:512*K]; g=.55+.45*np.exp(-((x/K-256)/230)**2); q=Image.fromarray((A(q,float)*g[...,None]).astype('u1')); d=ImageDraw.Draw(q); C=[(92,20,16),(24,46,74),(112,78,28),(32,66,38),(70,34,46),(88,86,78)]
    for r in range(4):
        yb=166+r*170; d.rectangle([0,(yb)*K,512*K,(yb+22)*K],fill=(46,50,52)); d.rectangle([0,(yb)*K,512*K,(yb+3)*K],fill=(150,155,150)); d.rectangle([0,(yb+22)*K,512*K,(yb+44)*K],fill=(60,74,80))
        for i in range(8):
            X=34+i*63
            if rs.rand()<(.22,.35,.5,.75)[r]: continue
            if (r,i)==(2,3): continue
            c=C[(r*2+i//2)%6]; tuple(c); bottle(d,X+rs.uniform(-3,3),yb,(128 if r<2 else 104),c,r<2)
        for i in range(8): d.rectangle([(18+i*63)*K,(yb+5)*K,(50+i*63)*K,(yb+18)*K],fill=(170,160,120) if rs.rand()<.8 else (46,50,52))
    # ένα μπουκάλι πεσμένο, και αποτύπωμα παλάμης στο τζάμι
    d.ellipse([180*K,(166+340-24)*K,262*K,(166+340)*K],fill=(96,20,16)); o=Image.new('L',q.size,0); e=ImageDraw.Draw(o); hx,hy=352,430; e.ellipse([(hx-30)*K,(hy-26)*K,(hx+30)*K,(hy+36)*K],fill=150)
    for a,l in((-.55,56),(-.22,70),(.05,74),(.32,66),(1.15,50)): ex,ey=hx+math.sin(a)*(30+l),hy-math.cos(a)*(30+l)*.95+6; e.line([((hx+math.sin(a)*20)*K,(hy-math.cos(a)*18)*K),(ex*K,ey*K)],fill=150,width=15*K); e.ellipse([(ex-8)*K,(ey-9)*K,(ex+8)*K,(ey+9)*K],fill=170)
    e.rectangle([(hx-22)*K,(hy+20)*K,(hx-12)*K,(hy+120)*K],fill=90); e.rectangle([(hx+6)*K,(hy+20)*K,(hx+12)*K,(hy+170)*K],fill=80); o=o.filter(ImageFilter.GaussianBlur(3*K)); m=A(o,float)/255*(.45+.75*nz(512*K,704*K,40,5,2)); a=A(q,float)*(1-np.clip(m,0,1)[...,None]*A([.45,.92,.94])); return grime(Image.fromarray(a.astype('u1')).filter(ImageFilter.GaussianBlur(1.2*K)),3,.85)
def marq():
    q,d=new(512,256,(120,16,14)); d.polygon(sc([(0,190)]+[(x,170-46*math.sin(x/512*3.1+.4)) for x in range(0,513,8)]+[(512,256),(0,256)]),fill=(190,176,140)); d.polygon(sc([(0,205)]+[(x,186-46*math.sin(x/512*3.1+.4)) for x in range(0,513,8)]+[(512,256),(0,256)]),fill=(20,46,84)); bottle(d,396,232,206,(60,16,12),1); d.ellipse([60*K,38*K,190*K,168*K],outline=(214,200,164),width=9*K); bottle(d,125,146,88,(214,200,164),1); 
    for i in range(3): d.rounded_rectangle([(214)*K,(54+i*34)*K,(330-i*26)*K,(70+i*34)*K],7*K,fill=(214,200,164))
    return grime(q,5,.8)
def man(d,x,y,s,c):       # ανθρωπάκι που τρέχει
    L=lambda P,w:(d.line(sc([(x+a*s,y+b*s) for a,b in P]),fill=c,width=int(w*s*K),joint='curve'),[d.ellipse([(x+a*s-w*s/2)*K,(y+b*s-w*s/2)*K,(x+a*s+w*s/2)*K,(y+b*s+w*s/2)*K],fill=c) for a,b in P]); d.ellipse([(x+.10*s)*K,(y-.50*s)*K,(x+.28*s)*K,(y-.32*s)*K],fill=c); L([(.08,-.24),(-.02,.08)],.16); L([(.08,-.22),(.26,-.10),(.36,-.18)],.07); L([(.04,-.22),(-.16,-.16),(-.24,.0)],.07); L([(.0,.08),(.16,.22),(.12,.46)],.09); L([(-.03,.08),(-.10,.28),(-.32,.32)],.09)
def exit_():
    q,d=new(512,128,(24,120,60)); W=(226,240,226); d.rectangle([6*K,6*K,506*K,122*K],outline=W,width=4*K); d.rectangle([150*K,20*K,226*K,112*K],fill=W); d.rectangle([160*K,28*K,216*K,112*K],fill=(24,120,60)); man(d,120,64,92,W)
    d.polygon(sc([(300,54),(400,54),(400,30),(462,64),(400,98),(400,74),(300,74)]),fill=W); return grime(q,7,.7,(.10,.10,.06))
def lift_():
    q,d=new(512,118,(108,12,8)); W=(236,208,190); d.rectangle([6*K,6*K,506*K,112*K],outline=W,width=4*K); d.rectangle([196*K,16*K,316*K,102*K],outline=W,width=5*K); [ (d.ellipse([(x-8)*K,30*K,(x+8)*K,46*K],fill=W),d.rounded_rectangle([(x-12)*K,49*K,(x+12)*K,92*K],8*K,fill=W)) for x in(224,256,288)]
    d.polygon(sc([(110,24),(150,72),(70,72)]),fill=W); d.polygon(sc([(402,94),(442,46),(362,46)]),fill=W); return grime(q,9,.7,(.10,.06,.04))
def icon():
    w,h=448,512; n=nz(w*K,h*K,6,31); y,x=np.mgrid[0:h*K,0:w*K]/K; gold=A([.47,.34,.12])*(.55+.6*n)[...,None]; q=Image.fromarray((gold*255).clip(0,255).astype('u1')); d=ImageDraw.Draw(q); cx=224
    d.ellipse([(cx-132)*K,44*K,(cx+132)*K,308*K],fill=(142,104,38),outline=(66,38,14),width=5*K); [d.ellipse([(cx+118*math.cos(a)-4)*K,(176+118*math.sin(a)-4)*K,(cx+118*math.cos(a)+4)*K,(176+118*math.sin(a)+4)*K],fill=(72,44,16)) for a in np.linspace(0,2*math.pi,29)]
    d.polygon(sc([(cx-150,512),(cx-140,392),(cx-92,330),(cx-88,190),(cx-60,104),(cx,74),(cx+60,104),(cx+88,190),(cx+92,330),(cx+140,392),(cx+150,512)]),fill=(44,17,18)); d.ellipse([(cx-88)*K,72*K,(cx+88)*K,300*K],fill=(44,17,18))
    for i in range(9): s=(-1)**i; d.line(sc([(cx+s*(30+i*9),300+i*6),(cx+s*(46+i*11),400),(cx+s*(40+i*13),512)]),fill=(74,32,28) if i%3 else (120,84,34),width=3*K)
    d.line(sc([(cx-62,300),(cx-74,190),(cx-50,120),(cx,92),(cx+50,120),(cx+74,190),(cx+62,300)]),fill=(126,90,36),width=4*K); d.polygon(sc([(cx-34,280),(cx+34,280),(cx+44,330),(cx,352),(cx-44,330)]),fill=(86,52,30)); d.ellipse([(cx-55)*K,112*K,(cx+55)*K,290*K],fill=(124,80,46))
    f=Image.new('RGB',q.size,(0,0,0)); m=Image.new('L',q.size,0); e=ImageDraw.Draw(m); e.ellipse([(cx-55)*K,112*K,(cx+55)*K,290*K],fill=255); sh=np.exp(-(((x-cx-14)/30)**2+((y-196)/70)**2)); a=A(q,float); mk=A(m,float)[...,None]/255; a=a*(1-mk)+a*(.45+.75*sh)[...,None]*mk; q=Image.fromarray(a.clip(0,255).astype('u1')); d=ImageDraw.Draw(q); D=(34,18,12)
    d.line(sc([(cx+3,186),(cx+5,232),(cx-4,240)]),fill=D,width=3*K); d.line(sc([(cx-13,260),(cx,257),(cx+13,260)]),fill=(70,22,18),width=5*K)
    for s in(-1,1): d.arc([(cx+s*25-21)*K,172*K,(cx+s*25+21)*K,204*K],190,350,fill=D,width=4*K); d.ellipse([(cx+s*25-13)*K,184*K,(cx+s*25+13)*K,202*K],fill=(24,12,8))
    # τα μάτια ξυμένα ως το ξύλο
    r=np.random.RandomState(3)
    for s in(-1,1):
        for _ in range(34): a0=r.uniform(-.5,.5)+s*.5; l=r.uniform(14,40); x0,y0=cx+s*25+r.uniform(-15,15),193+r.uniform(-13,13); d.line(sc([(x0-math.cos(a0)*l/2,y0-math.sin(a0)*l/2),(x0+math.cos(a0)*l/2,y0+math.sin(a0)*l/2)]),fill=[(168,128,80),(112,78,44),(196,160,108)][r.randint(3)],width=r.randint(1,4))
    a=A(q,float); cr=np.abs(nz(w*K,h*K,14,33,3)-.5); cr2=np.abs(nz(w*K,h*K,22,34,3)-.5); a*=(1-.55*np.exp(-(np.minimum(cr,cr2)/.006)**2))[...,None]; low=np.clip((y-300)/260,0,1)*.6; a*=(1-low)[...,None]; return grime(Image.fromarray(a.clip(0,255).astype('u1')),35,.6)
def photo(i):
    w,h=128,144; q,d=new(w,h,(92,84,68)); r=np.random.RandomState(60+i); cx=64+r.uniform(-4,4); hw=r.uniform(21,25); H=(26,21,16) if i%3 else(96,90,80); d.rounded_rectangle([(cx-46)*K,108*K,(cx+46)*K,(h+20)*K],22*K,fill=[(30,28,26),(50,44,36),(38,42,46)][i%3]); d.polygon(sc([(cx-13,104),(cx+13,104),(cx,126)]),fill=(128,112,88)); lon=i%2
    d.ellipse([(cx-hw-5)*K,28*K,(cx+hw+5)*K,(112 if lon else 84)*K],fill=H); d.rectangle([(cx-9)*K,86*K,(cx+9)*K,110*K],fill=(112,94,72)); d.ellipse([(cx-hw)*K,36*K,(cx+hw)*K,100*K],fill=(152,132,104)); d.pieslice([(cx-hw-2)*K,30*K,(cx+hw+2)*K,82*K],180,360,fill=H)
    for s in(-1,1): d.ellipse([(cx+s*9-6)*K,62*K,(cx+s*9+6)*K,72*K],fill=(58,46,36)); d.line(sc([(cx+s*4,57),(cx+s*15,56)]),fill=H,width=2*K)
    d.line(sc([(cx+1,68),(cx+3,80)]),fill=(110,90,68),width=3*K); d.line(sc([(cx-7,88),(cx+7,88)]),fill=(84,56,46),width=3*K); q=q.filter(ImageFilter.GaussianBlur(1.6*K)); d=ImageDraw.Draw(q)
    if i%4==1: [d.line(sc([(cx-24+r.uniform(-6,6),44+r.uniform(0,44)),(cx+24+r.uniform(-6,6),44+r.uniform(0,44))]),fill=(16,12,10),width=4*K) for _ in range(15)]
    if i%4==3: [d.line(sc([(cx-s*30,46),(cx+s*30,96)]),fill=(120,14,10),width=6*K) for s in(-1,1)]
    return grime(q,70+i,.6)
for q,(x,y) in((vend(),(0,0)),(marq(),(512,0)),(exit_(),(512,256)),(lift_(),(512,384)),(icon(),(544,512))): im.paste(q,(x*K,y*K))
for i in range(8): im.paste(photo(i),((i%4)*128*K,(706+(i//4)*146)*K))
im=im.resize((1024,1024),Image.LANCZOS); im.save(sys.argv[1]+'/panel_d.webp',quality=90,method=6); l=nd.gaussian_filter(A(im.convert('L'),float)/255,1); n=np.dstack([np.roll(l,1,1)-np.roll(l,-1,1),np.roll(l,-1,0)-np.roll(l,1,0)])*.7+.5; Image.fromarray((np.dstack([n,np.full(l.shape,.42)+.25*l]).clip(0,1)*255).astype('u1')).save(sys.argv[1]+'/panel_m.webp',quality=88,method=6)
