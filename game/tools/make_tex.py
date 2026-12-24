"""Φτιάχνει όλες τις υφές από το μηδέν. python3 tools/make_tex.py tex/"""
import sys
import numpy as np
from PIL import Image
out=sys.argv[1]; N=512; R=np.random.default_rng(11)
def noise(beta=1.8,sx=1.,sy=1.,lo=0):
    fx=np.fft.fftfreq(N)*N*sx; fy=np.fft.fftfreq(N)[:,None]*N*sy; f=np.hypot(fx,fy); f[0,0]=1
    a=np.where(f<lo,0,f**-beta); s=np.fft.ifft2(np.fft.fft2(R.normal(size=(N,N)))*a).real; s-=s.min(); return s/s.max()
def sm(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
Y,X=np.mgrid[0:N,0:N]/N
def rgb(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
def mix(a,b,k): return a*(1-k[...,None])+b*k[...,None]
def save(n,c): Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save(f'{out}/{n}.png')
def normal(n,h,k):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    v=np.dstack([-dx,dy,np.ones_like(h)]); v/=np.linalg.norm(v,axis=2,keepdims=True); save(n,v*127.5+127.5)
# τοίχος: σοβάς που ξεφλουδίζει, λεκέδες που τρέχουν, χρωματιστή ποδιά ανά πτέρυγα
big=noise(1.9); fine=noise(1.0); mid=noise(1.5); run=noise(1.3,1.,14.); peel=sm(noise(1.55),.60,.63)
drip=sm(run,.52,.75)*np.clip(1.25-Y*1.6,0,1)
rail=(np.abs(Y-.615)<.012); base=Y>.955; low=Y>.627
h=fine*.35+mid*.5-peel*.35*(~low)+rail*.9+base*.7
chip=sm(noise(1.35),.63,.66)*low
h=h-chip*.3
normal('wall_n',h,5.)
for n,col in (('red','6b2f2f'),('green','3f5a41'),('teal','2f5257'),('ochre','7d5a26')):
    c=mix(rgb('b98f73'),rgb('8c6450'),big); c=mix(c,rgb('6f5a4a'),peel*.75); c=mix(c,rgb('2e1f1a'),drip*.75)
    lo=mix(rgb(col),rgb(col)*.6,mid); lo=mix(lo,rgb('4a3a30'),chip*.9)
    c=np.where(low[...,None],lo,c); c=np.where((rail|base)[...,None],mix(rgb('3a2822'),rgb('221512'),fine),c)
    c*=(1-.35*sm(Y,.78,.955)*(~base))[...,None]*(.86+.28*fine)[...,None]; save('wall_'+n,c)
# πλακάκια
def tiles(k,g=.035):
    u=X*k%1; v=Y*k%1; e=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); return sm(e,g*.5,g*1.6),(np.floor(X*k)*31+np.floor(Y*k)*17).astype(int)
m,i=tiles(8); jit=R.random(400)[i%400]
c=mix(rgb('a9b0a2'),rgb('8b9688'),jit); c=mix(c,rgb('6b6248'),sm(big,.45,.85)*.7); c=mix(c,rgb('4a3b28'),drip*.6); c=mix(rgb('2f2a22')*np.ones((N,N,1)),c,m)
crack=(R.random(400)[(i*7)%400]>.94); c=np.where((crack&(m>.5))[...,None],rgb('4c453a')*(.8+.4*fine[...,None]),c)
save('tile',c*(.88+.24*fine)[...,None]); normal('tile_n',m*1.2-crack*.8*m+fine*.1,4.)
# μπετόν
ln=np.minimum(np.abs(Y%.25-.0),np.abs(.25-Y%.25))<.006; holes=np.hypot((X*4%1)-.5,(Y*4%1)-.5)<.035
c=mix(rgb('7d756b'),rgb('504a45'),big); c=mix(c,rgb('2a2420'),drip*.8); c=np.where((ln|holes)[...,None],c*.45,c)
save('conc',c*(.8+.4*fine)[...,None]); normal('conc_n',fine*.6+mid*.6-ln*.8-holes*1.2,4.)
# δάπεδο: μωσαϊκό λινόλεουμ
m,i=tiles(4,.012); a=(np.floor(X*4)+np.floor(Y*4))%2
c=mix(rgb('8d7558'),rgb('5f4437'),a); c=c*(.85+.3*R.random(97)[i%97])[...,None]; c=mix(c,rgb('2c211b'),sm(mid,.5,.85)*.7); c*=(.35+.65*m)[...,None]
save('floor',c*(.85+.3*fine)[...,None]); normal('floor_n',m*.5+fine*.35+mid*.4,3.)
# ταβάνι: πλάκες ψευδοροφής
m,i=tiles(4,.02); st=sm(noise(1.6),.55,.7); c=mix(rgb('8a7d70'),rgb('6d6157'),big); c=mix(c,rgb('4a331f'),st*.7); miss=(i%23==5)
c=np.where(miss[...,None],rgb('0d0a09'),c*(.4+.6*m)[...,None]); save('ceil',c*(.8+.4*fine)[...,None]); normal('ceil_n',m*.9-miss*1.5+fine*.5,3.)
# μεταλλική πόρτα
fr=np.maximum(np.abs(X-.5)/.5,np.abs(Y-.5)/.5); pan=(np.abs(X-.5)<.34)&(np.abs(Y-.66)<.24); win=(np.abs(X-.5)<.2)&(np.abs(Y-.24)<.1)
ed=lambda p:np.abs(np.gradient(p.astype(float))[0])+np.abs(np.gradient(p.astype(float))[1])>0
rust=sm(noise(1.5)*.7+sm(Y,.7,1.)*.35,.55,.72); c=mix(rgb('70594a'),rgb('54443b'),big); c=mix(c,rgb('4a2514'),rust*.85); c=np.where((ed(pan)|ed(win))[...,None],rgb('1c1411'),c)
c=np.where(win[...,None],mix(rgb('10110f'),rgb('1c1e1a'),fine),c); c=np.where((Y>.92)[...,None],c*.6,c)
save('door',c*(.82+.36*fine)[...,None]); normal('door_n',pan*.8+win*-.8+fine*.3-rust*.25,3.)
# ύφασμα, χαρτόκουτο
f=np.sin(X*2*np.pi*3+noise(2.2)*5); c=mix(rgb('b5ab98'),rgb('8f8674'),(f*.5+.5)); c=mix(c,rgb('6d4a35'),sm(noise(1.8),.62,.85)*.6); save('cloth',c*(.9+.2*fine)[...,None]); normal('cloth_n',(f*.5+.5)*2+mid,5.)
c=mix(rgb('8c6d49'),rgb('6b5136'),big); c*=(1-.35*(np.abs(Y-.25)<.01))[...,None]; c=np.where(((np.abs(X-.5)<.22)&(np.abs(Y-.62)<.13))[...,None],rgb('b8ad93')*(.8+.2*fine[...,None]),c); save('carton',c*(.85+.3*fine)[...,None])
