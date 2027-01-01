#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
out vec4 O;
uniform vec2 uRes,uJit; uniform float uT,uSeed,uFov; uniform vec3 uCam; uniform mat3 uCamM;
uniform float uLamp[8]; uniform float uBulb,uEnd,uSide,uSpill,uFront,uTilt,uFall,uHandMode,uHandOn,uHR,uCoil,uMist,uBreath; uniform vec4 uFig; uniform vec2 uDrop; uniform vec3 uHS,uC0,uC1,uC2; uniform vec4 uHA[21],uHB[21]; uniform int uSteps,uQ;
uniform sampler2D uA,uB,uTxt,uLab;
const float W=1.3,H=2.9,ZE=24.,PZ=1.28,PY=1.47,PI=3.14159265;
const vec3 WARM=vec3(1.,.71,.43),COLD=vec3(.33,.66,.80),AMB=vec3(1.,.42,.10);
float sat(float x){return clamp(x,0.,1.);} float ss(float a,float b,float x){x=sat((x-a)/(b-a));return x*x*(3.-2.*x);}
float h11(float p){p=fract(p*.1031);p*=p+33.33;p*=p+p;return fract(p);} float h21(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float smax(float a,float b,float k){return -smin(-a,-b,k);}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float rbox(vec3 p,vec3 b,float r){return box(p,b-r)-r;}
float cap(vec3 p,vec3 a,vec3 b,float r){vec3 q=p-a,d=b-a;return length(q-d*sat(dot(q,d)/dot(d,d)))-r;}
float cone(vec3 p,vec3 a,vec3 b,float r1,float r2){vec3 q=p-a,d=b-a;float h=sat(dot(q,d)/dot(d,d));return length(q-d*h)-mix(r1,r2,h);}
float ell(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0<1e-4?-min(r.x,min(r.y,r.z)):k0*(k0-1.)/k1;}
float cylz(vec3 p,float r,float h){vec2 d=abs(vec2(length(p.xy),p.z))-vec2(r,h);return min(max(d.x,d.y),0.)+length(max(d,0.));}
float torx(vec3 p,float R,float r){return length(vec2(length(p.yz)-R,p.x))-r;}
float healZ(float z){return ss(2.2,-2.2,z-uFront);}
vec2 U(vec2 a,float d,float id){return d<a.x?vec2(d,id):a;}
vec3 toPhone(vec3 p){return vec3(PZ-p.z,p.y-PY,W-p.x);}

// ---- τηλέφωνο
float handset(vec3 q){
  q-=vec3(-.10,.012,.104)+uHS; q.yx=rot(uHR)*q.yx; float y=abs(q.y);
  vec3 a=q; a.z-=.016*(1.-y*y*95.); float d=(length(vec2(a.x,a.z*1.25))-.0165-.004*ss(.02,.09,y)); d=max(d*.85,y-.095);
  float k=max(abs(a.x)-.004,abs(a.z-.014)-.003); d=smin(d,max(k,y-.07),.004);
  vec3 c=vec3(q.x,y-.103,q.z+.008); c.zy=rot(.22)*c.zy; float r=.027+.010*ss(.012,-.030,c.z); float cu=cylz(c,r,.030)-.004; cu=max(cu,-(cylz(c+vec3(0,0,.036),.027,.006)));
  d=smin(d,cu,.012); return d;
}
float cord(vec3 q){
  vec3 lo=min(uC0,min(uC1,uC2))-.05,hi=max(uC0,max(uC1,uC2))+.05; float b=box(q-(lo+hi)*.5,(hi-lo)*.5); if(b>.05) return b+.02;
  float bt=0.,bd=1e9; for(int i=0;i<=14;i++){float t=float(i)/14.;vec3 c=mix(mix(uC0,uC1,t),mix(uC1,uC2,t),t)-q;float d=dot(c,c);if(d<bd){bd=d;bt=t;}}
  vec3 A=uC1-uC0,B=uC2-2.*uC1+uC0; for(int i=0;i<3;i++){vec3 c=uC0+bt*(2.*A+bt*B)-q,d=2.*(A+bt*B);bt=sat(bt-dot(c,d)/(dot(d,d)+2.*dot(c,B)));}
  vec3 c=uC0+bt*(2.*A+bt*B),T=normalize(A+bt*B),N=normalize(cross(T,vec3(.3,.1,1.))),K=cross(T,N),d=q-c; float L=length(uC1-uC0)+length(uC2-uC1); L=.5*(L+length(uC2-uC0));
  float turns=70.,ph=atan(dot(d,K),dot(d,N))-bt*turns*2.*PI; ph-=2.*PI*floor(ph/(2.*PI)+.5); float pitch=L/turns; float r=length(d-T*dot(d,T)); float R=uCoil;
  return max((length(vec2(r-R,ph/(2.*PI)*pitch*cos(atan(pitch,6.28*R))))-.0031)*.6,abs(dot(d,T))-.008);
}
vec2 phone(vec3 q,vec2 R){
  float bb=box(q-vec3(0,0,.06),vec3(.165,.235,.075)); if(bb<.06){
    float d=rbox(q-vec3(0,0,.052),vec3(.155,.225,.040),.016); d=smax(d,-(box(q-vec3(-.10,0,.104),vec3(.034,.165,.016))-.006),.008); R=U(R,d,20.);
    d=rbox(q-vec3(.045,.0,.094),vec3(.094,.195,.006),.005); R=U(R,d,21.);
    vec3 k=q-vec3(.045,-.035,.104); vec2 id=clamp(floor(k.xy/vec2(.050,.046)+vec2(.5,.5)),vec2(-1,-1.),vec2(1,2.)); k.xy-=id*vec2(.050,.046); R=U(R,rbox(k,vec3(.0185,.0155,.009),.005)*.9,22.);
    R=U(R,rbox(q-vec3(.028,.137,.100),vec3(.055,.017,.003),.002),23.); R=U(R,rbox(q-vec3(.045,-.155,.100),vec3(.046,.022,.003),.002),27.);
    vec3 b=q-vec3(.114,.165,.100); R=U(R,max(length(vec2(length(b.xy)-.0155,b.z))-.0042,-b.z),23.); R=U(R,length(b-vec3(0,0,-.001))-.0132,24.);
    for(int i=-1;i<2;i+=2){vec3 c=q-vec3(-.10,.012+float(i)*.062,.088); float h=rbox(c-vec3(0,0,.0),vec3(.022,.008,.020),.004); h=max(h,-(length(vec2(c.x,c.z-.022))-.0175)); R=U(R,h,23.);}
    vec3 s=q-vec3(.045,0,.100); s.xy=abs(s.xy)-vec2(.084,.184); R=U(R,length(s)-.0052,23.);
  } else R=U(R,bb,20.);
  float hb=length(q-(vec3(-.10,.012,.104)+uHS))-.16; if(hb<.05) R=U(R,handset(q),25.); else R=U(R,hb,25.);
  R=U(R,cord(q),26.); return R;
}
// ---- χέρι
vec2 hand(vec3 q,vec2 R){
  if(uHandOn<.5) return R; vec3 a=uHA[20].xyz,b=uHB[20].xyz; float bb=min(cap(q,a,b,.07),length(q-uHA[4].xyz-vec3(.03,0,0))-.19); if(bb>.06) return U(R,bb,40.);
  float d=1e9; for(int i=0;i<19;i++){ float c=cone(q,uHA[i].xyz,uHB[i].xyz,uHA[i].w,uHB[i].w); d=smin(d,c,i<4?.020:(i<18?.0075:.016)); }
  for(int i=4;i<16;i++){ vec3 k=q-uHA[i].xyz; d=smin(d,length(k)-uHA[i].w*1.16,.010); }
  float u=dot(q-a,normalize(b-a)); d=smin(d,cone(q,a,b,uHA[20].w,uHB[20].w),.012); d=smin(d,cone(q,uHA[19].xyz,uHB[19].xyz,uHA[19].w,uHB[19].w),.010);
  vec3 ax=normalize(b-a),e1=normalize(cross(ax,vec3(0,0,1))),e2=cross(ax,e1); float an=atan(dot(q-a,e1),dot(q-a,e2)); d+=ss(.02,.12,u)*(.0024*sin(an*5.+u*7.)+.0010*sin(an*11.-u*19.))-.0006*sin(q.x*330.+q.y*120.)*sin(q.y*260.+q.z*210.);
  return U(R,d*.78,40.);
}
// ---- άνθρωπος και εκείνο
vec2 human(vec3 p){
  p.x-=.010*sin(uBreath*.7)+.018*ss(.8,1.5,p.y); float s=1.+.007*sin(uBreath);
  float y=p.y,an=atan(p.x,p.z),ax=abs(p.x); vec3 m=vec3(ax,p.yz);
  float r=mix(.128,.205,ss(1.02,.44,y)); r=mix(r,.142,ss(1.05,1.25,y)*.9); r*=mix(1.,.35,ss(1.27,1.46,y));
  float body=length(vec2(p.x,p.z*mix(1.35,1.55,ss(.6,1.1,y))))-r*s; float fl=ss(1.04,.55,y); body+=.014*fl*sin(an*8.+sin(y*4.)*1.3)+.0035*sin(y*46.+p.x*19.+sin(p.x*30.))*ss(.20,.0,abs(y-1.07)); body=max(body*.60,max(.43+.012*sin(an*4.)-y,y-1.47));
  float sh=cone(m,vec3(.02,1.425,.012),vec3(.158,1.360,.010),.046,.056); body=smin(body,sh,.075); body=smin(body,max(abs(length(vec2(p.x,p.z*1.45))-.134)-.006,abs(y-1.065)-.018),.006);
  float sd=p.x<0.?0.:1.; vec3 el=mix(vec3(.212,1.095,.045),vec3(.205,1.10,.06),sd),wr=mix(vec3(.190,.865,-.030),vec3(.080,1.00,-.165),sd);
  float arm=smin(cone(m,vec3(.166,1.355,.01),el,.053,.043),cone(m,el,wr,.045,.036),.025); arm+=.0035*sin(y*70.+p.z*40.+sin(p.x*60.))*ss(.10,.02,length(m-el));
  float coat=smin(body,arm,.022); coat-=.006*ss(.0,.006,.052+(y-1.25)*.22-ax)*step(p.z,0.)*ss(1.20,1.22,y)*ss(1.43,1.41,y); coat+=.007*ss(.010,.0,abs(p.x-.012))*step(p.z,0.)*step(y,1.24);
  vec2 R=vec2(coat*.85,30.);
  vec3 hp=p-vec3(.0,1.585,-.018); hp.xy=rot(.07)*hp.xy; float hx=abs(hp.x); float h=ell(hp-vec3(0,.012,.008),vec3(.066,.088,.080)); h=smin(h,ell(hp-vec3(0,-.060,-.028),vec3(.038,.040,.040)),.045); h=smin(h,cap(p,vec3(0,1.40,.018),vec3(0,1.53,.004),.040),.025); h=smin(h,ell(hp-vec3(0,-.008,-.083),vec3(.010,.022,.014)),.016);
  h=smax(h,-(length(vec3(hx,hp.yz)-vec3(.028,.014,-.096))-.019),.018); R=U(R,h*.9,31.);
  float ha=ell(hp-vec3(0,.026,.022),vec3(.077,.088,.086)); ha=smax(ha,-(ell(hp-vec3(.006,-.025,-.085),vec3(.054,.088,.070))),.014); ha=smin(ha,ell(hp-vec3(0,-.012,.095),vec3(.044,.042,.038)),.022); ha+=.0020*sin(hp.x*210.+hp.y*90.+hp.z*40.); R=U(R,ha*.8,32.);
  vec3 hw=mix(vec3(.186,.800,-.045),vec3(.045,1.015,-.195),sd); float hd=ell(m-hw,mix(vec3(.018,.056,.030),vec3(.036,.030,.022),sd)); R=U(R,hd,31.);
  float lg=cone(m,vec3(.062,.55,0),vec3(.058,.10,.012),.050,.032); R=U(R,lg,33.); R=U(R,max(ell(m-vec3(.060,.035,-.040),vec3(.036,.045,.108)),-y),34.);
  // σημειωματάριο κρατημένο στο στήθος
  vec3 cb=p-vec3(.055,1.10,-.185); cb.yz=rot(-.25)*cb.yz; cb.xy=rot(.12)*cb.xy; R=U(R,rbox(cb,vec3(.088,.122,.006),.004),39.); return R;
}
float arm3(vec3 p,vec3 s,vec3 e,vec3 w,vec3 fd,vec3 sd,float cu){ // ώμος, αγκώνας, καρπός, κατεύθυνση δαχτύλων
  float d=cone(p,s,e,.040,.023); d=smin(d,length(p-e)-.028,.03); d=smin(d,cone(p,e,w,.031,.0145),.018); d=smin(d,cone(p,mix(e,w,.08)+sd*.022,mix(e,w,.95)+sd*.010,.012,.009),.010); d=smin(d,length(p-w)-.022,.02);
  vec3 up=cross(fd,sd); for(int i=0;i<4;i++){float f=float(i)-1.5;vec3 k=w+fd*(.135-.010*f*f)+sd*f*.029,j=k+fd*(.165-.010*f*f)+sd*f*.024+up*(.045+cu),t=j+fd*(.190-.03*abs(f))+sd*f*.014-up*(.085+cu*.6); d=smin(d,cone(p,w,k,.0125,.010),.018); d=min(d,smin(cone(p,k,j,.0115,.0075),length(p-k)-.0145,.008)); d=min(d,smin(cone(p,j,t,.0080,.0018),length(p-j)-.0115,.008));}
  vec3 tj=w+fd*.055-sd*.062+up*.02; d=smin(d,cone(p,w,tj,.012,.0095),.012); d=min(d,cone(p,tj,tj+fd*.10-sd*.020-up*.03,.0095,.002)); return d; }
vec2 thing(vec3 p){
  float y=p.y; float br=.006*sin(uBreath*.6);
  // σπονδυλική στήλη: λεκάνη στραβά, θώρακας μπροστά, σκυμμένο
  vec3 s0=vec3(.035,1.16,.05),s1=vec3(-.02,1.44,.10),s2=vec3(.0,1.78,.035); vec3 ch=p-vec3(-.012,1.585+br,.020); ch.xy=rot(-.10)*ch.xy; ch.x/=mix(.72,1.12,ss(-.22,.12,ch.y));
  float d=smin(cone(p,s0,s1,.078,.070),cone(p,s1,s2,.070,.066),.03); float rb=ell(ch,vec3(.172,.262,.135)); rb=smax(rb,-ell(ch-vec3(0,-.21,-.105),vec3(.105,.125,.085)),.05); rb+=.0060*sin((ch.y+abs(ch.x)*.55)*98.)*ss(.01,.045,abs(ch.x))*ss(.20,.10,abs(ch.y)); d=smin(d,rb,.045);
  vec3 pv=p-s0; pv.xy=rot(.12)*pv.xy; d=smin(d,smax(ell(pv-vec3(0,-.015,-.005),vec3(.112,.095,.075)),-ell(pv-vec3(0,.085,-.07),vec3(.070,.055,.06)),.04),.06);
  for(int i=0;i<6;i++){float f=float(i)/5.; vec3 v=mix(mix(s0,s1,f),mix(s1,s2,f),f)+vec3(0,0,.060); d=smin(d,length(p-v)-.017,.02);}
  // ώμοι: ο ένας ψηλά, ο άλλος πεσμένος
  vec3 shL=vec3(-.250,1.850+br,.020),shR=vec3(.235,1.715+br,-.010); d=smin(d,cone(p,vec3(-.02,1.755,-.055),shL,.017,.036),.04); d=smin(d,cone(p,vec3(.02,1.745,-.055),shR,.017,.036),.04); d=smin(d,cone(p,vec3(0,1.74,.07),shL,.055,.038),.07); d=smin(d,cone(p,vec3(0,1.72,.07),shR,.055,.036),.07);
  float k=uTilt*2.2; // το χέρι που ψάχνει τον τοίχο
  vec3 eL=mix(vec3(-.47,1.33,.10),vec3(-.70,1.62,.02),sat(k)),wL=mix(vec3(-.42,.80,-.13),vec3(-1.05,1.90,-.17),sat(k)); vec3 fL=normalize(mix(vec3(.02,-1.,-.10),vec3(-.28,.93,-.25),sat(k))),sL=normalize(cross(fL,normalize(mix(vec3(-1.,0,.25),vec3(-1.,-.25,.1),sat(k)))));
  float a=arm3(p,shL,eL,wL,fL,sL,.02); vec3 fR=normalize(vec3(-.05,-1.,-.16)); a=min(a,arm3(p,shR,vec3(.40,1.17,.085),vec3(.315,.66,-.17),fR,normalize(cross(fR,vec3(1.,0,.3))),.035)); d=smin(d,a,.022);
  // πόδια: γυρισμένα γόνατα, το ένα μπροστά
  float lg=1e9; for(int i=0;i<2;i++){ float q=i==0?-1.:1.; vec3 hp=s0+vec3(.075*q,-.03-.012*q,0.),kn=i==0?vec3(-.150,.62,-.135):vec3(.175,.60,.060),an=i==0?vec3(-.095,.095,.055):vec3(.135,.10,.190); float l=cone(p,hp,kn,.058,.026); l=smin(l,length(p-kn-vec3(0,0,-.006))-.031,.03); l=smin(l,cone(p,kn,an,.036,.017),.02); l=smin(l,cone(p,mix(kn,an,.06)+vec3(0,0,.028),mix(kn,an,.6)+vec3(0,0,.020),.019,.010),.02); l=smin(l,length(p-an)-.022,.015); vec3 to=an+vec3(.02*q,-.075,-.175); l=smin(l,cone(p,an,to,.019,.010),.02); l=smin(l,cone(p,an,an+vec3(0,-.07,.045),.017,.016),.015); for(int j=-1;j<2;j++) l=min(l,cone(p,mix(an,to,.72),to+vec3(float(j)*.032,-.008,-.065),.010,.003)); lg=min(lg,l); } d=smin(d,lg,.035);
  // λαιμός: καλώδια και τένοντες που ανεβαίνουν και κρεμάνε το κεφάλι
  float tl=uTilt; vec3 hc=vec3(.10*sin(tl)-.01,2.27-.07*tl,-.06); vec3 n0=vec3(.0,1.76,.04),n1=vec3(-.02,2.06,.20),n2=hc+vec3(0,.02,.075); float tt=sat((y-1.74)/.54); vec3 nc=mix(mix(n0,n1,tt),mix(n1,n2,tt),tt); float nk=length((p-nc)*vec3(1.,.55,1.))-mix(.052,.030,tt); nk=max(nk*.8,max(1.70-y,y-2.36)); float na=atan(p.x-nc.x,p.z-nc.z); nk+=.0075*sin(na*6.+y*9.); d=smin(d,nk,.035);
  d+=.0028*sin(p.x*61.+y*23.)*sin(y*41.+p.z*47.)+.0012*sin(p.x*170.+y*40.);
  { vec3 b0=mix(shL,eL,.55),b1=mix(eL,wL,.35),b2=vec3(.335,1.13,.07); for(int i=2;i<5;i++){ float f=float(i); vec3 c0=i==0?b0:i==1?eL:i==2?b1:i==3?b2:vec3(-.10,1.36,-.02); float L=(i<3?.34:.22)+.16*h11(f+4.); float w=(c0.y-y)/L; vec2 o=p.xz-c0.xz-vec2(.03*sin(w*3.+f*2.+uT*.8)*w,.02*w); float wd=mix(i<3?.010:.026,.003,sat(w))*(1.+.35*sin(y*60.+f)); float st=max(max(abs(o.x)-wd,abs(o.y)-.004),max(-w-.05,w-1.)*L); d=smin(d,st*.7,.016); } }
  vec2 R=vec2(d*.70,35.);
  vec3 q=p-hc; q.xy=rot(tl+.10)*q.xy; q.yz=rot(-.20)*q.yz; q.xz=rot(1.12-.25*tl)*q.xz; q/=1.38; q.z=-q.z; float yy=abs(q.y);
  float hn=cone(vec3(q.x,yy,q.z),vec3(0,0,-.060),vec3(0,.235,.008),.031,.045); vec3 c=vec3(q.x,yy-.232,q.z+.004); c.yz=rot(.24)*c.yz; float pr=mix(.046,.112,ss(0.,.085,c.z)); float cu=max((length(c.xy)-pr)*.8,abs(c.z-.052)-.062); cu=smin(cu,length(vec2(length(c.xy)-.106,c.z-.112))-.0095,.006);
  cu=max(cu,-(cylz(c-vec3(0,0,.125),.093,.030))); hn=smin(hn,cu,.02); float md=1e9; float ca=atan(c.x,c.y);
  if(q.y<0.){ hn=max(hn,-ell(c-vec3(0,0,.085),vec3(.074,.064,.085))); hn=max(hn,-(length(c-vec3(.075,-.075,.12))-.038)); float ia=(floor(ca/(2.*PI)*18.)+.5)/18.*2.*PI; float jt=h11(ia*7.); vec3 t=vec3(c.x*cos(ia)-c.y*sin(ia),c.x*sin(ia)+c.y*cos(ia),c.z); md=ell(t-vec3(0,.060-.004*jt,.088),vec3(.0085,.020+.006*jt,.0085)); }
  else { vec2 g=mod(c.xy+.012,.024)-.012; if(length(c.xy)<.08) hn=max(hn,-max(length(g)-.0068,.07-c.z)); }
  R=U(R,hn*1.1,36.); R=U(R,md*1.1,37.);
  // ό,τι κρέμεται από πάνω του: σπειροειδές καλώδιο από το σβέρκο, λωρίδες στα χέρια
  for(int i=0;i<4;i++){ float f=float(i); vec3 c0=i<2?vec3(.05-.1*f,1.80,.14):(i==2?vec3(.335,1.16,.08):vec3(.05,1.10,-.02)); float L=i<2?1.15+.35*f:(i==2?.42:.50); float w=(c0.y-y)/L; vec2 xz=c0.xz+vec2(.10*sin(w*3.+f*2.),.05*cos(w*4.))*w+vec2(.012*sin(uT*.9+f)*w*w,0.); float cb=length(p.xz-xz)-(i<2?.0055:.0042); R=U(R,max(cb*.7,max(-w,w-1.)*L),38.); }
  return R;
}
vec2 figure(vec3 p,vec2 R){
  if(uFig.w<.5) return R; vec3 q=p-vec3(uFig.x,0,uFig.y); float bb=uFig.z<.02?max(length(q.xz)-.34,q.y-1.85):max(box(q-vec3(-.25,1.35,0.),vec3(.98,1.40,.42)),-10.); if(bb>.15) return U(R,bb,30.);
  if(uFig.z<.02) {vec2 h=human(q);return U(R,h.x,h.y);} vec2 t=thing(q); if(uFig.z>.98) return U(R,t.x,t.y); vec2 h=human(q); float d=mix(h.x,t.x,uFig.z); return U(R,d*.7,uFig.z<.5?h.y:t.y);
}
// ---- έπιπλα
vec2 props(vec3 p,vec2 R){
  vec3 c=p-vec3(-.86,0,6.15); float b=length(c-vec3(0,.4,0))-.75; if(b>.1) R=U(R,b,50.); else {
    float hh=uFall; c.xz=rot(.35+hh*1.5)*c.xz; c-=vec3(0.,.02*hh,-.28*hh*.6); c.y-=.20*sin(hh*PI*.5)*1.; c.yz=rot(-hh*PI*.5)*c.yz; c.z*=-1.; float ax=abs(c.x); vec3 m=vec3(ax,c.yz);
    float s=rbox(c-vec3(0,.45,0),vec3(.20,.014,.19),.012); vec3 k=c-vec3(0,.72,.21+.03*0.); k.z-=.25*c.x*c.x*-1.; k.z-= (c.y-.72)*.12; s=min(s,rbox(k,vec3(.19,.085,.009),.008)); R=U(R,s*.85,50.);
    float l=cap(m,vec3(.17,.44,-.15),vec3(.19,.01,-.20),.0105); l=min(l,cap(m,vec3(.17,.44,.15),vec3(.19,.01,.20),.0105)); l=min(l,cap(m,vec3(.17,.44,.16),vec3(.17,.80,.215),.0105)); l=min(l,cap(vec3(ax,c.y,abs(c.z)),vec3(.181,.2,-.18),vec3(.181,.2,.18),.008)); l=min(l,cap(vec3(c.x,c.y,abs(c.z)),vec3(-.17,.41,.15),vec3(.17,.41,.15),.008)); R=U(R,l,51.); }
  c=p-vec3(.93,0,3.72); b=max(length(c.xz)-.50,c.y-1.50); if(b>.08) R=U(R,b,52.); else {
    float y=c.y; float pot=max(length(c.xz)-mix(.115,.155,sat(y/.30)),abs(y-.15)-.15); pot=min(pot,max(abs(length(c.xz)-.160)-.012,abs(y-.285)-.022)); pot=max(pot,-max(length(c.xz)-.140,.265-y)); pot=min(pot,max(length(c.xz)-.141,abs(y-.25)-.012)); R=U(R,pot*.9,52.);
    float g=healZ(3.72); vec3 st=c; st.x+=.05*sin(y*4.)*(1.-g*.5)+(1.-g)*.10*ss(.4,1.1,y); st.z+=.03*cos(y*5.); float stem=max(length(st.xz)-mix(.016,.008,sat(y)),abs(y-.66)-mix(.36,.44,g)); R=U(R,stem*.8,54.);
    float lf=1e9; for(int i=0;i<11;i++){ float f=float(i); float a=f*2.4; vec3 o=st-vec3(0,.50+f*.060,0); o.xz=rot(a)*o.xz; float dr=mix(-1.25,.62-f*.02,g); o.xy=rot(-dr)*o.xy; float L=mix(.45+.25*h11(f),1.,g)*mix(.20,.155,f/11.); if(g<.5&&h11(f+3.)>.45) continue; o.x-=L+.03; o.y+=min(o.x*o.x,.16)*1.1; float w=.36*L*(1.-.25*o.x/L); w*=mix(.45,1.,g); lf=min(lf,max(ell(o,vec3(L,.0055,w)),length(o.xz)-L*1.1)); lf=min(lf,cap(o,vec3(-L-.03,0,0),vec3(-L*.8,0,0),.004)); } R=U(R,lf*.6,53.); }
  return R;
}
vec2 map(vec3 p){
  vec2 R=vec2(1e3,0.); float ax=abs(p.x); float i3=floor(p.z/3.+.5); vec3 q=vec3(W-ax,p.y,p.z-3.*i3);
  R=U(R,rbox(q-vec3(0,1.45,0),vec3(.055,1.5,.14),.008),10.);
  float r=1e3; vec3 dq=vec3(W-ax,p.y,0.); float per=6.,zo=p.x<0.?4.5:7.5; float dc=p.z-zo-per*floor((p.z-zo)/per+.5); bool dz=abs(dc)<.56&&p.z>3.4&&p.z<22.;
  r=rbox(vec3(dq.x,p.y-.985,0.),vec3(.022,.050,1.),.006); if(p.z>3.4) r=max(r,.56-abs(dc)); R=U(R,r,11.); r=rbox(vec3(dq.x,p.y-.05,0.),vec3(.014,.06,1.),.005); if(p.z>3.4) r=max(r,.56-abs(dc)); R=U(R,r,17.);
  if(p.z>2.9&&p.z<22.){ vec2 f=vec2(abs(dc),p.y-1.06); float o=max(abs(f.x)-.56,abs(f.y)-1.12),n=max(abs(f.x)-.485,f.y-1.045); r=max(max(o,-n),abs(dq.x)-.032); R=U(R,r*.95,16.);}
  if(p.z>3.4&&p.z<17.){ float zo2=p.x<0.?7.5:4.5; float fc=zo2+6.*floor((p.z-zo2)/6.+.5); vec3 f=vec3(W-ax,p.y-1.60,p.z-fc); float g=healZ(fc); float rr=(h11(fc)<.5?-1.:1.)*.24*(1.-g); f.yz-=vec2(.19,0.); f.yz=rot(rr)*f.yz; f.yz+=vec2(.19,0.); f.x-=.016+.03*(1.-g)*ss(-.2,.2,f.y); R=U(R,rbox(f,vec3(.012,.215,.300),.004),59.); }
  // χαρτί με τα εσωτερικά, δίπλα στο τηλέφωνο
  if(p.z<1.3&&p.x>.9){ float g=healZ(.9); vec2 k=vec2(.9325-p.z,p.y-1.446); float cu=.004+(1.-g)*(.030*ss(.02,-.13,k.y)*ss(-.02,.09,k.x)+.006*sin(k.y*40.)*ss(.10,-.10,k.y))+.004*ss(.10,-.13,k.y); R=U(R,box(vec3(W-p.x-cu,k),vec3(.0008,.0925,.131))*.55,29.); R=U(R,length(vec3(W-p.x-.008,k-vec2(0.,.118)))-.0055,23.); }
  // σωλήνες
  float z15=p.z-1.5*floor(p.z/1.5+.5); float sag=.01*sin(p.z*1.3);
  r=length(vec2(p.x-1.11,p.y-2.66-sag))-.050; r=min(r,max(length(vec2(p.x-1.11,p.y-2.66-sag))-.066,abs(z15)-.018)); R=U(R,r,12.); r=length(vec2(p.x-1.20,p.y-2.49))-.032; r=min(r,max(length(vec2(p.x-1.20,p.y-2.49))-.044,abs(z15-.3)-.012)); R=U(R,r,13.);
  r=length(vec2(p.x+1.17,p.y-2.68))-.042; r=min(r,max(length(vec2(p.x+1.17,p.y-2.68))-.056,abs(z15+.2)-.015)); R=U(R,r,13.); r=length(vec2(p.x+1.24,p.y-2.55+.02*sin(p.z*2.1)))-.011; R=U(R,r,55.); r=length(vec2(p.x+1.235,p.y-2.52+.03*sin(p.z*2.1+1.)))-.009; R=U(R,r,55.);
  vec3 v=p-vec3(-1.19,0,3.42); r=length(v.xz)-.045; r=min(r,max(length(v.xz)-.064,abs(mod(v.y,.9)-.45)-.02)); R=U(R,r,12.); v-=vec3(.13,1.32,0); r=torx(v,.095,.0095); float va=mod(atan(v.z,v.y),2.*PI/5.)-PI/5.; float vr=length(v.yz); r=min(r,max(length(vec2(vr*sin(va),v.x))-.006,vr-.095)); r=min(r,cap(v,vec3(-.1,0,0),vec3(.012,0,0),.013)); R=U(R,r,56.);
  // φωτιστικά
  float li=clamp(floor((p.z-1.6)/3.+.5),0.,7.); vec3 l=p-vec3(0,2.83,1.6+3.*li); float hz=healZ(1.6+3.*li); if(li==2.){ l.x-=.6; l.xy=rot(-.42*(1.-hz))*l.xy; l.x+=.6; } if(li==5.) { l.x+=.6; l.xy=rot(.2*(1.-hz))*l.xy; l.x-=.6; }
  r=rbox(l,vec3(.64,.028,.085),.008); R=U(R,r,14.); r=min(box(vec3(abs(l.x)-.625,l.y+.045,l.z),vec3(.012,.035,.075)),1e3); R=U(R,r,14.); r=cap(vec3(l.x,l.y+.048,abs(l.z)-.040),vec3(-.60,0,0),vec3(.60,0,0),.0165); R=U(R,r,15.);
  // κρεμασμένα καλώδια από το ταβάνι
  if(p.z>6.5&&p.z<9.8){ float h=healZ(p.z); for(int i=0;i<3;i++){ float f=float(i); vec3 a=vec3(-.5+f*.37,2.9,8.15+f*.9*(f-1.)),b=a+vec3(.06*sin(uT*.6+f)+.05*f,-(.55+.3*h11(f+2.))*(1.-h),.10); vec3 m=mix(a,b,.55)+vec3(.09*(f-1.),-.05,.10)*(1.-h); R=U(R,min(cap(p,a,m,.007),cap(p,m,b,.007)),55.);} }
  if(uDrop.x>0.) R=U(R,(length((p-vec3(-.18,uDrop.x,3.55))*vec3(1.,.22,1.))-.0042)*.9,57.);
  R=props(p,R); R=figure(p,R); vec3 ph=toPhone(p); float fb=box(ph-vec3(-.1,.75,.35),vec3(.55,1.6,.65)); if(fb<.1){R=phone(ph,R);R=hand(ph,R);} else R=U(R,fb,20.);
  return R;
}
vec3 nrm(vec3 p,float e){ vec2 k=vec2(1,-1); return normalize(k.xyy*map(p+k.xyy*e).x+k.yyx*map(p+k.yyx*e).x+k.yxy*map(p+k.yxy*e).x+k.xxx*map(p+k.xxx*e).x); }
// ---- δωμάτιο, αναλυτικά, με εσοχές στις πόρτες
float room(vec3 o,vec3 d,out vec3 n,out float id){
  float t=1e9; id=0.; n=vec3(0);
  float a=((d.x>0.?W:-W)-o.x)/d.x; if(a>0.&&a<t){t=a;n=vec3(-sign(d.x),0,0);id=1.;}
  a=((d.y>0.?H:0.)-o.y)/d.y; if(a>0.&&a<t){t=a;n=vec3(0,-sign(d.y),0);id=d.y>0.?3.:2.;}
  a=((d.z>0.?ZE:-4.)-o.z)/d.z; if(a>0.&&a<t){t=a;n=vec3(0,0,-sign(d.z));id=4.;}
  if(id==1.){ vec3 p=o+d*t; float zo=p.x<0.?4.5:7.5,zc=zo+6.*floor((p.z-zo)/6.+.5); if(p.z>3.4&&p.z<22.&&abs(p.z-zc)<.485&&p.y<2.105){
      float t2=(sign(d.x)*(W+.10)-o.x)/d.x; vec3 q=o+d*t2; id=5.; if(abs(q.z-zc)>.485||q.y>2.105||q.y<0.){ float tz=(zc+sign(d.z)*.485-o.z)/d.z, ty=d.y>0.?(2.105-o.y)/d.y:(0.-o.y)/d.y; if(tz<ty){t2=tz;n=vec3(0,0,-sign(d.z));id=6.;} else {t2=ty;n=vec3(0,-sign(d.y),0);id=d.y>0.?6.:2.;} } t=t2; } }
  return t;
}
float march(vec3 o,vec3 d,float t0,float tm,int N,out float id){
  float t=t0; id=0.; for(int i=0;i<N;i++){ vec2 m=map(o+d*t); if(m.x<.00045*t+.00012){id=m.y;return t;} t+=m.x; if(t>tm) break; } return 1e9;
}
float shadow(vec3 o,vec3 d,float tm,float k,int N){ float r=1.,t=.012; for(int i=0;i<N;i++){ float h=map(o+d*t).x; r=min(r,.5+.5*h*k/t); if(r<0.||t>tm) break; t+=clamp(h,.008,.35); } r=sat(r); return r*r*(3.-2.*r); }
// σκιά της φιγούρας από το φως στο βάθος, χωρίς βήματα
float figShadow(vec3 p,vec3 l){ if(uFig.w<.5) return 1.; vec2 d=l.xz-p.xz,f=uFig.xy-p.xz; float t=dot(f,d)/dot(d,d); if(t<=0.||t>=1.) return 1.; float w=length(f-d*t),y=mix(p.y,l.y,t); float hgt=mix(1.68,2.5,uFig.z); float wd=mix(y>1.4?.10:.20,y>1.2&&y<1.8?.19:.11,uFig.z); float sf=.03+.25*t; return 1.-(1.-ss(wd-.02,wd+sf,w))*ss(hgt+.06,hgt-.06,y); }
// ---- υλικά
struct M{vec3 a;float r;float m;vec3 e;vec3 n;float sss;float refl;};
vec4 gA,gB;
float wallH(vec2 uv,float h,vec2 gx,vec2 gy,float low,out float pe){ vec4 A=textureGrad(uA,(uv+vec2(.55,.0))*.25,gx*.25,gy*.25),D=textureGrad(uA,uv*1.37+.2,gx*1.37,gy*1.37); gA=A;
  float th=mix(mix(.625,.60,low),1.3,h); float e=max(A.r+.060*(D.r-.5)+.018*(D.b-.5),D.r*.80+A.r*.10+.022)-th; pe=ss(-.003,.004,e); float lip=exp(-pow((e+.007)/.008,2.))*(1.-h); return -pe*.0016+lip*.0005+(D.b-.5)*mix(.0005,.0014,pe)+(A.r-.5)*.004-A.a*.0012*(1.-h); }
M wallM(vec3 p,vec3 n,vec2 uv,vec2 gx,vec2 gy,float h,float txt){
  M m; m.e=vec3(0);m.m=0.;m.sss=0.; vec4 B=textureGrad(uB,uv*.25+.37,gx*.25,gy*.25); float hl=sat(h*1.7-B.b*.7); float low=step(p.y,.985); float pe,p1,p2; float eps=max(.0016,(length(gx)+length(gy))*.5);
  float h1=wallH(uv+vec2(eps,0),hl,gx,gy,low,p1),h2=wallH(uv+vec2(0,eps),hl,gx,gy,low,p2),h0=wallH(uv,hl,gx,gy,low,pe); vec2 g=vec2(h1-h0,h2-h0)/eps; g=clamp(g,-1.2,1.2)*mix(1.,.4,hl);
  vec4 A=gA; vec4 D=textureGrad(uB,uv*1.9,gx*1.9,gy*1.9);
  vec3 bone=vec3(.56,.455,.30),ox=vec3(.150,.0125,.012); float drip=A.g*ss(.2,2.6,p.y);
  vec3 up=bone*(.50+.45*B.r)*mix(vec3(1),vec3(.62,.50,.36),sat(drip*1.1)); float st=B.r+.10*(D.b-.5)+.05*(A.b-.5); float ring=exp(-pow((st-.63)/.022,2.))*ss(.35,.65,D.r); up*=1.-.34*ring; up=mix(up,up*vec3(.60,.52,.39),ss(.60,.72,st)*.6); up*=1.-.35*ss(.5,.9,D.a);
  vec3 dn=ox*(.55+.7*B.b); dn*=1.-.45*drip; vec3 ruin=mix(up,dn,low);
  vec3 under=mix(vec3(.17,.145,.115)*(.45+1.1*D.b),mix(vec3(.34,.27,.18),vec3(.12,.085,.06),ss(.45,.7,D.b))*(.5+.8*A.b),low); ruin=mix(ruin,under,pe); ruin*=1.-.62*A.a; ruin*=mix(.55,1.,ss(.0,.5,p.y))*mix(.6,1.,ss(2.9,2.2,p.y));
  vec3 clean=mix(bone*1.06,ox*1.25,low)*(.95+.08*B.b); 
  if(txt>0.){ float d=ss(.05,.75,txt)*(1.-hl)*ss(.18,.5,A.b+.15); ruin=mix(ruin,vec3(.34,.014,.010)*(.6+.5*A.b),d*.95); m.sss=0.; }
  m.a=mix(ruin,clean,hl); m.r=mix(mix(mix(.62,.38,low),.92,pe)-.22*drip,mix(.42,.20,low),hl); m.refl=low*mix(.20*(1.-pe),.30,hl);
  vec3 tu=abs(n.x)>.5?vec3(0,0,1):vec3(1,0,0); m.n=normalize(n-tu*g.x-vec3(0,1,0)*g.y); return m; }
float chk(vec2 p,vec2 w){ w=max(w,.0005); vec2 i=2.*(abs(fract((p-.5*w)*.5)-.5)-abs(fract((p+.5*w)*.5)-.5))/w; return .5-.5*i.x*i.y; }
M floorM(vec3 p,vec2 gx,vec2 gy,float h){
  M m; m.e=vec3(0);m.m=0.;m.sss=0.; vec2 uv=p.xz; vec4 A=textureGrad(uA,uv*.25+.1,gx*.25,gy*.25),B=textureGrad(uB,uv*.25+.6,gx*.25,gy*.25),D=textureGrad(uB,uv*1.3,gx*1.3,gy*1.3); float hl=sat(h*1.7-D.b*.7);
  const float S=.325; vec2 q=uv/S,id=floor(q),f=q-id; vec2 w=abs(gx)+abs(gy); float c=chk(q,w/S); float rn=h21(id+7.); vec3 a=mix(vec3(.50,.40,.265),vec3(.125,.012,.011),c);
  float fw=max(w.x,w.y)/S; vec2 ed=min(f,1.-f); float gr=1.-ss(.006,.014+fw,min(ed.x,ed.y)); gr*=sat(1.-fw*6.);
  float dirt=ss(.28,.75,B.r*.6+A.r*.45), side=ss(.75,1.25,abs(p.x)); float pud=ss(.60,.64,B.r+.10*(D.b-.5)-.07*side)*(1.-hl); vec2 rp=uv-vec2(-.18,3.55); float rr=length(rp); pud=max(pud,ss(.05,-.05,rr-.42-.5*(B.b-.5)-.25*(A.r-.5))*(1.-hl)); float chip=ss(.70,.72,A.r+.25*(rn-.5)+.1*(D.r-.5))*(1.-hl);
  vec3 ru=a*(.62+.25*rn); ru=mix(ru,vec3(.085,.070,.052),sat(dirt*.50+side*.35)*(.5+.7*D.b)); ru=mix(ru,vec3(.11,.095,.08)*(.5+D.b),chip); ru*=1.-.4*D.g; ru=mix(ru,ru*.42,pud);
  vec3 cl=a*(.97+.10*rn); m.a=mix(ru,cl,hl)*(1.-gr*mix(.75,.5,hl)); m.r=mix(mix(.46+.25*dirt,.035,pud),.13+.05*D.b+.06*D.g,hl); m.refl=1.;
  vec2 tl=(vec2(h21(id+1.),h21(id+2.))-.5)*mix(.014,.0045,hl)*sat(1.-fw*3.); vec2 wv=(vec2(D.b,A.b)-.5)*mix(.022,.0012,hl); m.n=normalize(vec3(tl.x+wv.x,1.,tl.y+wv.y)); if(pud>.01){ vec3 wn=vec3(0,1,0); if(uDrop.y>0.&&rr<.6){ float w=rr-uDrop.y*.42; wn.xz+=rp/max(rr,.01)*.16*sin(w*95.)*exp(-w*w*260.)*exp(-uDrop.y*1.8)*ss(.6,.3,rr); } m.n=normalize(mix(m.n,wn,pud)); }
  // χαρτιά πεσμένα κάτω
  vec2 pc=floor(uv/.95); for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){ vec2 k=pc+vec2(i,j); float r=h21(k+31.); if(r>.55||k.y>14.) continue; vec2 o=uv-(k+.2+.6*vec2(h21(k+3.),h21(k+5.)))*.95; o=rot(r*40.)*o; vec2 e=abs(o)-vec2(.105,.148); float d=max(e.x,e.y); float ar=max(w.x,w.y); float in_=(1.-ss(-ar*.5,ar*.5+.001,d))*(1.-ss(.25,.55,h+(r-.3)*.4)); float shd=(1.-ss(0.,.03,d))*(1.-h); float ln=ss(.3,.6,sin(o.y*330.))*step(abs(o.x),.08)*step(abs(o.y),.11)*sat(1.-ar*120.); m.a*=1.-.5*shd*(1.-in_); m.a=mix(m.a,vec3(.42,.34,.22)*(.45+.6*D.b)*(1.-.45*ln)*(1.-.5*ss(.5,.7,A.r)),in_); m.r=mix(m.r,.8,in_); m.refl*=1.-in_; if(in_>.5) m.n=normalize(vec3((D.b-.5)*.25+o.x*.9,1.,(A.b-.5)*.2+o.y*.5)); }
  return m; }
