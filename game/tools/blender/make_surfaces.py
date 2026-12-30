"""Υφές του ορόφου από σαρωμένα υλικά του Poly Haven (CC0). Κάθε υλικό: _d χρώμα (alpha: πού έχει μπογιά), _m ανάγλυφο x,y και τραχύτητα.
python3 fetch_ph.py tex /tmp/ph 2k worn_plaster_wall peeling_painted_wall damaged_concrete_floor worn_tile_floor
python3 fetch_ph.py tex /tmp/ph 1k rusty_metal_04 concrete_wall_008 decrepit_wallpaper worn_mossy_plasterwall
python3 make_surfaces.py /tmp/ph <φάκελος level>"""
import sys
import numpy as np
from PIL import Image,ImageFilter
from scipy import ndimage as nd
PH,OUT=sys.argv[1:3]; A=np.array
def load(n,k,s): return A(Image.open(f'{PH}/{n}/{k}.jpg').convert('RGB').resize((s,s),Image.LANCZOS),float)/255
def lum(a): return a@A([.3,.59,.11])
def save(name,d,n,r,q=88):
    if d.shape[2]==4: d=np.dstack([d[...,:3],.1+.9*np.clip(d[...,3],0,1)])      # ποτέ 0, αλλιώς το Godot χάνει το χρώμα εκεί
    pic=lambda a,m:Image.fromarray((np.clip(a,0,1)*255).round().astype('u1'),m)
    pic(d,'RGBA' if d.shape[2]==4 else 'RGB').save(f'{OUT}/{name}_d.webp',quality=q,method=6,exact=True); pic(np.dstack([n[...,0],n[...,1],r]),'RGB').save(f'{OUT}/{name}_m.webp',quality=92,method=6); print(name)
def tile(a,k): return np.tile(a,(k,k,1)) if a.ndim==3 else np.tile(a,(k,k))
def shrink(a,s): return A(Image.fromarray((np.clip(a,0,1)*255).astype('u1')).resize((s,s),Image.LANCZOS),float)/255
def noise(s,f,seed,o=4):
    """Θόρυβος που επαναλαμβάνεται χωρίς ραφή, 0 ως 1."""
    r=np.random.RandomState(seed); z=np.zeros((s,s))
    for i in range(o): g=r.rand(f*2**i,f*2**i); z+=nd.zoom(np.pad(g,3,mode='wrap'),s/(f*2**i),order=3,mode='grid-wrap',grid_mode=True)[int(3*s/(f*2**i)):][:s,int(3*s/(f*2**i)):][:,:s]*.5**i
    return (z-z.min())/(z.max()-z.min())
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def nrm(h,k): gx=np.roll(h,1,1)-np.roll(h,-1,1); gy=np.roll(h,-1,0)-np.roll(h,1,0); n=np.dstack([gx*k,gy*k,np.ones_like(h)]); return n/np.linalg.norm(n,axis=2,keepdims=True)*.5+.5
def plaster():
    s=2048; d=load('worn_plaster_wall','d',s); n=load('worn_plaster_wall','n',s); r=load('worn_plaster_wall','r',s)[...,0]; ao=load('worn_plaster_wall','ao',s)[...,0]
    l=lum(d)[...,None]; d=(l+(d-l)*.50)*A([.93,.91,.86])*(.55+.45*ao[...,None]); save('plaster',d,n,r)
def paint():
    s=1024; d=load('peeling_painted_wall','d',s); n=load('peeling_painted_wall','n',s); r=load('peeling_painted_wall','r',s)[...,0]; ao=load('peeling_painted_wall','ao',s)[...,0]; sat=(d.max(2)-d.min(2))/np.maximum(d.max(2),.01); m=nd.gaussian_filter(sst(.24,.34,sat),.7); l=lum(d); w=l/np.median(l[m>.8]); spots=noise(s,5,3); m2=m*(1-sst(.72,.80,spots)*.9)
    c=np.where(m2[...,None]>.5,(.5*w**1.4)[...,None],np.where(m[...,None]>.5,(l/np.median(l[m>.8]))[...,None]*A([.40,.36,.28]),d*A([.95,.88,.78])*.9)); c=c*(1-m2[...,None])+(.5*w**1.4)[...,None]*m2[...,None]; edge=nd.gaussian_gradient_magnitude(m2,1.2); c*=(1-np.clip(edge*2.2,0,.55))[...,None]*(.5+.5*ao[...,None])
    n2=nrm(nd.gaussian_filter(m2,1.0),2.2); n=np.clip(n+(n2-.5)*.8,0,1); r=np.where(m2>.5,.30+.35*(r-r.mean())+.18*noise(s,9,5),.85); save('paint',np.dstack([c,m2]),n,np.clip(r,.14,1))
