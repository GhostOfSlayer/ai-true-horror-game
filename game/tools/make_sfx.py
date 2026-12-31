"""Φτιάχνει όλους τους ήχους του παιχνιδιού από το μηδέν. python3 tools/make_sfx.py sfx/"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, lfilter
SR=22050; out=sys.argv[1]; R=np.random.default_rng(7)
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def T(d): return np.arange(int(SR*d))/SR
def save(n,x,g=.8):
    x=np.asarray(x,float); x=x/(np.abs(x).max()+1e-9)*g
    w=wave.open(f'{out}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def loop(x,f=.4):
    n=int(SR*f); k=np.linspace(0,1,n); y=x[:-n].copy(); y[:n]=x[:n]*np.sqrt(k)+x[-n:]*np.sqrt(1-k); return y
def reson(x,f,bw):
    r=np.exp(-np.pi*bw/SR); return lfilter([1-r],[1,-2*r*np.cos(2*np.pi*f/SR),r*r],x)
# φωνές χωρίς λέξεις: κάθε ρόλος έχει τις δικές του συλλαβές, η παύση και η μελωδία έρχονται από το κείμενο (sfx.gd)
V={'a':(780,1250,2550),'e':(520,1780,2500),'i':(310,2250,3000),'o':(520,900,2450),'u':(350,760,2300)}
def syl(f0,sc,con,v1,v2,rough,air,d):
    t=T(d); n=t.size; k=np.clip((t-.25*d)/(.5*d),0,1); f=f0*(1+.05*np.sin(np.pi*t/d))*(1+rough*lp(R.normal(size=n),40)*7); ph=np.cumsum(f)/SR; p=ph%1
    src=np.where(p<.4,3*(p/.4)**2-2*(p/.4)**3,np.where(p<.56,1-((p-.4)/.16)**2,0)); src=np.diff(src,prepend=0)*9; src=src*(1-air)+R.normal(size=n)*air*.55*(.4+.6*(p<.5))
    y=np.zeros(n)
    for q in range(3):      # οι φορμαντικές γλιστρούν από το ένα φωνήεν στο άλλο: δύο φίλτρα που σβήνουν το ένα μέσα στο άλλο
        for v,w in ((V[v1],1-k),(V[v2],k)): y+=reson(src,v[q]*sc,(90,110,160)[q])*w*(1,.75,.38)[q]
    y/=np.abs(y).max(); c=min(int(.055*SR),n)
    if con in 'mnl': g=np.ones(n); g[:c]=np.linspace(.35,.8,c); y=np.where(np.arange(n)<c,reson(src,{'m':240,'n':280,'l':380}[con]*sc,90)*.5/np.abs(src).max(),y)*g
    elif con in 'szx': m=int(.07*SR); h=np.zeros(n); h[:m]=bp(R.normal(size=m),*{'s':(3600,7200),'z':(2800,6000),'x':(1100,2600)}[con])*np.hanning(m); y=y*np.clip((np.arange(n)-m*.6)/(m*.5),0,1)+h*.55
    elif con in 'tkp': m=int(.03*SR); h=np.zeros(n); h[:m]=bp(R.normal(size=m),*{'t':(2500,6000),'k':(1400,3200),'p':(300,1400)}[con])*np.exp(-np.arange(m)/SR*130); y=y*np.clip((np.arange(n)-m*.7)/(m*.5),0,1)+h*.7
    elif con=='g': y*=np.clip(np.arange(n)/c,0,1)**.5
    env=np.minimum(1,t/.012)*np.minimum(1,(d-t)/.05); return np.tanh(sosfilt(butter(2,90,'high',fs=SR,output='sos'),y*env)*1.3)
SYL=[('m','a','a'),('t','i','i'),('l','e','a'),('n','o','o'),('k','a','i'),('s','e','e'),('p','o','u'),('g','a','o'),('n','i','a'),('t','e','i'),('x','o','o'),('l','a','a'),('z','i','e'),('m','e','o')]
for n,f0,sc,ro,air,d in (('manos',104,.93,.05,.10,.17),('sarri',178,1.09,.02,.16,.16),('vergou',238,1.19,.03,.12,.135),('maria',202,1.13,.035,.08,.15),('it',66,.80,.12,.62,.27)):
    for k,(c,a,b) in enumerate(SYL): save(f'v_{n}_{k}',syl(f0,sc,c,a,b,ro,air,d*R.uniform(.9,1.15)),.62)
def breath(sc,d=.95):
    t=T(d); n=R.normal(size=t.size); a=bp(n,500*sc,1500*sc)+.6*bp(n,1900*sc,3000)
    e=np.where(t<.42,np.sin(np.pi*np.clip(t/.42,0,1))**1.5,.55*np.sin(np.pi*np.clip((t-.5)/.45,0,1))**2); return a*e
for i,sc in enumerate((.9,1.15,.8,1.2)): save(f'breath{i}',breath(sc),.5)
t=T(6.4); hum=sum(np.sin(2*np.pi*50*k*t+k)*a for k,a in ((1,.5),(2,1),(3,.3),(6,.12)))
save('room',loop(lp(R.normal(size=t.size),160)*4+hum*.25+lp(R.normal(size=t.size),900)*.12),.35)
save('line',loop(bp(R.normal(size=t.size),400,3000)+np.sin(2*np.pi*100*t)*.12+(R.random(t.size)<.0004)*3.),.3)
t=T(8.4); dr=sum(np.sin(2*np.pi*f*t+3*np.sin(2*np.pi*.12*t*k))*a for k,(f,a) in enumerate(((41,1),(43.5,.9),(61.7,.4),(87,.18)),1))
save('dread',loop(dr*(1+.3*np.sin(2*np.pi*.24*t))+lp(R.normal(size=t.size),90)*6,.8),.7)
# κουδούνια
def bell(d,fs,am=22):
    t=T(d); return sum(np.sin(2*np.pi*f*t)*a for f,a in fs)*(.55+.45*np.sign(np.sin(2*np.pi*am*t)))*np.minimum(1,t/.01)*np.minimum(1,(d-t)/.12)
b=bell(.42,((420,1),(445,.8),(840,.3))); save('buzz',np.concatenate([b,np.zeros(int(.18*SR)),b]),.5)
b=lp(bell(.8,((1150,1),(1460,.8),(2310,.4),(3100,.2))),1500); e=np.zeros(int(1.5*SR)); e[:b.size]=b
for dl,g in ((.09,.4),(.19,.28),(.33,.18)): k=int(dl*SR); e[k:]+=np.roll(e,k)[k:]*g
save('ring_far',e,.45)
def click(f,d=.09): t=T(d); return (bp(R.normal(size=t.size),f*.5,f*1.8)*np.exp(-t*70)+np.sin(2*np.pi*f*.3*t)*np.exp(-t*55)*.5)
save('pick',np.concatenate([click(1900),click(1200,.14)]),.6); save('hang',np.concatenate([click(900),click(600,.2)]),.7)
save('tap',click(2300,.05),.3); save('relay',click(3000,.06),.3)
t=T(.5); th=np.sin(2*np.pi*(52-14*t)*t)*np.exp(-t*11)+lp(R.normal(size=t.size),220)*np.exp(-t*24)*2
dg=T(1.15); dr=bp(R.normal(size=dg.size),240,1100)*np.sin(np.pi*np.clip((dg-.35)/.75,0,1))**2*.35; dr[:t.size]+=th; save('step',dr,.8)
t=T(.34); save('marker',bp(R.normal(size=t.size),1700,5200)*(1+.7*np.sin(2*np.pi*31*t))*np.sin(np.pi*t/.34)**.5,.4)
t=T(5.2); m=np.sin(2*np.pi*(58+14*np.minimum(t/1.4,1))*t)+.6*np.sign(np.sin(2*np.pi*29*t))*.3+lp(R.normal(size=t.size),300)*1.6
save('lift',m*np.minimum(1,t/.5)*np.minimum(1,(5.2-t)/.9)+np.where(np.abs(t-.12)<.05,lp(R.normal(size=t.size),700)*6,0),.6)
t=T(1.7); sc=bp(R.normal(size=t.size),300,3000)*np.where(t<.55,1,.0)*(1+np.sign(np.sin(2*np.pi*(17+60*t)*t)))+np.sin(2*np.pi*980*t)*np.where((t>.55),.22,0)*np.exp(-(t-.55)*1.6)
save('tear',np.tanh(sc*2),.85)
t=T(3.2); st=sum(np.sin(2*np.pi*f*(1-.012*t)*t)*a for f,a in ((55,1),(58.3,1),(116,.5),(233,.25),(247,.25),(349,.12)))*np.exp(-t*1.1)+lp(R.normal(size=t.size),130)*np.exp(-t*4)*8
save('sting',np.tanh(st*.9),.9)
t=T(.06); save('tick',bp(R.normal(size=t.size),1800,3500)*np.exp(-t*140),.12)
# ---------- 3D όροφος ----------
def pad(x,d): return np.pad(x,(0,int(SR*d)))
def echo(x,ds=((.07,.4),(.13,.3),(.22,.2),(.37,.12)),tail=.7):
    y=pad(x,tail)
    for d,g in ds: q=int(d*SR); e=np.zeros_like(y); e[q:]=y[:-q]*g; y=y+e
    return y
t=T(6.); dr=np.zeros(t.size)
for _ in range(16):
    s=R.integers(0,t.size-4000); f=R.uniform(900,2100); q=np.arange(3500)/SR; dr[s:s+3500]+=np.sin(2*np.pi*f*q*(1+q*4))*np.exp(-q*55)*R.uniform(.2,1)
pm=lp(R.normal(size=t.size),260)*5*(.6+.4*np.sin(2*np.pi*.8333*t))+np.sin(2*np.pi*50*t)*.5+bp(R.normal(size=t.size),300,900)*.35*(.5+.5*np.sin(2*np.pi*.8333*t))
save('water',loop(pm+dr*.9),.6)
t=T(5.); w=np.sin(2*np.pi*47*t)+.5*np.sin(2*np.pi*94.3*t); kn=np.zeros(t.size)
for s in np.arange(.2,4.9,.62): i=int(s*SR); q=np.arange(3000)/SR; kn[i:i+3000]+=np.sin(2*np.pi*88*q)*np.exp(-q*30)*2.4
save('washer',loop(w*.6*(1+.4*np.sin(2*np.pi*1.61*t))+kn+bp(R.normal(size=t.size),200,700)*.5),.55)
t=T(4.); save('generator',loop(np.tanh(sum(np.sin(2*np.pi*f*t)*a for f,a in ((37,1),(74,.8),(111,.5),(148,.4),(297,.15)))*(1+.3*np.sign(np.sin(2*np.pi*18.5*t)))+lp(R.normal(size=t.size),500)*1.2)),.6)
t=T(3.); sl=bp(R.normal(size=t.size),700,2600)*(.45+.55*np.abs(np.sin(2*np.pi*7.3*t+2*np.sin(2*np.pi*.9*t))))**3+lp(R.normal(size=t.size),180)*1.2
save('slither',loop(sl),.5)
t=T(1.1); yk=bp(R.normal(size=t.size),500+0,4200)*np.exp(-((t-.32)/.16)**2)*2+np.sin(2*np.pi*(90+900*np.clip(t,0,.5)**2)*t)*np.exp(-((t-.3)/.2)**2)+np.where(t>.5,lp(R.normal(size=t.size),240)*np.exp(-(t-.5)*14)*9,0)
save('yank',echo(np.tanh(yk*1.5)),.9)
t=T(1.5); cr=reson(np.where(R.random(t.size)<(.0018+.004*np.abs(np.sin(2*np.pi*.9*t))),1.,0.)*(R.random(t.size)-.3),620,60)+reson(np.where(R.random(t.size)<.003,1.,0.),1130,70)*.6
save('door',echo(cr*np.sin(np.pi*t/1.5)*40+lp(R.normal(size=t.size),300)*.25*np.sin(np.pi*t/1.5),tail=.4),.6)
t=T(.7); save('slam',echo(np.sin(2*np.pi*(64-20*t)*t)*np.exp(-t*8)*1.4+lp(R.normal(size=t.size),900)*np.exp(-t*26)*3,tail=1.2),.95)
t=T(.8); save('breaker',echo(np.concatenate([click(700,.12)*2,click(420,.3)*3,np.zeros(4000)]),tail=.9),.9)
t=T(2.6); save('listen',bp(R.normal(size=t.size),380,1500)*np.sin(np.pi*np.clip(t/1.5,0,1))**2*.8+np.sin(2*np.pi*425*t)*.18*(np.sin(2*np.pi*1.2*t)>0)*np.minimum(1,t*4)*np.minimum(1,(2.6-t)*4),.55)
# σύντομο λαχάνιασμα μέσα από μάσκα, σε βρόχο
t=T(3.4); n=R.normal(size=t.size); mk=np.zeros(t.size)
for s,d,a,lo,hi in ((.1,1.0,1.,600,2300),(1.45,1.3,.7,300,1200)): mk+=bp(n,lo,hi)*np.sin(np.pi*np.clip((t-s)/d,0,1))**1.6*a
save('mask',mk,.5)
t=T(.36); save('foot2',np.sin(2*np.pi*(95-60*t)*t)*np.exp(-t*30)+bp(R.normal(size=t.size),500,2400)*np.exp(-t*42)*.5+np.pad(bp(R.normal(size=t.size),900,3000)*np.exp(-t*60)*.35,(1600,0))[:t.size],.6)
t=T(.5); save('off',echo(np.where(t<.12,np.sin(2*np.pi*110*t),0)*2+click(2600,.5)*.8,tail=1.),.8)
t=T(7.); hb=sum(np.sin(2*np.pi*f*t*(1+.004*np.sin(2*np.pi*.19*t*k)))*a for k,(f,a) in enumerate(((65.4,1),(98.3,.5),(130.1,.45),(155.7,.35),(233.4,.15)),1)); save('hope',loop(hb*(.7+.3*np.sin(2*np.pi*.14*t)),.9),.4)
for i in range(3):
    t=T(1.8); f=R.uniform(180,420); g=reson(np.where(t<.004,1.,0.)+R.normal(size=t.size)*.002,f,9)+reson(np.where(t<.004,1.,0.),f*2.71,16)*.6; save(f'metal{i}',echo(g/np.abs(g).max()*np.exp(-t*2.2),tail=1.4),.6)
# ---------- τρομάρες ----------
# κραυγή: δύο φωνές που ανεβαίνουν παράφωνα, τρίξιμο και χτύπημα, κορεσμένα για να ακούγονται δυνατά
t=T(1.5); n=t.size; wob=1+lp(R.normal(size=n),60)*5
sc=sum(np.sign(np.sin(2*np.pi*np.cumsum(f*(1+.5*np.minimum(t/.12,1)+.04*np.sin(2*np.pi*31*t))*wob)/SR))*a for f,a in ((410,1),(437,.9),(820,.5),(1230,.35)))
sc=bp(sc,500,5200)*(.7+.3*np.sign(np.sin(2*np.pi*73*t)))+bp(R.normal(size=n),1200,6500)*1.3+np.sin(2*np.pi*55*t)*np.exp(-t*3)*4
save('scream',np.tanh(sc/np.abs(sc).max()*3.2)*np.minimum(1,t/.006)*np.minimum(1,(1.5-t)/.35),.99)
# σωλήνας στο πάτωμα
def clang(d,fs,dec):
    t=T(d); return sum(np.sin(2*np.pi*f*t)*np.exp(-t*dec*(1+i*.4)) for i,f in enumerate(fs))+bp(R.normal(size=t.size),500,7000)*np.exp(-t*30)*3
c=clang(1.3,(233,601,1147,1873,2741),3.5); c2=clang(1.3,(241,619,1171,1931),6); k=int(.19*SR); c[k:]+=c2[:-k]*.5
save('crash',np.tanh(echo(c,tail=.8)*1.1),.97)
# λάμπα που σκάει: κρότος, γυαλιά, ρεύμα
t=T(1.1); br=bp(R.normal(size=t.size),900,9000)*(np.exp(-t*45)*4+(R.random(t.size)<.01)*np.exp(-t*4)*6)+np.sign(np.sin(2*np.pi*100*t))*np.exp(-t*7)*(R.random(t.size)<.7)+np.sin(2*np.pi*70*t)*np.exp(-t*25)*4
save('burst',np.tanh(br*1.2),.97)
# πόρτα που βροντάει τρεις φορές
t=T(1.0); bg=np.zeros(t.size)
for s,g in ((0,1),(.2,.75),(.37,.9)):
    q=T(.45); h=np.sin(2*np.pi*(78-40*q)*q)*np.exp(-q*11)*3+lp(R.normal(size=q.size),600)*np.exp(-q*18)*5+reson(np.where(q<.003,1.,0.),310,14)*9*np.exp(-q*8); i=int(s*SR); bg[i:i+h.size]+=h*g
save('bang',np.tanh(echo(bg,tail=.8)),.97)
# --- πτέρυγες: τόνος κλήσης από ακουστικά, ξύλο που τρίζει, αέρας, σταγόνες
t=T(6.0); save('dial',loop((np.sin(2*np.pi*425*t)*.5+np.sin(2*np.pi*427.5*t)*.5)*(.6+.4*np.sin(2*np.pi*.33*t))*.5+bp(R.normal(size=t.size),500,2600)*.18),.22)
t=T(1.7); f=np.cumsum(38+34*np.sin(np.pi*t/1.7)**2+R.normal(size=t.size)*6)/SR; cr=np.sign(np.sin(2*np.pi*f))*.5+R.normal(size=t.size)*.12; cr=reson(cr,410,90)+reson(cr,960,140)*.6+reson(cr,1750,240)*.25
save('creak',echo(cr/np.abs(cr).max()*np.sin(np.pi*t/1.7)**1.5,tail=.4),.5)
t=T(8.0); w=bp(R.normal(size=t.size),120,420)*(.5+.5*np.sin(2*np.pi*t/8.0-1.2))+reson(R.normal(size=t.size),310,26)*.08*(.5+.5*np.sin(2*np.pi*t*2/8.0)); save('wind',loop(w/np.abs(w).max(),.8),.4)
t=T(7.0); w=lp(R.normal(size=t.size),220)*.05
for a,f in ((.4,1150),(1.35,1420),(2.9,980),(3.8,1290),(5.2,1100),(5.35,1500),(6.3,1210)):
    n=int(SR*.28); u=T(.28); i=int(a*SR); w[i:i+n]+=(np.sin(2*np.pi*(f+900*np.exp(-u*60))*u)*np.exp(-u*26))[:len(w[i:i+n])]*(.5+R.random()*.5)
save('drip',loop(w),.45)