M ceilM(vec3 p,vec2 gx,vec2 gy,float h){ M m; m.e=vec3(0);m.m=0.;m.sss=0.;m.refl=0.; vec2 uv=p.xz+vec2(1.3,0.); vec4 A=textureGrad(uA,uv*.25+.45,gx*.25,gy*.25),B=textureGrad(uB,uv*.25+.15,gx*.25,gy*.25),D=textureGrad(uB,uv*1.6,gx*1.6,gy*1.6); float hl=sat(h*1.7-D.b*.7); vec2 S=vec2(.65,.60),q=uv/S,id=floor(q),f=q-id; float fw=(abs(gx)+abs(gy)).y/S.y; vec2 ed=min(f,1.-f)*S; float bar=1.-ss(.011,.014+fw*.3,min(ed.x,ed.y)); float rn=h21(id+13.);
  vec3 c=vec3(.50,.43,.32); vec3 ru=c*(.40+.35*B.r)*(.8+.3*rn); float st=B.r+.2*(rn-.5); ru*=1.-.55*exp(-pow((st-.56)/.02,2.)); ru=mix(ru,ru*vec3(.55,.42,.28),ss(.55,.60,st)); ru*=1.-.4*D.a; bool gone=rn>.86&&p.z>2.; if(gone) ru=mix(vec3(.004),ru,bar); m.a=mix(ru,c*(1.-.12*D.a),hl); m.a=mix(m.a,mix(vec3(.10,.075,.055),vec3(.42,.36,.27),hl),bar*.9); m.r=.85; float tl=(1.-hl); m.n=normalize(vec3((rn-.5)*.10*tl+(D.b-.5)*.12,-1.,(h21(id+5.)-.5)*.10*tl)); return m; }
