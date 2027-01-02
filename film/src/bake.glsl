#version 300 es
precision highp float; precision highp int;
in vec2 vUv; layout(location=0) out vec4 oA; layout(location=1) out vec4 oB;
float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973)); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec2 h22(vec2 p){ return vec2(h21(p),h21(p+71.7))*2.-1.; }
float gn(vec2 x, vec2 per, float s){           // gradient noise που επαναλαμβάνεται
  vec2 i=floor(x),f=x-i,u=f*f*f*(f*(f*6.-15.)+10.);
  #define G(o) dot(h22(mod(i+o,per)+s),f-o)
  return mix(mix(G(vec2(0,0)),G(vec2(1,0)),u.x),mix(G(vec2(0,1)),G(vec2(1,1)),u.x),u.y)*1.4;
}
float fbm(vec2 uv, vec2 per, int o, float s, float g){ float a=1.,r=0.,n=0.; for(int i=0;i<o;i++){ r+=a*gn(uv*per,per,s+float(i)*17.3); n+=a; a*=g; per*=2.; } return r/n; }
void main(){
  vec2 uv=vUv;
  vec2 w=vec2(fbm(uv,vec2(5),5,3.,.55),fbm(uv,vec2(5),5,41.,.55))*.11;
  float dmg=.5+.95*fbm(uv+w,vec2(5,4),8,7.,.52);
  float drip=fbm(vec2(uv.x+w.y*.10,uv.y),vec2(70,2),4,90.,.6); drip=smoothstep(.02,.55,drip)*smoothstep(-.25,.35,fbm(uv,vec2(7,3),3,120.,.5));
  float fine=.5+.9*fbm(uv,vec2(150),4,200.,.7);
  float r1=abs(fbm(uv+w*.7,vec2(6),6,300.,.55)), r2=abs(fbm(uv+w*.5+.3,vec2(9),6,330.,.55));
  float crack=max(1.-smoothstep(.0015,.0085,r1),(1.-smoothstep(.001,.0065,r2))*.8)*smoothstep(-.1,.2,fbm(uv,vec2(4),3,360.,.5));
  oA=vec4(dmg,drip,fine,crack);
  float blot=.5+.95*fbm(uv+w*.6,vec2(4),7,400.,.5);
  float scr=0.; for(int k=0;k<3;k++){ float a=float(k)*2.1+.4; vec2 d=vec2(floor(cos(a)*3.+.5),floor(sin(a)*3.+.5)); vec2 q=vec2(dot(uv,d),dot(uv,vec2(-d.y,d.x))); scr=max(scr,smoothstep(.34,.6,fbm(q+w*.03,vec2(3,220),2,500.+float(k)*9.,.5))); }
  float med=.5+.9*fbm(uv,vec2(28),5,600.,.6);
  float pits=smoothstep(.25,.5,fbm(uv,vec2(90),2,700.,.5));
  oB=vec4(blot,scr,med,pits);
}
