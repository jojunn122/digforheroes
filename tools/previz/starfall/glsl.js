// Общие куски шейдеров: шум, небо с разломом, свет, тени.
export const HEAD = `precision highp float; precision highp int; precision highp sampler2D;
`;
export const NOISE = `
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec2 h22(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973)); q+=dot(q,q.yzx+33.33); return fract((q.xx+q.yz)*q.zy); }
float h31(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
vec3 h33(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.xxy+p.yxx)*p.zyx); }
float n1(float x){ float i=floor(x),f=x-i; f=f*f*(3.-2.*f); return mix(h11(i+91.7),h11(i+92.7),f)*2.-1.; }
float n2(vec2 x){ vec2 i=floor(x),f=x-i; f=f*f*(3.-2.*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float n3(vec3 x){ vec3 i=floor(x),f=x-i; f=f*f*(3.-2.*f);
 return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
            mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm2(vec2 p,int o){ float a=.5,s=0.; for(int i=0;i<o;i++){ s+=a*n2(p); p=mat2(1.6,1.2,-1.2,1.6)*p+7.3; a*=.5; } return s; }
float fbm3(vec3 p,int o){ float a=.5,s=0.; for(int i=0;i<o;i++){ s+=a*n3(p); p=p*2.03+vec3(5.1,1.7,9.2); a*=.5; } return s; }
// трещины: расстояние до ближней границы ячеек, номер ячейки
vec3 vor2(vec2 x){ vec2 n=floor(x),f=x-n; vec2 mg,mr; float md=8.,id=0.;
 for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ vec2 g=vec2(i,j),o=h22(n+g),r=g+o-f; float d=dot(r,r); if(d<md){ md=d; mr=r; mg=g; id=h21(n+g+3.1);} }
 float e=8.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ vec2 g=mg+vec2(i,j),o=h22(n+g),r=g+o-f; if(dot(mr-r,mr-r)>1e-5) e=min(e,dot(.5*(mr+r),normalize(r-mr))); }
 return vec3(e,id,md); }
vec2 vor3(vec3 x){ vec3 n=floor(x),f=x-n; float a=8.,b=8.; for(int k=-1;k<=1;k++)for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ vec3 g=vec3(i,j,k),r=g+h33(n+g)-f; float d=dot(r,r); if(d<a){b=a;a=d;}else if(d<b)b=d; } return vec2(sqrt(a),sqrt(b)); }
vec3 lavaRamp(float h){ h=clamp(h,0.,1.); vec3 c=mix(vec3(.10,.004,.004),vec3(.95,.09,.015),smoothstep(.02,.42,h)); c=mix(c,vec3(1.7,.52,.07),smoothstep(.35,.72,h)); return mix(c,vec3(2.5,1.35,.42),smoothstep(.7,1.,h)); }
`;
// НЕБО. Разлом: большой круг через uV вдоль uT, uN поперёк. uOpen: раскрытие 0..1, uFront: докуда долетела линия (радианы)
export const SKY = `
uniform vec3 uV,uT,uN; uniform float uOpen,uFront,uLineI,uDark,uNebZoom,uTime,uSkyLit,uFire;
uniform sampler2D tNeb,tCloud;
float half_(float a,float s){ float k=cos(clamp(a/2.0,-1.,1.)*1.5708); return uOpen*.235*pow(max(k,0.),.75)*(1.+.13*n1(a*3.+s*7.)+.06*n1(a*11.+s*3.)+.022*n1(a*37.+s*13.)); }
vec3 rift(vec3 d){ float a=atan(dot(d,uT),dot(d,uV)),h=asin(clamp(dot(d,uN),-1.,1.)); return vec3(half_(a,sign(h))-abs(h),a,h); }
vec3 space(vec3 d){ float z=dot(d,uV); vec2 q=vec2(dot(d,uT),dot(d,uN))/max(z,-.0+.05); if(z<.05)q=vec2(9.); q*=1.-uNebZoom; vec2 u=q*.36+.5; vec3 c=texture(tNeb,clamp(u,.002,.998)).rgb; return c; }
vec2 zen(vec3 d){ float r=acos(clamp(d.y,-1.,1.))/3.14159; vec2 q=normalize(d.xz+1e-5); return q*r+.5; }
vec3 clouds(vec3 d,vec3 r){
 // половины неба разъезжаются: облака уходят от разреза
 float w=half_(r.y,sign(r.z)); vec3 dd=normalize(d-uN*sign(r.z)*w*exp(-max(-r.x,0.)*1.6));
 vec2 u=zen(dd)+uTime*vec2(.0007,.0004); vec4 c=texture(tCloud,u); float den=c.r;
 float up=clamp(d.y,0.,1.); vec3 base=mix(vec3(.030,.021,.052),vec3(.010,.008,.022),smoothstep(0.,.55,up));
 vec3 col=base*(.35+1.5*den)+vec3(.020,.016,.036)*c.g*1.4;
 float near=exp(-max(-r.x,0.)*4.2)*uOpen; // край облаков светится
 col+=vec3(.42,.16,1.)*near*(.03+.95*pow(den,1.8)+.6*max(c.g,0.))*.42;
 col+=vec3(1.,.30,.07)*uFire*(.15+den)*.35;
 return col; }
vec3 skyCol(vec3 d,bool full){
 vec3 r=rift(d); float in_=smoothstep(-.0012,.0022,r.x)*step(.0008,uOpen); vec3 col=vec3(0.);
 if(in_<.999) col=clouds(d,r)*(1.-in_);
 if(in_>.001){ vec3 s=space(d); float rim=exp(-max(r.x,0.)*26.); s+=vec3(.55,.22,1.)*rim*.30; col+=s*in_; }
 float on=smoothstep(uFront,uFront-.05,r.y)*smoothstep(-2.05,-1.7,r.y); // линия уже здесь
 float e=uOpen>.0005?abs(r.x):abs(r.z); float th=.0011+.0004*uOpen;
 float taper=pow(max(cos(clamp(r.y/2.0,-1.,1.)*1.5708),0.),.5);
 col+=on*uLineI*taper*(vec3(5.,4.,6.5)*smoothstep(th*1.7,th*.3,e)+vec3(.62,.24,1.6)*exp(-e*130.)+vec3(.10,.035,.30)*exp(-e*16.));
 if(uOpen<.001){ float q=length(vec2((r.y-uFront)*1.,r.z)); col+=uLineI*step(uFront,1.9)*(vec3(9.,8.,11.)*exp(-q*160.)+vec3(1.2,.5,2.8)*exp(-q*22.)); }
 // дымка у горизонта
 float hz=exp(-max(d.y,0.)*9.); col=mix(col,vec3(.018,.012,.038)+vec3(.16,.05,.38)*uOpen*uSkyLit*.30+vec3(.9,.22,.05)*uFire*.5,hz*.72);
 return col*uDark; }
`;
export const LIGHT = `
uniform vec3 uKeyDir,uKeyCol,uFillDir,uFillCol,uAmbUp,uAmbDn,uPl,uPlCol,uCam,uFogCol; uniform float uPlR,uFogK;
uniform mat4 uShA,uShB; uniform highp sampler2D tShA,tShB; uniform vec2 uShOn;
float shadow(sampler2D t,mat4 m,vec3 p,float bias){ vec4 q=m*vec4(p,1.); vec3 s=q.xyz/q.w*.5+.5; if(s.x<.003||s.y<.003||s.x>.997||s.y>.997||s.z>1.)return 1.; float r=0.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ r+=step(s.z-bias,texture(t,s.xy+vec2(i,j)*.00055).r); } return r/9.; }
float RIM=1.; float wrap(float d,float w){ return max(0.,(d+w)/(1.+w)); }
vec3 lit(vec3 P,vec3 N,vec3 alb,float rough,float metal,vec3 V){
 float ka=uShOn.x>.5?shadow(tShA,uShA,P+N*.03,.0012):1.; vec3 toP=uPl-P; float dp=length(toP); vec3 Lp=toP/dp; float kb=uShOn.y>.5?shadow(tShB,uShB,P+N*.03,.0012):1.;
 vec3 pc=uPlCol/(1.+pow(max(dp-uPlR,0.)/90.,2.));
 vec3 dif=uKeyCol*wrap(dot(N,uKeyDir),.12)*ka+pc*wrap(dot(N,Lp),.25)*mix(.12,1.,kb)+uFillCol*wrap(dot(N,uFillDir),.3)+mix(uAmbDn,uAmbUp,N.y*.5+.5);
 float e=mix(6.,90.,pow(1.-rough,2.)); vec3 H=normalize(uKeyDir+V),Hp=normalize(Lp+V),Hf=normalize(uFillDir+V); float k=(e+6.)/40.;
 vec3 sp=uKeyCol*pow(max(dot(N,H),0.),e)*ka*k+pc*pow(max(dot(N,Hp),0.),e)*mix(.1,1.,kb)*k+uFillCol*pow(max(dot(N,Hf),0.),e)*k*.7;
 float f=pow(1.-max(dot(N,V),0.),4.); vec3 rim=(uKeyCol*ka*max(dot(N,uKeyDir)+.4,0.)+pc*.6*max(dot(N,Lp)+.4,0.)*mix(.2,1.,kb)+uAmbUp*.8+uFillCol*max(dot(N,uFillDir)+.4,0.))*f;
 vec3 sc=mix(vec3(.05),alb,metal); return alb*dif*(1.-metal*.75)+sp*sc*(1.-rough*.75)*2.2+rim*mix(vec3(.30),alb*1.6,metal)*(1.-rough*.45)*RIM; }
vec3 fog(vec3 c,vec3 P){ float d=distance(P,uCam); float h=exp(-max(P.y,0.)*.012); float f=1.-exp(-d*uFogK*h); return mix(c,uFogCol,clamp(f,0.,1.)); }
`;