M solidM(float id,vec3 p,vec3 n,float h,float px){
  M m; m.e=vec3(0);m.m=0.;m.sss=0.;m.refl=0.;m.n=n;m.a=vec3(.2);m.r=.6; vec3 w=abs(n); vec2 uv=w.x>w.y&&w.x>w.z?p.zy:(w.y>w.z?p.xz:p.xy); float lod=log2(max(px,1e-5)*2048.); vec4 A=textureLod(uA,uv*.9,lod),B=textureLod(uB,uv*.9+.3,lod); vec4 F=textureLod(uB,uv*4.,lod+2.);
  if(id==11.||id==17.){ vec3 c=vec3(.13,.062,.030),ru=mix(c*.6,vec3(.17,.085,.045)*(.4+A.b),ss(.45,.62,A.r)); m.a=mix(ru,c*1.35*(.8+.3*B.b),h); m.r=mix(.72,.30,h); if(id==17.) m.a*=mix(.35,.75,h); }
  else if(id==12.||id==13.||id==56.){ vec3 c=id==13.?vec3(.055,.13,.105):vec3(.26,.022,.016); float rs=ss(.47,.60,A.r+.1*(B.b-.5)); vec3 ru=mix(c*.6,mix(vec3(.15,.060,.022),vec3(.05,.022,.012),B.b),rs); m.a=mix(ru,c*1.2,h); m.r=mix(mix(.45,.9,rs),.24,h); }
  else if(id==14.){ m.a=mix(vec3(.20,.17,.13)*(.4+.7*B.r),vec3(.62,.58,.50),h); m.r=.5; }
  else if(id==16.){ m.a=mix(vec3(.10,.075,.055)*(.4+B.b),vec3(.20,.10,.05),h); m.r=mix(.7,.35,h); }
  else if(id==20.||id==25.||id==36.){ m.a=vec3(.0085,.0075,.007); float du=ss(.35,.85,n.y)*.9+.25*ss(.5,.75,B.r); m.r=.19+.10*B.b; if(id==36.){m.a=vec3(.020,.011,.009);m.r=.26+.2*B.b; m.a=mix(m.a,vec3(.16,.012,.008),ss(.40,.62,A.r)*.8);} if(id==25.) m.r=.30; m.a=mix(m.a,vec3(.060,.050,.038),du*(1.-h)*.55); m.r=mix(m.r,.62,du*(1.-h)*.7); m.r+=F.g*.15; m.n=normalize(n+(vec3(F.b,A.b,B.b)-.5)*.03); }
  else if(id==21.){ m.a=vec3(.40,.37,.32); m.m=1.; m.r=.34+.15*F.b; m.a*=mix(.35+.5*B.b,.9,h*.8); m.a=mix(m.a,vec3(.07,.045,.028),ss(.52,.64,A.r)*(1.-h)*.9); m.n=normalize(n+vec3(0,(F.b-.5)*.06,(F.g)*.05)); }
  else if(id==22.){ m.a=mix(vec3(.40,.32,.20)*(.5+.6*B.b),vec3(.62,.54,.40),h); m.r=.33; vec3 q=toPhone(p); vec2 k=(q.xy-vec2(.045,-.035))/vec2(.050,.046)+vec2(1.5,1.5); if(n.x<-.6) m.a*=1.-.9*texture(uLab,vec2(k.x/3.*.5,.5+k.y/4.*.5)).r; }
  else if(id==23.){ m.a=vec3(.62,.40,.14)*mix(.35+.4*B.b,1.,h); m.m=1.; m.r=mix(.45,.24,h); }
  else if(id==27.){ m.a=mix(vec3(.38,.30,.17),vec3(.62,.52,.34),h)*(.75+.4*B.b); m.r=.5; vec3 q=toPhone(p); vec2 k=(q.xy-vec2(.045,-.155))/vec2(.092,.044)+.5; if(n.x<-.6) m.a*=1.-.92*texture(uLab,vec2(.5+k.x*.5,.75+k.y*.25)).r; }
  else if(id==26.){ m.a=vec3(.030,.026,.022); m.r=.26; }
  else if(id==30.||id==41.){ float wv=.5+.5*sin(p.y*1400.)*sin((p.x+p.z)*1400.); m.a=vec3(.50,.405,.275)*(.80+.25*B.b); if(px<.0008) m.a*=.88+.2*wv; m.r=.88; m.sss=.25; }
  else if(id==39.){ m.a=vec3(.16,.075,.030); m.r=.5; if(n.z<-.5){m.a=mix(m.a,vec3(.60,.52,.40),.9);} }
  else if(id==31.){ m.a=vec3(.48,.27,.17); m.r=.5; m.sss=.5; }
  else if(id==32.){ m.a=vec3(.030,.014,.008); m.r=.38; }
  else if(id==33.){ m.a=vec3(.05,.035,.03); m.r=.6; } else if(id==34.){ m.a=vec3(.012,.010,.009); m.r=.25; }
  else if(id==35.||id==40.){ const float g=1.; vec3 th=mix(vec3(.105,.040,.026),vec3(.030,.011,.009),ss(.40,.68,A.r+.2*(F.b-.5))); th=mix(th,vec3(.17,.022,.014),ss(.55,.8,B.b)*.5); m.a=th; m.r=.22+.42*B.b; m.sss=.25; vec4 F2=textureLod(uB,uv*7.,max(lod+2.8,0.)); m.n=normalize(n+(vec3(F.b,A.b,F.g*.5+.25)-.5)*.34+(vec3(F2.b,F2.r,F2.g)-.5)*.22); m.a*=.72+.55*F2.b; if(id==40.){ vec3 q=toPhone(p); float tp=1e3,kn=1e3; for(int i=12;i<16;i++) tp=min(tp,length(q-uHB[i].xyz)); tp=min(tp,length(q-uHB[17].xyz)); for(int i=4;i<12;i++) kn=min(kn,length(q-uHA[i].xyz)); m.a=mix(m.a*vec3(.50,.58,.62),vec3(.17,.105,.075),ss(.022,.006,kn)*.6); m.a=mix(m.a,vec3(.012,.009,.008),ss(.045,.020,tp)); m.r=mix(m.r,.16,ss(.045,.020,tp)); } }
  else if(id==37.){ m.a=vec3(.48,.38,.22)*(.5+.6*B.b); m.r=.22; }
  else if(id==38.||id==55.){ m.a=vec3(.012,.010,.010); m.r=.45; }
  else if(id==57.){ m.a=vec3(.5); m.r=.05; m.e=COLD*.25; }
  else if(id==50.){ float g=sin(uv.x*90.+A.r*30.); m.a=mix(vec3(.075,.045,.026)*(.6+.5*B.b),vec3(.27,.12,.045)*(.85+.15*g),h); m.r=mix(.75,.28,h); }
  else if(id==51.){ m.a=mix(vec3(.10,.05,.03)*(.4+B.b),vec3(.30,.30,.28),h); m.m=.8*h; m.r=mix(.8,.3,h); }
  else if(id==52.){ m.a=mix(vec3(.10,.055,.035)*(.5+.7*B.b),vec3(.33,.12,.055),h)*(p.y>.24&&n.y>.8?.25:1.); m.r=.65; }
  else if(id==53.){ m.a=mix(vec3(.075,.045,.018),vec3(.040,.115,.030),ss(.3,.9,h))*(.8+.4*B.b); m.r=mix(.85,.30,h); m.sss=.6*h; } else if(id==54.){ m.a=mix(vec3(.05,.03,.018),vec3(.07,.07,.03),h); m.r=.8; }
  return m; }