def floor():
    """Σκακιέρα 8×8 πλακάκια: βυσσινί και κρεμ, με φθορά από σαρωμένο τσιμέντο και παλιό πάτωμα."""
    S=2048; t=S//8; y,x=np.mgrid[0:S,0:S]; q=(x//t+y//t)%2; rs=np.random.RandomState(4); w=lum(load('worn_tile_floor','d',S)); w/=w.mean(); a=lum(load('damaged_concrete_floor','d',S)); a=a/nd.gaussian_filter(a,160,mode='wrap'); n=load('damaged_concrete_floor','n',S)
    mar=np.empty((S,S))
    for i in range(8):
        for j in range(8): k=np.rot90(a,rs.randint(4)); u,v=rs.randint(S-t,size=2); mar[i*t:i*t+t,j*t:j*t+t]=k[u:u+t,v:v+t]*rs.uniform(.84,1.10)
    g=noise(S,4,8); wear=sst(.35,.72,g)*.8+.2; e=np.minimum(np.minimum(x%t,t-1-x%t),np.minimum(y%t,t-1-y%t)); grout=np.exp(-(e/3.0)**2); ch=sst(.79,.84,noise(S,12,12,3))*(e<t*.36)
    c=np.where(q[...,None]>0,A([.46,.425,.355]),A([.165,.078,.062]))*(mar**1.5)[...,None]; k=np.clip(.40+.62*w,.22,1.2); c=c*(1-wear[...,None])+c*k[...,None]*wear[...,None]; c=c*(1-.78*grout[...,None]); c=c*(1-ch[...,None])+A([.17,.145,.12])*(k*mar)[...,None]*ch[...,None]
    h=-grout*1.3-ch*1.7+w*wear*.35; n=np.clip((n-.5)*.7*A([1,1,0])+.5+(nrm(nd.gaussian_filter(h,.8,mode='wrap'),1.6)-.5),0,1); n[...,:2]+=rs.uniform(-.016,.016,(8,8,2))[y//t,x//t]; r=np.clip(.20+.22*(1-g)+.35*wear*np.abs(1-w)+.25*np.abs(1-mar)+.5*grout+.45*ch,.10,1); save('floor',c,n,r)
def ceil():
    s=1024; f=noise(s,64,1,3); fis=sst(.70,.78,noise(s,90,2,2)); pin=(np.random.RandomState(3).rand(s,s)>.985).astype(float); pin=nd.gaussian_filter(pin,.8,mode='wrap')*3; h=-fis*.9-np.clip(pin,0,1)+f*.25; b=.66+.06*f-.22*fis-.25*np.clip(pin,0,1)
    st=noise(s,3,14); ring=np.exp(-((st-.70)/.018)**2)+.55*sst(.70,.76,st); st2=noise(s,5,24); ring+=.7*np.exp(-((st2-.76)/.015)**2)+.4*sst(.76,.8,st2); dirt=noise(s,6,31); c=b[...,None]*A([.98,.92,.80])*(1-.35*dirt[...,None]); c=c*(1-np.clip(ring,0,1)[...,None]*A([.45,.62,.80])); y,x=np.mgrid[0:s,0:s]; t=s//4; j=np.random.RandomState(9).uniform(.72,1.08,(4,4)); c*=j[y//t,x//t][...,None]; save('ceil',c,nrm(h,1.5),np.full((s,s),.93))
def metal():
    """Βαμμένο μέταλλο: σκουριά μόνο κατά τόπους."""
    s=1024; d=load('rusty_metal_04','d',s); n=load('rusty_metal_04','n',s); r=load('rusty_metal_04','r',s)[...,0]; sat=nd.gaussian_filter(d[...,0]-d[...,2],2.0,mode='wrap'); keep=sst(.60,.44,noise(s,7,17)+.10*(noise(s,40,18)-.5)); m=np.maximum(1-sst(.03,.10,sat),keep); l=lum(d); base=np.clip(l/np.median(l[sat<.05]),.55,1.25); base=1+(base-1)*(1-.75*keep); c=(.44*base*(.86+.28*noise(s,9,19)))[...,None]*m[...,None]+d*.62*(1-m[...,None]); edge=nd.gaussian_gradient_magnitude(m,1.5); c*=(1-np.clip(edge*3,0,.5))[...,None]; n=(n-.5)*(1-.8*keep[...,None])+.5; save('metal',np.dstack([c,m]),n,np.clip(.34+.5*(1-m)+.14*noise(s,30,20),.2,1))
def conc():
    s=1024; d=load('concrete_wall_008','d',s); n=load('concrete_wall_008','n',s); r=load('concrete_wall_008','r',s)[...,0]; save('conc',d*A([.9,.86,.78]),n,r)
def grime():
    """R: μούχλα και λεκέδες, G: τρεξίματα νερού, B: λεπτή σκόνη."""
    s=512; a=1-lum(load('worn_mossy_plasterwall','d',s)); a=(a-a.min())/(a.max()-a.min()); b=noise(s,3,5,5); R=np.clip(sst(.42,.80,b)*.8+a*b*.6,0,1); g=noise(s,28,6,3); g=nd.gaussian_filter1d(g,60,axis=0,mode='wrap'); g=(g-g.min())/(g.max()-g.min()); G=sst(.55,.92,g*.8+.2*nd.gaussian_filter1d(noise(s,64,7,2),14,axis=0,mode='wrap')); Image.fromarray((np.dstack([R,G,noise(s,20,8,3)])*255).astype('u1')).save(f'{OUT}/grime.webp',quality=85,method=6); print('grime')
def tiles():
    """Εφυαλωμένα πλακάκια 8×8, με ραγισμένα και πεσμένα κομμάτια."""
    S=1024; t=S//8; y,x=np.mgrid[0:S,0:S]; rs=np.random.RandomState(12); e=np.minimum(np.minimum(x%t,t-1-x%t),np.minimum(y%t,t-1-y%t)); grout=1-sst(1.2,3.4,e); a=lum(load('damaged_concrete_floor','d',S)); a/=a.mean(); w=lum(load('worn_tile_floor','d',S)); w/=w.mean(); v=rs.uniform(.86,1.08,(8,8)); lost=rs.rand(8,8)<.035
    n1=noise(S,6,41); ch=sst(.80,.84,noise(S,14,42,3))*(e<t*.3); q=lost[y//t,x//t]; cr=np.zeros((S,S))
    for i in range(8):
        for j in range(8):
            if rs.rand()<.13: th=rs.uniform(0,3.14); d=np.abs((x-j*t-t*rs.uniform(.3,.7))*np.sin(th)-(y-i*t-t*rs.uniform(.3,.7))*np.cos(th)+4*np.sin(y*.09)+3*np.sin(x*.13)); cr=np.maximum(cr,(1-sst(.6,1.8,d))*(x//t==j)*(y//t==i))
    m=1-np.maximum(np.maximum(grout,ch),q); stain=sst(.5,.85,noise(S,5,43)); c=(.52*v[y//t,x//t]*(.93+.07*w)*(1-.6*cr))[...,None]*(1-stain[...,None]*A([.10,.17,.30])); c=c*m[...,None]+(A([.20,.18,.15])*(a**1.3)[...,None])*(1-m[...,None])*(1-.45*grout[...,None]); h=-grout*1.0-np.maximum(ch,q)*2.2-cr*.7; n=nrm(nd.gaussian_filter(h,.9,mode='wrap'),1.5); n[...,:2]+=rs.uniform(-.022,.022,(8,8,2))[y//t,x//t]*m[...,None]; r=np.clip(.13+.16*n1+.12*stain+.62*(1-m)+.3*cr,.08,1); save('tile',np.dstack([c,m]),np.clip(n,0,1),r)
def wood():
    s=512; d=load('wood_table_worn','d',s); n=load('wood_table_worn','n',s); r=load('wood_table_worn','r',s)[...,0]; l=lum(d); l=l/l.mean(); k=noise(s,5,51); save('wood',(np.clip(l**1.5,.3,2)*(.85+.3*k))[...,None]*A([.98,.96,.92])*.55,n,np.clip(r*.8,.2,1))
def cloth():
    s=512; d=lum(load('rough_linen','d',s)); d=d/d.mean(); n=load('rough_linen','n',s); st=noise(s,3,61); ring=np.exp(-((st-.62)/.02)**2)*.6+sst(.62,.72,st)*.5; st2=noise(s,6,62); ring+=sst(.74,.8,st2)*.4; c=(.82*d**2*(.85+.25*noise(s,4,63)))[...,None]*(1-np.clip(ring,0,1)[...,None]*A([.38,.54,.68])); save('cloth',c,n,np.full((s,s),.96))
def card():
    s=256; g=noise(s,32,71,3); y=np.mgrid[0:s,0:s][0]; h=np.sin(y*2*np.pi/8)*.15; save('card',((.92+.16*g)*(1-.3*sst(.6,.8,noise(s,3,72))))[...,None]*A([1,.97,.92])*.95,nrm(h+g*.5,.8),np.full((s,s),.9))
def block():
    """Τσιμεντόλιθοι 40×20 με παλιά γκρίζα μπογιά που ξεφλουδίζει."""
    S=1024; bh=S//8; bw=S//4; y,x=np.mgrid[0:S,0:S]; row=y//bh; xx=(x+(row%2)*(bw//2))%S; col=xx//bw; e=np.minimum(np.minimum(xx%bw,bw-1-xx%bw),np.minimum(y%bh,bh-1-y%bh)); rs=np.random.RandomState(5); joint=1-sst(2.,6.5,e); a=lum(load('damaged_concrete_floor','d',S)); a/=a.mean(); n=load('damaged_concrete_floor','n',S); p=lum(load('peeling_painted_wall','d',S)); p/=np.median(p); v=rs.uniform(.90,1.06,(8,4))[row,col]
    m=sst(.40,.46,noise(S,5,81)+.16*(noise(S,40,82)-.5)); low=1.0; edge=np.clip(nd.gaussian_gradient_magnitude(m,1.3)*2.5,0,.55); c=(A([.40,.42,.38])*(.80+.2*p)[...,None])*m[...,None]+(A([.27,.25,.22])*(a**1.4)[...,None])*(1-m[...,None]); c=c*(v*(1-.42*joint)*(1-edge))[...,None]; st=sst(.55,.9,noise(S,4,83)); c=c*(1-st[...,None]*A([.25,.34,.46])); h=-joint*2.0+m*.6; q=nrm(nd.gaussian_filter(h,1.1,mode='wrap'),1.5); q[...,:2]+=(n[...,:2]-.5)*(.9-.6*m)[...,None]; save('block',c,np.clip(q,0,1),np.clip(.80-.32*m+.1*st,.2,1))
def slab():
    s=1024; d=load('damaged_concrete_floor','d',s); n=load('damaged_concrete_floor','n',s); r=load('damaged_concrete_floor','r',s)[...,0]; l=lum(d)[...,None]; c=(l+(d-l)*.5); c=c/c.mean()*.26; c=c**1.25*1.35; oil=sst(.58,.8,noise(s,4,91)); save('slab',c*(1-.45*oil[...,None]),n,np.clip(r*.9-.2*oil,.12,1))
def shutter():
    s=512; d=load('rusty_painted_metal','d',s); n=load('rusty_painted_metal','n',s); r=load('rusty_painted_metal','r',s)[...,0]; l=lum(d)[...,None]; save('shutter',(l+(d-l)*.7)*.8,n,np.clip(r,.25,1))
def sheet():
    """Σεντόνι με σκουριασμένες κηλίδες, γκρίζο από τη βρώμα."""
    s=512; d=lum(load('rough_linen','d',s)); d/=d.mean(); y=1-np.mgrid[0:s,0:s][0]/s; a=noise(s,3,101); b=noise(s,7,102); st=sst(.50,.72,a*.75+b*.25+.16*(y-.5)); ring=np.exp(-((a*.75+b*.25+.16*(y-.5)-.52)/.012)**2)*.5; low=sst(.72,1,y+.12*(b-.5)); c=(.62*d**2*(.9+.15*b))[...,None]*A([1,.97,.90]); c=c*(1-st[...,None]*A([.45,.62,.76]))*(1-ring[...,None]*A([.4,.55,.65]))*(1-low[...,None]*A([.45,.50,.56])); save('sheet',c,load('rough_linen','n',s),np.full((s,s),.96))
for f in (block,slab,shutter,sheet,plaster,paint,floor,ceil,metal,conc,grime,tiles,wood,cloth,card):
    if len(sys.argv)<4 or f.__name__ in sys.argv[3:]: f()
