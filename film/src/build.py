"""Ενώνει όλα σε ένα αρχείο HTML: python3 build.py -> ../syndromitis-film.html"""
import json,re,os
d=os.path.dirname(os.path.abspath(__file__)); R=lambda n:open(os.path.join(d,n),encoding='utf8').read()
def sl(s): s=re.sub(r'(?m)^\s*//.*$','',s); s=re.sub(r'(?m)\s+//.*$','',s); s=re.sub(r'(?m)^\s+','',s); return re.sub(r'\n{2,}','\n',s)
src={k:sl(R(k+'.glsl')) for k in('bake','scene','post')}
h=R('page.html').replace('/*JS*/','const SRC='+json.dumps(src,ensure_ascii=False).replace('</','<\\/')+';\n'+R('main.js')+'\n'+R('sound.js')+'\n'+R('play.js'))
open(os.path.join(d,'..','syndromitis-film.html'),'w',encoding='utf8').write(h); print(len(h.encode()))
# εκδοχή για τον σύνδεσμο: το ίδιο, με κουμπί και για το έτοιμο βίντεο (film.mp4 δίπλα του)
v=h.replace('<!--VIDEO-->','<button id="vid">Δες το βίντεο</button>').replace('Παίξε το φιλμ, με ήχο','Παίξε ζωντανά, με ήχο').replace('<title>Ο Συνδρομητής: φιλμ</title>','<title>Ο Συνδρομητής: φιλμ</title><meta name="claude:search" content="Φιλμ τρόμου 12 δευτερολέπτων για το παιχνίδι Ο Συνδρομητής. Ένα τηλέφωνο χτυπάει σε έρημο διάδρομο και το φως τον γυρίζει όπως ήταν. Παίζει ζωντανά από κώδικα WebGL ή ως έτοιμο βίντεο.">')
v=v.replace('</body>','<script>{const b=document.getElementById("vid");b.onclick=()=>{const v=document.createElement("video");v.src="film.mp4";v.controls=v.playsInline=true;v.onended=()=>v.remove();document.body.append(v);v.play().catch(()=>{});if(v.requestFullscreen)v.requestFullscreen().then(()=>screen.orientation.lock("landscape")).catch(()=>{})}}</script></body>')
os.makedirs(os.path.join(d,'..','link'),exist_ok=True); open(os.path.join(d,'..','link','index.html'),'w',encoding='utf8').write(v)
