"""Παράθυρο του κέντρου και άλως λάμπας. python3 tools/make_misc.py tex/"""
import sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
out=sys.argv[1]; W,H=512,320
y,x=np.mgrid[0:H,0:W]; g=np.exp(-(((x-330)/210)**2+((y-90)/150)**2)); n=np.random.default_rng(2).normal(size=(H,W))*7
base=np.dstack([225*g+38+n,160*g+22+n,86*g+12+n]).clip(0,255).astype(np.uint8)
Image.fromarray(base).save(out+'/window_lit.png')
s=Image.new('L',(W,H),0); d=ImageDraw.Draw(s)
d.ellipse((196,84,282,192),fill=255); d.polygon([(222,170),(258,170),(268,214),(212,214)],fill=255); d.polygon([(112,330),(140,232),(212,204),(268,204),(342,232),(372,330)],fill=255)
d.line([(352,300),(322,220),(284,150)],fill=255,width=34); d.rounded_rectangle((276,96,298,182),9,fill=255)
k=np.asarray(s.filter(ImageFilter.GaussianBlur(5)))[...,None]/255.
Image.fromarray((base*(1-k*.94)).astype(np.uint8)).save(out+'/window_who.png')
r=np.hypot(*(np.mgrid[0:128,0:128]/63.5-1)); a=(np.clip(1-r,0,1)**2.2*255).astype(np.uint8); Image.fromarray(np.dstack([a,a,a])).save(out+'/halo.png')
