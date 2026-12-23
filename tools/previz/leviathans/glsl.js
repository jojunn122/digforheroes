// Общие куски шейдеров: шум, закатное небо, свет, тени, море, огромные волны.
export const HEAD = `precision highp float; precision highp int; precision highp sampler2D;
`;
export const NOISE = `
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec2 h22(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973)); q+=dot(q,q.yzx+33.33); return fract((q.xx+q.yz)*q.zy); }
float h31(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float n1(float x){ float i=floor(x),f=x-i; f=f*f*(3.-2.*f); return mix(h11(i+91.7),h11(i+92.7),f)*2.-1.; }
float n2(vec2 x){ vec2 i=floor(x),f=x-i; f=f*f*(3.-2.*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float n3(vec3 x){ vec3 i=floor(x),f=x-i; f=f*f*(3.-2.*f);
 return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
            mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm2(vec2 p,int o){ float a=.5,s=0.; for(int i=0;i<o;i++){ s+=a*n2(p); p=mat2(1.6,1.2,-1.2,1.6)*p+7.3; a*=.5; } return s; }
float fbm3(vec3 p,int o){ float a=.5,s=0.; for(int i=0;i<o;i++){ s+=a*n3(p); p=p*2.03+vec3(5.1,1.7,9.2); a*=.5; } return s; }
// ячейки: расстояние до ближней границы, номер ячейки, расстояние до центра
vec3 vor2(vec2 x){ vec2 n=floor(x),f=x-n; vec2 mg,mr; float md=8.,id=0.;
 for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ vec2 g=vec2(i,j),o=h22(n+g),r=g+o-f; float d=dot(r,r); if(d<md){ md=d; mr=r; mg=g; id=h21(n+g+3.1);} }
 float e=8.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ vec2 g=mg+vec2(i,j),o=h22(n+g),r=g+o-f; if(dot(mr-r,mr-r)>1e-5) e=min(e,dot(.5*(mr+r),normalize(r-mr))); }
 return vec3(e,id,md); }
`;
// НЕБО: закат. uStorm: тучи закрывают всё, uDark: мир гаснет, uHoleD/uHoleR: дыра, которую удар пробил в облаках
export const SKY = `
uniform vec3 uSun; uniform vec2 uHoleC; uniform float uSunR,uSunK,uStorm,uDark,uHoleR,uFlash,uTime,uDawn; uniform sampler2D tCloud;
// точка на слое облаков; дыра раздвигает их от центра. rimc: вал по краю дыры
vec2 pushed(vec2 q,out float inside,out float rimc){ inside=0.; rimc=0.; if(uHoleR<.001) return q; vec2 s=q-uHoleC; float r=length(s)+1e-4; s/=r; float w=uHoleR*(1.+.15*n1(s.x*2.3+s.y*1.7+4.)+.06*n1(s.x*5.-s.y*4.)); inside=smoothstep(w*1.03,w*.93,r); rimc=exp(-pow((r-w*1.13)/(w*.15+.02),2.)); float t2=sqrt(max(r*r-w*w,0.)); return uHoleC+s*mix(t2,r,smoothstep(w*1.2,w*3.+.3,r)); }
vec3 skyCol(vec3 d,bool full){
 float e=max(d.y,0.); vec2 h=normalize(d.xz+1e-5); float az=.5+.5*dot(h,normalize(uSun.xz)); float mu=dot(d,uSun),ang=acos(clamp(mu,-1.,1.)); float S=uSunK;
 vec3 hor=mix(vec3(.026,.045,.115),vec3(.78,.165,.030)*S+vec3(.02,.025,.06),pow(az,4.)); vec3 mid=mix(vec3(.020,.026,.085),vec3(.20,.026,.065)*S+vec3(.015,.018,.055),pow(az,2.2)); vec3 col=mix(hor,mid,smoothstep(0.,.15,e)); col=mix(col,vec3(.010,.016,.060),smoothstep(.08,.62,e));
 col+=S*(vec3(1.5,.46,.09)*exp(-ang*ang*26.)*.50+vec3(.8,.16,.04)*exp(-ang*3.2)*.22);
 // само солнце: огромное, снизу краснее
 float disc=smoothstep(uSunR+.0022,uSunR-.0022,ang); float vy=clamp((d.y-uSun.y)/uSunR*.5+.5,0.,1.); vec3 sc=mix(vec3(3.4,.42,.05),vec3(5.6,2.35,.50),smoothstep(.05,.95,vy)); col=mix(col,sc*S,disc*step(.01,S));
 float in_,rimc; vec2 cu=pushed(d.xz/(e+.16),in_,rimc); vec3 q=d; in_*=smoothstep(.02,.12,d.y); rimc*=smoothstep(.02,.12,d.y);
 // полосы облаков у горизонта
 float eq=max(q.y,0.); float ah=atan(q.x,-q.z); float bar=fbm2(vec2(ah*3.2+4.,q.y*34.+1.3*n2(vec2(ah*2.,3.))+uTime*.01),5); float bm=smoothstep(.52,.66,bar)*smoothstep(.0,.03,q.y)*smoothstep(.34,.10,q.y)*(1.-in_);
 vec3 bc=mix(vec3(.040,.030,.085),vec3(.22,.022,.035)*S+vec3(.02,.016,.045),pow(az,5.)); col=mix(col,bc+S*vec3(1.3,.38,.09)*exp(-ang*6.)*.35*(1.-smoothstep(.60,.80,bar)),bm*.86);
 // высокие облака в перспективе
 if(full||uStorm>.02){ vec2 u=cu; vec4 c=texture(tCloud,u*.055+vec2(.5+uTime*.0011,.5)),c2=texture(tCloud,u*.021+vec2(.31,.77)-uTime*.0007); float den=mix(c.r,c2.r,.55); float cov=mix(.50,.12,uStorm); float a=smoothstep(cov,cov+.34,den)*smoothstep(.0,.10,q.y); float rel=mix(c.g,c2.g,.5);
  if(uHoleR>.001){ a=max(a*(1.-in_),rimc*.85*smoothstep(.20,.55,den+.25)*(1.-in_)); }
  vec3 warm=vec3(1.25,.30,.10)*S*pow(az,2.5)*(.16+.7*max(rel,0.)); vec3 cc=mix(vec3(.050,.040,.095),vec3(.020,.030,.055),uStorm)*(.35+1.1*den)+vec3(.05,.06,.10)*max(rel,0.)*2.+warm*(1.-.75*uStorm); cc+=uFlash*vec3(.35,.60,1.)*(.10+.55*max(rel,0.)+.25*den); cc+=rimc*vec3(1.2,.72,.38)*uDawn*(.25+max(rel,0.)*2.);
  col=mix(col,cc,a*mix(.80,.97,uStorm)); }
 if(in_>.001){ vec2 cr=d.xz/(e+.16); float hr=length(cr-uHoleC)/max(uHoleR,.01); float ws=texture(tCloud,cr*.13+.2).r; vec3 cl_=mix(mix(vec3(.030,.070,.20),vec3(.42,.20,.34),smoothstep(.30,.86,hr)),vec3(1.25,.60,.20),smoothstep(.74,1.10,hr))*(.60+.5*ws)+vec3(.55,.32,.40)*smoothstep(.50,.85,ws)*.30*smoothstep(.2,.8,hr); { vec2 g=cr*30.,c=floor(g),h=fract(sin(vec2(dot(c,vec2(127.1,311.7)),dot(c,vec2(269.5,183.3))))*43758.5453); float sd_=length((fract(g)-.2-.6*h)*vec2(1.,1.)); cl_+=vec3(1.5,1.7,2.1)*smoothstep(.10*(.4+h.x),0.,sd_)*step(.55,h.y)*(1.-smoothstep(.55,.95,hr))*1.6; } col=mix(col,cl_,in_*min(uDawn,1.)*.62); } // за облаками ясное вечернее небо
 float hz=exp(-e*13.); col=mix(col,mix(vec3(.030,.042,.085),vec3(.95,.25,.07)*S+vec3(.02,.03,.05),pow(az,6.))*(1.-.6*uStorm),hz*.40*(1.-disc)); col+=uFlash*vec3(.10,.20,.36)*hz;
 return col*uDark; }
`;
export const LIGHT = `
uniform vec3 uKeyDir,uKeyCol,uFillDir,uFillCol,uAmbUp,uAmbDn,uFL,uFR,uFCol,uBl,uBlCol,uCam,uFogCol; uniform float uFogK,uClipY;
uniform mat4 uShA; uniform highp sampler2D tShA; uniform float uShOn;
float shadow(vec3 p){ vec4 q=uShA*vec4(p,1.); vec3 s=q.xyz/q.w*.5+.5; if(s.x<.003||s.y<.003||s.x>.997||s.y>.997||s.z>1.)return 1.; float r=0.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ r+=step(s.z-.0014,texture(tShA,s.xy+vec2(i,j)*.0006).r); } return r/9.; }
float RIM=1.; float wrap(float d,float w){ return max(0.,(d+w)/(1.+w)); }
vec3 lit(vec3 P,vec3 N,vec3 alb,float rough,float metal,vec3 V){
 float ka=uShOn>.5?shadow(P+N*.04):1.; float e=mix(6.,90.,pow(1.-rough,2.)),k=(e+6.)/40.; vec3 dif=uKeyCol*wrap(dot(N,uKeyDir),.12)*ka+uFillCol*wrap(dot(N,uFillDir),.3)+mix(uAmbDn,uAmbUp,N.y*.5+.5); vec3 H=normalize(uKeyDir+V),Hf=normalize(uFillDir+V);
 vec3 sp=uKeyCol*pow(max(dot(N,H),0.),e)*ka*k+uFillCol*pow(max(dot(N,Hf),0.),e)*k*.7; float f=pow(1.-max(dot(N,V),0.),4.); vec3 rim=uKeyCol*ka*max(dot(N,uKeyDir)+.4,0.)+uAmbUp*.8+uFillCol*max(dot(N,uFillDir)+.4,0.);
 for(int i=0;i<3;i++){ vec3 c=i==2?uBlCol:uFCol; if(c.b<.002)continue; vec3 L=(i==0?uFL:i==1?uFR:uBl)-P; float d=length(L); L/=d; float at=i==2?1.:1./(1.+d*d*.055); vec3 c2=c*at; dif+=c2*wrap(dot(N,L),.22); sp+=c2*pow(max(dot(N,normalize(L+V)),0.),e)*k; rim+=c2*max(dot(N,L)+.4,0.); }
 vec3 sc=mix(vec3(.05),alb,metal); return alb*dif*(1.-metal*.75)+sp*sc*(1.-rough*.75)*2.2+rim*f*mix(vec3(.30),alb*1.6,metal)*(1.-rough*.45)*RIM; }
vec3 fog(vec3 c,vec3 P){ float d=distance(P,uCam); float h=exp(-max(P.y,0.)*.010); float f=1.-exp(-d*uFogK*h); return mix(c,uFogCol,clamp(f,0.,1.)); }
`;
// МОРЕ: крупная форма. uPulse: два фронта бегут в стороны, uRing: кольцо от столкновения
export const SEAF = `
uniform float uSea,uSwell,uChop,uBuzz,uTime; uniform vec3 uPulse,uPulse2,uHit; uniform vec4 uRing;
float pulse(vec2 p,vec3 k){ float w=k.y*(1.+.25*n1(p.y*.03+k.x*.002)); float x=(abs(p.x)-k.x-6.*n1(p.y*.021+3.))/w; return k.z*(exp(-x*x)-.45*exp(-pow(x+1.9,2.)*.6)); }
float macro(vec2 p){ float h=uSwell*(sin(p.x*.05+uTime*.9)*.5+sin(p.y*.037+p.x*.02-uTime*.7)*.6+sin((p.x+p.y)*.11+uTime*1.6)*.22+.9*(n2(p*.045+uTime*.12)-.5));
 if(uPulse.z>.001) h+=pulse(p,uPulse); if(uPulse2.z>.001) h+=pulse(p,uPulse2);
 if(uRing.z>.001){ float r=distance(p,uHit.xz); float x=(r-uRing.x)/uRing.y; h+=uRing.z*(exp(-x*x)*(1.+.35*n1(atan(p.y-uHit.z,p.x)*9.))+.35*sin(x*2.2)*exp(-x*x*.10)*step(x,0.)); }
 return h*smoothstep(8.,75.,length(p)); }
`;
// ОГРОМНАЯ ВОЛНА: профиль из точек, от пологого вала (uPA) до гребня с козырьком (uPB). u вдоль профиля от спины к подошве, z вдоль гребня
export const WAVE = `
uniform vec2 uPA[12],uPB[12]; uniform float uH,uGap,uCurl,uSide,uNear,uFar,uSea,uTime,uRag,uOpenV,uShut,uWob;
vec2 cr(vec2 a,vec2 b,vec2 c,vec2 d,float t){ return .5*((2.*b)+(-a+c)*t+(2.*a-5.*b+4.*c-d)*t*t+(-a+3.*b-3.*c+d)*t*t*t); }
vec2 prof(float u,float c){ float f=clamp(u,0.,.99999)*11.; int i=int(f); float t=f-float(i); int a=max(i-1,0),b=i,d=min(i+1,11),e=min(i+2,11); return cr(mix(uPA[a],uPB[a],c),mix(uPA[b],uPB[b],c),mix(uPA[d],uPB[d],c),mix(uPA[e],uPB[e],c),t); }
float envH(float z){ return smoothstep(uNear,uNear-70.,z)*mix(1.,.55,smoothstep(uFar+260.,uFar,z))*smoothstep(uFar-40.,uFar+60.,z); }
vec3 waveP(float u,float z,out float H){
 float s=uSide; H=uH*envH(z)*(1.+uWob*(.15*n1(z*.012+s*5.)+.08*n1(z*.041+s*2.+uTime*.3))); float c=clamp(uCurl+uWob*(.30*n1(z*.010+s*3.+uTime*.10)+.10*n1(z*.05)),0.,1.12); vec2 q=prof(u,c);
 float lip=exp(-pow((u-.44)/.075,2.)); // бахрома козырька: рваные пальцы пены
 float fing=n1(z*.16+s*9.+uTime*.6)+.6*n1(z*.43+s*4.-uTime*.9)+.35*n1(z*1.1); q+=vec2(.06,-.055)*lip*fing*uRag;
 q.x+=.030*n1(z*.035+u*4.+uTime*.5)*smoothstep(0.,.3,u); 
 float gap=uGap*(1.-uShut*smoothstep(-90.,-620.,z))+uOpenV*max(z+50.,0.)*.55+uWob*uGap*.10*n1(z*.008+s*7.); return vec3(s*(gap-q.x*H),uSea-.6+q.y*H,z); }
`;
