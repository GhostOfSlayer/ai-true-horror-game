'use strict';
const DUR=12, cv=document.getElementById('c'), Q=new URLSearchParams(location.search), OFF=Q.has('off');
const gl=cv.getContext('webgl2',{antialias:false,alpha:false,preserveDrawingBuffer:OFF,powerPreference:'high-performance'});
const fail=m=>{const e=document.getElementById('err');e.textContent=m;e.hidden=false;document.body.classList.add('bad');throw new Error(m)};
if(!gl) fail('Ο browser δεν έχει WebGL2. Δες το βίντεο (mp4) αντί για αυτό.');
const F32=gl.getExtension('EXT_color_buffer_float'), F16=gl.getExtension('EXT_color_buffer_half_float'); gl.getExtension('OES_texture_float_linear'); const AN=gl.getExtension('EXT_texture_filter_anisotropic');
if(!F32&&!F16) fail('Η κάρτα γραφικών δεν γράφει σε HDR. Δες το βίντεο (mp4).');
const VS='#version 300 es\nout vec2 vUv;void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);vUv=p;gl_Position=vec4(p*2.-1.,0,1);}';
function prog(fs){const p=gl.createProgram();for(const[t,s]of[[gl.VERTEX_SHADER,VS],[gl.FRAGMENT_SHADER,fs]]){const h=gl.createShader(t);gl.shaderSource(h,s);gl.compileShader(h);gl.attachShader(p,h);p['s'+t]=h}gl.linkProgram(p);p.u={};p.chk=()=>{if(!gl.getProgramParameter(p,gl.LINK_STATUS)){const l=gl.getShaderInfoLog(p['s'+gl.FRAGMENT_SHADER])||gl.getProgramInfoLog(p);console.error(l);fail('Το φιλμ δεν ξεκίνησε σε αυτή τη συσκευή. Δες το βίντεο (mp4).')}};return p}
const loc=(p,n)=>p.u[n]!==undefined?p.u[n]:(p.u[n]=gl.getUniformLocation(p,n));
const pBake=prog(SRC.bake), pScene=prog(SRC.scene), pPost=prog(SRC.post);
gl.bindVertexArray(gl.createVertexArray());
function tex(w,h,int,fmt,typ,mip){const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.texStorage2D(gl.TEXTURE_2D,mip?Math.floor(Math.log2(Math.max(w,h)))+1:1,int,w,h);const rp=mip?gl.REPEAT:gl.CLAMP_TO_EDGE;gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,rp);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,rp);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,mip?gl.LINEAR_MIPMAP_LINEAR:gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);if(mip&&AN)gl.texParameterf(gl.TEXTURE_2D,AN.TEXTURE_MAX_ANISOTROPY_EXT,OFF?8:4);t.w=w;t.h=h;return t}
function fbo(ts){const f=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,f);ts.forEach((t,i)=>gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0+i,gl.TEXTURE_2D,t,0));gl.drawBuffers(ts.map((_,i)=>gl.COLOR_ATTACHMENT0+i));f.t=ts[0];f.w=ts[0].w;f.h=ts[0].h;return f}
const bind=(f)=>{gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.viewport(0,0,f?f.w:cv.width,f?f.h:cv.height)}, tri=()=>gl.drawArrays(gl.TRIANGLES,0,3);
const T=(p,n,t,u)=>{gl.activeTexture(gl.TEXTURE0+u);gl.bindTexture(gl.TEXTURE_2D,t);gl.uniform1i(loc(p,n),u)};
let tA,tB,tW,tL;
function bake(){ pBake.chk(); const N=2048; tA=tex(N,N,gl.RGBA8,0,0,true); tB=tex(N,N,gl.RGBA8,0,0,true); if(F32){tA=tex(N,N,gl.RGBA16F,0,0,true);} const f=fbo([tA,tB]); bind(f); gl.useProgram(pBake); tri(); for(const t of[tA,tB]){gl.bindTexture(gl.TEXTURE_2D,t);gl.generateMipmap(gl.TEXTURE_2D)} tW=words(); tL=labels(); }
// Γράμματα με πινέλο: μόνο ίσιες πινελιές, όπως τα γράφει κάποιος που βιάζεται
// Πλήκτρα, πινακίδα «40» και το χαρτί με τα εσωτερικά. Κόκκινο κανάλι: μελάνι, πράσινο: οι μουντζούρες της ερειπωμένης εκδοχής
function labels(){ const c=document.createElement('canvas');c.width=c.height=1024;const g=c.getContext('2d');g.fillStyle='#000';g.fillRect(0,0,1024,1024);g.globalCompositeOperation='lighter';g.fillStyle='#f00';g.textAlign='center';g.textBaseline='middle';
  '123456789*0#'.split('').forEach((k,i)=>{g.font='600 74px "Arial Narrow",Arial,sans-serif';g.fillText(k,(i%3+.5)*512/3,((i/3|0)+.5)*128+4)}); g.font='700 200px "Arial Narrow",Arial,sans-serif';g.fillText('40',768,136);
  g.font='700 92px "Arial Narrow",Arial,sans-serif';g.fillText('ΕΣΩΤΕΡΙΚΑ',512,574,860);g.fillRect(90,628,844,5); const L=[['Κέντρο','40'],['Ιατρείο','32'],['Αρχείο','34'],['Αντλίες','33'],['Πλυντήρια','38'],['Κοιτώνες','41']];
  L.forEach(([a,b],i)=>{const y=672+i*57;g.font='400 56px Arial,sans-serif';g.textAlign='left';g.fillText(a,110,y);g.textAlign='right';g.fillText(b,914,y)}); g.strokeStyle='#0f0';g.lineCap='round'; [1,2,3,5].forEach((i,k)=>{const y=672+i*57;for(let b=0;b<3;b++){g.lineWidth=9+b*3;g.beginPath();g.moveTo(84+k*7,y-6+b*5);g.bezierCurveTo(300,y+12-b*9,620,y-16+b*8,930-k*13,y+7-b*6);g.stroke()}}); g.lineWidth=12;g.beginPath();g.ellipse(512,672,450,34,-.02,0,6.6);g.stroke();
  const t=tex(1024,1024,gl.RGBA8,0,0,true);gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,true);gl.texSubImage2D(gl.TEXTURE_2D,0,0,0,gl.RGBA,gl.UNSIGNED_BYTE,c);gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,false);gl.generateMipmap(gl.TEXTURE_2D);return t }
