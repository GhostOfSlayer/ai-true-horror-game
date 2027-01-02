#version 300 es
precision highp float; precision highp sampler2D; in vec2 vUv; out vec4 O;
uniform sampler2D uSrc,uBlm; uniform vec2 uPx; uniform int uMode; uniform float uFocus,uAp,uFade,uSeed,uAsp,uExp,uWarm;
float h(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float coc(float z){ return clamp(uAp*abs(z-uFocus)/max(z,.05),0.,.016); }
vec3 tone(vec3 x){ x*=uExp; x=mat3(.842,.0784,.0792,.0423,.8785,.0792,.0424,.0784,.8791)*x; x=clamp((log2(max(x,1e-10))+12.47393)/16.5,0.,1.); vec3 a=x*x,b=a*a; x=15.5*b*a-40.14*b*x+31.96*b-6.868*a*x+.4298*a+.1191*x-.00232;
  float l=dot(x,vec3(.2126,.7152,.0722)); x=pow(max(x,0.),vec3(1.36+.20*uWarm)); x=mix(vec3(dot(x,vec3(.2126,.7152,.0722))),x,1.22); x=mat3(1.1968,-.0980,-.0990,-.0528,1.1519,-.0989,-.0529,-.0980,1.1511)*x; return clamp(x,0.,1.); }
void main(){
  if(uMode==0){ vec4 c=texture(uSrc,vUv); float cc=coc(c.a); vec3 s=c.rgb; float w=1.; float rn=h(gl_FragCoord.xy+uSeed)*6.283; for(int i=0;i<44;i++){ float f=(float(i)+.5)/44.; float a=float(i)*2.39996+rn; float r=sqrt(f)*.016; vec2 o=vec2(cos(a),sin(a))*r*vec2(1./uAsp,1.); vec4 t=texture(uSrc,vUv+o); float tc=coc(t.a); float lim=t.a>c.a?min(tc,cc):tc; float k=smoothstep(r-.0012,r+.0012,lim); s+=min(t.rgb,vec3(30.))*k; w+=k; } O=vec4(s/w,c.a); }
  else if(uMode==1){ vec3 s=vec3(0); s+=texture(uSrc,vUv).rgb*4.; for(int i=0;i<4;i++){ vec2 o=vec2(i<2?-1:1,i%2==0?-1:1); s+=texture(uSrc,vUv+o*uPx).rgb; s+=texture(uSrc,vUv+o.yx*vec2(1,-1)*uPx*.0+vec2(i<2?float(i*2-1):0.,i>1?float(i*2-5):0.)*uPx*1.6).rgb; } O=vec4(min(s/12.,vec3(60.)),1.); }
  else if(uMode==2){ vec3 s=texture(uSrc,vUv).rgb*4.; for(int i=0;i<4;i++){ vec2 o=vec2(i<2?-1:1,i%2==0?-1:1); s+=texture(uSrc,vUv+o*uPx).rgb*2.; s+=texture(uSrc,vUv+vec2(i<2?float(i*2-1):0.,i>1?float(i*2-5):0.)*uPx*1.6).rgb; } O=vec4(s/16.,1.); }
  else { vec2 q=vUv-.5; float r2=dot(q*vec2(1.,.8),q*vec2(1.,.8)); vec2 ca=q*r2*.0042; vec3 c=vec3(texture(uSrc,vUv+ca).r,texture(uSrc,vUv).g,texture(uSrc,vUv-ca).b); vec3 b=texture(uBlm,vUv).rgb; c=c+b*vec3(.062,.052,.046); c*=mix(1.,smoothstep(.62,.02,r2),.72);
    c=tone(c); float l=dot(c,vec3(.3,.6,.1)); c+=vec3(-.004,.004,.007)*(1.-smoothstep(0.,.25,l)); float g=h(gl_FragCoord.xy+uSeed*17.)+h(gl_FragCoord.yx*1.3+uSeed*31.)-1.; c+=g*.021*(.35+1.3*sqrt(max(l,0.))*(1.-l)); c*=uFade; O=vec4(c+(h(gl_FragCoord.xy-uSeed*3.)-.5)/255.,1.); }
}