M doorM(vec3 p,vec3 n,float h,float px){ M m=solidM(16.,p,n,h,px); float zo=p.x<0.?4.5:7.5,zc=zo+6.*floor((p.z-zo)/6.+.5); vec2 q=vec2(p.z-zc,p.y); float lod=log2(max(px,1e-5)*2048.); vec4 A=textureLod(uA,q.yx*.5+zc*.13,lod),B=textureLod(uB,q*.8+zc*.21,lod); vec3 c=vec3(.115,.045,.022); m.a=mix(mix(c*.55,vec3(.09,.07,.05),ss(.5,.62,A.r))*(.5+.6*B.b),c*1.4*(.85+.3*B.b),h); m.r=mix(.7,.3,h);
  vec2 g=abs(q-vec2(0,1.52)); float fr=max(g.x-.30,g.y-.33); if(fr<0.){ float mu=min(abs(g.x-.0),1.); bool bar=fr>-.022; if(!bar){ vec2 wr=abs(fract(q*26.+.5)-.5)/26.; float wi=px<.004?1.-.5*ss(.0016,.0006,min(wr.x,wr.y)):.9; float on=ss(.3,.9,h)*step(.28,h11(zc+(p.x<0.?0.:9.))); m.e=WARM*.85*on*wi*(.45+.7*B.b)*ss(-.55,.5,q.y-1.3); m.a=mix(vec3(.02,.022,.02),vec3(.1),h)*(.5+B.r); m.r=.16+.4*B.r*(1.-h); m.refl=.5; } else m.a*=.7; }
  vec2 pl=abs(q-vec2(0,.62)); float pn=max(pl.x-.33,pl.y-.30); m.a*=1.-.5*exp(-pow(pn/.007,2.)); vec2 kn=q-vec2(p.x<0.?.40:-.40,1.02); float kd=length(kn*vec2(1.,.45)); if(kd<.035){m.a=vec3(.5,.34,.14);m.m=1.;m.r=.35;} return m; }
