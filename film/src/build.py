"""Ενώνει όλα σε ένα αρχείο HTML: python3 build.py -> ../syndromitis-film.html"""
import json,re,os
d=os.path.dirname(os.path.abspath(__file__)); R=lambda n:open(os.path.join(d,n),encoding='utf8').read()
def sl(s): s=re.sub(r'(?m)^\s*//.*$','',s); s=re.sub(r'(?m)\s+//.*$','',s); s=re.sub(r'(?m)^\s+','',s); return re.sub(r'\n{2,}','\n',s)
src={k:sl(R(k+'.glsl')) for k in('bake','scene','post')}
h=R('page.html').replace('/*JS*/','const SRC='+json.dumps(src,ensure_ascii=False).replace('</','<\\/')+';\n'+R('main.js')+'\n'+R('sound.js')+'\n'+R('play.js'))
open(os.path.join(d,'..','syndromitis-film.html'),'w',encoding='utf8').write(h); print(len(h.encode()))