function words(){ const c=document.createElement('canvas');c.width=1024;c.height=512;const g=c.getContext('2d');g.fillStyle='#000';g.fillRect(0,0,1024,512);
  const L={'Μ':[[0,1,.05,0,.45,.6,.9,0,1,1]],'Η':[[0,0,.03,1],[.95,0,.9,1],[.02,.52,.93,.47]],'Ν':[[.02,1,0,0,.9,1,.93,0]],'Α':[[0,1,.47,0,.95,1],[.2,.66,.8,.62]],'Π':[[.05,1,.02,.04,.93,0,.9,1]],'Τ':[[0,.03,1,0],[.5,.02,.46,1]],'Σ':[[.95,.03,.05,.0,.55,.48,.0,1,1,.96]]};
  let s=7;const R=()=>{s=(s*16807)%2147483647;return s/2147483647};
  const put=(t,x,y,w,h,gap)=>{for(const ch of t){const dy=(R()-.5)*16,dw=w*(.9+R()*.2);for(const k of L[ch]){const P=[];for(let i=0;i<k.length;i+=2)P.push([x+k[i]*dw+(R()-.5)*7,y+dy+k[i+1]*h+(R()-.5)*7]);
      for(let b=0;b<26;b++){const ox=(R()-.5)*19,oy=(R()-.5)*13;g.strokeStyle=`rgba(255,255,255,${.10+R()*.22})`;g.lineWidth=1.5+R()*5;g.lineJoin='round';g.beginPath();P.forEach((p,i)=>{const e=i==P.length-1?R()*-.05:0;i?g.lineTo(p[0]+ox+(P[i-1][0]-p[0])*-e,p[1]+oy):g.moveTo(p[0]+ox,p[1]+oy)});g.stroke()}
      if(R()<.55){const p=P[P.length-1],q=40+R()*120;const gr=g.createLinearGradient(0,p[1],0,p[1]+q);gr.addColorStop(0,'rgba(255,255,255,.95)');gr.addColorStop(1,'rgba(255,255,255,.5)');g.strokeStyle=gr;g.lineWidth=3+R()*3;g.lineCap='round';g.beginPath();g.moveTo(p[0],p[1]);g.lineTo(p[0]+(R()-.5)*5,p[1]+q);g.stroke()}}x+=dw+gap}};
  put('ΜΗΝ',70,40,125,150,38);put('ΑΠΑΝΤΑΣ',60,265,98,140,30);
  const t=tex(1024,512,gl.RGBA8,0,0,true);gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,true);gl.texSubImage2D(gl.TEXTURE_2D,0,0,0,gl.RGBA,gl.UNSIGNED_BYTE,c);gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,false);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);return t }
