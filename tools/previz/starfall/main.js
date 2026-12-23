// КАТСЦЕНА SELKA, предпросмотр: сцена, свет, камера, эффекты. Кадр зависит только от времени: renderFrame(t).
import * as THREE from 'three';
import { HEAD, NOISE, SKY, LIGHT } from './glsl.js';
import { V3, T, CUTS, clamp, ss, lin, mix, out3, rngOf, noise1, fbm, planetAt, planetSpeed, R, C, FROM, FALL, RIFT_T, RIFT_N, rock, column, slab, crust, sword } from './world.js';
import { shot } from './camera.js';

const Q = new URLSearchParams(location.search);
const W = +(Q.get('w') || 960), H = +(Q.get('h') || 402), SUB = +(Q.get('sub') || 1), FPS = +(Q.get('fps') || 30), FX = +(Q.get('fx') || 0.5);
const gl = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
gl.setSize(W, H); gl.autoClear = false; gl.outputColorSpace = THREE.LinearSRGBColorSpace; gl.toneMapping = THREE.NoToneMapping; gl.sortObjects = false;
document.body.appendChild(gl.domElement); gl.getContext().getExtension('EXT_color_buffer_float'); gl.getContext().getExtension('OES_texture_float_linear');

// ОБЩИЕ ЗНАЧЕНИЯ ШЕЙДЕРОВ
const u = (v) => ({ value: v });
const G = {
	uTime: u(0), uCam: u(V3()), uV: u(FROM), uT: u(RIFT_T), uN: u(RIFT_N), uOpen: u(0), uFront: u(-3), uLineI: u(0), uDark: u(1), uNebZoom: u(0), uSkyLit: u(0), uFire: u(0),
	tNeb: u(null), tCloud: u(null), tCrack: u(null), uKeyDir: u(V3(0.4, 0.7, 0.6).normalize()), uKeyCol: u(V3()), uFillDir: u(V3()), uFillCol: u(V3()), uAmbUp: u(V3()), uAmbDn: u(V3()),
	uPl: u(V3()), uPlCol: u(V3()), uPlR: u(R), uFogCol: u(V3()), uFogK: u(0.0009), uShA: u(new THREE.Matrix4()), uShB: u(new THREE.Matrix4()), tShA: u(null), tShB: u(null), uShOn: u(new THREE.Vector2(1, 0)),
	uCr: u(0), uCrackR: u(0), uHeat: u(0), uGround: u(0), uC: u(C), uFall: u(FALL), uRight: u(V3()), uUp: u(V3()), uFwd: u(V3()), tDepth: u(null), uNF: u(new THREE.Vector2(0.1, 9000)), uRes: u(new THREE.Vector2(W, H)),
	uBurn: u(0), uAsh: u(-1), uGleam: u(V3(0, 0, 0)), uBladeG: u(V3(-9, 0, 0)), uTail: u(1), uSpeed: u(0), uWind: u(V3(-0.62, 0.16, 0.77).normalize()),
};
const mat = (vs, fs, more = {}, uniforms = {}) => new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: HEAD + NOISE + vs, fragmentShader: HEAD + NOISE + fs, uniforms: { ...G, ...uniforms }, ...more });
const VS0 = `uniform mat4 projectionMatrix,viewMatrix,modelMatrix; in vec3 position;`;
const ADD = { transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor, side: THREE.DoubleSide };

// ЦЕЛИ
const rt = (w, h, o = {}) => new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, depthBuffer: false, ...o });
const main = rt(W, H, { depthBuffer: true }); main.depthTexture = new THREE.DepthTexture(W, H, THREE.FloatType);
const fxT = rt(Math.round(W * FX), Math.round(H * FX)), sharp = rt(W, H), acc = rt(W, H, { type: THREE.FloatType });
const SH = 2048, shT = [0, 1].map(() => { const r = rt(SH, SH, { depthBuffer: true, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }); r.depthTexture = new THREE.DepthTexture(SH, SH, THREE.FloatType); return r; });
G.tShA.value = shT[0].depthTexture; G.tShB.value = shT[1].depthTexture; G.tDepth.value = main.depthTexture;
// полноэкранный проход
const fsScene = new THREE.Scene(), fsCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), tri = new THREE.BufferGeometry();
tri.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
const fsMesh = new THREE.Mesh(tri); fsMesh.frustumCulled = false; fsScene.add(fsMesh);
const FV = `in vec3 position; out vec2 vUv; void main(){ vUv=position.xy*.5+.5; gl_Position=vec4(position.xy,0.,1.); }`;
const pass = (m, target) => { fsMesh.material = m; gl.setRenderTarget(target); gl.render(fsScene, fsCam); };
const full = (fs, uniforms = {}, more = {}) => mat(FV, `in vec2 vUv; out vec4 o;` + fs, { depthTest: false, depthWrite: false, ...more }, uniforms);

///////////////////////////////////////////////////////////////////////////////
// ЗАПЕКАЕМ: туманность, облака, трещины земли
function bake(size, fs, type = THREE.HalfFloatType) { const r = rt(size, size, { type, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter }); r.texture.wrapS = r.texture.wrapT = THREE.ClampToEdgeWrapping; pass(full(fs), r); return r.texture; }
G.tNeb.value = bake(4096, `void main(){ vec2 q=(vUv-.5)/.36; vec3 p=vec3(q*1.15,2.7);
 vec3 w=vec3(fbm3(p*1.1+3.1,5),fbm3(p*1.1+11.7,5),fbm3(p*1.1+23.,5))-.5; float a=fbm3(p*1.5+w*2.3,7),b=fbm3(p*2.6-w*2.1+7.,7),c=fbm3(p*.8+w*1.3+31.,5);
 float band=exp(-pow((q.y+.22*q.x*0.+.10*(c-.5)*4.)/.42,2.)); // ярче вдоль разреза
 float fil=pow(1.-abs(a*2.-1.),5.); float r1=pow(1.-abs(fbm3(p*4.2+w*3.4,7)*2.-1.),6.); float d=smoothstep(.42,.80,a)*band; float dust=smoothstep(.50,.72,b);
 vec3 col=vec3(.006,.004,.018)+vec3(.012,.006,.045)*smoothstep(.3,.7,c);
 col+=vec3(.20,.045,.70)*d*.62; col+=vec3(.85,.12,.72)*pow(d,3.)*.62*smoothstep(.36,.62,b); col+=vec3(.05,.16,.85)*smoothstep(.50,.8,c)*band*.42;
 col+=vec3(1.2,.55,1.6)*fil*band*smoothstep(.42,.7,b)*.26; col+=vec3(.55,.30,1.25)*r1*band*smoothstep(.40,.72,a)*.55; col+=vec3(.05,.22,.75)*r1*smoothstep(.45,.75,c)*.35; col*=1.-.90*dust*(.35+.65*band);
 vec2 k=(q-vec2(.52,.12))*vec2(1.,1.6); col+=vec3(.95,.45,1.35)*exp(-dot(k,k)*34.)*smoothstep(.30,.75,a)*.38; // светлое ядро в стороне от планеты
 for(int i=0;i<3;i++){ float s=float(160+i*190); vec2 g=q*s,id=floor(g),f=fract(g)-.5; float h=h21(id+float(i)*17.); vec2 o2=(h22(id+5.)-.5)*.6; col+=vec3(.85,.8,1.1)*step(.965,h)*exp(-dot(f-o2,f-o2)*26.)*(.12+.5*fract(h*913.))*(1.-.6*dust); }
 o=vec4(max(col,0.),1.); }`);
G.tCloud.value = bake(2048, `float cl(vec2 q){ vec2 w=vec2(fbm2(q*2.2+3.,5),fbm2(q*2.2+17.,5))-.5; float a=fbm2(q*3.4+w*1.7,8); return smoothstep(.30,.78,a); }
 void main(){ vec2 q=(vUv-.5)*6.; float a=cl(q),b=cl(q+vec2(-.05,-.07)); o=vec4(a,(a-b)*2.2,0.,1.); }`);
{ // трещины: ломаные от воронки, ветвятся. R тело трещины, G широкий свет вокруг
	const rnd = rngOf(77), seg = [];
	const grow = (x, z, a, len, w, lvl) => { let n = Math.ceil(len / 7); for (let i = 0; i < n; i++) { const st = 5 + rnd() * 5, k = 1 - i / n, b = a + (rnd() - 0.5) * 1.15; const nx = x + Math.cos(b) * st, nz = z + Math.sin(b) * st; seg.push([x, z, nx, nz, w * (0.25 + 0.75 * k), w * (0.25 + 0.75 * (1 - (i + 1) / n))]); x = nx; z = nz; if (lvl < 3 && rnd() < 0.24) grow(x, z, a + (rnd() < 0.5 ? -1 : 1) * (0.5 + rnd() * 0.7), len * k * (0.25 + 0.35 * rnd()), w * 0.55, lvl + 1); } };
	const n = 19; for (let i = 0; i < n; i++) { const a = (i + (rnd() - 0.5) * 0.6) / n * 6.2832; grow(Math.cos(a) * 62, Math.sin(a) * 62, a, 130 + rnd() * 210, 2.4 + rnd() * 2.6, 0); }
	{ const a = Math.atan2(-C.z - 12, -C.x + 7); grow(Math.cos(a) * 62, Math.sin(a) * 62, a, 118, 4.2, 1); grow(Math.cos(a + 0.18) * 62, Math.sin(a + 0.18) * 62, a + 0.16, 150, 3.6, 1); }
	const pos = [], sg = [], wd = []; for (const [a, b, c, d, w0, w1] of seg) { const L = Math.hypot(c - a, d - b), ux = (c - a) / L, uz = (d - b) / L, m = 16; const P = (s, k) => [(s < 0 ? a - ux * m : c + ux * m) - uz * m * k, (s < 0 ? b - uz * m : d + uz * m) + ux * m * k]; for (const [s, k] of [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]) { const q = P(s, k); pos.push(q[0], q[1], 0); sg.push(a, b, c, d); wd.push(w0, w1); } }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aS', new THREE.Float32BufferAttribute(sg, 4)); g.setAttribute('aW', new THREE.Float32BufferAttribute(wd, 2));
	const m = mat(`in vec3 position; in vec4 aS; in vec2 aW; out vec2 p; flat out vec4 s; flat out vec2 w; void main(){ p=position.xy; s=aS; w=aW; gl_Position=vec4(p/500.,0.,1.); }`,
		`in vec2 p; flat in vec4 s; flat in vec2 w; out vec4 o; void main(){ vec2 a=s.xy,b=s.zw,d=b-a; vec2 q=p+(vec2(n2(p*.55),n2(p*.55+31.))-.5)*2.6+(vec2(n2(p*1.7),n2(p*1.7+9.))-.5)*.9; float k=clamp(dot(q-a,d)/dot(d,d),0.,1.); float r=length(q-a-d*k),ww=mix(w.x,w.y,k); o=vec4(clamp(1.-r/ww,0.,1.),exp(-max(r-ww*.5,0.)/(ww*1.6))*min(ww/2.5,1.)*step(r,15.),0.,1.); }`,
		{ depthTest: false, depthWrite: false, transparent: true, blending: THREE.CustomBlending, blendEquation: THREE.MaxEquation, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, side: THREE.DoubleSide });
	const s = new THREE.Scene(), q = new THREE.Mesh(g, m); q.frustumCulled = false; s.add(q); const r = rt(4096, 4096, { type: THREE.UnsignedByteType, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter }); gl.setRenderTarget(r); gl.setClearColor(0, 0); gl.clear(); gl.render(s, fsCam); G.tCrack.value = r.texture; r.texture.anisotropy = 8;
}
gl.setClearColor(0, 0);