M endM(vec3 p,vec2 gx,vec2 gy,float h){ vec2 q=vec2(p.x,p.y); M m; vec2 a=vec2(abs(q.x),q.y); if(max(a.x-.98,a.y-2.30)<0.){ m.a=vec3(.05,.06,.055);m.r=.5;m.m=0.;m.e=vec3(0);m.sss=0.;m.refl=0.;m.n=vec3(0,0,-1); vec2 g=abs(a-vec2(.46,1.25)); float in_=max(g.x-.37,g.y-.90); if(in_<0.){ float mu=min(abs(a.y-.95),abs(a.y-1.62)); vec4 B=texture(uB,q*.3); float gl=(.55+.9*B.r)*ss(.0,.25,a.y)*(.65+.35*ss(.4,1.9,a.y)); m.e=COLD*uEnd*2.5*gl*ss(.018,.03,mu); } } else m=wallM(p,vec3(0,0,-1),p.xy,gx.xy,gy.xy,h,0.); return m; }
// ---- φως
float D_(float nh,float a){float a2=a*a,d=nh*nh*(a2-1.)+1.;return a2/(PI*d*d);}
vec3 shade(M m,vec3 v,vec3 l,float soft){ float nl=dot(m.n,l); float df=sat(mix(nl,(nl+.35)/1.35,m.sss)); vec3 h=normalize(v+l); float nh=sat(dot(m.n,h)),nv=sat(dot(m.n,v))+1e-3,vh=sat(dot(v,h)); float a=max(m.r*m.r,.002); float as=sat(a+soft); float nrmz=(a*a)/(as*as); nl=sat(nl); float k=a*.5+.01; float g=1./((nl*(1.-k)+k)*(nv*(1.-k)+k)); vec3 f0=mix(vec3(.04),m.a,m.m),F=f0+(1.-f0)*pow(1.-vh,5.); vec3 sp=F*D_(nh,as)*mix(1.,nrmz*as/a*1.0,.5)*g*.25*nl; return m.a*(1.-m.m)*df/PI+min(sp,vec3(40.)); }
vec3 lampC(float z){ return WARM; }
vec3 light(vec3 p,M m,vec3 v,vec3 gn,bool full,float ao){
  vec3 c=vec3(0); float fi=clamp(floor((p.z-1.6)/3.+.5),0.,7.); vec3 po=p+gn*.004; vec3 rf=reflect(-v,m.n); float warmA=0.;
  for(int i=0;i<8;i++){ float I=uLamp[i]; if(I<.002) continue; float zi=1.6+3.*float(i); warmA+=I*exp(-abs(p.z-zi)*.55); if(abs(p.z-zi)>6.5) continue; vec3 o=vec3(0,2.775,zi)-p; float xs=clamp(-o.x+0.,-.58,.58); vec3 ld=o+vec3(clamp(-o.x,-.58,.58),0,0); float tr=(rf.x*dot(o,rf)-o.x)/(1.-rf.x*rf.x+1e-3); vec3 ls=o+vec3(clamp(tr,-.58,.58),0,0); float d2=dot(ld,ld); vec3 l=normalize(ld); float co=.05+.95*pow(sat(l.y),2.6); float s=1.; if(full&&float(i)==fi) s=shadow(po,l,sqrt(d2)-.1,7.,uQ>0?22:14); else if(full){ s=figShadow(p,p+ld);} M md=m; vec3 dif=m.a*(1.-m.m)*sat(mix(dot(m.n,l),(dot(m.n,l)+.35)/1.35,m.sss))/PI; M sp=m; sp.a=mix(vec3(0),m.a,m.m); vec3 L2=normalize(ls); c+=WARM*I*s*co*(dif*6.2/(d2+.2)+shade(sp,v,L2,.03)*2.0/(dot(ls,ls)+.2)); }
  // αναπήδηση μέσα στον διάδρομο
  vec3 bn=mix(vec3(1.0,.60,.33),vec3(.85,.34,.20),sat(.5-.5*m.n.y)*.8+.2*ss(1.2,0.,p.y)); c+=m.a*(1.-m.m*.6)*bn*warmA*.034*ao;
  // κρύο φως: πόρτα στο βάθος, πλάγια πόρτα, χαραμάδα κοντά στο τηλέφωνο
  vec3 eL=vec3(0.,1.35,ZE-.1); vec3 o=eL-p; float d2=dot(o,o); vec3 l=o/sqrt(d2); float s=figShadow(p,eL); c+=COLD*uEnd*shade(m,v,l,.05)*30./(d2+6.)*s*ao; c+=m.a*COLD*uEnd*(.006+.30*exp(-(ZE-p.z)*.16))*ao*.35;
  vec3 sL=vec3(-1.22,1.55,10.5); o=sL-p; d2=dot(o,o); l=o/sqrt(d2); float cs=ss(.02,.55,-l.x); if(uSide>.002&&d2<90.){ float sh=full&&d2<30.&&p.z>2.2?shadow(po,l,sqrt(d2)-.15,5.,14):1.; c+=COLD*vec3(.9,1.,1.05)*uSide*cs*shade(m,v,l,.06)*9./(d2+.5)*sh; c+=m.a*COLD*uSide*.05*exp(-abs(p.z-10.5)*.45)*ao; }
  if(uSpill>.002&&p.z<6.){ vec3 pL=vec3(-1.15,2.25,-.55); o=pL-p; d2=dot(o,o); l=o/sqrt(d2); vec3 ax=normalize(vec3(1.3,1.42,1.80)-pL); vec3 r=normalize(cross(vec3(0,1,0),ax)),u=cross(ax,r); vec3 k=-l; vec2 q=vec2(dot(k,r),dot(k,u))/max(dot(k,ax),.01); vec2 e=abs(q-vec2(.02,0.))-vec2(.36,.22); float g=ss(.035,-.035,max(e.x,e.y)); float mu=ss(.008,.030,abs(q.x-.02))*ss(.008,.030,abs(q.y-.02)); g*=mix(.12,1.,mu); if(g>.001){ float sh=full?shadow(po,l,sqrt(d2)-.1,10.,uQ>0?26:16):1.; c+=COLD*vec3(.8,.97,1.1)*uSpill*g*shade(m,v,l,.01)*11./(d2+.3)*sh; } c+=m.a*COLD*uSpill*.030*exp(-length(p-vec3(1.2,1.3,1.5))*.6)*ao; }
  // λαμπάκι του τηλεφώνου
  if(uBulb>.002&&p.z<9.){ vec3 bL=vec3(W-.128,PY+.168,PZ-.114); o=bL-p; d2=dot(o,o); l=o/sqrt(d2); float sh=full&&d2<9.?shadow(po,l,sqrt(d2)-.030,9.,uQ>0?24:16):1.; c+=AMB*uBulb*shade(m,v,l,.01)*.36/(d2+.006)*exp(-sqrt(d2)*.9)*sh; c+=m.a*AMB*uBulb*.022*exp(-sqrt(d2)*1.5)*ao; }
  // παράθυρα από τις πόρτες
  if(full){ float zo=p.x<0.?7.5:4.5; for(int k=0;k<2;k++){ float sd=k==0?-1.:1.; float z0=k==0?4.5:7.5; float zc=z0+6.*floor((p.z-z0)/6.+.5); if(zc<3.||zc>21.) continue; float on=ss(.3,.9,healZ(zc))*step(.28,h11(zc+(k==0?0.:9.))); if(on<.01) continue; o=vec3(sd*W,1.52,zc)-p; d2=dot(o,o); l=o/sqrt(d2); c+=WARM*on*sat(l.x*sd)*shade(m,v,l,.08)*.75/(d2+.15); } }
  return c; }