// ---------------------------------------------------------------- χρόνος
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)), ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)}, mx=(a,b,t)=>a+(b-a)*t, V=(a,b,t)=>a.map((x,i)=>mx(x,b[i],t)), n1=(x)=>{const h=i=>{const s=Math.sin(i*127.1)*43758.5453;return s-Math.floor(s)};const i=Math.floor(x),f=x-i;return mx(h(i),h(i+1),f*f*(3-2*f))*2-1};
const RING=[[1.9,3.95],[5.35,7.05],[8.65,10.16]];
const LIT=[3.95,7.05,9.28];   // ως πότε κρατάει το φως. Την τρίτη φορά σβήνει πριν σωπάσει το κουδούνι
const BEAT=t=>{let a=0;for(const[s,e]of RING){const q=t-s;if(q<0||t>e)continue;const k=q%1.0;if(k<.38||(k>.52&&k<.90))a=1}return a};
function state(t){ const S={t};
  // το μέτωπο του φωτός: τρέχει προς τα μακριά, γυρίζει πίσω από τα μακριά
  let fr=-4; RING.forEach(([s],i)=>{ const e=LIT[i]; if(t>=s){ const out=i==2?.62:.85; const a=cl((t-s-.04)/.95), b=cl((t-e)/out); fr=t<e?mx(-3,27,Math.pow(a,1.25)):mx(27,-4,1-Math.pow(1-b,1.5)); } }); S.front=fr;
  S.lamp=[];for(let i=0;i<8;i++){let I=0;RING.forEach(([s],k)=>{const e=LIT[k],on=s+.10+i*.105+(i%3)*.018,off=e+(7-i)*(k==2?.062:.085);if(t>=on){if(t<off){const q=t-on;let v=q<.05?.55:q<.10?.12:mx(.55,1,ss(.10,.42,q));v*=1+.035*Math.sin(t*51+i)+.03*n1(t*13+i*7);I=Math.max(I,v)}else{const q=t-off;I=Math.max(I,.55*Math.exp(-q*13)+.012*Math.exp(-q*3.2))}}});S.lamp.push(I)}
  let b=.0;RING.forEach(([s,e],k)=>{if(t>=s&&t<e){b=Math.max(b,mx(.55,1.0,BEAT(t))*(.93+.07*Math.sin(t*126)))}else if(t>=e)b=Math.max(b,Math.exp(-(t-e)*7)*.8)}); if(t>=10.16)b=Math.max(b,mx(1.,.70,ss(10.16,11.0,t))*(1+.05*n1(t*6)+.02*n1(t*23))); S.bulb=b+.012;
  let en=1+.05*n1(t*2.3); if(t>8.16&&t<8.40)en*=(t<8.20||(t>8.27&&t<8.30))?.5:.015; if(t>9.3)en*=mx(1,.40,ss(9.3,10.2,t)); const quiet=ss(.0,1.,1-cl((fr+3)/10)); S.end=en*mx(.62,1,quiet); S.side=mx(.25,1,quiet)*(t>9.3?mx(1,.35,ss(9.3,10.2,t)):1)*(.94+.06*n1(t*5+40)); S.spill=mx(.05,1,quiet)*mx(1,.42,ss(2,4,t))*(t>9?mx(1,.75,ss(9.0,9.3,t)):1);
  // φιγούρα
  const H=z=>ss(1.6,-1.6,z-fr); let f=[0,17,0,0]; if(t>=1.9&&t<5.35+2){ if(t<5.35){const z=17.1,h=H(z);f=t<3.95?[.05,z,0,h>.35?1:0]:[.05,z,1-ss(.15,.75,h),1]}else{const z=7.55;f=H(z)>.35||t>7.05?[-.02,z,t>7.05?1-ss(.15,.75,H(z)):0,1]:[.05,17.1,1,1]} } else if(t>=7.35&&t<8.20)f=[-.02,7.55,1-ss(.15,.75,H(7.55)),1]; S.fig=f; S.tilt=t>7.4?.42*ss(7.66,8.10,t):0.10; S.breath=t*1.9;
  S.fall=1-ss(.1,.95,H(6.15)); 
  // χέρι
  const un=ss(9.52,10.14,t), rise=Math.pow(ss(10.52,11.44,t),1.6); S.hon=t>9.5&&t<11.55?1:0; S.hm=1;
  const jerk=.006*ss(10.34,10.46,t)*(1-ss(10.46,10.58,t)), lift=[-.10*rise,.95*rise-jerk,.10*ss(10.48,10.9,t)+.28*rise]; S.hs=lift; S.hr=.35*rise+.03*ss(10.4,10.6,t); const ho=[-.06*(1-un)+lift[0],.85*(1-un)*(1-un*.3)+lift[1],.20*(1-un)+lift[2]];
  const hu=-.10,hw=.117,vc=.012,A=[],B=[],P=[], add=(a,r1,b,r2)=>{A.push([a[0]+ho[0],a[1]+ho[1],a[2]+ho[2],r1]);B.push([b[0]+ho[0],b[1]+ho[1],b[2]+ho[2],r2])};
  for(let i=0;i<4;i++){ const o=1-ss(9.88+i*.055,10.14+i*.045,t), e=.037*i, w=[.010,-.004,.006,-.012][i]; // ένα ένα τα δάχτυλα κλείνουν
    P.push([[hu-.058,vc+.088-e,hw+.026+w],V([hu-.004+w,vc+.082-e,hw+.056+w*.6],[hu-.035,vc+.040-e*1.05,hw+.105],o),V([hu+.056,vc+.052-e+w,hw+.030],[hu+.030,vc-.010-e*1.1,hw+.120],o),V([hu+.098+w,vc+.020-e,hw-.020],[hu+.085,vc-.065-e*1.05,hw+.085],o)]) }
  const wr=[hu-.088,vc+.205,hw+.060], el=[hu-.34,1.75,hw+.52], r=[1,1.04,1,.86];
  P.forEach((p,i)=>add(wr,.0165,p[0],.0115*r[i])); for(const[a,b,c]of[[0,.0118,.0084],[1,.0098,.0068],[2,.0080,.0014]])P.forEach((p,i)=>add(p[a],b*r[i],p[a+1],c*r[i]));
  const o=1-ss(9.94,10.20,t),t0=[hu-.070,vc+.165,hw+.050],t1=V([hu-.006,vc+.138,hw+.064],[hu-.010,vc+.120,hw+.095],o),t2=V([hu+.058,vc+.100,hw+.030],[hu+.050,vc+.060,hw+.110],o); add(t0,.0120,t1,.0090); add(t1,.0100,t2,.0018);
  add(wr,.0165,V(wr,el,.10),.0150); const q=V(wr,el,.03); add([q[0]-.020,q[1],q[2]+.016],.0095,[el[0]-.03,el[1],el[2]+.02],.016); add(wr,.0150,el,.030); S.ha=A;S.hb=B;
  // καλώδιο
  const rot=S.hr,hb=[-.10+lift[0]+.128*Math.sin(rot),.012+lift[1]-.128*Math.cos(rot),.092+lift[2]]; S.c0=[-.075,-.228,.058]; S.c2=hb; const len=rise; const sh=t>11.3?Math.exp(-(t-11.3)*2.4)*Math.sin((t-11.3)*46)*.012:0; const sway=.006*n1(t*.9); S.c1=[mx(-.035,-.20,len)+sway+sh,mx(-.56,.18,ss(0,.55,len)),mx(.085,.30,ss(0,.35,len))+sh]; S.coil=mx(.0095,.0058,ss(.1,.9,len));
  // κάμερα: ένα αργό σπρώξιμο, λίγο χέρι, και στο τέλος γυρίζει στο τηλέφωνο
  const push=t/12, turn=ss(8.8,10.5,t); const br=[.0035*n1(t*.55+3),.004*n1(t*.7+9)]; S.cam=[mx(mx(.20,.30,push),.37,turn)+br[0],mx(1.50,1.515,turn)+br[1],mx(mx(-.68,.02,push),.20,turn)]; const yaw=mx(mx(.235,.255,push),.43,turn)+.0016*n1(t*.8+20), pit=mx(-.018,.030,turn)+.0014*n1(t*.9+50), rl=.0022*n1(t*.4+70); S.fov=mx(.74,.66,turn);
  const cy=Math.cos(yaw),sy=Math.sin(yaw),cp=Math.cos(pit),sp=Math.sin(pit); let f3=[sy*cp,sp,cy*cp],r3=[cy,0,-sy],u3=[-sy*sp,cp,-cy*sp]; const cr=Math.cos(rl),sr=Math.sin(rl); const r4=r3.map((x,i)=>x*cr+u3[i]*sr),u4=u3.map((x,i)=>x*cr-r3[i]*sr); S.m=[...r4,...u4,...f3];
  // εστίαση: τηλέφωνο, βάθος, τηλέφωνο
  const fk=[[0,1.6],[1.9,1.6],[2.5,9],[5.0,10],[5.6,1.7],[6.0,1.8],[6.5,7.2],[8.35,7.4],[9.3,1.5],[12,1.25]]; let fo=1.6; for(let i=0;i<fk.length-1;i++)if(t>=fk[i][0])fo=1/mx(1/fk[i][1],1/fk[i+1][1],ss(fk[i][0],fk[i+1][0],t)); S.focus=fo; S.fade=ss(0,.9,t)*(1-ss(11.62,11.98,t)); S.mist=1; S.exp=mx(mx(1.9,1.6,ss(9.3,10.2,t)),1.62,ss(-2,12,fr)); S.drop=[0,0];for(const h of[1.15,4.98,8.52]){const q=t-h;if(q>-.5&&q<0)S.drop=[2.85-4.905*Math.pow(q+.76,2),0];else if(q>=0&&q<2)S.drop=[0,q+.001]} return S }
