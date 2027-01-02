// ---------------------------------------------------------------- ήχος, όλος από μαθηματικά, πάνω στον ίδιο χρόνο με την εικόνα
function score(ac,out,T0){ const sr=ac.sampleRate; let sd=11; const R=()=>{sd=(sd*16807)%2147483647;return sd/2147483647};
  const buf=(s,f)=>{const b=ac.createBuffer(1,Math.ceil(s*sr),sr),d=b.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=f(i/sr,i);return b};
  const G=(v,to)=>{const g=ac.createGain();g.gain.value=v;g.connect(to);return g}, F=(ty,f,q,to)=>{const b=ac.createBiquadFilter();b.type=ty;b.frequency.value=f;b.Q.value=q;b.connect(to);return b}, P=(x,to)=>{if(!ac.createStereoPanner)return to;const p=ac.createStereoPanner();p.pan.value=x;p.connect(to);return p};
  const play=(b,t,to,rate=1)=>{const s=ac.createBufferSource();s.buffer=b;s.playbackRate.value=rate;s.connect(to);s.start(T0+t);return s};
  const env=(g,pts)=>{g.gain.setValueAtTime(pts[0][1],T0+pts[0][0]);for(const[t,v]of pts.slice(1))g.gain.linearRampToValueAtTime(v,T0+t)};
  const lim=ac.createDynamicsCompressor();lim.threshold.value=-8;lim.ratio.value=8;lim.attack.value=.003;lim.release.value=.18;lim.connect(out); const mas=G(.9,lim);
  env(mas,[[0,0],[.6,.9],[11.6,.9],[12,0]]);
  // ο διάδρομος: μακριά, πέτρινη ουρά
  const ir=ac.createBuffer(2,sr*2.6,sr);for(let c=0;c<2;c++){const d=ir.getChannelData(c);let lp=0;for(let i=0;i<d.length;i++){const t=i/sr,a=Math.exp(-t*2.7)*(t<.012?t/.012:1);const k=.55*Math.exp(-t*1.6)+.05;lp+=(R()*2-1-lp)*k;d[i]=lp*a}for(const[t,v]of[[.017,.5],[.031,.4],[.052,.34],[.078,.26],[.121,.2]])d[Math.floor((t+c*.0013)*sr)]+=v*.5}
  const rv=ac.createConvolver();rv.buffer=ir;rv.connect(G(.55,mas)); const both=(w,to)=>{const g=G(1,to);g.connect(G(w,rv));return g};
  const noise=buf(4,()=>R()*2-1), brown=(()=>{let y=0;return buf(6,()=>{y=(y+(R()*2-1)*.02)*.998;return y*3.2})})();
  // κουδούνι: δύο καμπανάκια, ένα σφυράκι που χτυπάει εναλλάξ 21 φορές το δευτερόλεπτο
  const strike=(f0)=>buf(1.1,t=>{let s=0;for(const[r,a,d]of[[1,.5,5.5],[1.004,.3,5],[2.41,.42,8],[3.93,.30,11],[5.38,.22,15],[7.6,.10,24]])s+=a*Math.sin(6.28318*f0*r*t)*Math.exp(-t*d);return s*(1-Math.exp(-t*2500))+(t<.004?(R()*2-1)*.35*(1-t/.004):0)});
  const g1=strike(842),g2=strike(1063), bell=both(.55,P(.38,mas)), bg=G(.27,bell);
  for(const[s,e]of RING)for(let q=0,n=0;s+q<e-.01;q+=1/21,n++){const k=q%1;if(k<.38||(k>.52&&k<.90))play(n%2?g2:g1,s+q,G(.75+.35*R(),bg),.996+.008*R())}
  // κομμένο κουδούνι: μια παλάμη πάνω στο μέταλλο
  const cut=buf(.12,t=>Math.sin(6.283*190*t)*Math.exp(-t*60)+(R()*2-1)*Math.exp(-t*120)*.5); play(cut,RING[2][1],G(.5,both(.5,P(.35,mas))));
  // λάμπες: ένα «τινκ» η καθεμία όταν ανάβει, ένας βαρύς διακόπτης όταν σβήνει
  const tink=buf(.35,t=>(Math.sin(6.283*3100*t)*.35+Math.sin(6.283*4730*t)*.2+Math.sin(6.283*7200*t)*.1)*Math.exp(-t*26)+(R()*2-1)*Math.exp(-t*400)*.5), clunk=buf(.6,t=>Math.sin(6.283*(62+38*Math.exp(-t*30))*t)*Math.exp(-t*11)*.9+(R()*2-1)*Math.exp(-t*90)*.30);
  RING.forEach(([s],k)=>{for(let i=0;i<8;i++){const far=1/(1+i*.34);const g=both(.5+i*.16,P(-.05,mas));play(tink,s+.10+i*.105+(i%3)*.018,G(.11*far,g),1+.05*R());play(clunk,LIT[k]+(7-i)*(k==2?.062:.110),G((k==2?.60:.46)*far,F('lowpass',900*far+260,.5,g)),.92+.12*R())}});
  // βουητό από τα φωτιστικά όσο είναι αναμμένα
  const hum=G(0,both(.25,mas)); for(const[f,a]of[[100,.5],[200,.34],[300,.16],[400,.10],[700,.03]]){const o=ac.createOscillator();o.frequency.value=f*1.0006;o.connect(G(a,hum));o.start(T0);o.stop(T0+12)} const H=[[0,0]];RING.forEach(([s],k)=>H.push([s+.1,0],[s+.9,.030],[LIT[k],.030],[LIT[k]+.55,0])); env(hum,H);
  // αέρας του ορόφου και κάτι πολύ χαμηλό που μεγαλώνει
  const air=play(brown,0,F('lowpass',240,.4,G(.030,mas)));air.loop=true; const hiss=play(noise,0,F('bandpass',620,.6,G(.006,mas)));hiss.loop=true;
  const sub=G(0,mas);for(const[f,a]of[[41,.26],[43.3,.22],[61.7,.16],[123,.03]]){const o=ac.createOscillator();o.frequency.value=f;o.frequency.linearRampToValueAtTime(f*.86,T0+12);o.connect(G(a,sub));o.start(T0);o.stop(T0+12)} env(sub,[[0,.03],[3.9,.04],[4.8,.20],[5.35,.06],[6.9,.06],[7.7,.34],[8.27,.38],[8.33,.0],[9.2,.05],[9.9,.30],[10.16,.34],[10.3,.14],[12,.24]]);
  // σταγόνες
  const drop=buf(.5,t=>Math.sin(6.283*(1180*t+620*t*t*6))*Math.exp(-t*26)*.7+Math.sin(6.283*(560*t+900*t*t*4))*Math.exp(-t*34)*.5);for(const h of[1.15,4.98,8.52])play(drop,h,G(.13,both(1.3,P(-.1,mas))),.97+.06*R());
  // η καρέκλα που πέφτει
  const knock=buf(.5,t=>(Math.sin(6.283*138*t)*.7+Math.sin(6.283*331*t)*.35+Math.sin(6.283*612*t)*.2)*Math.exp(-t*24)+(R()*2-1)*Math.exp(-t*130)*.4);FALL.forEach(f=>{const g=F('lowpass',1900,.5,both(.9,P(-.25,mas)));play(knock,f+.34,G(.42,g));play(knock,f+.47,G(.17,g),1.13);play(knock,f+.54,G(.08,g),1.2)});
  // οι αρθρώσεις του, όταν γέρνει να ακούσει: ξερά κρακ
  const crk=buf(.05,t=>(R()*2-1)*Math.exp(-t*240)+Math.sin(6.283*910*t)*Math.exp(-t*130)*.5);const cg=both(.9,P(-.1,mas));let tt=7.50;while(tt<8.14){play(crk,tt,G(.05+.11*R(),cg),.6+.5*R());tt+=.022+.05*R()}
  // δάχτυλα πάνω στον βακελίτη, σήκωμα, σπιράλ
  const tap=buf(.09,t=>Math.sin(6.283*1540*t)*Math.exp(-t*95)*.6+Math.sin(6.283*620*t)*Math.exp(-t*70)*.5+(R()*2-1)*Math.exp(-t*500)*.4);const pg=both(.35,P(.36,mas));[9.99,10.045,10.10,10.155,10.17].forEach((t,i)=>play(tap,t,G(.17+.05*i,pg),.9+.08*i));play(tap,10.50,G(.34,pg),.62);play(cut,10.535,G(.42,pg),1.5);play(tap,10.56,G(.2,pg),1.15);
  for(let i=0;i<9;i++)play(tap,10.75+i*.065+R()*.02,G(.020+.012*R(),pg),1.9+.6*R());
  // η ανοιχτή γραμμή: τρίξιμο και μια ανάσα που δεν είναι δική σου
  const line=F('bandpass',1100,.55,F('lowpass',3000,.7,G(1,P(.1,mas)))), ln=play(noise,0,G(0,line));ln.loop=true;
  const br=G(0,line);play(noise,0,br).loop=true;env(br,[[0,0],[10.9,0],[11.0,.012],[11.42,.085],[11.5,.02],[11.58,.012],[11.9,.06],[12,.0]]);
  for(let t=10.62;t<11.95;t+=.03+.11*R())play(crk,t,G(.020+.03*R(),line),2+R());
}