M matAt(vec3 p,vec3 n,float id,vec3 rd,float t,vec3 rx,vec3 ry,inout vec3 gn){
  float h=healZ(p.z); float px=t*length(rx-rd); vec3 dx=(rx-rd)*t,dy=(ry-rd)*t; float dn=dot(rd,n); if(abs(dn)<.02) dn=dn<0.?-.02:.02; dx-=rd*dot(dx,n)/dn; dy-=rd*dot(dy,n)/dn;
  if(id==1.||id==10.){ vec2 uv=vec2(p.z+(p.x<0.?1.73:0.),p.y); vec2 gx=dx.zy,gy=dy.zy; if(abs(n.z)>.6&&id==10.){uv=vec2(p.x+p.z,p.y);gx=dx.xy;gy=dy.xy;} float tx=0.; if(id==1.&&p.x>0.){ vec2 q=vec2((2.83-p.z)/1.22,(p.y-1.46)/.64); if(q.x>0.&&q.x<1.&&q.y>0.&&q.y<1.) tx=textureGrad(uTxt,vec2(q.x,q.y),vec2(-gx.x/1.22,gx.y/.64),vec2(-gy.x/1.22,gy.y/.64)).r; } return wallM(p,n,uv,gx,gy,h,tx); }
  if(id==29.){ M m=solidM(27.,p+vec3(0,0,9.),n,h,px); vec2 k=vec2((1.025-p.z)/.185,(p.y-1.315)/.262); float in_=texture(uLab,vec2(k.x,k.y*.5)).r,re=texture(uLab,vec2(k.x,k.y*.5)).g; vec4 B=texture(uB,p.zy*1.1+.2); vec3 pa=mix(vec3(.40,.31,.17)*(.45+.8*B.b)*(1.-.6*ss(.55,.62,B.r)),vec3(.66,.58,.42),h); m.a=pa*(1.-.88*in_); m.a*=mix(vec3(1),vec3(.80,.085,.06),re*(1.-ss(.2,.7,h))); m.r=.8; m.refl=0.; m.sss=.3; return m; }
  if(id==59.){ M m=solidM(50.,p,n,h,px); float zo2=p.x<0.?7.5:4.5; float fc=zo2+6.*floor((p.z-zo2)/6.+.5); vec2 q=vec2((p.z-fc)*(p.x<0.?1.:-1.),p.y-1.60); float rr=(h11(fc)<.5?-1.:1.)*.24*(1.-h); q.y-=.19; q=rot(p.x<0.?-rr:rr)*q; q.y+=.19; vec2 e=abs(q)-vec2(.272,.187); float d=max(e.x,e.y); if(d<0.&&abs(n.x)>.7){ vec2 i=abs(q)-vec2(.205,.125); float ins=max(i.x,i.y); vec4 T=textureLod(uB,q*.7+fc*.17,1.); float hz=-.02+.03*sin(q.x*9.+fc)+.02*T.r; vec3 sky=mix(vec3(.62,.40,.20),vec3(.22,.34,.38),ss(-.02,.13,q.y)),sea=mix(vec3(.07,.14,.15),vec3(.20,.22,.18),ss(.55,.75,T.b)),hil=vec3(.10,.085,.055); vec3 im=q.y>hz+.035*sin(q.x*13.+fc*2.)?sky:(q.y>-.045?hil:sea); im*=.75+.5*T.b; m.a=ins<0.?im:vec3(.56,.50,.40); m.a*=mix(.30+.3*T.r,1.,h); m.r=mix(.5,.10,h); m.refl=.6*h; m.n=n; } return m; }
  if(id==2.) return floorM(p,dx.xz,dy.xz,h); if(id==3.) return ceilM(p,dx.xz,dy.xz,h); if(id==4.) return endM(p,dx.xy,dy.xy,h); if(id==5.) return doorM(p,n,h,px);
  return solidM(id,p,n,h,px); }