///////////////////////////////////////////////////////////////////////////////
const scene = new THREE.Scene(), fx = new THREE.Scene(), casters = [];
const SOLID_FS = `uniform sampler2D tNeb; uniform float uTime,uDark; out vec4 o; in vec3 vP,vN;` + LIGHT;
// ЗЕМЛЯ: сетка кольцами вокруг воронки
const CRATER = `uniform float uCr; uniform vec3 uC; float crater(vec2 p){ float r=distance(p,uC.xz),a=atan(p.y-uC.z,p.x-uC.x); float j=n1(a*3.)*.5+n1(a*8.+4.)*.35; float rr=r+j*9.; float h=-30.*(1.-smoothstep(18.,92.,rr))+(9.+6.*j)*exp(-pow((rr-98.)/19.,2.))+3.*exp(-pow((rr-128.)/20.,2.))*(.5+j); return h*uCr; }
float base(vec2 p){ float d=length(p); float k=smoothstep(26.,130.,d); return ((n2(p*.018)-.5)*9.+(n2(p*.06)-.5)*2.6)*k-3.*k; }`;
{
	const rings = [], RN = 150, AN = 288; for (let i = 0; i <= RN; i++) rings.push(i < 90 ? i * 2.7 : 243 * Math.pow(4000 / 243, (i - 90) / (RN - 90)));
	const pos = new Float32Array((RN + 1) * AN * 3), idx = []; rings.forEach((r, i) => { for (let k = 0; k < AN; k++) { const a = k / AN * 6.28318; pos.set([C.x + Math.cos(a) * r, 0, C.z + Math.sin(a) * r], (i * AN + k) * 3); } });
	for (let i = 0; i < RN; i++) for (let k = 0; k < AN; k++) { const a = i * AN + k, b = i * AN + (k + 1) % AN, c = a + AN, d = b + AN; idx.push(a, b, c, b, d, c); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setIndex(idx);
	const m = mat(VS0 + CRATER + `out vec3 vP; void main(){ vec3 p=position; p.y=base(p.xz)*(1.-uCr*(1.-smoothstep(90.,170.,distance(p.xz,uC.xz))))+crater(p.xz); vP=p; gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
		`in vec3 vP; out vec4 o; uniform float uCr,uCrackR,uHeat,uGround; uniform vec3 uC; uniform sampler2D tCrack;` + SKY + LIGHT.replace('uniform vec3 uKeyDir', 'uniform vec3 uKeyDir') + `
void main(){ vec3 P=vP; float d=distance(P,uCam); vec3 V=normalize(uCam-P); vec3 Ng=normalize(cross(dFdx(P),dFdy(P))); if(Ng.y<0.)Ng=-Ng; Ng=normalize(mix(Ng,vec3(0,1,0),.35));
 float nearK=exp(-d*.018),midK=exp(-d*.0035); vec2 wq=P.xz+(vec2(n2(P.xz*.35),n2(P.xz*.35+9.))-.5)*1.8;
 vec3 a=vor2(wq/8.5); vec3 b=d<90.?vor2(wq/2.3+4.):vec3(.3,.5,0.); float n=fbm2(P.xz*.9,d<120.?5:3),big=fbm2(P.xz*.012+4.,4);
 float ga=smoothstep(0.,.055,a.x),gb=smoothstep(0.,.05,b.x);
 float hgt=ga*.55*midK+gb*.13*nearK+n*.42*midK+a.y*.35*midK+fbm2(P.xz*5.,3)*.10*nearK;
 vec3 sx=dFdx(P),sy=dFdy(P); vec3 r1=cross(sy,Ng),r2=cross(Ng,sx); float det=dot(sx,r1); vec3 gr=sign(det)*(dFdx(hgt)*r1+dFdy(hgt)*r2); vec3 N=normalize(abs(det)*Ng-gr*.9);
 vec3 alb=mix(vec3(.018,.015,.026),vec3(.050,.043,.066),n*.7+a.y*.35)*(.35+.65*ga)*(.7+.3*gb)*(.6+.8*big);
 float rc=distance(P.xz,uC.xz); float burnt=uCr*(1.-smoothstep(60.,210.,rc+n*50.)); alb=mix(alb,vec3(.020,.015,.017)*(.6+n),burnt);
 float wet=smoothstep(.47,.60,big+n*.10)*(1.-burnt)*smoothstep(9.,24.,length(P.xz)); vec3 Nw=normalize(mix(N,vec3(0,1,0),.86*wet)); float rough=mix(.72,.10,wet);
 RIM=.05; vec3 c=lit(P,Nw,alb*(1.-.55*wet),rough,0.,V);
 vec3 Rf=reflect(-V,Nw); Rf.y=abs(Rf.y); float fr=.03+.97*pow(1.-max(dot(Nw,V),0.),5.); float gl=mix(.10,.85,wet); if(fr*gl>.004) c+=skyCol(normalize(Rf),false)*fr*gl;
 // отражение самой планеты
 vec3 q=uPl-P; float bq=dot(q,Rf),cq=dot(q,q)-uPlR*uPlR,dq=bq*bq-cq; float pr=smoothstep(-900.,1500.,dq)*step(0.,bq); c+=uPlCol*pr*fr*gl*.55;
 // лава в трещинах
 vec4 k=texture(tCrack,(P.xz-uC.xz)/1000.+.5); float grow_=smoothstep(uCrackR,uCrackR-22.,rc); float core=k.r*grow_,halo=k.g*grow_; float edge=smoothstep(.0,.16,core);
 c=mix(c,c*.25,smoothstep(.02,.3,halo)*.6*uCr); float fl=.75+.5*n2(P.xz*.35+uTime*.5)+.25*n2(P.xz*1.3-uTime*.9); float cool=clamp(uGround*(1.15-.35*n2(P.xz*.02)),0.,1.);
 c+=lavaRamp(clamp((core*1.15+.12)*fl*mix(.25,1.05,cool),0.,1.))*edge*(cool*2.6+.05*uGround)+vec3(1.,.17,.03)*halo*halo*.55*cool*uDark;
 // дно воронки
 float bowl=uCr*(1.-smoothstep(40.,104.,rc+n*26.)); vec3 vb=vor2(wq/6.+20.); c+=lavaRamp(clamp((1.-smoothstep(0.,.20,vb.x))*cool*1.15,0.,1.))*bowl*cool*1.7;
 c*=mix(1.,.5,uCr*smoothstep(60.,20.,rc));
 o=vec4(fog(c,P),1.); }`, { side: THREE.DoubleSide });
	const q = new THREE.Mesh(g, m); q.frustumCulled = false; scene.add(q);
}
// НЕБО: рисуется там, где ничего нет
const skyMesh = new THREE.Mesh(tri, mat(`in vec3 position; uniform vec3 uRight,uUp,uFwd; uniform vec2 uTanH; out vec3 vD; void main(){ vD=uFwd+uRight*position.x*uTanH.x+uUp*position.y*uTanH.y; gl_Position=vec4(position.xy,1.,1.); }`,
	`in vec3 vD; out vec4 o;` + SKY + `void main(){ o=vec4(skyCol(normalize(vD),true),1.); }`, { depthWrite: false, depthFunc: THREE.LessEqualDepth }, { uTanH: u(new THREE.Vector2(1, 1)) }));
skyMesh.frustumCulled = false;
// ЗВЁЗДЫ: точки, видны только в разломе
{
	const rnd = rngOf(5), n = 5200, p = [], a = []; for (let i = 0; i < n; i++) { const x = (rnd() - 0.5) * 3.4, y = (rnd() - 0.5) * 1.1, d = FROM.clone().addScaledVector(RIFT_T, x).addScaledVector(RIFT_N, y).normalize(); p.push(d.x, d.y, d.z); a.push(rnd() ** 7, rnd(), rnd()); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('aA', new THREE.Float32BufferAttribute(a, 3));
	const m = mat(VS0 + SKY + `uniform vec2 uRes; in vec3 aA; out vec3 vC; void main(){ vec3 d=position; float z=dot(d,uV); vec2 q=vec2(dot(d,uT),dot(d,uN))/z/(1.-uNebZoom*(1.2+aA.y)); d=normalize(uV+uT*q.x+uN*q.y); vec3 r=rift(d); float tw=.75+.25*sin(uTime*(2.+aA.z*5.)+aA.y*40.); float b=(.18+3.2*aA.x)*tw*smoothstep(.0,.012,r.x)*uDark; vC=mix(vec3(.75,.7,1.25),mix(vec3(1.2,.75,1.3),vec3(.7,1.,1.4),aA.z),.7)*b; vec4 c=projectionMatrix*viewMatrix*vec4(uCamP+d*7000.,1.); gl_Position=b>.004?c:vec4(2.,2.,2.,1.); gl_PointSize=max(1.4,uRes.y/420.)*(1.+2.2*aA.x); }`.replace('uCamP', 'uCam').replace('void main', 'uniform vec3 uCam; void main'),
		`in vec3 vC; out vec4 o; void main(){ vec2 q=gl_PointCoord*2.-1.; float a=exp(-dot(q,q)*3.5); o=vec4(vC*a,0.); }`, { ...ADD, depthTest: true });
	const q = new THREE.Points(g, m); q.frustumCulled = false; scene.userData.stars = q;
}

///////////////////////////////////////////////////////////////////////////////
// КАМНИ: четыре набора, матрицы считаем сами
const ROCK_VS = VS0 + `in vec3 normal; in mat4 instanceMatrix; in vec4 aI; out vec3 vP,vN,vL; flat out vec4 vI; void main(){ vec4 w=instanceMatrix*vec4(position,1.); vP=w.xyz; vN=normalize(mat3(instanceMatrix)*normal/vec3(1.)); vL=position; vI=aI; gl_Position=projectionMatrix*viewMatrix*w; }`;
const ROCK_FS = SOLID_FS + `in vec3 vL; flat in vec4 vI; void main(){ vec3 V=normalize(uCam-vP),N=normalize(vN); float n=n3(vL*5.+vI.y*30.); vec3 alb=mix(vec3(.030,.025,.042),vec3(.075,.065,.100),n)*(.5+.9*vI.y); alb=mix(alb,vec3(.03,.02,.022),clamp(vI.x*1.4,0.,1.)); vec3 c=lit(vP,N,alb,.66,0.,V);
 float hot=vI.x; if(hot>.002){ float e=abs(n3(vL*2.6+vI.y*50.)-.5)*2.; float g=1.-smoothstep(.0,.36*hot+.02,e); c+=lavaRamp(clamp(g*hot*1.1,0.,1.))*2.2*smoothstep(.02,.22,g*hot)+vec3(1.,.14,.02)*hot*hot*.09; }
 c*=vI.w; o=vec4(fog(c,vP),1.); }`;
const DEPTH_FS = `out vec4 o; void main(){ o=vec4(1.); }`;
function many(geo, n, cast) {
	const g = geo.clone(), ai = new THREE.InstancedBufferAttribute(new Float32Array(n * 4), 4); g.setAttribute('aI', ai);
	const m = new THREE.InstancedMesh(g, mat(ROCK_VS, ROCK_FS), n); m.frustumCulled = false; scene.add(m);
	if (cast) { m.userData.depth = mat(ROCK_VS, DEPTH_FS); casters.push(m); }
	m.userData.ai = ai; for (let i = 0; i < n; i++) ai.setXYZW(i, 0, Math.random(), 0, 1); return m;
}
const M4 = new THREE.Matrix4(), Qn = new THREE.Quaternion(), ZERO = new THREE.Matrix4().makeScale(0, 0, 0), eul = new THREE.Euler();
const put = (m, i, p, rot, s) => { M4.compose(p, Qn.setFromEuler(rot), s); m.setMatrixAt(i, M4); };
const rocks = [0, 1, 2, 3].map((k) => rock(k + 1, 1, 0.75 + 0.1 * k, 0.45)), slabs = [0, 1, 2].map((k) => slab(k + 3)), cols = [0, 1, 2].map((k) => column(k + 1));
// неподвижные камни и базальтовые столбы по краям
const statics = [];
{
	const rnd = rngOf(12), lists = [[], [], [], []], colL = [[], [], []];
	for (let i = 0; i < 620; i++) { const near = i < 230, a = rnd() * 6.283, d = near ? 6 + 60 * rnd() ** 1.3 : 60 + 420 * rnd(); const p = V3(Math.cos(a) * d, 0, Math.sin(a) * d), s = near ? 0.18 + 1.0 * rnd() ** 4 * (d > 14 ? 2.2 : 0.8) : 0.8 + 6 * rnd() ** 3; if (d < 26 && Math.abs(p.x) < 3.4 && p.z > -4) continue; p.y = s * 0.1; lists[i % 4].push([p, V3(rnd() * 0.5, rnd() * 6.28, rnd() * 0.5), V3(s * (0.8 + rnd() * 0.6), s * (0.6 + rnd() * 0.5), s * (0.8 + rnd() * 0.6)), rnd()]); }
	// группы столбов: кулисы по бокам, проход к месту удара свободен
	const groups = []; for (let i = 0; i < 46; i++) { const a = i / 46 * 6.283 + rnd() * 0.1, toC = Math.atan2(C.z, C.x); let da = Math.abs(((a - toC + 9.4248) % 6.2832) - 3.1416); const d = da < 0.55 ? 520 + rnd() * 380 : 120 + rnd() * 330; groups.push([a, d, da < 0.55 ? 45 + rnd() * 55 : 26 + rnd() * 74]); }
	for (const [a, d, h] of groups) { const n = 9 + Math.floor(rnd() * 10); for (let k = 0; k < n; k++) { const w = 4.5 + rnd() * 5 + d * 0.012, q = rnd() ** 0.7 * n * 0.62 * w * 0.52, b = rnd() * 6.28; colL[k % 3].push([V3(Math.cos(a) * d + Math.cos(b) * q, -4, Math.sin(a) * d + Math.sin(b) * q), V3((rnd() - 0.5) * 0.10, rnd() * 6.28, (rnd() - 0.5) * 0.10), V3(w, h * (0.35 + 0.65 * rnd()) * Math.exp(-q / (n * w * 0.55)) + 8, w), 0.15 + rnd() * 0.35]); } }
	for (const [geo, L] of [...rocks.map((g, i) => [g, lists[i]]), ...cols.map((g, i) => [g, colL[i]])]) { const m = many(geo, L.length, true); L.forEach(([p, r, s, v], i) => { put(m, i, p, eul.set(r.x, r.y, r.z), s); m.userData.ai.setXYZW(i, 0, v, 0, 1); }); m.userData.list = L; statics.push(m); }
}
let blown = null;
function stepStatics(hit) { // что стояло у места удара, исчезает во вспышке
	if (blown === hit) return; blown = hit;
	for (const m of statics) { m.userData.list.forEach(([p, r, s], i) => { if (hit && Math.hypot(p.x - C.x, p.z - C.z) < 150) m.setMatrixAt(i, ZERO); else put(m, i, p, eul.set(r.x, r.y, r.z), s); }); m.instanceMatrix.needsUpdate = true; }
}
// камушки, которые его сила поднимает с земли
const lift = { n: 150, m: many(rocks[1], 150, true), d: [] };
{ const rnd = rngOf(31); for (let i = 0; i < lift.n; i++) { const a = rnd() * 6.283, d = 3.2 + 34 * rnd() ** 0.8; const p = V3(Math.cos(a) * d, 0, Math.sin(a) * d); if (p.z > 3.5 && p.x > -3 && p.x < 12) { p.x -= 17; p.z -= 6; } if (Math.hypot(p.x, p.z) < 3) p.x = -4.5; lift.d.push({ p, s: 0.07 + 0.34 * rnd() ** 3 * (d > 7 ? 1.7 : 1), up: 0.9 + rnd() * 5.2, w: rnd() * 0.7, r: V3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5), v: rnd(), q: rnd() * 6 }); } }
function stepLift(t) {
	lift.d.forEach((o, i) => {
		const a = t - T.open0 - 0.1 - o.w; let y = 0.02, k = 0; if (a > 0) { k = 1 - Math.exp(-a * 0.75); y += o.up * k; }
		if (t > T.dark1 - 0.12) { const f = t - T.dark1 + 0.12; y = Math.max(0.02, y - 60 * f * f); }
		const pos = o.p.clone(); pos.y = y;
		if (t > T.hit + 0.1) { const f = t - T.hit - 0.1, away = V3(pos.x - C.x, 0, pos.z - C.z).normalize(); pos.addScaledVector(away, 95 * (1 - Math.exp(-f * 1.5)) * (0.5 + o.v)); pos.y = Math.max(0.02, (6 + 26 * o.v) * f - 26 * f * f); if (t > T.cut7) pos.y = -5; }
		const spin = a > 0 ? a * 0.9 : 0; put(lift.m, i, pos, eul.set(o.q + o.r.x * spin * 2, o.q * 2 + o.r.y * spin * 2, o.r.z * spin * 2), V3(o.s, o.s * 0.8, o.s)); lift.m.userData.ai.setXYZW(i, 0, o.v, 0, 1);
	}); lift.m.instanceMatrix.needsUpdate = true;
}
// вздыбленные плиты вокруг воронки: встают в миг удара и больше не двигаются
const rim = slabs.map((g) => many(g, 60, true));
{ const rnd = rngOf(8); rim.forEach((m) => { for (let i = 0; i < 60; i++) { const a = rnd() * 6.283, d = 74 + rnd() ** 1.4 * 74, s = (4 + 13 * rnd() ** 1.6) * (d > 112 ? 0.6 : 1), tilt = -(0.5 + rnd() * 0.75); m.userData.d = m.userData.d || []; const q = new THREE.Quaternion().setFromAxisAngle(V3(-Math.sin(a), 0, Math.cos(a)), tilt * -1).multiply(new THREE.Quaternion().setFromAxisAngle(V3(0, 1, 0), rnd() * 6.28)); m.userData.d.push([V3(C.x + Math.cos(a) * d, 7 * Math.exp(-(((d - 98) / 22) ** 2)) - 1 + rnd() * 2, C.z + Math.sin(a) * d), q, s, rnd()]); } }); }
function stepRim(t) { const on = t >= T.hit; for (const m of rim) { m.visible = on; if (on) { const k = out3((t - T.hit) / 0.12), hot = Math.exp(-(t - T.hit) * 0.9); m.userData.d.forEach(([p, q, s, v], i) => { M4.compose(V3(p.x, p.y - (1 - k) * s, p.z), q, V3(s, s * 0.8, s)); m.setMatrixAt(i, M4); m.userData.ai.setXYZW(i, hot * 0.75 * v, v, 0, 1); }); m.instanceMatrix.needsUpdate = m.userData.ai.needsUpdate = true; } } }
// обломки взрыва: летят по дуге, падают и лежат
const deb = { n: 560, m: rocks.map((g) => many(g, 140, true)), d: [] };
{
	const rnd = rngOf(99), g = 120; for (let i = 0; i < deb.n; i++) {
		const toUs = i % 7 === 0, a = toUs ? Math.atan2(-C.z, -C.x) + (rnd() - 0.5) * 0.55 : rnd() * 6.283, el = 0.35 + rnd() * 0.95, sp = (70 + 190 * rnd()) * (toUs ? 1.05 : 1), s = 0.9 + 7.5 * rnd() ** 3;
		const p = V3(C.x + Math.cos(a) * (30 + rnd() * 38), 4 + rnd() * 14, C.z + Math.sin(a) * (30 + rnd() * 38)), v = V3(Math.cos(a) * Math.cos(el) * sp, Math.min(128, Math.sin(el) * sp), Math.sin(a) * Math.cos(el) * sp);
		const tl = (v.y + Math.sqrt(v.y * v.y + 2 * g * p.y)) / g, near = Math.hypot(p.x + v.x * tl, p.z + v.z * tl); deb.d.push({ p, v, s: near < 95 ? Math.min(s, 0.35 + 0.012 * near) : toUs ? s * 0.5 : s, tl, r: V3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).multiplyScalar(9), hot: rnd() < 0.6 ? 0.55 + 0.45 * rnd() : 0.1 * rnd(), c: rnd(), g, sq: V3(0.7 + rnd() * 0.6, 0.7 + rnd() * 0.6, 0.7 + rnd() * 0.6) });
	}
}
export function debrisAt(o, a, to) { const f = Math.min(a, o.tl); return to.set(o.p.x + o.v.x * f, Math.max(0, o.p.y + o.v.y * f - 0.5 * o.g * f * f), o.p.z + o.v.z * f); }
function stepDebris(t) {
	const a = t - T.hit; for (const m of deb.m) m.visible = a > 0; if (a <= 0) return; const p = V3();
	deb.d.forEach((o, i) => { const m = deb.m[i % 4], k = (i / 4) | 0; debrisAt(o, a, p); const f = Math.min(a, o.tl); if (Math.hypot(p.x, p.z) < 7.5 && p.y < 9 || t >= T.cut7 && t < T.cut8 && Math.hypot(p.x + 79, p.y - 38, p.z + 67) < 62) { m.setMatrixAt(k, ZERO); return; } put(m, k, p, eul.set(o.r.x * f, o.r.y * f, o.r.z * f), o.sq.clone().multiplyScalar(o.s)); m.userData.ai.setXYZW(k, o.hot * Math.exp(-Math.max(0, a - 0.5) * 0.55), o.c, 0, 1); });
	for (const m of deb.m) m.instanceMatrix.needsUpdate = m.userData.ai.needsUpdate = true;
}

///////////////////////////////////////////////////////////////////////////////
// SELKA: сетка и движение из игры, меч свой
let hero;
async function loadHero() {
	const info = await (await fetch('/data/pose.json')).json(), buf = await (await fetch('/data/pose.bin')).arrayBuffer();
	const mesh = new Float32Array(buf, 0, info.meshFloats), move = new Float32Array(buf, info.meshFloats * 4), J = info.joints, NJ = J.length;
	const P = [], N = [], Cc = [], Mt = [], Jt = []; let at = 0; const lin1 = (c) => c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
	for (const pc of info.pieces) { const skip = ['cane', 'handR', 'sheath', 'epL', 'epR', 'slvL', 'slvR'].includes(pc.name), metal = pc.mat === 'Metal'; for (let i = 0; i < pc.tris * 3; i++, at += 9) { if (skip) continue; P.push(mesh[at], mesh[at + 1], mesh[at + 2]); N.push(mesh[at + 3], mesh[at + 4], mesh[at + 5]); const c = [mesh[at + 6], mesh[at + 7], mesh[at + 8]], star = c[1] > 0.3 && c[0] < 0.02 && c[2] < 0.02; Cc.push(...(star ? [0.02, 0.012, 0.05] : c.map(lin1))); const skin = pc.name === 'head' || pc.name === 'hair'; Mt.push(metal ? 0.28 : pc.name === 'hair' ? 0.42 : skin ? 0.55 : 0.6, metal ? 1 : 0, star ? 1 : 0); Jt.push(pc.joint); } }
	const parts = sword(), S = { hilt: NJ, blade: NJ, sheath: NJ + 1 };
	const va = V3(), vb = V3(), vc = V3(); for (const key in parts) for (const [tr, col, ro, me] of parts[key]) for (let i = 0; i < tr.length; i += 3) { va.subVectors(tr[i + 1], tr[i]); vb.subVectors(tr[i + 2], tr[i]); vc.crossVectors(va, vb).normalize(); for (let k = 0; k < 3; k++) { P.push(...tr[i + k].toArray()); let nn = vc; if (key === 'sheath' && me === 0 && ro < 0.2) { nn = V3(tr[i + k].x / 0.61, tr[i + k].y / 1.25, 0).normalize(); } N.push(nn.x, nn.y, nn.z); Cc.push(...col); Mt.push(ro, me, key === 'sheath' ? 2 : key === 'blade' ? 3 : 0); Jt.push(S[key]); } }
	const g = new THREE.BufferGeometry(); for (const [n, a, s] of [['position', P, 3], ['normal', N, 3], ['aCol', Cc, 3], ['aMat', Mt, 3], ['aJ', Jt, 1]]) g.setAttribute(n, new THREE.Float32BufferAttribute(a, s));
	const mats = Array.from({ length: NJ + 2 }, () => new THREE.Matrix4()), uni = { uJ: u(mats), uRoot: u(new THREE.Matrix4()), uRim: u(1) };
	const vs = VS0 + `in vec3 normal,aCol,aMat; in float aJ; uniform mat4 uJ[${NJ + 2}],uRoot; out vec3 vP,vN,vC,vM,vL; void main(){ mat4 m=uRoot*uJ[int(aJ+.5)]; vec4 w=m*vec4(position,1.); vP=w.xyz; vN=mat3(m)*normal; vC=aCol; vM=aMat; vL=position; gl_Position=projectionMatrix*viewMatrix*w; }`;
	const m = new THREE.Mesh(g, mat(vs, SOLID_FS + `in vec3 vC,vM,vL; uniform float uRim; uniform vec3 uGleam,uBladeG; uniform vec2 uRes; uniform float uOpen; void main(){ vec3 V=normalize(uCam-vP),N=normalize(vN); if(!gl_FrontFacing)N=-N; RIM=uRim; float rough=vM.x,metal=vM.y; vec3 alb=vC; vec3 c=lit(vP,N,alb,rough,metal,V);
 if(vM.z>.5&&vM.z<1.5){ vec2 q=gl_FragCoord.xy/uRes.y; vec3 s=texture(tNeb,q*.42+vec2(.12,.30)).rgb; float tw=0.; for(int i=0;i<2;i++){ vec2 g=q*(38.+float(i)*31.),id=floor(g),f=fract(g)-.5; float h=h21(id+float(i)*7.); f-=(h22(id+3.)-.5)*.62; tw+=step(.86,h)*exp(-dot(f,f)*70.)*(.6+.4*sin(uTime*4.+h*90.)); } c=c*.4+(s*1.5+vec3(1.2,1.,1.7)*tw)*(.35+.65*uOpen)*uDark; }
 // металл и лак отражают небо одной мягкой полосой
 if(vM.z>1.5||metal>.5){ vec3 Rf=reflect(-V,N); float st=exp(-pow((Rf.y-.42)/.10,2.))+.5*exp(-pow((Rf.y+.15)/.06,2.)); c+=mix(vec3(.10,.075,.19),alb*.9,metal)*st*(uKeyCol*.9+uAmbUp*2.+vec3(.02))*(vM.z>2.5?1.6:.8); }
 if(vM.z>1.5&&vM.z<2.5){ float z=-vL.z; float g=exp(-pow((z-uGleam.x)/.055,2.))+.35*exp(-pow((z-uGleam.x+.16)/.16,2.))*step(z,uGleam.x+.02); float edge=pow(1.-abs(dot(N,V)),1.5)*.6+.4*smoothstep(.55,.95,dot(N,normalize(V+vec3(0,.9,0)))); c+=vec3(5.5,4.2,8.)*g*uGleam.y*(.22+edge*1.3); }
 if(vM.z>2.5){ float z=-vL.z; float g=exp(-pow((z-uBladeG.x)/.10,2.)); c+=vec3(4.,3.8,5.5)*g*uBladeG.y; }
 o=vec4(fog(c,vP),1.); }`, { side: THREE.DoubleSide }, uni));
	m.frustumCulled = false; m.userData.depth = mat(vs, DEPTH_FS, { side: THREE.DoubleSide }, uni); scene.add(m); casters.push(m);
	const id = (n) => J.indexOf(n), tmp = new Float32Array(12);
	hero = {
		mats, uni, info,
		at(t) {
			const f = clamp(t, 0, (info.frames - 2) / info.fps) * info.fps, i = Math.floor(f), k = t < T.cut1 && f > T.cut1 * info.fps - 1 ? 0 : f - i;
			for (let j = 0; j < NJ; j++) { const a = (i * NJ + j) * 12, b = a + NJ * 12; for (let q = 0; q < 12; q++) tmp[q] = move[a + q] * (1 - k) + move[b + q] * k; mats[j].set(tmp[3], tmp[4], tmp[5], tmp[0], tmp[6], tmp[7], tmp[8], tmp[1], tmp[9], tmp[10], tmp[11], tmp[2], 0, 0, 0, 1); }
			const s = info.shown[Math.min(i, info.frames - 1)], A = mats[NJ], B = mats[NJ + 1];
			if (s.cane) { A.copy(mats[id('cane')]); B.copy(A); }
			else if (t < T.cut1) { A.copy(mats[id('handR')]); B.copy(mats[id('sheath')]).multiply(M4.makeTranslation(0, 0, 0.62)); }
			else { A.copy(mats[id('handR')]); const p = V3().setFromMatrixPosition(A), q = V3().setFromMatrixPosition(mats[id('sheath')]); B.copy(A).multiply(M4.makeTranslation(0, 0, -Math.max(0, p.distanceTo(q) - 0.89))); }
			this.turn = t >= T.cut8 ? 3.42 : 0; uni.uRoot.value.makeRotationY(this.turn);
		},
		pos(joint, to = V3()) { return to.setFromMatrixPosition(joint === 'blade' ? mats[NJ] : joint === 'case' ? mats[NJ + 1] : mats[id(joint)]).applyMatrix4(uni.uRoot.value); },
		on(which, z, to = V3()) { return to.set(0, 0, z).applyMatrix4(which === 'case' ? mats[NJ + 1] : mats[NJ]).applyMatrix4(uni.uRoot.value); },
	};
}

///////////////////////////////////////////////////////////////////////////////
// ПЛАНЕТА
const PL = crust(270, 4);
const plTex = new THREE.DataTexture(new Float32Array(PL.count * 16), 4, PL.count, THREE.RGBAFormat, THREE.FloatType); plTex.needsUpdate = true;
const PLV = VS0 + `in vec3 normal; in float aPlate,aDeep; uniform sampler2D tPl; uniform vec3 uPl; uniform float uPlR; out vec3 vP,vN,vL; out float vD; flat out float vId,vHot; void main(){ int i=int(aPlate+.5); mat4 m=mat4(texelFetch(tPl,ivec2(0,i),0),texelFetch(tPl,ivec2(1,i),0),texelFetch(tPl,ivec2(2,i),0),texelFetch(tPl,ivec2(3,i),0)); vHot=m[0].w; m[0].w=0.; vec4 q=m*vec4(position,1.); vP=uPl+q.xyz*uPlR; vN=mat3(m)*normal; vL=position; vD=aDeep; vId=aPlate; gl_Position=projectionMatrix*viewMatrix*vec4(vP,1.); }`;
const plate = new THREE.Mesh(PL.geo, mat(PLV, SOLID_FS + `uniform vec3 uFall; uniform float uHeat,uBurn,uCr; in vec3 vL; in float vD; flat in float vId,vHot; void main(){ vec3 V=normalize(uCam-vP),N=normalize(vN); vec3 q=vL; float n=fbm3(q*9.+vId,4); vec2 f=vor3(q*11.+n*.6); float vein=1.-smoothstep(.0,.10+.05*n,f.y-f.x); float big=n3(q*3.1+7.);
 vec3 alb=mix(vec3(.030,.022,.028),vec3(.115,.088,.100),n)*(.55+.7*h11(vId)); alb=mix(alb,vec3(.17,.155,.17)*(.6+.6*n),1.-smoothstep(0.,.5,vHot)); vec3 c=lit(vP,N,alb,.78,0.,V)*.8;
 c+=uAmbUp*alb*1.5; float h=vHot; float side=smoothstep(.12,1.,vD);
 float e=clamp(side*1.1+vein*(.08+.42*smoothstep(.42,.80,big)),0.,1.); vec3 em=lavaRamp(clamp(e*h*.92,0.,1.))*(.8+1.1*side)*smoothstep(0.,.2,h*e);
 float front=max(dot(normalize(q),uFall),0.); em+=lavaRamp(clamp((.12+.62*n)*pow(front,1.6)*uBurn,0.,1.))*uBurn*.42; // передний бок раскалён воздухом
 float fr=pow(1.-max(dot(N,V),0.),3.); em+=vec3(1.4,.30,.04)*fr*uBurn*(.2+front)*.7; c+=em*(1.+.15*sin(uTime*9.+vId)); o=vec4(uCr>.5?fog(c,vP):c,1.); }`, { side: THREE.DoubleSide }, { tPl: u(plTex) }));
plate.frustumCulled = false; scene.add(plate);
// нутро: лава, потом остывший камень, который съедает ветер (не сжимается, а осыпается с одного бока)
const EAT = `float eat(vec3 q,vec3 w){ return dot(q,-normalize(vec3(w.x,-.75,w.z)))*.42+.5+(fbm3(q*3.4,4)-.5)*.62; }`;
const core = new THREE.Mesh(new THREE.IcosahedronGeometry(0.925, 24), mat(VS0 + `uniform vec3 uPl; uniform float uPlR; out vec3 vP,vL; void main(){ vL=normalize(position); vP=uPl+position*uPlR; gl_Position=projectionMatrix*viewMatrix*vec4(vP,1.); }`,
	SOLID_FS.replace('in vec3 vP,vN;', 'in vec3 vP;') + EAT + `uniform vec3 uWind; uniform float uHeat,uAsh,uCr,uCore; in vec3 vL; void main(){ vec3 q=vL; float k=eat(q,uWind); if(k<uAsh)discard; vec3 V=normalize(uCam-vP),N=normalize(q); float n=fbm3(q*6.+vec3(0,uTime*.10,0),5),m=fbm3(q*17.-uTime*.05,3); N=normalize(N+(vec3(n3(q*9.),n3(q*9.+5.),n3(q*9.+11.))-.5)*1.1); vec3 c=lit(vP,N,vec3(.07,.06,.068)*(.5+n),.8,0.,V)*(1.-.4*uCore);
 float h=clamp(uCore*(.50+.60*n+.25*m),0.,1.); c+=lavaRamp(h)*(.4+1.5*uCore)*smoothstep(0.,.12,uCore); float rim=smoothstep(.10,.0,k-uAsh)*step(.0,uAsh); c+=vec3(2.2,.55,.12)*rim*.55; o=vec4(uCr>.5?fog(c,vP):c,1.); }`, { side: THREE.DoubleSide }, { uCore: u(1) }));
core.frustumCulled = false; scene.add(core);
// пороги распада: той же формулой, что в шейдере, считаем на месте куска
const plDrop = PL.centers.map((c, i) => { const w = G.uWind.value, L = Math.hypot(w.x, 0.75, w.z), q = c.clone().normalize(); return (q.x * -w.x + q.y * 0.75 + q.z * -w.z) / L * 0.42 + 0.5 + fbm(q.x * 3.4, q.y * 3.4, q.z * 3.4) * 0.28 + 0.05 * Math.sin(i * 91.7); });
const ashAt = (t) => mix(-0.02, 1.12, clamp((t - 9.6) / 1.3) ** 1.15); // граница распада: от 0 к 1
const ashTime = (k) => 9.6 + 1.3 * clamp((k + 0.02) / 1.14) ** (1 / 1.15);
function stepPlanet(t) {
	const a = plTex.image.data, heat0 = t < T.hit ? 1 : 1, W1 = G.uWind.value, e = V3(), p = V3(), q = new THREE.Quaternion(), s = V3(); const hitA = t - T.hit;
	for (let i = 0; i < PL.count; i++) {
		const c = PL.centers[i], r1 = (Math.sin(i * 12.9898) * 43758.5453) % 1, r = Math.abs(r1), r2 = Math.abs((Math.sin(i * 78.233) * 12543.13) % 1), born = ashTime(plDrop[i]) + 0.05 * r - 0.06, age = t - born;
		let hot = heat0; if (t < T.hit) hot = mix(0.10, 1, ss(T.spark - 0.05, T.spark + 0.75 + 0.3 * r, t)); else hot = Math.exp(-Math.max(0, hitA - 1.35 - 0.35 * r) * (2.3 + 1.6 * r2)); if (hot < 0.02) hot = 0;
		p.set(0, 0, 0); s.set(1, 1, 1); q.identity();
		if (hitA > 0) { const j = 0.012 * r * (1 - Math.exp(-hitA * 20)); p.addScaledVector(c, j); } // от удара кору чуть перекосило, и она замерла
		if (age > 0) {
			e.copy(c).normalize(); const f = age; p.addScaledVector(e, 0.05 * out3(f * 3) + 0.05 * f).addScaledVector(W1, 0.22 * f * f * (0.6 + r)); p.y -= 0.80 * f * f; const k = 1 - ss(0.28 + 0.3 * r2, 0.85 + 0.4 * r, f); s.setScalar(Math.max(0.0001, k * (1 - 0.25 * ss(0, 0.3, f))));
			q.setFromAxisAngle(V3(r - 0.5, r2 - 0.5, r1).normalize(), f * (1.2 + 2.4 * r2));
		}
		M4.compose(c.clone().add(p), q, s); M4.multiply(new THREE.Matrix4().makeTranslation(-c.x, -c.y, -c.z)); M4.elements[3] = hot; a.set(M4.elements, i * 16);
	}
	plTex.needsUpdate = true;
}
// ОГОНЬ вокруг планеты и хвост строго назад по пути
const DEPTH = `uniform sampler2D tDepth; uniform vec2 uNF; float sceneZ(vec2 uv){ float d=texture(tDepth,uv).r; float z=d*2.-1.; return 2.*uNF.x*uNF.y/(uNF.y+uNF.x-z*(uNF.y-uNF.x)); }
uniform vec2 uFxRes; uniform vec3 uFwd; float cover(vec3 P,vec3 cam,float soft){ return smoothstep(0.,soft,sceneZ(gl_FragCoord.xy/uFxRes)-dot(P-cam,uFwd)); }`;
fx.userData.res = u(new THREE.Vector2()); const fxRes = { uFxRes: fx.userData.res };
const shell = new THREE.Mesh(new THREE.IcosahedronGeometry(1, 20), mat(VS0 + `uniform vec3 uPl,uFall; uniform float uPlR,uTime; out vec3 vP,vL; void main(){ vec3 q=normalize(position); float f=dot(q,uFall); float k=1.085+.05*n3(q*4.+vec3(0,0,uTime*5.))+.16*pow(max(-f,0.),1.)*1.; vL=q; vP=uPl+(q*k-uFall*max(-f,0.)*.35)*uPlR; gl_Position=projectionMatrix*viewMatrix*vec4(vP,1.); }`,
	DEPTH + `uniform vec3 uCam,uFall,uPl; uniform float uTime,uBurn,uDark,uPlR; in vec3 vP,vL; out vec4 o; void main(){ vec3 V=normalize(uCam-vP),q=normalize(vL); float f=dot(q,uFall); float fr=1.-abs(dot(normalize(vP-uPl),V)); vec3 w=q*3.2+uFall*uTime*4.5*1.; float n=fbm3(w+fbm3(w*1.7,3)*1.2,4); float lim=smoothstep(.15,.62,fr)*(1.-smoothstep(.62,.97,fr)); float a=lim*(.25+1.*smoothstep(-.5,.9,f)); a*=smoothstep(.34,.70,n)*cover(vP,uCam,uPlR*.10); vec3 c=lavaRamp(clamp(.35+n*.75*(.6+lim),0.,1.))*1.3; o=vec4(c*a*uBurn,a*.15*uBurn); }`, { ...ADD, side: THREE.FrontSide }, fxRes));
shell.frustumCulled = false; fx.add(shell);
// вытянутый щит вдоль пути: s от носа к хвосту, v поперёк
function streak(layer) {
	const g = new THREE.PlaneGeometry(2, 1, 1, 24); const m = mat(VS0 + `in vec2 uv; uniform vec3 uCam,uPl,uFall; uniform float uPlR,uLen,uWid; out vec2 vU; out vec3 vP; void main(){ float s=1.-uv.y; vec3 a=uPl+uFall*uPlR*.75,p=a-uFall*(uLen*pow(s,2.2)); vec3 side=normalize(cross(uFall,uCam-p)); p+=side*position.x*uPlR*uWid; vU=vec2(position.x,s); vP=p; gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
		DEPTH + `in vec2 vU; in vec3 vP; out vec4 o; uniform float uTime,uBurn,uTail,uDark,uCr,uLen,uPlR; uniform vec3 uFogCol,uCam; void main(){ float s=vU.y,v=vU.x; float L=${(layer * 7.3).toFixed(1)}; float x=pow(s,2.2);
 float t=uTime*${(3.2 + layer * 0.9).toFixed(2)}; float n=fbm2(vec2(v*3.2+L,x*16.-t),5),m=fbm2(vec2(v*9.+L*2.,x*30.-t*1.7),4); float prof=${layer === 0 ? '.62*(1.-.45*pow(s,.75))' : layer === 1 ? '.84*(1.-.30*pow(s,.8))' : '.95*(1.-.25*s)'}; float e=abs(v+(n-.5)*.35*smoothstep(.05,.6,s))/max(prof,.02); float d=smoothstep(1.,.15,e+(m-.5)*.9*smoothstep(.02,.35,s));
 float a=d*smoothstep(.0,.09,s)*pow(1.-s,${layer === 0 ? '.75' : '1.0'})*uTail*cover(vP,uCam,uPlR*.35); ${layer < 2 ? `vec3 c=lavaRamp(clamp((1.08-.70*s)*(.45+.75*n)*(1.25-.7*e),0.,1.))*${layer === 0 ? '1.9' : '1.1'}; o=vec4(c*a,a*.12);` : `vec3 c=mix(vec3(.10,.045,.05),vec3(.55,.13,.04),pow(1.-s,3.))*(.4+n); a*=.75*smoothstep(.25,.6,n); o=vec4(c*a*uDark,a*.8);`} }`, ADD, { uLen: u([1900, 1250, 2700][layer]), uWid: u([1.35, 1.55, 1.9][layer]), ...fxRes });
	const q = new THREE.Mesh(g, m); q.frustumCulled = false; q.renderOrder = 2 - layer; return q;
}
const tail = [2, 1, 0].map(streak); tail.forEach((m) => fx.add(m));

///////////////////////////////////////////////////////////////////////////////
// СПРАЙТЫ: светящиеся точки, искры-штрихи, клубы. Всё в одном наборе прямоугольников, данные каждый кадр с нуля
const DEPTH2 = DEPTH.split('\n')[0] + '\n';
function quads(max, fs, target = fx) {
	const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, -1, 0, 1, 1, 0, -1, 1, 0], 3));
	const A = [4, 4, 4, 3].map((n, i) => { const a = new THREE.InstancedBufferAttribute(new Float32Array(max * n), n); a.setUsage(THREE.DynamicDrawUsage); g.setAttribute('i' + i, a); return a; });
	// i0: место, размер. i1: цвет, непрозрачность. i2: зерно, жар, возраст, вытянутость. i3: ось вытянутости
	const m = mat(VS0 + `in vec4 i0,i1,i2; in vec3 i3; uniform vec3 uRight,uUp,uFwd,uCam; out vec2 vQ; out vec4 vC,vK; out float vZ,vS; out vec3 vP; void main(){ vec3 p=i0.xyz,r=uRight,q=uUp; float s=i0.w,l=s; if(dot(i3,i3)>1e-6){ vec3 V=normalize(uCam-p); vec3 a=i3-V*dot(i3,V)*.0; float L=length(i3); q=i3/L; r=normalize(cross(q,V)); l=s+L; } vec3 w=p+r*position.x*s+q*position.y*l; vQ=position.xy; vC=i1; vK=i2; vS=s; vP=w; vZ=dot(w-uCam,uFwd); gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
		`in vec2 vQ; in vec4 vC,vK; in float vZ,vS; in vec3 vP; out vec4 o; uniform vec2 uFxRes; uniform vec3 uRight,uUp,uFwd; uniform float uTime;` + DEPTH2 + fs, ADD, { uFxRes: target.userData.res || (target.userData.res = u(new THREE.Vector2())) });
	const q = new THREE.Mesh(g, m); q.frustumCulled = false; target.add(q); let n = 0;
	return { mesh: q, clear() { n = 0; }, add(p, s, r, gg, b, al, seed = 0, hot = 0, age = 0, ax) { if (n >= max || s <= 0) return; A[0].setXYZW(n, p.x, p.y, p.z, s); A[1].setXYZW(n, r, gg, b, al); A[2].setXYZW(n, seed, hot, age, 0); if (ax) A[3].setXYZ(n, ax.x, ax.y, ax.z); else A[3].setXYZ(n, 0, 0, 0); n++; }, done() { g.instanceCount = n; q.visible = n > 0; for (const a of A) a.needsUpdate = true; } };
}
const crisp = new THREE.Scene(); // эти рисуем в полном размере
const puffs = quads(520, LIGHT.replace(/uCam,/, 'uCam,').replace('uniform vec3 uKeyDir', 'uniform vec3 uKeyDir') + `uniform float uDark; void main(){ float r=length(vQ); if(r>1.)discard; float z=sqrt(1.-r*r); vec3 N=uRight*vQ.x+uUp*vQ.y-uFwd*z; vec3 q=N*1.35+vK.x*17.+vec3(0,-vK.z*.55,0); float n=fbm3(q,4); vec3 L=normalize(vec3(-.25,.85,.3)); float n0=fbm3(q+L*.22,3); float e=r+(n-.5)*.85; float a=smoothstep(.98,.52,e)*vC.a; if(a<.004)discard;
 float dz=sceneZ(gl_FragCoord.xy/uFxRes)-(vZ-z*vS*.6); a*=smoothstep(0.,vS*.35,dz); vec3 B=normalize(N+(n-n0)*L*4.+vec3(0,.0,0)); float up=clamp(B.y*.5+.5,0.,1.); vec3 toP=normalize(uPl-vP); vec3 c=vC.rgb*(uAmbUp*2.2*up+uAmbDn+uKeyCol*wrap(dot(B,uKeyDir),.4)*.8+uPlCol*.55*wrap(dot(B,toP),.5)/(1.+pow(max(distance(vP,uPl)-uPlR,0.)/110.,2.)));
 float h=vK.y; if(h>.01){ float f=clamp(h*(1.75*n+.55*(1.-r)-.18)+ (n-n0)*2.2*h,0.,1.); c+=lavaRamp(f)*smoothstep(.05,.45,h)*(1.1+h); a=mix(a,min(1.,a*1.3),h); }
 c=mix(uFogCol*1.2,c,exp(-vZ*uFogK*.6)); o=vec4(c*a,a); }`);
const dots = quads(5200, `void main(){ float r=dot(vQ,vQ); if(r>1.)discard; float kk=4.+vK.y; float a=(exp(-r*kk)-exp(-kk))*(1.-r); float z=sceneZ(gl_FragCoord.xy/uFxRes); a*=smoothstep(-.02,.05+vS*.3,z-vZ); o=vec4(vC.rgb*max(a,0.),0.); }`, crisp);
const flakes = quads(14000, `uniform vec3 uAmbUp,uKeyCol; void main(){ float r=max(abs(vQ.x)*.9+abs(vQ.y)*.35,abs(vQ.y)*.95); float a=smoothstep(1.,.75,r)*vC.a; float z=sceneZ(gl_FragCoord.xy/uFxRes); a*=step(vZ,z); if(a<.01)discard; o=vec4(vC.rgb*a,a); }`, crisp);
// вспышка-звезда: точка в космосе, блик на ножнах
const flares = quads(12, `void main(){ vec2 q=vQ; float r=length(q); float c=exp(-r*r*260.)*3.+exp(-r*9.)*.35; float st=exp(-abs(q.y)*150.)*exp(-abs(q.x)*3.4)+exp(-abs(q.x)*170.)*exp(-abs(q.y)*7.)*.7; vec2 d=mat2(.7071,.7071,-.7071,.7071)*q; st+=(exp(-abs(d.x)*220.)*exp(-abs(d.y)*13.)+exp(-abs(d.y)*220.)*exp(-abs(d.x)*13.))*.3; float a=(c+st*vK.y)*smoothstep(1.,.6,r); float z=sceneZ(gl_FragCoord.xy/uFxRes); a*=smoothstep(-2.,.0,z-vZ+vK.z); o=vec4(vC.rgb*a,0.); }`, crisp);

const vv = V3(), vw = V3();
// КЛУБЫ ВЗРЫВА: столб вверх и рваные выбросы в стороны (без кольца по земле)
const blastP = []; { const rnd = rngOf(3); for (let i = 0; i < 300; i++) { const kind = i < 120 ? 0 : i < 235 ? 1 : 2; let d, sp, s; if (kind === 0) { const a = rnd() * 6.283, k = rnd() * 0.5; d = V3(Math.cos(a) * k, 1, Math.sin(a) * k).normalize(); sp = 90 + 210 * rnd(); s = 18 + 26 * rnd(); } else if (kind === 1) { const j = Math.floor(rnd() * 11), a = j * 0.571 + (rnd() - 0.5) * 0.22 + 0.3 * Math.sin(j * 7); const el = 0.32 + 0.5 * Math.abs(Math.sin(j * 3.3)); d = V3(Math.cos(a) * Math.cos(el), Math.sin(el) + (rnd() - 0.5) * 0.12, Math.sin(a) * Math.cos(el)); sp = 70 + 200 * rnd(); s = 10 + 17 * rnd(); } else { const a = rnd() * 6.283; d = V3(Math.cos(a), 0.3 + 0.6 * rnd(), Math.sin(a)).normalize(); sp = 30 + 70 * rnd(); s = 20 + 22 * rnd(); } blastP.push({ d, sp, s, seed: rnd(), hot: kind === 2 ? 0.6 + 0.4 * rnd() : 0.75 + 0.35 * rnd(), life: 1.0 + 1.5 * rnd(), kind }); } }
const sparkP = []; { const rnd = rngOf(17); for (let i = 0; i < 1500; i++) { const a = rnd() * 6.283, el = Math.asin(rnd() * 0.97), sp = 90 + 330 * rnd() ** 1.5; sparkP.push({ d: V3(Math.cos(a) * Math.cos(el), Math.sin(el), Math.sin(a) * Math.cos(el)), sp, s: 0.25 + 0.7 * rnd() ** 2, life: 0.5 + 2.3 * rnd(), r: rnd() }); } }
const ashP = []; { const rnd = rngOf(23); for (let i = 0; i < 12500; i++) { const y = 1 - 1.75 * rnd(), a = rnd() * 6.283, k = Math.sqrt(1 - y * y), q = V3(Math.cos(a) * k, y, Math.sin(a) * k); const w = G.uWind.value, L = Math.hypot(w.x, 0.75, w.z); const th = (q.x * -w.x + q.y * 0.75 + q.z * -w.z) / L * 0.42 + 0.5 + fbm(q.x * 3.4, q.y * 3.4, q.z * 3.4) * 0.28; ashP.push({ q, born: ashTime(th) + (rnd() - 0.3) * 0.35, s: 0.10 + 0.42 * rnd() ** 3, r: rnd(), r2: rnd(), sp: 34 + 52 * rnd() }); } }
const embP = []; { const rnd = rngOf(41); for (let i = 0; i < 900; i++) embP.push({ p: V3((rnd() - 0.5) * 300, rnd() * 60, (rnd() - 0.5) * 300), r: rnd(), q: rnd(), s: 0.08 + 0.22 * rnd() }); }
const nearP = []; { const rnd = rngOf(43); for (let i = 0; i < 260; i++) nearP.push({ p: V3((rnd() - 0.5) * 26, rnd() * 9, (rnd() - 0.5) * 26), r: rnd(), q: rnd() }); }
const wisp = []; { const rnd = rngOf(47); for (let i = 0; i < 90; i++) wisp.push({ s: rnd(), a: rnd() * 6.283, d: 110 + rnd() * 330, z: 40 + 80 * rnd(), q: rnd() }); }
function stepFx(t, dt, cam) {
	puffs.clear(); dots.clear(); flakes.clear(); flares.clear(); const P = G.uPl.value, a = t - T.hit;
	const sh = clamp((t - 0) / 1); // пылинки в лунном свете
	for (const o of nearP) { const y = (o.p.y + t * (0.12 + 0.2 * o.r) * (t > T.open0 && t < T.dark1 ? 2.5 : 1)) % 9; vv.set(o.p.x + Math.sin(t * 0.6 + o.q * 9) * 0.5, y, o.p.z); const k = (t < T.open0 ? 0.10 : 0.55) * (0.4 + 0.6 * Math.sin(t * 2 + o.q * 30) ** 2) * G.uDark.value; if (t < T.hit) dots.add(vv, 0.016 + 0.02 * o.r, 1.6 * k, 1.1 * k, 3 * k, 1); }
	if (t >= T.cut4 && t < T.cut5 + 0.0) { // облака и искры, мимо которых летит планета
		for (const o of wisp) { const s = o.s * 1500 - 250; vv.copy(planetAt(6.12)).addScaledVector(FALL, s - 300); const e1 = RIFT_N, e2 = vw.crossVectors(FALL, e1).normalize(); vv.addScaledVector(e1, Math.cos(o.a) * (o.d + 60)).addScaledVector(e2, Math.sin(o.a) * (o.d + 60)); puffs.add(vv, o.z * 1.7, 0.10, 0.085, 0.15, 0.22, o.q, 0, t * 0.3); }
	}
	if (t >= T.spark && a < 0) { // искры, которые срывает с планеты: остаются за ней на той же прямой
		for (let i = 0; i < 420; i++) { const r = sparkP[i], ph = (r.r * 7 + t * (0.9 + r.r)) % 1, back = ph ** 1.3 * 460 * lin(T.spark, 5.6, t); vv.copy(P).addScaledVector(FALL, 20 - back).addScaledVector(r.d, R * (0.95 + 0.25 * ph)); const k = (1 - ph) ** 1.5 * 3 * G.uBurn.value; dots.add(vv, r.s * 0.9, 3 * k, 0.95 * k, 0.22 * k, 1, 0, 0, 0, vw.copy(FALL).multiplyScalar(5 + 9 * r.r)); }
	}
	if (a >= 0) {
		// столб и выбросы
		for (const o of blastP) { const slow = 1.9, f = a, dd = o.sp * (1 - Math.exp(-f * slow)) / slow * 1.35, k = f / o.life; if (k >= 1.5) continue; vv.copy(C).addScaledVector(o.d, 26 + dd); vv.y += 14 * f + (o.kind === 0 ? 10 * f : 0) - (o.kind === 1 ? 16 * f * f : 0); const grow = o.s * (0.55 + 1.15 * out3(f * 1.1) + 0.35 * f), al = (1 - ss(0.55, 1.45, k)) * ss(0, 0.05, f + 0.03), hot = o.hot * Math.exp(-f * (1.5 + 1.3 * o.seed)) * 1.35; if (vv.y - grow * 0.5 < 0) vv.y = grow * 0.42; if (t < T.cut7) puffs.add(vv, grow, 0.34, 0.27, 0.33, al * 0.96, o.seed, Math.min(1, hot), f * 1.2); }
		if (t >= T.cut7) for (let i = 0; i < 46; i++) { const o = blastP[i * 5 + 2], k = 1 - ss(9.3, 11.3, t); vv.copy(C).addScaledVector(V3(o.d.x, 0, o.d.z).normalize(), 70 + 60 * o.seed); vv.y = 8 + 26 * o.seed + (t - T.cut7) * 9; vv.addScaledVector(G.uWind.value, (t - T.cut7) * 26); puffs.add(vv, 15 + 17 * o.seed + (t - T.cut7) * 7, 0.20, 0.14, 0.15, 0.11 * k, o.seed, 0.10 * (1 - ss(9.1, 9.9, t)), t * 0.4); }
		for (const o of sparkP) { if (a > o.life || t >= T.cut7) continue; const g = 62, pos = (f, to) => { const d = o.sp * (1 - Math.exp(-f * 0.7)) / 0.7; return to.copy(C).addScaledVector(o.d, 34 + d).add(vw.set(0, -0.5 * g * f * f, 0)); }; pos(a, vv); if (vv.y < 0.2) continue; const v = pos(a + 0.022, V3()).sub(vv), k = (1 - a / o.life) * 4; dots.add(vv, o.s * 0.62, 3.2 * k, (0.7 + 0.7 * o.r) * k, 0.16 * k, 1, 0, 0, 0, v.multiplyScalar(0.8)); }
		// огненные следы за крупными горящими обломками
		if (t < T.cut7) deb.d.forEach((o, i) => { if (o.hot < 0.5 || o.s < 1.6 || a > o.tl) return; for (let j = 1; j < 7; j++) { const f = a - j * 0.028; if (f < 0) break; debrisAt(o, f, vv); const k = 1 - j / 7; dots.add(vv, o.s * (0.75 + 0.5 * k), 1.7 * k * k * o.hot, 0.42 * k * k * o.hot, 0.07 * k * k, 1); } });
		// угли в воздухе
		const ek = Math.exp(-Math.max(0, a - 0.8) * 0.75); for (const o of embP) { vv.copy(o.p); vv.x += C.x * 0.5; vv.z += C.z * 0.45; const f = a * (1 + o.r); vv.y = (o.p.y + f * (4 + 9 * o.q)) % 60; vv.addScaledVector(G.uWind.value, f * 11 % 60); const k = ek * (0.35 + 0.65 * Math.sin(t * 6 + o.r * 40) ** 2) * 2.2; dots.add(vv, o.s, 2.6 * k, 0.6 * k, 0.1 * k, 1); }
	}
	if (t >= T.cut6 && t < T.cut7) { // ветер взрыва несёт мимо него искры и крошку
		for (let i = 0; i < 520; i++) { const o = sparkP[i], z = ((o.r * 97 + t * (46 + 60 * o.d.y)) % 60) - 34, k = 2.4 * o.r; vv.set(o.d.x * 15 + 1.2 * Math.sin(t * 5 + i), 0.3 + o.d.y * 11, z); if (Math.hypot(vv.x, vv.z) < 2.2) continue; if (i % 3) dots.add(vv, 0.03 + 0.045 * o.s, 3 * k, 0.85 * k, 0.16 * k, 1, 0, 0, 0, vw.set(0.02, 0.02, 0.35 + 0.35 * o.d.y)); else flakes.add(vv, 0.05 + 0.12 * o.s, 0.035, 0.026, 0.035, 1, 0, 0, 0, vw.set(0, 0.02, 0.10)); }
	}
	if (t >= 9.4) { // ПЕПЕЛ: чешуйки отрываются там, где прошла граница распада, и уходят по ветру
		const w = G.uWind.value, lightK = G.uAmbUp.value; for (const o of ashP) { const f = t - o.born; if (f <= 0) continue; const run = o.sp * (f * f * 0.9 / (0.35 + f)); vv.copy(o.q).multiplyScalar(R * 0.95).add(C).addScaledVector(w, run); vv.y += Math.sin(o.r * 40 + f * 2.2) * (1.5 + 5 * f) * 0.6 + f * 3.5 * (o.r2 - 0.3); vv.x += Math.sin(o.r2 * 30 + f * 1.7) * 4 * f; if (vv.y < 0.3) vv.y = 0.3 + o.r; const al = (1 - ss(1.1, 2.1, f)), hot = Math.exp(-f * 3.2) * (o.r > 0.55 ? 1 : 0.15), g = 0.05 + 0.10 * o.r2; flakes.add(vv, o.s * (0.9 + 0.3 * Math.sin(f * 9 + o.r * 60)), g * (0.9 + 2 * lightK.x) + 2.6 * hot, g * (0.8 + 2 * lightK.y) + 0.55 * hot, g * (1.0 + 1.6 * lightK.z) + 0.08 * hot, al, 0, 0, 0, vw.copy(w).multiplyScalar(o.s * 0.8)); }
		for (let i = 0; i < 260; i++) { const o = nearP[i], f = t - 9.95 - o.r * 0.5; if (f < 0) continue; vv.set(o.p.x * 1.3, o.p.y * 1.1, o.p.z * 1.1 - 6).addScaledVector(w, ((f * (4 + 5 * o.q)) % 22) - 6); vv.y += Math.sin(f * 2 + o.q * 20) * 0.4; if (vv.distanceTo(cam) < 2.2) continue; const g = 0.09 + 0.12 * o.r, k = ss(0, 0.5, f); flakes.add(vv, 0.022 + 0.045 * o.r, g * 0.85, g * 0.75, g * 1.1, 0.85 * k, 0, 0, 0, vw.copy(w).multiplyScalar(0.035)); }
		for (let i = 0; i < 40; i++) { const o = blastP[i], f = t - 9.75 - 0.032 * i; if (f < 0) continue; vv.copy(C).addScaledVector(o.d, 24).addScaledVector(w, f * f * 46 + f * 24); vv.y = 12 + 34 * o.seed + f * 5; puffs.add(vv, 16 + 14 * o.seed + f * 15, 0.27, 0.22, 0.20, 0.30 * ss(0, 0.35, f) * (1 - ss(0.6, 1.35, f)), o.seed, 0, f); }
	}
	// блик на ножнах в миг щелчка, точка в космосе
	const g = t - T.click; if (g >= 0 && g < 0.42 && hero) { const k = Math.exp(-g * 7) * (g < 0.05 ? g / 0.05 : 1); flares.add(hero.on('case', -G.uGleam.value.x, vv), 0.62 + 0.2 * k, 1.2 * k, 0.95 * k, 1.9 * k, 1, 0, 1.6, 0.16); }
	if (t > T.spark && t < T.hit) { const f = t - T.spark, pop = f < 0.12 ? f / 0.12 : 0.45 + 0.55 * Math.exp(-(f - 0.12) * 5), far = P.distanceTo(cam), k = pop * (1 - 0.75 * ss(5.3, 6.9, t)); if (t < T.cut4 || t > T.cut5) flares.add(vv.copy(P).addScaledVector(FALL, 60), far * 0.20 * (0.55 + 0.6 * pop), 3.4 * k, 1.7 * k, 1.15 * k, 1, 0, 1, 3000); dots.add(P, R * 2.6 + far * 0.035, 0.42 * G.uBurn.value, 0.10 * G.uBurn.value, 0.028 * G.uBurn.value, 1, 0, -1.6); }
	if (a >= 0 && a < 0.9) { const k = Math.exp(-a * 6.5); dots.add(vv.copy(C).setY(40), 190 + 420 * a, 2.4 * k, 0.95 * k, 0.42 * k, 1, 0, -2.2); }
	[puffs, dots, flakes, flares].forEach((q) => q.done());
}

///////////////////////////////////////////////////////////////////////////////
// СВЕТ И СОСТОЯНИЕ МИРА в момент t
const col = (v, r, g, b, k = 1) => v.value.set(r * k, g * k, b * k);
function world(t) {
	const open = t < T.open0 ? 0 : 1 - (1 - clamp((t - T.open0) / (T.open1 - T.open0))) ** 3.2, a = t - T.hit, close = 1 - 0.55 * ss(10.2, 12, t);
	G.uTime.value = t; G.uOpen.value = open * close; G.uFront.value = mix(-2.1, 2.2, clamp((t - T.line0) / (T.line1 - T.line0))); G.uLineI.value = t < T.line0 ? 0 : mix(0.30, 1, Math.exp(-Math.max(0, t - T.open0) * 2.2));
	const dark = ss(T.dark0, T.dark1, t) * (t < T.hit ? 1 : Math.exp(-Math.max(0, a - 0.9) * 1.5)); // мир темнеет перед ударом
	G.uDark.value = 1 - 0.90 * dark * (t < T.hit ? 1 : 0.75); const D = 1 - 0.93 * dark;
	G.uPl.value.copy(planetAt(t)); G.uSpeed.value = planetSpeed(t); const lightUp = ss(T.spark, T.spark + 0.5, t);
	G.uBurn.value = t < T.hit ? lightUp * mix(0.35, 1, ss(4.9, 5.8, t)) : Math.exp(-a * 5); G.uTail.value = t < T.hit ? lightUp : 0.55 * Math.exp(-a * 1.35);
	const cool = t < T.hit ? 1 : Math.exp(-Math.max(0, a - 1.45) * 2.3); core.material.uniforms.uCore.value = t < T.hit ? mix(0.25, 1, lightUp) : cool < 0.02 ? 0 : cool; G.uAsh.value = t < 9.6 ? -1 : ashAt(t);
	G.uCr.value = a >= 0 ? 1 : 0; G.uCrackR.value = a < 0 ? 0 : 60 + 420 * out3(a / 0.35); G.uGround.value = a < 0 ? 0 : 0.10 + 0.90 * Math.exp(-Math.max(0, a - 1.3) * 0.75); G.uHeat.value = cool;
	// луна сзади, потом свет из разлома
	const k = open * D; G.uShOn.value.set(1, t > T.cut4 && t < T.cut8 ? 1 : 0);
	if (t < T.open0) { G.uKeyDir.value.set(0.55, 0.62, 0.56).normalize(); col(G.uKeyCol, 0.62, 0.56, 1.05, 1.5); } else { G.uKeyDir.value.copy(FROM).lerp(V3(0.1, 1, 0.0), 0.28).normalize(); col(G.uKeyCol, 0.95, 0.42, 2.25, (t < T.cut4 ? 1.25 : t >= T.cut6 && t < T.cut7 ? 0.35 : 0.9) * k); }
	if (t < T.cut2) { G.uFillDir.value.set(-0.75, 0.25, -0.62).normalize(); col(G.uFillCol, 0.62, 0.50, 0.86, 1.0); } else { G.uFillDir.value.set(0.62, 0.38, 0.7).normalize(); col(G.uFillCol, 0.17, 0.14, 0.33, 0.9 * D); }
	col(G.uAmbUp, 0.045 + 0.12 * k, 0.036 + 0.05 * k, 0.085 + 0.32 * k, D); col(G.uAmbDn, 0.018 + 0.05 * k, 0.013 + 0.02 * k, 0.03 + 0.10 * k, D);
	// планета светит, взрыв светит сильнее
	const near = 1 / (1 + (Math.max(0, G.uPl.value.distanceTo(V3()) - 190) / 420) ** 2); let pk = 0;
	if (t > T.spark && a < 0) pk = 5.5 * near * lightUp * mix(1, 0.55, dark); if (a >= 0) pk = 15 * Math.exp(-a * 5.5) + 9 * Math.exp(-Math.max(0, a) * 0.95) * (0.85 + 0.15 * noise1(t * 17)); if (t >= T.cut6) pk = 4.2 * Math.exp(-(a - 0.9) * 0.7) * (0.85 + 0.15 * noise1(t * 17)); if (t >= T.cut7) pk = 5 * cool;
	col(G.uPlCol, 1.7, 0.50, 0.13, pk); G.uFire.value = a >= 0 ? Math.exp(-a * 1.3) * 0.5 : 0.16 * near * lightUp * (1 - dark);
	const f = a >= 0 ? Math.exp(-a * 1.2) : 0; col(G.uFogCol, 0.016 + 0.050 * k + 0.17 * f, 0.011 + 0.018 * k + 0.036 * f, 0.032 + 0.125 * k + 0.03 * f, mix(1, 0.12, dark * (a < 0 ? 1 : 0))); G.uFogK.value = t >= T.cut4 && t < T.cut5 ? 0.00010 : t >= T.cut7 && t < T.cut8 ? 0.0006 : 0.0009; G.uSkyLit.value = 1; G.uNebZoom.value = t >= T.cut3 && t < T.cut4 ? 0.28 * ss(T.cut3 - 0.3, T.cut4 + 0.4, t) : 0;
	const g = t - T.click; G.uGleam.value.set(g < 0 ? 0 : 0.45 + 2.3 * clamp(g / 0.30) ** 1.25, g < 0 ? 0 : 1 - ss(0.27, 0.34, g), 0); const b = t - 0.62; G.uBladeG.value.set(b < 0 ? -5 : 0.3 + b * 4.2, b > 0 && b < 0.62 ? 1 : 0, 0);
	if (a >= 0.029 && a < 0.095) { for (const k of ['uKeyCol', 'uPlCol', 'uFillCol', 'uAmbUp', 'uAmbDn', 'uFogCol']) G[k].value.set(0, 0, 0); G.uFogK.value = 0; G.uDark.value = 9; G.uGround.value = 0; }
	if (hero) { hero.at(t); hero.uni.uRim.value = t >= T.cut5 && t < T.cut6 ? 1 + 7 * ss(6.9, 7.4, t) * (a > 0 ? Math.exp(-a * 3) : 1) : t >= T.cut8 ? 1.8 : 1; } stepStatics(a >= 0); stepLift(t); stepRim(t); stepDebris(t); stepPlanet(t);
	const seen = t >= T.spark - 0.02; plate.visible = seen; core.visible = seen; shell.visible = seen && t < T.hit + 0.02; tail.forEach((m) => { m.visible = seen && G.uTail.value > 0.01; });
}
const cam = new THREE.PerspectiveCamera(50, W / H, 0.1, 9000), sun = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 900);
function shadowPass(i, dir, center, size) {
	const back = i ? 60 : 350;
	sun.left = sun.bottom = -size; sun.right = sun.top = size; sun.near = 1; sun.far = i ? 260 : 700; sun.position.copy(center).addScaledVector(dir, back); sun.up.set(0, 1, 0); if (Math.abs(dir.y) > 0.97) sun.up.set(0, 0, 1); sun.lookAt(center); sun.updateMatrixWorld(); sun.updateProjectionMatrix();
	(i ? G.uShB : G.uShA).value.multiplyMatrices(sun.projectionMatrix, sun.matrixWorldInverse); const vis = scene.children.map((o) => o.visible), old = casters.map((m) => m.material);
	scene.children.forEach((o) => { if (!casters.includes(o)) o.visible = false; }); casters.forEach((m) => { m.material = m.userData.depth; }); gl.setRenderTarget(shT[i]); gl.clear(); gl.render(scene, sun); casters.forEach((m, k) => { m.material = old[k]; }); scene.children.forEach((o, k) => { o.visible = vis[k]; });
}

///////////////////////////////////////////////////////////////////////////////
// СБОРКА КАДРА
const mAdd = full(`uniform sampler2D tA; uniform float uK; void main(){ vec4 c=texture(tA,vUv); o=vec4(min(c.rgb,vec3(60.))*uK,1.); }`, { tA: u(main.texture), uK: u(1) }, { transparent: true, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor });
const mOver = full(`uniform sampler2D tA; void main(){ o=texture(tA,vUv); }`, { tA: u(fxT.texture) }, { transparent: true, ...ADD });
const LV = 7, bl = [], bl2 = []; for (let i = 0; i < LV; i++) { const w = Math.max(2, W >> (i + 1)), h = Math.max(2, H >> (i + 1)); bl.push(rt(w, h)); bl2.push(rt(w, h)); }
const mDown = full(`uniform sampler2D tA; uniform vec2 uPx; uniform float uFirst; void main(){ vec3 s=vec3(0.); float w=0.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ float k=(2.-abs(float(i)))*(2.-abs(float(j))); vec3 c=texture(tA,vUv+vec2(i,j)*uPx).rgb; if(uFirst>.5){ float l=max(c.r,max(c.g,c.b)); c*=smoothstep(.55,2.2,l); c=min(c,vec3(24.)); } s+=c*k; w+=k; } o=vec4(s/w,1.); }`, { tA: u(null), uPx: u(new THREE.Vector2()), uFirst: u(0) });
const mUp = full(`uniform sampler2D tA,tB; uniform vec2 uPx; uniform float uK; void main(){ vec3 s=vec3(0.); float w=0.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ float k=(2.-abs(float(i)))*(2.-abs(float(j))); s+=texture(tB,vUv+vec2(i,j)*uPx).rgb*k; w+=k; } o=vec4(texture(tA,vUv).rgb+s/w*uK,1.); }`, { tA: u(null), tB: u(null), uPx: u(new THREE.Vector2()), uK: u(0.85) });
const ray = [rt(W >> 2, H >> 2), rt(W >> 2, H >> 2)];
const mRay = full(`uniform sampler2D tA; uniform vec2 uSrc; uniform float uK,uOnly; void main(){ vec3 s=vec3(0.); float w=0.; vec2 d=(uSrc-vUv)*uK; float j=h21(gl_FragCoord.xy); for(int i=0;i<28;i++){ float k=(float(i)+j)/28.; vec2 q=vUv+d*k; vec3 c=texture(tA,q).rgb; c=uOnly>.5?vec3(.42,.17,1.)*max(c.b-c.r*1.05,0.):c; c*=step(0.,q.x)*step(q.x,1.)*step(0.,q.y)*step(q.y,1.); float f=1.-k*.75; s+=min(c,vec3(3.))*f; w+=f; } o=vec4(s/w,1.); }`, { tA: u(null), uSrc: u(new THREE.Vector2()), uK: u(0.8), uOnly: u(0) });
const mFinal = full(`uniform sampler2D tA,tB,tR; uniform float uBloom,uRays,uExp,uWhite,uBlack,uInk,uAb,uSeed,uSat; uniform vec2 uRes; uniform vec3 uTint;
vec3 aces(vec3 x){ return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.); }
void main(){ vec2 c=vUv-.5; vec3 a; if(uAb>.0001){ a=vec3(texture(tA,vUv+c*uAb).r,texture(tA,vUv).g,texture(tA,vUv-c*uAb).b); } else a=texture(tA,vUv).rgb;
 a+=texture(tB,vUv).rgb*uBloom; vec3 r=texture(tR,vUv).rgb; a+=r*uRays; a*=uExp*uTint; float v=dot(c*vec2(1.,.78),c*vec2(1.,.78)); a*=1.-v*1.15;
 float l=dot(a,vec3(.3,.55,.15)); a=max(mix(vec3(l),a,uSat),0.); a=aces(a*.92); a=mix(a,a*a*(3.-2.*a),.28); a=pow(a,vec3(1./2.2)); a=mix(a,vec3(.035,.022,.06),.0)+vec3(.010,.005,.020)*(1.-a);
 if(uInk>.5){ float g=dot(texture(tA,vUv).rgb,vec3(.4,.45,.35)); float k=smoothstep(.045,.10,g); a=uInk<1.5?mix(vec3(1.,.985,1.),vec3(.02,.0,.05),1.-k):mix(vec3(.02,.0,.05),vec3(1.,.42,.10)*.98,1.-k); if(uInk>1.5) a=mix(vec3(.985,.96,1.),vec3(.05,.0,.10),k); }
 a+=(h21(gl_FragCoord.xy+uSeed*61.7)-.5)*.022*(1.-uInk*.5); a=mix(a,vec3(1.,.985,.97),uWhite); a*=1.-uBlack; o=vec4(a,1.); }`, { tA: u(acc.texture), tB: u(null), tR: u(null), uBloom: u(0.07), uRays: u(0), uExp: u(1), uWhite: u(0), uBlack: u(0), uInk: u(0), uAb: u(0), uSeed: u(0), uSat: u(1.06), uTint: u(V3(1, 1, 1)) });
const HALTON = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
// сколько проб смаза в кадре: чем быстрее летит планета или осколки, тем больше, иначе вместо смаза видны повторы контура
const subs = (t) => { if (SUB < 2) return 1; let k = 1;
	if (t >= T.cut4 && t < T.cut5) k = t > 6.05 && t < 6.38 ? 7 : 3; else if (t >= T.cut1 + 1.1 && t < T.cut2 || t >= T.line0 - 0.05 && t < T.line1) k = 2;
	else if (t >= 7.2 && t < T.hit) k = t > 7.48 ? 9 : t > 7.38 ? 5 : 3; else if (t >= T.hit && t < T.cut7) k = 3.5; else if (t >= T.cut7 && t < T.cut7 + 0.55) k = 3; return Math.round(SUB * k); };
let NS = 1;
function sub(t, dt, j) {
	world(t); const s = shot(t, hero); cam.fov = s.fov; cam.position.copy(s.eye); cam.up.set(0, 1, 0); cam.lookAt(s.at); cam.rotateZ(s.roll || 0); cam.near = s.near || 0.12; cam.far = 9000; cam.updateProjectionMatrix();
	if (NS > 1) { cam.projectionMatrix.elements[8] += (HALTON(j + 1, 2) - 0.5) * 2 / W; cam.projectionMatrix.elements[9] += (HALTON(j + 1, 3) - 0.5) * 2 / H; cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert(); }
	cam.updateMatrixWorld(); const e = cam.matrixWorld.elements; G.uRight.value.set(e[0], e[1], e[2]); G.uUp.value.set(e[4], e[5], e[6]); G.uFwd.value.set(-e[8], -e[9], -e[10]); G.uCam.value.copy(s.eye); G.uNF.value.set(cam.near, cam.far); const th = Math.tan(s.fov * Math.PI / 360); skyMesh.material.uniforms.uTanH.value.set(th * W / H, th);
	if (s.shadow !== 0) { if (j % 4 === 0) { shadowPass(0, G.uKeyDir.value, s.focus || V3(0, 3, 0), s.shadow || 24); if (G.uShOn.value.y > 0.5) { const d = G.uPl.value.clone().sub(V3(0, 3, 0)).normalize(); if (d.y < 0.10) { d.y = 0.10; d.normalize(); } shadowPass(1, d, V3(0, 5, 0), 26); } } } else G.uShOn.value.set(0, 0);
	gl.setRenderTarget(main); gl.clear(); gl.render(scene, cam); fsMesh.material = skyMesh.material; gl.render(fsScene, fsCam); if (G.uOpen.value > 0) { const q = scene.userData.stars; const S2 = scene.userData.ss || (scene.userData.ss = new THREE.Scene()); S2.add(q); gl.render(S2, cam); }
	stepFx(t, dt, s.eye); fx.userData.res.value.set(fxT.width, fxT.height); crisp.userData.res.value.set(W, H);
	gl.setRenderTarget(fxT); gl.clear(); gl.render(fx, cam); gl.setRenderTarget(sharp); gl.clear(); gl.render(crisp, cam); mOver.uniforms.tA.value = fxT.texture; gl.setRenderTarget(null); 
	// эффекты поверх сцены: собираем в накопитель
	mComp.uniforms.uK.value = 1 / NS; pass(mComp, acc);
}
const mComp = full(`uniform sampler2D tA,tF,tS; uniform float uK; void main(){ vec3 a=min(texture(tA,vUv).rgb,vec3(60.)); vec4 f=texture(tF,vUv),s=texture(tS,vUv); a=a*(1.-clamp(f.a,0.,1.))+f.rgb; a=a*(1.-clamp(s.a,0.,1.))+s.rgb; o=vec4(min(max(a,0.),vec3(60.))*uK,1.); }`, { tA: u(main.texture), tF: u(fxT.texture), tS: u(sharp.texture), uK: u(1) }, { transparent: true, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor });
function frame(t) {
	const end = CUTS.find((c) => c > t + 1e-6) ?? T.end, shut = (t >= T.cut4 && t < T.cut5 || t >= 7.3 && t < T.hit ? 0.36 : t >= T.hit && t < T.cut7 + 0.55 ? 0.3 : 0.55) / FPS, hitS = t < T.hit && t + shut > T.hit ? T.hit - 1e-4 : 1e9;
	gl.setRenderTarget(acc); gl.setClearColor(0, 0); gl.clear(); NS = subs(t); for (let j = 0; j < NS; j++) sub(Math.min(t + shut * j / NS, end - 1e-3, hitS), 1 / FPS, j);
	// свечение
	let src = acc.texture, sw = W, sh = H; for (let i = 0; i < LV; i++) { mDown.uniforms.tA.value = src; mDown.uniforms.uPx.value.set(1 / sw, 1 / sh); mDown.uniforms.uFirst.value = i ? 0 : 1; pass(mDown, bl[i]); src = bl[i].texture; sw = bl[i].width; sh = bl[i].height; }
	let up = bl[LV - 1]; for (let i = LV - 2; i >= 0; i--) { mUp.uniforms.tA.value = bl[i].texture; mUp.uniforms.tB.value = up.texture; mUp.uniforms.uPx.value.set(1 / up.width, 1 / up.height); pass(mUp, bl2[i]); up = bl2[i]; }
	const F = mFinal.uniforms, a = t - T.hit; F.tB.value = up.texture;
	// лучи из разлома, после удара от планеты
	const src3 = a >= 0 ? G.uPl.value.clone().setY(50) : G.uCam.value.clone().addScaledVector(FROM, 3000), p = src3.project(cam), front = p.z < 1; mRay.uniforms.uSrc.value.set(p.x * 0.5 + 0.5, p.y * 0.5 + 0.5); mRay.uniforms.tA.value = bl[1].texture; mRay.uniforms.uK.value = 0.85; mRay.uniforms.uOnly.value = a >= 0 ? 0 : 1; pass(mRay, ray[0]); mRay.uniforms.uOnly.value = 0; mRay.uniforms.tA.value = ray[0].texture; mRay.uniforms.uK.value = 0.22; pass(mRay, ray[1]); F.tR.value = ray[1].texture;
	F.uRays.value = front ? (a >= 0 ? 0.26 * Math.exp(-a * 1.8) : (t >= T.cut4 && t < T.cut5 ? 0.12 : 0.5) * G.uOpen.value * G.uDark.value) : 0; F.uBloom.value = 0.085; F.uSeed.value = t; F.uExp.value = t < T.cut2 ? 1.55 : t < T.cut3 ? 1.42 : 1.25; F.uTint.value.set(1, 1, 1);
	F.uInk.value = a >= 0.030 && a < 0.060 ? 1 : a >= 0.060 && a < 0.095 ? 2 : 0; F.uWhite.value = a >= 0 && a < 0.030 ? 1 : a >= 0.095 ? 0.42 * Math.exp(-(a - 0.095) * 10) : 0; if (t >= T.cut6) F.uWhite.value = 0;
	F.uAb.value = a >= 0.09 ? 0.010 * Math.exp(-a * 4) : 0.0012; F.uBlack.value = Math.max(1 - ss(0, 0.45, t), ss(11.72, 11.98, t)); if (t > T.line0 && t < T.line0 + 0.1) F.uWhite.value = 0.0;
	pass(mFinal, null);
}
const px = new Uint8Array(W * H * 4);
window.renderFrame = async (t, send) => { frame(t); const c = gl.getContext(); c.bindFramebuffer(c.FRAMEBUFFER, null); c.readPixels(0, 0, W, H, c.RGBA, c.UNSIGNED_BYTE, px); if (send) await fetch('/frame?' + send, { method: 'POST', body: px }); return true; };
loadHero().then(() => { window.ready = true; }).catch((e) => { console.error('load', e.stack); });
