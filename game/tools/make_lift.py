"""Φύλλο πόρτας ασανσέρ: βουρτσισμένο ατσάλι, γρατζουνιές στη μέση, βρωμιά κάτω. python3 tools/make_lift.py tex/"""
import sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
out=sys.argv[1]; W,H=512,1024; R=np.random.default_rng(7); Y,X=np.mgrid[0:H,0:W]/np.array([H,W]).reshape(2,1,1)
def blur(a,sx,sy):
    fy=np.fft.fftfreq(a.shape[0])[:,None]; fx=np.fft.fftfreq(a.shape[1])[None]; b=np.fft.ifft2(np.fft.fft2(a)*np.exp(-2*np.pi**2*((fx*sx)**2+(fy*sy)**2))).real; return (b-b.mean())/b.std()
st=lambda x,a,b:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
N=lambda:R.normal(size=(H,W))
brush=blur(N(),.6,60)*.6+blur(N(),1.2,200)*.4; big=blur(N(),70,90); mid=blur(N(),14,22); fine=blur(N(),1,1)
im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im)
for i in range(70): x,y=R.uniform(0,W),R.uniform(0,H); a=R.normal(1.5,.5); l=R.uniform(15,120); d.line([(x,y),(x+l*np.cos(a),y+l*np.sin(a))],fill=int(R.uniform(50,150)),width=1)
for s in range(2):         # νύχια στην άκρη που κλείνει, από τις δύο πλευρές ώστε να φαίνονται και στα δύο φύλλα
    for k in range(5):
        y=470+k*21; x0,x1=(8,150) if s==0 else (W-8,W-150); d.line([(x0+(x1-x0)*t/12,y+t*t*.55+R.normal(0,1.2)) for t in range(13)],fill=130,width=2)
scr=np.asarray(im.filter(ImageFilter.GaussianBlur(.7)),float)/255
e=np.minimum(np.minimum(X,1-X)*W,np.minimum(Y,1-Y)*H); seam=np.exp(-((e-34)/3.)**2)+np.exp(-((Y-.5)*H/3)**2)*(e>34)
grime=np.clip(st(Y,.72,1.02)*.8+st(big+mid*.5,.6,2.2)*.5+st(-e,-26,0)*.35,0,1); rust=st(mid*.6+big*.5+st(Y,.8,1)*1.6,1.3,2.2)
c=np.array([118,112,103.])*(1+.016*brush+.03*fine)[...,None]; c=c*(1-grime[...,None])+np.array([44,33,25.])*grime[...,None]; c=c*(1-.7*rust[...,None])+np.array([92,46,22.])*.7*rust[...,None]
c*=(1-.6*np.clip(seam,0,1))[...,None]; c+=(scr*62)[...,None]
save=lambda n,a:Image.fromarray(np.clip(a,0,255).astype('u1')).save(f'{out}/{n}.png')
save('lift',c); save('lift_r',255*np.clip(.36+.10*brush*.5+.42*grime+.35*rust-.08*scr,0.1,1))
h=-seam*3+brush*.02-scr*1.4+mid*.12*grime+rust*fine*.3; dy,dx=np.gradient(h); v=np.dstack([-dx,dy,np.full_like(h,1.1)]); v/=np.linalg.norm(v,axis=2,keepdims=True); save('lift_n',v*127.5+127.5)