float cornerAO(vec3 p,vec3 n){ float a=1.; vec3 k=vec3(max(W-abs(p.x),0.),max(min(p.y,H-p.y),0.),0.); a*=1.-.55*exp(-k.x/.16)*(1.-abs(n.x)); a*=1.-.50*exp(-k.y/.18)*(1.-abs(n.y)); return a; }
vec3 emis(float id,vec3 p,vec3 rd,vec3 n){ if(id==15.){ float li=clamp(floor((p.z-1.6)/3.+.5),0.,7.); int i=int(li); float I=uLamp[i]; float e=ss(.60,.50,abs(p.x)); return mix(vec3(1.,.42,.12),vec3(1.,.74,.42),sat(I))*I*13.*(.35+.65*e)+vec3(.012,.013,.012); } if(id==24.){ float f=pow(sat(dot(n,-rd)),1.5); return AMB*uBulb*(4.+14.*f)+vec3(.05,.010,.004)*(.3+.7*f); } return vec3(0); }
float airl(vec3 o,vec3 d,float tm,vec3 c){ vec3 q=o-c; float b=dot(q,d),h=sqrt(max(dot(q,q)-b*b,1e-4)); return (atan((tm+b)/h)-atan(b/h))/h; }
float vn3(vec3 p){ vec3 i=floor(p),f=p-i; f=f*f*(3.-2.*f); float a=h21(i.xy+i.z*37.),b=h21(i.xy+vec2(1,0)+i.z*37.),c=h21(i.xy+vec2(0,1)+i.z*37.),d=h21(i.xy+1.+i.z*37.); float e=h21(i.xy+i.z*37.+37.),g=h21(i.xy+vec2(1,0)+i.z*37.+37.),k=h21(i.xy+vec2(0,1)+i.z*37.+37.),l=h21(i.xy+1.+i.z*37.+37.); return mix(mix(mix(a,b,f.x),mix(c,d,f.x),f.y),mix(mix(e,g,f.x),mix(k,l,f.x),f.y),f.z); }
vec3 reflT(vec3 p,vec3 d,vec3 rx){ vec3 n; float id,io; float t=room(p,d,n,id); float to=march(p,d,.02,min(t,16.),uQ>0?44:26,io); if(to<t){t=to;id=io;} vec3 q=p+d*t; if(to<1e8&&id==io&&io>6.) n=nrm(q,.003); vec3 gn=n; float e=.003; M m=matAt(q,n,id,d,t,normalize(d+vec3(e,0,0)),normalize(d+vec3(0,e,0)),gn); vec3 c=light(q,m,-d,n,false,cornerAO(q,n))+m.e+emis(id,q,d,n); return min(c,vec3(2.4)); }
void main(){
  vec2 uv=(gl_FragCoord.xy+uJit-.5*uRes)/uRes.y*2.*tan(uFov*.5); vec3 rd=normalize(uCamM*vec3(uv,1.)),ro=uCam; float px=2.*tan(uFov*.5)/uRes.y; vec3 rx=normalize(uCamM*vec3(uv+vec2(px,0),1.)),ry=normalize(uCamM*vec3(uv+vec2(0,px),1.));
  float rn=fract(52.9829189*fract(dot(gl_FragCoord.xy+uSeed*5.588238,vec2(.06711056,.00583715))));
  vec3 n; float id,io; float t=room(ro,rd,n,id); float to=march(ro,rd,.05,t,uSteps,io); bool ob=false; if(to<t){t=to;id=io;ob=true;} vec3 p=ro+rd*t; if(ob) n=nrm(p,max(.0006,t*.0007)); if(ob&&dot(n,rd)>0.) n=normalize(n-rd*dot(n,rd)*1.02); vec3 gn=n;
  M m=matAt(p,n,id,rd,t,rx,ry,gn);
  float ao=ob?1.:1.; { float a=0.,s=1.; for(int i=1;i<=4;i++){ float h=.018*float(i*i); a+=s*(h-min(map(p+gn*h).x,h)); s*=.55; } ao=sat(1.-3.2*a); } ao*=cornerAO(p,gn);
  vec3 c=light(p,m,-rd,gn,true,ao)+m.e+emis(id,p,rd,n);
  float fr=.04+.96*pow(1.-sat(dot(m.n,-rd)),5.); float g=m.refl*(1.-ss(.1,.75,m.r)); if(g*fr>.004||(id==20.||id==25.||id==21.)){ vec3 j=vec3(h21(gl_FragCoord.xy+uSeed),h21(gl_FragCoord.yx+uSeed*1.7+3.),h21(gl_FragCoord.xy+uSeed*2.3+9.))-.5; vec3 r=reflect(rd,normalize(m.n+j*m.r*m.r*mix(.24,.10,ss(.3,.1,m.r)))); if(dot(r,gn)<.01) r=normalize(r+gn*(.02-dot(r,gn))); if(id>=20.){ g=.55; fr=mix(fr,.55,m.m);} vec3 rc=reflT(p+gn*.006,r,rx); c=c+rc*g*min(fr,.85)*mix(vec3(1),m.a*1.8,m.m); }
  // αέρας
  vec3 fog=vec3(0); float tv=min(t,26.); float dn=.55+.9*vn3((ro+rd*min(tv,3.))*1.3+vec3(uT*.07,uT*.03,-uT*.10))*.7;
  for(int i=0;i<8;i++){ float I=uLamp[i]; if(I<.002) continue; vec3 cc=vec3(0,2.60,1.6+3.*float(i)); float k=airl(ro,rd,tv,cc); fog+=WARM*I*min(k,9.)*.0056*dn; }
  fog+=AMB*uBulb*min(airl(ro,rd,tv,vec3(W-.15,PY+.168,PZ-.114)),60.)*.0042*dn; if(uSide>.002) fog+=COLD*uSide*min(airl(ro,rd,tv,vec3(-1.0,1.5,10.5)),6.)*.012*dn;
  { vec3 eL=vec3(0.,1.45,ZE-.3); const int N=20; float st=tv/float(N); float mu=sat(dot(rd,normalize(eL-ro))); float ph=.10+1.7*pow(mu,34.)+.42*pow(mu,7.); float s=0.; for(int i=0;i<N;i++){ float tt=(float(i)+rn)*st; vec3 q=ro+rd*tt; float d=ZE-q.z; float ns=.45+.9*vn3(q*vec3(1.1,1.4,.7)+vec3(uT*.05,-uT*.04,uT*.12)); s+=figShadow(q,eL)*ns/(1.+d*d*.018)*st; } fog+=COLD*uEnd*s*ph*.030*uMist; }
  if(uSpill>.002){ vec3 pL=vec3(-1.15,2.25,-.55),ax=normalize(vec3(1.3,1.42,1.80)-pL),r=normalize(cross(vec3(0,1,0),ax)),u=cross(ax,r); float s=0.; float te=min(tv,3.5); for(int i=0;i<10;i++){ float tt=(float(i)+rn)*te/10.; vec3 k=ro+rd*tt-pL; float dd=dot(k,ax); vec2 q=vec2(dot(k,r),dot(k,u))/max(dd,.01); vec2 e=abs(q-vec2(.02,0))-vec2(.36,.22); float g2=ss(.07,-.07,max(e.x,e.y))*ss(.008,.05,abs(q.x-.02))*ss(.008,.05,abs(q.y-.02)); s+=g2*te/10./(.3+dd*dd); } fog+=COLD*vec3(.8,.97,1.1)*uSpill*s*.050*dn*uMist; }
  float ext=exp(-tv*.022*uMist); c=c*ext+fog;
  // σκόνη
  vec3 du=vec3(0); for(int k=0;k<7;k++){ float fk=float(k),d=.42*pow(1.52,fk); if(d>t) break; vec3 q=ro+rd*(d/max(rd.z,.2)); vec2 g=q.xy+vec2(uT*.018*(1.+.3*sin(fk)),uT*.012-.01*sin(uT*.5+fk*2.))+vec2(fk*3.7,fk*1.9); float S=.085+.045*fk; vec2 ci=floor(g/S); float r=h21(ci+fk*19.); if(r>.42) continue; vec2 o=(vec2(h21(ci+4.+fk),h21(ci+8.+fk))*.7+.15+.10*vec2(sin(uT*.7+r*30.),cos(uT*.6+r*40.)))*S; float L=length(g-ci*S-o); float rad=.0011+.0012*h21(ci+2.)+.0035*exp(-fk*1.1); float w=ss(rad,rad*.35,L)*(.0016*.0016)/(rad*rad)*2.2; if(w<.0005) continue; vec3 lg=vec3(0); for(int i=0;i<3;i++) lg+=WARM*uLamp[i]*.22/(.3+pow(q.z-1.6-3.*float(i),2.)*.3); lg+=AMB*uBulb*.05/(.02+dot(q-vec3(1.17,1.64,1.17),q-vec3(1.17,1.64,1.17))); lg+=COLD*(uEnd*.10+uSpill*.10*ss(1.4,.3,abs(q.z-.9))); float tw=.5+.5*sin(uT*(1.+2.*r)+r*50.); du+=lg*w*tw; } c+=du*1.1;
  O=vec4(max(c,0.),t);
}