// ---------------------------------------------------------------- σχεδίαση
let RT=null; const fm=F32?[gl.RGBA16F,gl.RGBA,gl.HALF_FLOAT]:[gl.RGBA16F,gl.RGBA,gl.HALF_FLOAT];
function size(w,h,sw,sh){ if(RT){for(const f of RT.all){gl.deleteTexture(f.t);gl.deleteFramebuffer(f)}} const mk=(a,b)=>fbo([tex(a,b,fm[0],0,0,false)]); cv.width=w;cv.height=h; RT={scene:mk(sw,sh),dof:mk(sw,sh),b:[]}; let a=sw,b=sh;for(let i=0;i<7;i++){a=Math.max(2,a>>1);b=Math.max(2,b>>1);RT.b.push(mk(a,b))} RT.all=[RT.scene,RT.dof,...RT.b]; RT.k=[w,h,sw,sh].join() }
function uni(S,w,h,jx,jy,seed,steps,q){ const p=pScene,f=(n,...v)=>gl['uniform'+v.length+'f'](loc(p,n),...v); gl.useProgram(p); f('uRes',w,h);f('uJit',jx,jy);f('uT',S.t);f('uSeed',seed);f('uFov',S.fov);f('uCam',...S.cam);gl.uniformMatrix3fv(loc(p,'uCamM'),false,S.m);gl.uniform1fv(loc(p,'uLamp'),S.lamp);f('uBulb',S.bulb);f('uEnd',S.end);f('uSide',S.side);f('uSpill',S.spill);f('uFront',S.front);f('uTilt',S.tilt);f('uFall',S.fall);f('uHandMode',S.hm);f('uHandOn',S.hon);f('uHR',S.hr);f('uCoil',S.coil);f('uMist',S.mist);f('uBreath',S.breath);f('uFig',...S.fig);f('uDrop',...S.drop);f('uHS',...S.hs);f('uC0',...S.c0);f('uC1',...S.c1);f('uC2',...S.c2);gl.uniform4fv(loc(p,'uHA'),S.ha.flat());gl.uniform4fv(loc(p,'uHB'),S.hb.flat());gl.uniform1i(loc(p,'uSteps'),steps);gl.uniform1i(loc(p,'uQ'),q);T(p,'uA',tA,0);T(p,'uB',tB,1);T(p,'uTxt',tW,2);T(p,'uLab',tL,3) }
function post(S,seed){ const p=pPost; gl.useProgram(p); const u1=(n,v)=>gl.uniform1f(loc(p,n),v),md=m=>gl.uniform1i(loc(p,'uMode'),m),px=(a,b)=>gl.uniform2f(loc(p,'uPx'),a,b); u1('uFocus',S.focus);u1('uAp',.0038);u1('uFade',S.fade);u1('uSeed',seed%97);u1('uAsp',RT.scene.w/RT.scene.h);u1('uExp',S.exp); T(p,'uBlm',tB,1);
  md(0);bind(RT.dof);T(p,'uSrc',RT.scene.t,0);tri(); md(1);let s=RT.dof;for(const b of RT.b){bind(b);T(p,'uSrc',s.t,0);px(1/s.w,1/s.h);tri();s=b} md(2);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE);for(let i=RT.b.length-1;i>0;i--){bind(RT.b[i-1]);T(p,'uSrc',RT.b[i].t,0);px(1/RT.b[i].w,1/RT.b[i].h);tri()} gl.disable(gl.BLEND); md(3);bind(null);T(p,'uSrc',RT.dof.t,0);T(p,'uBlm',RT.b[0].t,1);tri() }
const HAL=(i,b)=>{let f=1,r=0;while(i>0){f/=b;r+=f*(i%b);i=Math.floor(i/b)}return r};
/** Ένα καρέ. n δείγματα: εξομάλυνση και θάμπωμα κίνησης (διαφράγμα 180 μοιρών στα 24 καρέ). Στην εξαγωγή χωρίζεται σε λωρίδες. */
function frame(t,n,seed,steps,q,shut){ const S=state(t); bind(RT.scene); gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT); gl.enable(gl.BLEND);gl.blendColor(1/n,1/n,1/n,1/n);gl.blendFunc(gl.CONSTANT_COLOR,gl.ONE);
  for(let i=0;i<n;i++){ uni(n>1&&shut?state(cl(t+((i+.5)/n-.5)*shut,0,DUR)):S,RT.scene.w,RT.scene.h,HAL(i+1,2)-.5,HAL(i+1,3)-.5,(seed*7+i*13)%251,steps,q); tri(); if(OFF){gl.flush()} }
  gl.disable(gl.BLEND); post(S,seed) }
