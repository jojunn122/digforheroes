// КАТСЦЕНА HODREK, предпросмотр: сцена, свет, эффекты, сборка кадра. Кадр зависит только от времени: renderFrame(t).
import * as THREE from 'three';
import { HEAD, NOISE, SKY, LIGHT, SEAF, WAVE } from './glsl.js';
import { V3, T, CUTS, clamp, ss, lin, mix, out3, rngOf, noise1, noise3, SEA, SUN, HIT, rock, skerry, bolts } from './world.js';
import { shot } from './camera.js';

const Q = new URLSearchParams(location.search);
const W = +(Q.get('w') || 960), H = +(Q.get('h') || 402), SUB = +(Q.get('sub') || 1), FPS = +(Q.get('fps') || 30), FX = +(Q.get('fx') || 0.5);
const gl = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
gl.setSize(W, H); gl.autoClear = false; gl.outputColorSpace = THREE.LinearSRGBColorSpace; gl.toneMapping = THREE.NoToneMapping; gl.sortObjects = false;
document.body.appendChild(gl.domElement); gl.getContext().getExtension('EXT_color_buffer_float'); gl.getContext().getExtension('OES_texture_float_linear');

// ОБЩИЕ ЗНАЧЕНИЯ ШЕЙДЕРОВ
const u = (v) => ({ value: v }), v2 = (x, y) => new THREE.Vector2(x, y);
const G = {
	uTime: u(0), uCam: u(V3()), uSun: u(SUN), uSunR: u(0.115), uSunK: u(1), uStorm: u(0), uDark: u(1), uHoleC: u(v2(0, 0)), uHoleR: u(0), uFlash: u(0), uDawn: u(0), tCloud: u(null),
	uKeyDir: u(V3(-0.3, 0.32, -0.9).normalize()), uKeyCol: u(V3()), uFillDir: u(V3()), uFillCol: u(V3()), uAmbUp: u(V3()), uAmbDn: u(V3()), uFL: u(V3()), uFR: u(V3()), uFCol: u(V3()), uBl: u(V3()), uBlCol: u(V3()),
	uFogCol: u(V3()), uFogK: u(0.0009), uClipY: u(-999), uShA: u(new THREE.Matrix4()), tShA: u(null), uShOn: u(1),
	uSea: u(SEA), uSwell: u(0), uChop: u(0.2), uBuzz: u(0), uPulse: u(V3(0, 1, 0)), uPulse2: u(V3(0, 1, 0)), uHit: u(HIT), uRing: u(new THREE.Vector4(0, 1, 0, 0)), uSeaFoam: u(0), uBeast: u(V3()),
	uH: u(0), uGap: u(200), uCurl: u(0), uNear: u(80), uFar: u(-900), uRag: u(1), uOpenV: u(0), uShut: u(0), uWob: u(1), uBack: u(0), uWFoam: u(0), uGlowW: u(1), uEye: u(0), uBeastX: u(0),
	uRight: u(V3()), uUp: u(V3()), uFwd: u(V3()), tDepth: u(null), tScene: u(null), tRef: u(null), uRefOn: u(0), uNF: u(v2(0.1, 9000)), uRes: u(v2(W, H)), uHeat: u(0), uRockK: u(0), uMir: u(1), uWind: u(1),
};
const mat = (vs, fs, more = {}, uniforms = {}) => new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: HEAD + NOISE + vs, fragmentShader: HEAD + NOISE + fs, uniforms: { ...G, ...uniforms }, ...more });
const VS0 = `uniform mat4 projectionMatrix,viewMatrix; in vec3 position;`;
const ADD = { transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor, side: THREE.DoubleSide };

// ЦЕЛИ
const rt = (w, h, o = {}) => new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, depthBuffer: false, ...o });
const main = rt(W, H, { depthBuffer: true }); main.depthTexture = new THREE.DepthTexture(W, H, THREE.FloatType);
const fxT = rt(Math.round(W * FX), Math.round(H * FX)), sharp = rt(W, H), acc = rt(W, H, { type: THREE.FloatType }), refl = rt(W >> 1, H >> 1, { depthBuffer: true });
const SH = 2048, shT = rt(SH, SH, { depthBuffer: true, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }); shT.depthTexture = new THREE.DepthTexture(SH, SH, THREE.FloatType);
G.tShA.value = shT.depthTexture; G.tDepth.value = main.depthTexture; G.tScene.value = main.texture; G.tRef.value = refl.texture;
// полноэкранный проход
const fsScene = new THREE.Scene(), fsCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), tri = new THREE.BufferGeometry();
tri.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
const fsMesh = new THREE.Mesh(tri); fsMesh.frustumCulled = false; fsScene.add(fsMesh);
const FV = `in vec3 position; out vec2 vUv; void main(){ vUv=position.xy*.5+.5; gl_Position=vec4(position.xy,0.,1.); }`;
const pass = (m, target) => { fsMesh.material = m; gl.setRenderTarget(target); gl.render(fsScene, fsCam); };
const full = (fs, uniforms = {}, more = {}) => mat(FV, `in vec2 vUv; out vec4 o;` + fs, { depthTest: false, depthWrite: false, ...more }, uniforms);
{ // облака запекаем один раз: плотность и рельеф
	const r = rt(2048, 2048, { generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter }); r.texture.wrapS = r.texture.wrapT = THREE.MirroredRepeatWrapping; r.texture.anisotropy = 8;
	pass(full(`float cl(vec2 q){ vec2 w=vec2(fbm2(q*2.2+3.,5),fbm2(q*2.2+17.,5))-.5; float a=fbm2(q*3.4+w*1.7,8); return smoothstep(.30,.78,a); } void main(){ vec2 q=(vUv-.5)*6.; float a=cl(q),b=cl(q+vec2(-.02,-.09)); o=vec4(a,(a-b)*2.2,0.,1.); }`), r); G.tCloud.value = r.texture;
}
gl.setClearColor(0, 0);

///////////////////////////////////////////////////////////////////////////////
const scene = new THREE.Scene(), fx = new THREE.Scene(), crisp = new THREE.Scene(), casters = [];
const DEPTH_FS = `out vec4 o; void main(){ o=vec4(1.); }`;
const SOLID = `out vec4 o; in vec3 vP,vN; uniform float uMir;` + LIGHT;
const seaObj = [], waveObj = [];

// НЕБО: рисуется там, где ничего нет
const skyMesh = new THREE.Mesh(tri, mat(`in vec3 position; uniform vec3 uRight,uUp,uFwd; uniform vec2 uTanH; out vec3 vD; void main(){ vD=uFwd+uRight*position.x*uTanH.x+uUp*position.y*uTanH.y; gl_Position=vec4(position.xy,1.,1.); }`,
	`in vec3 vD; out vec4 o;` + SKY + `void main(){ o=vec4(skyCol(normalize(vD),true),1.); }`, { depthWrite: false, depthFunc: THREE.LessEqualDepth }, { uTanH: u(v2(1, 1)) })); skyMesh.frustumCulled = false;

// МОРЕ
{
	const rings = [], RN = 210, AN = 360; for (let i = 0; i <= RN; i++) rings.push(i < 100 ? i * 1.3 : 130 * Math.pow(7000 / 130, (i - 100) / (RN - 100)));
	const pos = new Float32Array((RN + 1) * AN * 3), idx = []; rings.forEach((r, i) => { for (let k = 0; k < AN; k++) { const a = k / AN * 6.283185; pos.set([Math.cos(a) * r, 0, Math.sin(a) * r], (i * AN + k) * 3); } });
	for (let i = 0; i < RN; i++) for (let k = 0; k < AN; k++) { const a = i * AN + k, b = i * AN + (k + 1) % AN, c = a + AN, d = b + AN; idx.push(a, b, c, b, d, c); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setIndex(idx);
	const m = mat(VS0 + SEAF + `out vec3 vP; out float vH; void main(){ vec3 p=position; vH=macro(p.xz); p.y=uSea+vH; vP=p; gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
		`in vec3 vP; in float vH; out vec4 o; uniform float uSeaFoam,uRefOn,uRockK; uniform sampler2D tRef; uniform vec2 uRes; uniform vec3 uBeast;` + SKY + LIGHT + SEAF.replace('uTime;', 'uTime_;').replace(/uTime\b/g, 'uTime').replace('uTime_', 'uPad0') + `
float wv(vec2 p,float d){ float t=uTime; float a=fbm2(p*vec2(.16,.24)+vec2(t*.10,-t*.16),4)+.55*fbm2(p*vec2(.52,.80)+vec2(-t*.35,t*.28),3)*exp(-d*.006)+.16*n2(p*2.6+vec2(t*.9,t*.5))*exp(-d*.03); return a; }
void main(){ vec3 P=vP; float d=distance(P,uCam); vec3 V=normalize(uCam-P); float e=.02+d*.0022; vec2 p=P.xz;
 vec3 N; { float a=wv(p,d),b=wv(p+vec2(e,0.),d),c=wv(p+vec2(0.,e),d); float M=2.+d*.004; float h0=macro(p),h1=macro(p+vec2(M,0.)),h2=macro(p+vec2(0.,M)); float k=uChop*2.4/(1.+d*.0045); N=normalize(vec3(-(b-a)/e*k-(h1-h0)/M,1.,-(c-a)/e*k-(h2-h0)/M)); }
 float rr=length(p*vec2(.9,1.08)); if(uBuzz>.001){ float w=sin(rr*5.2-uTime*46.)*exp(-max(rr-7.,0.)*.085)*uBuzz*.20; N=normalize(N+vec3(p.x/rr,0.,p.y/rr)*w); }
 vec3 R=reflect(-V,N); R.y=abs(R.y)+.002; R=normalize(R); float nv=max(dot(N,V),.0); float fr=.02+.98*pow(1.-nv,5.); fr=min(fr*1.12,1.); vec3 sky=skyCol(R,uStorm>.02||uHoleR>.01); sky=min(sky,vec3(5.));
 if(uRefOn>.5){ vec2 s=gl_FragCoord.xy/uRes+N.xz*vec2(.55,.9)*exp(-d*.012)*.6; vec4 q=texture(tRef,clamp(s,.001,.999)); sky=mix(sky,q.rgb,clamp(q.a,0.,1.)); }
 vec3 deep=vec3(.003,.018,.030),tint=vec3(.010,.115,.125); float up=clamp(vH*.10+.25,0.,1.); vec3 body=mix(deep,tint,up*up)*(uAmbUp*5.+uKeyCol*.35+uFCol*.02); 
 vec3 c=mix(body,sky,fr); vec3 Hh=normalize(uKeyDir+V); c+=uKeyCol*pow(max(dot(N,Hh),0.),180.)*.5; for(int i=0;i<2;i++){ vec3 L=(i==0?uFL:uFR)-P; float l=length(L); L/=l; c+=uFCol*(pow(max(dot(N,normalize(L+V)),0.),60.)*2.2+.020*max(dot(N,L),0.))/(1.+l*l*.012); } c+=uBlCol*(.030*max(dot(N,normalize(uBl-P)),0.)+pow(max(dot(N,normalize(normalize(uBl-P)+V)),0.),40.)*.35);
 // тени левиафанов под водой в конце
 if(uBeast.z>.001){ for(int i=0;i<2;i++){ float sd=i==0?-1.:1.; vec2 q=p-vec2(sd*uBeast.y,uBeast.x); q.x-=sd*4.5*sin(q.y*.085+uTime*1.5+sd); float l=clamp(q.y/92.,0.,1.); float w=(5.6*pow(1.-l,.7)*smoothstep(-9.,9.,q.y)+3.4*exp(-pow((q.y-16.)/7.,2.))*1.6)*step(-9.,q.y)*step(q.y,92.); float k=smoothstep(w+1.6,w-1.6,abs(q.x)+1.2*n2(p*.3+uTime)); c=mix(c,c*vec3(.10,.17,.24)+vec3(.0,.006,.010),k*uBeast.z*.86); float ey=exp(-(pow(abs(q.x)-1.7,2.)+pow(q.y-3.,2.))*1.1); c+=vec3(.25,1.6,1.7)*ey*uBeast.z*.8; float rd=exp(-abs(abs(q.x)-w)*1.3)*step(-6.,q.y)*step(q.y,88.); c+=vec3(.02,.42,.46)*rd*uBeast.z*.42*(1.-l*.6); float sp=exp(-q.x*q.x*1.6)*pow(max(sin(q.y*.62),0.),10.)*step(8.,q.y)*step(q.y,84.); c+=vec3(.06,1.,1.1)*sp*uBeast.z*.8*(1.-l*.7); } }
 // пена: у скалы, на фронтах, везде после удара
 float n=fbm2(p*.42+vec2(uTime*.12,-uTime*.09),5); vec3 vb=vor2(p*.33+(n-.5)*1.8+uTime*.05); float web=1.-smoothstep(.0,.16+.10*n,vb.x); float web2=1.-smoothstep(0.,.13,vor2(p*1.05+(n-.5)*2.2-uTime*.06).x)*1.; web=max(web,web2*.75*exp(-d*.02));
 float ed=rr-7.4-1.0*(n-.5)*2.; float shore=smoothstep(1.5,.1,abs(ed-.25-.35*sin(uTime*1.4+n*6.)))*(.35+.65*web); float f=shore*(.45+.55*smoothstep(.0,.6,uChop+uSeaFoam));
 if(uPulse.z>.001){ for(int i=0;i<2;i++){ vec3 k=i==0?uPulse:uPulse2; if(k.z<.001)continue; float x=(abs(p.x)-k.x-6.*n1(p.y*.021+3.))/k.y; f=max(f,smoothstep(1.2,.1,abs(x-.1+(n-.5)*.9))*1.15); f=max(f,smoothstep(-26.,0.,x)*step(x,.2)*web*.85*exp(x*.06)); } }
 if(uRing.z>.001){ float x=(distance(p,uHit.xz)-uRing.x)/uRing.y; f=max(f,smoothstep(1.4,.0,abs(x-.25+(n-.5)*1.3))*1.1); f=max(f,step(x,0.)*(web*.9+.25*n)*exp(x*.10)); }
 float farK=smoothstep(50.,240.,d); f=max(f,uSeaFoam*mix(web*(.55+.7*n)+.30*smoothstep(.50,.80,n),.62*smoothstep(.42,.72,fbm2(p*vec2(.030,.055)+uTime*.05,5)),farK)); f=clamp(f,0.,1.); f=smoothstep(.28,.62,f+(n-.5)*.35)*min(f*1.3,1.);
 RIM=.0; vec3 fc=lit(P,normalize(mix(N,vec3(0,1,0),.4)),vec3(.62,.70,.76),.9,0.,V); c=mix(c,fc*1.15+uKeyCol*.05,f*.92);
 o=vec4(fog(c,P),1.); }`, { side: THREE.DoubleSide });
	const q = new THREE.Mesh(g, m); q.frustumCulled = false; scene.add(q); seaObj.push(q);
}

// КАМНИ: скала героя и несколько рифов вокруг
const ROCK_VS = VS0 + `in vec3 normal; in mat4 instanceMatrix; in vec4 aI; out vec3 vP,vN,vL; flat out vec4 vI; void main(){ vec4 w=instanceMatrix*vec4(position,1.); vP=w.xyz; vN=normalize(mat3(instanceMatrix)*normal); vL=position; vI=aI; gl_Position=projectionMatrix*viewMatrix*w; }`;
const ROCK_FS = SOLID + `in vec3 vL; flat in vec4 vI; uniform float uRockK,uSea; void main(){ if(vP.y<uClipY)discard; vec3 V=normalize(uCam-vP),N=normalize(vN); float n=fbm3(vP*.9,4),m=n3(vP*3.7); vec3 gr=vec3(n3(vP*2.3+4.),n3(vP*2.3+9.),n3(vP*2.3+15.))-.5; N=normalize(N+gr*.55); vec3 alb=mix(vec3(.018,.020,.028),vec3(.085,.080,.090),n*.8+m*.2)*(.6+.5*vI.y);
 float wet=smoothstep(1.6,.2,vP.y-uSea-n*1.2); alb*=1.-.55*wet; float moss=smoothstep(.5,.7,n)*smoothstep(-6.,-1.,vP.y-0.)*step(vP.y,-.25); alb=mix(alb,vec3(.012,.030,.026),moss*.5); vec3 c=lit(vP,N,alb,mix(.62,.22,wet),0.,V);
 // трещины под ногами: свет силы из глубины камня
 if(uRockK>.001&&vI.x>.5){ float r=length(vP.xz); vec3 vb=vor2(vP.xz*.55+(n-.5)*.7+vP.y*.4); float w=smoothstep(.034,.0,vb.x)*smoothstep(uRockK*11.,uRockK*11.-2.5,r)*step(-2.4,vP.y); c=mix(c,c*.2,smoothstep(.09,.03,vb.x)*smoothstep(uRockK*11.,uRockK*11.-2.5,r)); c+=vec3(.55,1.5,1.9)*w*min(uFCol.b*.30,2.2)*exp(-r*.07); }
 o=vec4(fog(c,vP),1.); }`;
function many(geo, n, cast) {
	const g = geo.clone(), ai = new THREE.InstancedBufferAttribute(new Float32Array(n * 4), 4); g.setAttribute('aI', ai); const m = new THREE.InstancedMesh(g, mat(ROCK_VS, ROCK_FS, { side: THREE.DoubleSide }), n); m.frustumCulled = false; scene.add(m);
	if (cast) { m.userData.depth = mat(ROCK_VS, DEPTH_FS); casters.push(m); } m.userData.ai = ai; return m;
}
const M4 = new THREE.Matrix4(), Qn = new THREE.Quaternion(), ZERO = new THREE.Matrix4().makeScale(0, 0, 0), eul = new THREE.Euler();
const put = (m, i, p, rot, s) => { M4.compose(p, Qn.setFromEuler(rot), s); m.setMatrixAt(i, M4); };
const rocks = [0, 1, 2, 3].map((k) => rock(k + 1, 1, 0.75 + 0.1 * k, 0.45));
{
	const m = many(skerry(), 1, true); m.setMatrixAt(0, new THREE.Matrix4()); m.userData.ai.setXYZW(0, 1, 0.9, 0, 1);
	const rnd = rngOf(6), list = [[-11, -3, 1.6], [-13.5, 1.5, 0.9], [12.5, -5, 1.3], [10.5, 3.5, 0.8], [-9, 7, 0.9], [15, 9, 1.8], [-24, -16, 2.6], [-27, -30, 3.4], [-30, 14, 2.2], [33, 12, 2.0], [-17, -40, 1.9], [19, -58, 2.4]]; const s = many(rocks[2], list.length, true);
	list.forEach(([x, z, k], i) => { const top = k * (0.7 + rnd() * 0.8), deep = 5.5 + k; put(s, i, V3(x, SEA + top - deep, z), eul.set((rnd() - 0.5) * 0.22, rnd() * 6, (rnd() - 0.5) * 0.22), V3(k * (1.5 + rnd() * 0.7), deep, k * (1.4 + rnd() * 0.6))); s.userData.ai.setXYZW(i, 0, rnd(), 0, 1); });
}
// крошка, которую удар поднял со скалы
const lift = { n: 90, m: many(rocks[1], 90, true), d: [] };
{ const rnd = rngOf(31); for (let i = 0; i < lift.n; i++) { const a = rnd() * 6.283, d = 2.6 + 4.6 * rnd(); lift.d.push({ p: V3(Math.cos(a) * d, 0, Math.sin(a) * d * 0.85), s: 0.05 + 0.26 * rnd() ** 3, up: 0.6 + rnd() * 5, w: rnd() * 0.5, r: V3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5), v: rnd(), q: rnd() * 6 }); } }
function stepLift(t) {
	lift.m.visible = t >= T.strike - 0.5 && t < T.cut6 && !(t >= T.cut3 && t < T.cut5); if (!lift.m.visible) return;
	lift.d.forEach((o, i) => { const a = t - T.strike, b = t - (T.cut1 + 0.5) - o.w; let y = 0.03; if (a < 0) y += b > 0 ? 0.10 * Math.abs(Math.sin(b * 34 + o.q)) * o.v : 0; else { const jump = o.up * 1.3 * (1 - Math.exp(-a * 5)), k = ss(0, 0.6, a); y += jump * (0.55 + 0.45 * k) + 0.12 * Math.sin(t * 2 + o.q); } const pos = o.p.clone(); pos.y = y; if (t >= T.strike && t < T.cut3 && pos.z < -1 && Math.abs(pos.x) < 3.4) pos.y *= 0.12; if (a > 0) pos.multiplyScalar(1).addScaledVector(V3(o.p.x, 0, o.p.z).normalize(), 1.6 * out3(a * 1.5) * o.v); if (t > T.hit) { pos.z += 60 * (t - T.hit) * (0.5 + o.v); if (pos.z > 13) pos.y = -50; } const sp = Math.max(0, a) * 1.2; put(lift.m, i, pos, eul.set(o.q + o.r.x * sp * 3, o.q * 2 + o.r.y * sp * 3, o.r.z * sp * 3), V3(o.s, o.s * 0.75, o.s)); lift.m.userData.ai.setXYZW(i, 0, o.v, 0, 1); });
	lift.m.instanceMatrix.needsUpdate = true;
}

///////////////////////////////////////////////////////////////////////////////
// ГЕРОЙ: сетка и движение из игры
let hero;
async function loadHero() {
	const info = await (await fetch('/data/pose.json')).json(), buf = await (await fetch('/data/pose.bin')).arrayBuffer();
	const mesh = new Float32Array(buf, 0, info.meshFloats), move = new Float32Array(buf, info.meshFloats * 4), J = info.joints, NJ = J.length, LIT = { scar: 1, eye: 2, gem: 3, edge: 4 };
	const P = [], N = [], Cc = [], Mt = [], Jt = [], Cl = []; let at = 0; const lin1 = (c) => c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
	for (const pc of info.pieces) {
		const metal = pc.mat === 'Metal', kind = LIT[pc.lit] || 0, skip = pc.name === 'coatL' || pc.name === 'coatR'; // пустые рукава рядом с руками путают силуэт
		for (let i = 0; i < pc.tris * 3; i++, at += 9) { if (skip) continue; const y = mesh[at + 1], z = mesh[at + 2]; P.push(mesh[at], y, z); N.push(mesh[at + 3], mesh[at + 4], mesh[at + 5]); Cc.push(lin1(mesh[at + 6]), lin1(mesh[at + 7]), lin1(mesh[at + 8])); Mt.push(metal ? 0.3 : pc.name.startsWith('foot') ? 0.45 : 0.62, metal ? 1 : 0, kind); Jt.push(pc.joint); Cl.push(pc.name === 'coat' ? 0.45 * clamp((0.7 - y) / 2) * clamp(z * 1.2) : pc.name === 'coatS' ? 0.45 + 0.55 * clamp(-y / 1.5) : 0); }
	}
	const g = new THREE.BufferGeometry(); for (const [n, a, s] of [['position', P, 3], ['normal', N, 3], ['aCol', Cc, 3], ['aMat', Mt, 3], ['aJ', Jt, 1], ['aCl', Cl, 1]]) g.setAttribute(n, new THREE.Float32BufferAttribute(a, s));
	const mats = Array.from({ length: NJ }, () => new THREE.Matrix4()), uni = { uJ: u(mats), uRim: u(1), uCloth: u(0.2) };
	const vs = VS0 + `in vec3 normal,aCol,aMat; in float aJ,aCl; uniform mat4 uJ[${NJ}]; uniform float uCloth,uTime; out vec3 vP,vN,vC,vM; void main(){ mat4 m=uJ[int(aJ+.5)]; vec4 w=m*vec4(position,1.); vec3 n=mat3(m)*normal; if(aCl>.001){ float a=w.x*1.5+w.y*1.9-uTime*9.,b=w.x*2.7-w.y*1.1-uTime*13.; float k=aCl*uCloth; w.z+=k*(.55*sin(a)+.25*sin(b)); w.x+=k*.25*sin(b+1.); n.x-=k*(.8*cos(a)+.6*cos(b)); n.y-=k*.9*cos(a); } vP=w.xyz; vN=n; vC=aCol; vM=aMat; gl_Position=projectionMatrix*viewMatrix*w; }`;
	const m = new THREE.Mesh(g, mat(vs, SOLID + `in vec3 vC,vM; uniform float uRim,uHeat,uTime; void main(){ if(vP.y<uClipY)discard; vec3 V=normalize(uCam-vP),N=normalize(vN); if(gl_FrontFacing!=(uMir>0.))N=-N; RIM=uRim; float metal=vM.y; int k=int(vM.z+.5); vec3 c=lit(vP,N,vC,vM.x,metal,V);
 if(metal>.5){ vec3 R=reflect(-V,N); float st=exp(-pow((R.y-.3)/.14,2.)); c+=vC*st*(uKeyCol*.5+uAmbUp*2.+uFCol*.05); }
 float h=uHeat; if(k==1) c=mix(c,vec3(.25,1.5,1.7)*1.5,smoothstep(.35,.95,h)*(.75+.25*sin(uTime*21.+vP.y*3.))); if(k==2) c=mix(c,vec3(.9,3.4,3.8),smoothstep(.3,.9,h)); if(k==3) c+=vec3(.15,1.1,1.3); if(k==4) c+=vec3(.12,.5,.55)*h;
 o=vec4(fog(c,vP),1.); }`, { side: THREE.DoubleSide }, uni));
	m.frustumCulled = false; m.userData.depth = mat(vs, DEPTH_FS, { side: THREE.DoubleSide }, uni); scene.add(m); casters.push(m);
	const id = (n) => J.indexOf(n), tmp = new Float32Array(12), bis = new THREE.Matrix4().compose(V3(3.1, 1.75, 3.0), new THREE.Quaternion().setFromEuler(new THREE.Euler(0.07, 1.15, -0.16)), V3(1, 1, 1)); // бисенто воткнуто за спиной
	hero = {
		mats, uni, info, heat: 0,
		at(t) {
			const f = clamp(t, 0, (info.frames - 2) / info.fps) * info.fps, i = Math.floor(f), k = f - i;
			for (let j = 0; j < NJ; j++) { const a = (i * NJ + j) * 12, b = a + NJ * 12; for (let q = 0; q < 12; q++) tmp[q] = move[a + q] * (1 - k) + move[b + q] * k; mats[j].set(tmp[3], tmp[4], tmp[5], tmp[0], tmp[6], tmp[7], tmp[8], tmp[1], tmp[9], tmp[10], tmp[11], tmp[2], 0, 0, 0, 1); }
			mats[id('bis')].copy(bis); this.heat = info.heat[i];
		},
		fist(side, to = V3()) { return to.set(0, -1.12, 0).applyMatrix4(mats[id(side < 0 ? 'foreL' : 'foreR')]); },
		pos(joint, to = V3()) { return to.setFromMatrixPosition(mats[id(joint)]); },
	};
}

///////////////////////////////////////////////////////////////////////////////
// ДВЕ ОГРОМНЫЕ ВОЛНЫ
{
	const PA = [[-2.4, 0], [-1.5, 0.22], [-0.8, 0.62], [-0.2, 0.94], [0.08, 1.0], [0.26, 0.90], [0.34, 0.80], [0.42, 0.66], [0.58, 0.42], [0.82, 0.18], [1.15, 0.04], [1.6, 0]];
	const PB = [[-2.4, 0], [-1.35, 0.27], [-0.62, 0.74], [-0.04, 1.02], [0.34, 0.97], [0.60, 0.70], [0.36, 0.80], [0.07, 0.72], [-0.10, 0.44], [0.02, 0.17], [0.42, 0.03], [1.05, 0]];
	G.uPA = u(PA.map((p) => v2(...p))); G.uPB = u(PB.map((p) => v2(...p)));
	const NU = 76, NZ = 330, pos = [], idx = []; const zs = []; for (let i = 0; i <= NZ; i++) { const k = i / NZ * 2 - 1; zs.push(-60 + (k < 0 ? -1240 * Math.abs(k) ** 1.7 : 330 * k ** 1.3)); }
	for (let i = 0; i <= NZ; i++) for (let j = 0; j <= NU; j++) pos.push(j / NU, zs[i], 0); for (let i = 0; i < NZ; i++) for (let j = 0; j < NU; j++) { const a = i * (NU + 1) + j, b = a + 1, c = a + NU + 1, d = c + 1; idx.push(a, b, c, b, d, c); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx);
	for (const side of [-1, 1]) {
		const m = mat(VS0 + WAVE + `out vec3 vP,vN,vK; void main(){ float H; vec3 p=waveP(position.x,position.y,H); float a,e=.006,ez=2.+.01*abs(position.y); vec3 du=waveP(position.x+e,position.y,a)-waveP(position.x-e,position.y,a),dz=waveP(position.x,position.y+ez,a)-waveP(position.x,position.y-ez,a); vN=normalize(cross(du,dz))*uSide; vP=p; vK=vec3(position.x,position.y,H); gl_Position=H<.6?vec4(2.,2.,2.,1.):projectionMatrix*viewMatrix*vec4(p,1.); }`,
			`in vec3 vP,vN,vK; out vec4 o; uniform float uSide,uWFoam,uGlowW,uEye,uBeastX,uSea,uCurl,uBack;` + SKY + LIGHT + `
float hgt(vec2 q,float near){ return fbm2(q*vec2(.16,.020),4)*3.0+fbm2(q*vec2(.55,.055)+3.,3)*1.0*near+fbm2(q*vec2(1.1,.42),2)*.40*near*near; }
float web(vec2 q,float w){ return 1.-smoothstep(0.,w,vor2(q).x); }
void main(){ if(vP.y<uClipY)discard; float u=vK.x,z=vK.y,H=vK.z; vec3 P=vP,V=normalize(uCam-P),N0=normalize(vN); float d=distance(P,uCam); float hy=clamp((P.y-uSea)/H,0.,1.);
 float up=smoothstep(.40,.95,u); // 1 внизу лица, 0 у козырька
 float s=u*H*2.6,t=uTime; float face=smoothstep(.40,.47,u); float flow=mix(-1.,1.,face); // по лицу вода идёт вверх, по спине назад
 vec2 q=vec2(z,s+flow*t*22.*.8+13.*uSide); float w1=fbm2(q*vec2(.030,.012),4); vec2 qw=q+vec2(w1-.5,fbm2(q*vec2(.03,.02)+9.,3)-.5)*vec2(26.,30.);
 float st=fbm2(qw*vec2(.16,.020),5),st2=fbm2(qw*vec2(.55,.055)+3.,4); float near=exp(-d*.004);
 // жилки и рябь в нормаль
 float e=.10+d*.0030; float h0=hgt(qw,near),hz=hgt(qw+vec2(e,0.),near),hs=hgt(qw+vec2(0.,e*2.),near); vec3 Tz=normalize(vec3(0,0,1)-N0*N0.z),Ts=cross(N0,Tz); vec3 N=normalize(N0-(Tz*(hz-h0)/e+Ts*(hs-h0)/(e*2.))*.95); if(dot(N,V)<0.)N=normalize(N-V*dot(N,V)*1.05);
 // цвет толщи: внизу бездна, у козырька вода тонкая и светится изумрудом
 float thin=smoothstep(.10,.98,hy)*mix(.45,1.,face); thin*=.75+.5*(st-.5)*2.; float sunk=pow(max(dot(-V,uSun),0.),2.)*.8+.35; float bz_=z-uBeastX; float back_=uBack*exp(-pow((bz_-34.)/78.,2.)-pow((hy-.50)/.36,2.))*face; thin=mix(thin,.80+.25*(st-.5),back_*.85); vec3 deep=vec3(.005,.042,.070),mid=vec3(.004,.105,.135),lite=vec3(.055,.62,.50); vec3 body=mix(deep,mid,smoothstep(.0,.55,thin)); body=mix(body,lite,smoothstep(.45,1.05,thin)); vec3 L=uKeyCol*.55+uAmbUp*4.+uFCol*.02+uBlCol*.10; vec3 c=body*L*(.35+1.5*thin*sunk)*uGlowW; c+=vec3(.9,.55,.16)*uKeyCol*pow(clamp(thin,0.,1.),6.)*sunk*.10*uGlowW;
 float inB=0.; // ЛЕВИАФАН: тень в толще воды, глаз открывается
 if(uEye>.001&&face>.5){ float zz=(z-uBeastX)*1.; float yy=hy+.012*(w1-.5)*6.; float L0=170.; float l=clamp(zz/L0,0.,1.); float cy=.44+.085*sin(zz*.042+uTime*1.1)*smoothstep(-10.,40.,zz)+.10*l; float th=(.135*pow(1.-l,.7)*smoothstep(-34.,4.,zz)+.050*exp(-pow((zz-0.)/13.,2.)))*step(-34.,zz); float jw=max(-zz-5.,0.)*.0030; float teeth=.012*abs(fract(zz*.22)-.5)*2.; float jaw=zz<-4.?smoothstep(-.004,.010,abs(yy-cy+.034)-jw+teeth*step(.004,jw)):1.; float sd=abs(yy-cy)-th; float fin=.10*exp(-pow((zz-34.)/9.,2.))*step(cy,yy)+.07*exp(-pow((zz-66.)/9.,2.))*step(cy,yy)+.10*exp(-pow((zz-22.)/8.,2.))*step(yy,cy); sd-=fin*(.6+.4*sin(zz*1.3)); float k=smoothstep(.022,-.022,sd+(st-.5)*.05)*mix(1.,jaw,.9)*step(zz,L0); k*=smoothstep(.0,.25,uEye); inB=k; c=mix(c,vec3(.001,.010,.018),k*.94); float rimk=exp(-abs(sd)*70.)*step(-34.,zz)*step(zz,L0); c+=vec3(.02,.42,.46)*rimk*.16*uGlowW*smoothstep(0.,.3,uEye);
  vec2 ep=vec2(zz+3.,(yy-cy-.060)*H); float open=smoothstep(.35,.75,uEye); float er=length(ep*vec2(1.,1./max(open,.05))); float eye=smoothstep(4.4,3.8,er); float slit=smoothstep(.45,.95,abs(ep.x)+.10*abs(ep.y)); c=mix(c,vec3(3.4,2.2,.40)*(1.25-.17*er)*mix(.02,1.,slit),eye*open); c+=vec3(1.1,.60,.10)*exp(-er*.22)*open*.38; for(int i=0;i<7;i++){ float zi=16.+float(i)*15.; vec2 g=vec2(zz-zi,(yy-(.44+.085*sin(zi*.042+uTime*1.1)*smoothstep(-10.,40.,zi)+.10*zi/L0))*H); c+=vec3(.05,.9,1.)*exp(-dot(g,g)*.22)*open*(.9-.1*float(i)); } }
 // отражение неба
 vec3 R=reflect(-V,N); R.y=abs(R.y); float fr=.02+.98*pow(1.-max(dot(N,V),0.),5.); c=mix(c,min(skyCol(normalize(R),false),vec3(4.)),fr*.75); vec3 Hh=normalize(uKeyDir+V); c+=uKeyCol*(1.-.85*max(inB,uBack*.5))*(pow(max(dot(N,Hh),0.),60.)*.75+.22*pow(max(dot(N,normalize(uSun+V)),0.),20.)); for(int i=0;i<3;i++){ vec3 lc=i==2?uBlCol*.6:uFCol*.05; vec3 Lp=normalize((i==0?uFL:i==1?uFR:uBl)-P); c+=lc*pow(max(dot(N,normalize(Lp+V)),0.),30.)*.5; }
 // ПЕНА: козырёк, паутина по лицу, кипение у подошвы
 float lipd=abs(u-.440); float n=fbm2(vec2(z*.22,s*.12-t*2.),5),nn=fbm2(vec2(z*.9,s*.5-t*3.),4); float lip=smoothstep(.095,.018,lipd+(n-.5)*.075+(nn-.5)*.035); float back=smoothstep(.20,.42,u)*step(u,.44)*smoothstep(.40,.72,n+.18*nn); float wb=web(qw*vec2(.060,.017),.10+.10*n)*.8+web(qw*vec2(.21,.050)+7.,.13)*.55*near; float drip=smoothstep(.46,.80,st)*smoothstep(.78,.46,u)*face; float wf=web(vec2(z*.10+(w1-.5)*3.,s*.035-t*.5),.20+.16*n); float foot=face*(smoothstep(.10,.02,hy+(n-.5)*.10)*(.25+.75*wf)*.85+smoothstep(.90,1.,u)*wf*.7); float f=max(max(lip,back),max(wb*(.30+.6*drip+.5*uWFoam)*face,drip*.72)); f=max(f,foot); f=max(f,uWFoam*(.45+.9*n)); f=clamp(f,0.,1.);
 float hard=smoothstep(.30,.58,f); RIM=.5; vec3 Nf=normalize(N0+(vec3(n,nn,st)-.5)*1.5); vec3 fc=lit(P,Nf,vec3(.66,.75,.80)*(.55+.75*nn),.9,0.,V); fc+=lite*L*.10*sunk*uGlowW; c=mix(c,fc,hard*(.55+.45*f)); 
 o=vec4(fog(c,P),1.); }`, { side: THREE.DoubleSide }, { uSide: u(side) });
		const q = new THREE.Mesh(g, m); q.frustumCulled = false; scene.add(q); waveObj.push(q);
	}
}

///////////////////////////////////////////////////////////////////////////////
// СТОЛБ ВОДЫ: несколько рваных оболочек, вода летит вверх
const tower = [];
{
	const NA = 120, NH = 90, pos = [], idx = []; for (let j = 0; j <= NH; j++) for (let i = 0; i <= NA; i++) pos.push(i / NA * 6.283185, j / NH, 0); for (let j = 0; j < NH; j++) for (let i = 0; i < NA; i++) { const a = j * (NA + 1) + i, b = a + 1, c = a + NA + 1, d = c + 1; idx.push(a, b, c, b, d, c); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx);
	for (let k = 0; k < 3; k++) {
		const m = mat(VS0 + `uniform vec3 uHit; uniform float uTop,uWide,uTime,uAge,uLay; out vec3 vP,vN; out vec2 vK; vec3 at(float a,float h){ float y=uTop*h; float n=n3(vec3(cos(a)*1.6,sin(a)*1.6,h*5.-uTime*1.4+uLay*7.))-.5,m=n3(vec3(cos(a)*4.5,sin(a)*4.5,h*14.-uTime*3.+uLay*3.))-.5; float r=uWide*(1.+uLay*.34)*(.66+.34*exp(-h*22.)+.80*pow(h,2.4))*(1.+.75*n+.40*m); return uHit+vec3(cos(a)*r,y,sin(a)*r*1.); }
void main(){ float a=position.x,h=position.y; vec3 p=at(a,h); vec3 e1=at(a+.04,h)-at(a-.04,h),e2=at(a,h+.01)-at(a,h-.01); vN=normalize(cross(e2,e1)); vP=p; vK=vec2(a,h); gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
			SOLID + `uniform float uTop,uTime,uAge,uLay,uFade; in vec2 vK; void main(){ if(vP.y<uClipY)discard; float a=vK.x,h=vK.y; vec2 q=vec2(cos(a),sin(a))*2.2; float s=vP.y*.045-uTime*5.2*exp(-uAge*.5)-uAge*.6; float n=fbm3(vec3(q*1.6,s*.45+uLay*4.),4),st=fbm3(vec3(q*6.,s*.55+uLay*9.),4); float cut=.20+.13*uLay+.42*smoothstep(.55,1.,h)+.22*smoothstep(.10,.0,h)+uFade; float m=n*.55+st*.6; if(m<cut)discard; vec3 V=normalize(uCam-vP),N=normalize(vN); if(dot(N,V)<0.)N=-N; N=normalize(N+(vec3(n,st,n3(vP*.2))-.5)*1.7); float edge=smoothstep(cut,cut+.16,m); vec3 alb=mix(vec3(.75,.84,.88),vec3(.05,.34,.38),smoothstep(.10,.34,m-cut)*(1.-uLay*.4)); RIM=.8; vec3 c=lit(vP,N,alb,.6,0.,V); c+=alb*uBlCol*.35*(1.-h*.5); c+=vec3(.10,.55,.55)*(uKeyCol*.12+uAmbUp)*pow(1.-edge,2.); o=vec4(fog(c,vP),1.); }`, { side: THREE.DoubleSide }, { uTop: u(1), uWide: u(20), uAge: u(0), uLay: u(k), uFade: u(0) });
		const q = new THREE.Mesh(g, m); q.frustumCulled = false; scene.add(q); tower.push(q);
	}
}
// КОРОНА: лист воды, выброшенный в стороны, с рваным краем
const crown = [];
{
	const NA = 240, NH = 30, pos = [], idx = []; for (let j = 0; j <= NH; j++) for (let i = 0; i <= NA; i++) pos.push(i / NA * 6.283185, j / NH, 0); for (let j = 0; j < NH; j++) for (let i = 0; i < NA; i++) { const a = j * (NA + 1) + i, b = a + 1, c = a + NA + 1, d = c + 1; idx.push(a, b, c, b, d, c); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx);
	for (let k = 0; k < 2; k++) {
		const m = mat(VS0 + `uniform vec3 uHit; uniform float uAge,uLay,uTime; out vec3 vP,vN; out vec2 vK; vec3 at(float a,float h){ float n=n1(a*4.77+uLay*5.)*.5+n1(a*12.4+uLay*3.)*.35+n1(a*31.)*.22; float tau=uAge*h; float v=(uLay<.5?150.:235.)*(1.+.30*n),el=(uLay<.5?1.12:.72)+.10*n; float r=26.+v*cos(el)*tau*1.0,y=v*sin(el)*tau-.5*92.*tau*tau; float fl=(n3(vec3(cos(a)*5.,sin(a)*5.,h*4.-uTime))-.5)*9.*h; return uHit+vec3(cos(a)*(r+fl),y+fl*.4,sin(a)*(r+fl)); }
void main(){ float a=position.x,h=position.y; vec3 p=at(a,h); vec3 e1=at(a+.02,h)-at(a-.02,h),e2=at(a,h+.02)-at(a,h-.02); vN=normalize(cross(e2,e1)+1e-5); vP=p; vK=vec2(a,h); gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
			SOLID + `uniform float uAge,uLay,uTime,uSea; in vec2 vK; void main(){ if(vP.y<max(uClipY,uSea-1.))discard; float a=vK.x,h=vK.y; vec2 q=vec2(cos(a),sin(a)); float n=fbm3(vec3(q*6.,h*2.-uAge*1.5+uLay*5.),4),st=fbm3(vec3(q*26.,h*3.-uAge*2.),4); float cut=.22+.38*smoothstep(.45,1.,h)+.22*smoothstep(.2,1.1,uAge); float m=.5*n+.6*st; if(m<cut)discard; vec3 V=normalize(uCam-vP),N=normalize(vN); if(dot(N,V)<0.)N=-N; N=normalize(N+(vec3(n,st,n)-.5)*1.4); vec3 alb=mix(vec3(.78,.87,.90),vec3(.05,.40,.42),smoothstep(.10,.32,m-cut)); RIM=1.; vec3 c=lit(vP,N,alb,.55,0.,V); c+=alb*uBlCol*.35; o=vec4(fog(c,vP),1.); }`, { side: THREE.DoubleSide }, { uAge: u(0), uLay: u(k) });
		const q = new THREE.Mesh(g, m); q.frustumCulled = false; scene.add(q); crown.push(q);
	}
}

///////////////////////////////////////////////////////////////////////////////
// СПРАЙТЫ. Всё в наборах прямоугольников, данные каждый кадр с нуля
const DEPTH = `uniform sampler2D tDepth; uniform vec2 uNF,uFxRes; uniform vec3 uFwd; float sceneZ(vec2 uv){ float d=texture(tDepth,uv).r; float z=d*2.-1.; return 2.*uNF.x*uNF.y/(uNF.y+uNF.x-z*(uNF.y-uNF.x)); }
`;
fx.userData.res = u(v2(fxT.width, fxT.height)); crisp.userData.res = u(v2(W, H));
function quads(max, fs, target = fx) {
	const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, -1, 0, 1, 1, 0, -1, 1, 0], 3));
	const A = [4, 4, 4, 3].map((n, i) => { const a = new THREE.InstancedBufferAttribute(new Float32Array(max * n), n); a.setUsage(THREE.DynamicDrawUsage); g.setAttribute('i' + i, a); return a; });
	// i0: место, размер. i1: цвет, непрозрачность. i2: зерно, жёсткость, возраст. i3: ось вытянутости
	const m = mat(VS0 + `in vec4 i0,i1,i2; in vec3 i3; uniform vec3 uRight,uUp,uFwd,uCam; out vec2 vQ; out vec4 vC,vK; out float vZ,vS; out vec3 vP; void main(){ vec3 p=i0.xyz,r=uRight,q=uUp; float s=i0.w,l=s; if(dot(i3,i3)>1e-6){ vec3 V=normalize(uCam-p); float L=length(i3); q=i3/L; r=normalize(cross(q,V)); l=s+L; } vec3 w=p+r*position.x*s+q*position.y*l; vQ=position.xy; vC=i1; vK=i2; vS=s; vP=w; vZ=dot(w-uCam,uFwd); gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
		`in vec2 vQ; in vec4 vC,vK; in float vZ,vS; in vec3 vP; out vec4 o; uniform vec3 uRight,uUp; uniform float uTime;` + DEPTH + fs, ADD, { uFxRes: target.userData.res });
	const q = new THREE.Mesh(g, m); q.frustumCulled = false; target.add(q); let n = 0;
	return { mesh: q, clear() { n = 0; }, add(p, s, r, gg, b, al = 1, seed = 0, k = 0, age = 0, ax) { if (n >= max || s <= 0) return; A[0].setXYZW(n, p.x, p.y, p.z, s); A[1].setXYZW(n, r, gg, b, al); A[2].setXYZW(n, seed, k, age, 0); if (ax) A[3].setXYZ(n, ax.x, ax.y, ax.z); else A[3].setXYZ(n, 0, 0, 0); n++; }, done() { g.instanceCount = n; q.visible = n > 0; for (const a of A) a.needsUpdate = true; } };
}
// ВОЗДУХ КАК СТЕКЛО: паутина осколков вокруг кулака, в каждом фон сдвинут по-своему
const glass = [];
{
	const rnd = rngOf(5); for (const side of [-1, 1]) {
		const NS = 26, R = [0.55, 1.15, 2.0, 3.2, 4.9, 7.2, 10.5, 15], ang = [], pos = [], cell = [], ed = [], idx = []; for (let i = 0; i < NS; i++) ang.push((i + (rnd() - 0.5) * 0.75) / NS * 6.28318);
		const jit = R.map((r) => ang.map(() => r * (1 + (rnd() - 0.5) * 0.45))), pt = (j, i) => { const k = (i + NS) % NS, a = ang[k] + (j % 2 ? 0.05 : -0.04); return [Math.cos(a) * jit[j][k], Math.sin(a) * jit[j][k]]; }; let n = 0;
		for (let j = 0; j < R.length - 1; j++) for (let i = 0; i < NS; i++) { const c = [rnd() - 0.5, rnd() - 0.5, rnd(), R[j] / 15], q = [pt(j, i), pt(j, i + 1), pt(j + 1, i + 1), pt(j + 1, i)], split = rnd() < 0.5; const T3 = split ? [[0, 1, 2], [0, 2, 3]] : [[0, 1, 3], [1, 2, 3]]; T3.forEach((tr, h) => { const cc = h ? [rnd() - 0.5, rnd() - 0.5, rnd(), c[3]] : c; tr.forEach((k, m) => { pos.push(q[k][0], q[k][1], 0); cell.push(...cc); ed.push(m === 0 ? 1 : 0, m === 1 ? 1 : 0, m === 2 ? 1 : 0); }); n += 3; }); }
		const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aC', new THREE.Float32BufferAttribute(cell, 4)); g.setAttribute('aE', new THREE.Float32BufferAttribute(ed, 3));
		const m = mat(VS0 + `in vec4 aC; in vec3 aE; uniform vec3 uAt,uCam,uFwd; uniform float uGrow,uFall; out vec3 vE; flat out vec4 vC; out float vR,vZ; void main(){ vec3 p=uAt+position; p.z+=.25+length(position.xy)*.04; p.y-=uFall*uFall*(6.+14.*aC.z); p.z+=uFall*abs(aC.x)*14.; p.x+=uFall*aC.y*5.; vE=aE; vC=aC; vR=length(position.xy); vZ=dot(p-uCam,uFwd); gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
			`in vec3 vE; flat in vec4 vC; in float vR,vZ; out vec4 o; uniform sampler2D tScene; uniform vec2 uRes; uniform float uGrow,uFall,uGl,uTime;` + DEPTH + `void main(){ if(vR>uGrow)discard; vec2 uv=gl_FragCoord.xy/uFxRes; if(sceneZ(uv)<vZ)discard; float k=smoothstep(uGrow,uGrow*.6,vR)*uGl*(1.-smoothstep(8.,14.5,vR)); vec2 q=uv+vC.xy*vec2(.034,.075)*k; vec3 c=min(texture(tScene,q).rgb,vec3(6.)); float e=min(vE.x,min(vE.y,vE.z)); float w=fwidth(e); float ln=smoothstep(w*1.5,0.,e)*step(.25,fract(vC.z*7.)+.25); c*=.86+.45*vC.z; c+=vec3(.26,.48,.74)*(pow(vC.z,6.)*.34+ln*.75*pow(vC.z,1.5))*k; o=vec4(c,1.)*clamp(k*1.6,0.,1.)*(1.-smoothstep(.5,1.3,uFall)); }`, ADD, { uFxRes: crisp.userData.res, uAt: u(V3()), uGrow: u(0), uFall: u(0), uGl: u(0) });
		const q = new THREE.Mesh(g, m); q.frustumCulled = false; crisp.add(q); glass.push(q);
	}
}
const puffs = quads(1200, `uniform float uStorm;` + LIGHT.replace('uniform vec3 uKeyDir', 'uniform vec3 uKeyDir') + `void main(){ float r=length(vQ); if(r>1.)discard; float z=sqrt(1.-r*r); vec3 N=uRight*vQ.x+uUp*vQ.y-uFwd*z; vec3 q=N*1.35+vK.x*17.+vec3(0,-vK.z*.55,0); float n=fbm3(q,4)+vK.y*.30*(n3(q*5.5+vec3(0,-vK.z*2.,0))-.5); vec3 L=normalize(vec3(-.25,.85,.3)); float n0=fbm3(q+L*.22,3); float e=r+(n-.5)*.95; float a=smoothstep(.98,mix(.40,.78,vK.y),e)*vC.a; if(a<.004)discard;
 float dz=sceneZ(gl_FragCoord.xy/uFxRes)-(vZ-z*vS*.6); a*=smoothstep(0.,vS*.35,dz); vec3 B=normalize(N+(n-n0)*L*4.); float up=clamp(B.y*.5+.5,0.,1.); vec3 c=vC.rgb*(uAmbUp*2.4*up+uAmbDn+uKeyCol*wrap(dot(B,uKeyDir),.45)*.75+uFillCol*wrap(dot(B,uFillDir),.4)+uBlCol*wrap(dot(B,normalize(uBl-vP)),.5)*.8); for(int i=0;i<2;i++){ vec3 l=(i==0?uFL:uFR)-vP; float d=length(l); c+=vC.rgb*uFCol*wrap(dot(B,l/d),.5)/(1.+d*d*.055); }
 float sh_=smoothstep(.95,.15,up+(n-n0)*1.2)*.8; c=mix(c,c*vec3(.38,.86,.95)+vec3(.0,.020,.026)*(uAmbUp.b*6.),sh_*vK.y); c=mix(uFogCol*1.2,c,exp(-vZ*uFogK*.6)); o=vec4(c*a,a); }`);
const dots = quads(9000, `void main(){ float r=dot(vQ,vQ); if(r>1.)discard; float kk=4.+vK.y; float a=(exp(-r*kk)-exp(-kk))*(1.-r); float z=sceneZ(gl_FragCoord.xy/uFxRes); a*=smoothstep(-.02,.05+vS*.3,z-vZ); o=vec4(vC.rgb*max(a,0.),0.); }`, crisp);
const drops = quads(24000, `uniform vec3 uAmbUp,uKeyCol; void main(){ float r=dot(vQ,vQ); float a=smoothstep(1.,.35,r)*vC.a; float z=sceneZ(gl_FragCoord.xy/uFxRes); a*=step(vZ,z); if(a<.01)discard; o=vec4(vC.rgb*a,a*vK.y); }`, crisp);
// звёздочка: блёстки вокруг трещин и вспышка в кулаке
const flares = quads(420, `void main(){ vec2 q=vQ; float r=length(q); float c=exp(-r*r*vK.x)*3.+exp(-r*9.)*.30; float st=exp(-abs(q.y)*120.)*exp(-abs(q.x)*3.6)+exp(-abs(q.x)*120.)*exp(-abs(q.y)*5.)*.8; float a=(c+st*vK.y)*smoothstep(1.,.6,r); float z=sceneZ(gl_FragCoord.xy/uFxRes); a*=smoothstep(-vK.z,.05,z-vZ+vK.z*.2); o=vec4(vC.rgb*a,0.); }`, crisp);
// ЛЕНТЫ: лучи, молнии, трещины. Точки ломаной, ширина и яркость в каждой
const rib = (() => {
	const MAX = 60000, g = new THREE.BufferGeometry(), A = { position: 3, aT: 3, aS: 2, aC: 4 }, buf = {}; for (const k in A) { buf[k] = new THREE.BufferAttribute(new Float32Array(MAX * A[k]), A[k]); buf[k].setUsage(THREE.DynamicDrawUsage); g.setAttribute(k, buf[k]); }
	const m = mat(VS0 + `in vec3 aT; in vec2 aS; in vec4 aC; uniform vec3 uCam,uFwd; uniform vec2 uRes,uTanH; out vec4 vC; out float vV,vZ; void main(){ vec3 V=normalize(uCam-position); vec3 s=normalize(cross(aT,V)+1e-6); float z=dot(position-uCam,uFwd); float px=z*uTanH.y*2./uRes.y; float w=max(aS.y,px*.9)*step(1e-5,aS.y); vC=aC; vC.rgb*=clamp(aS.y/(px*.9),0.,1.); vec3 p=position+s*aS.x*w*3.; vV=aS.x*3.; vZ=z; gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
		`in vec4 vC; in float vV,vZ; out vec4 o; ` + DEPTH + `void main(){ float v=abs(vV); float core=smoothstep(1.,.55,v),gl=exp(-v*v*.9)*(1.-v/3.); float z=sceneZ(gl_FragCoord.xy/uFxRes); float k=smoothstep(-.35,.05,z-vZ); vec3 c=mix(vC.rgb,vec3(max(vC.r,max(vC.g,vC.b))),.65)*core+vC.rgb*gl*vC.a; o=vec4(c*k,core*k*.6*clamp(max(vC.g,vC.b),0.,1.)); }`, ADD, { uFxRes: crisp.userData.res, uTanH: skyMesh.material.uniforms.uTanH });
	const q = new THREE.Mesh(g, m); q.frustumCulled = false; crisp.add(q); let n = 0; const tan = V3();
	const vert = (p, t, s, w, c, a) => { buf.position.setXYZ(n, p.x, p.y, p.z); buf.aT.setXYZ(n, t.x, t.y, t.z); buf.aS.setXY(n, s, w); buf.aC.setXYZW(n, c[0] * a, c[1] * a, c[2] * a, c[3]); n++; };
	return {
		clear() { n = 0; }, done() { g.setDrawRange(0, n); q.visible = n > 0; for (const k in buf) buf[k].needsUpdate = true; },
		line(P, wid, c, al) { // P: точки, wid(k), al(k): k вдоль линии
			if (n + P.length * 6 > MAX) return; const N = P.length, TT = P.map((p, i) => tan.subVectors(P[Math.min(N - 1, i + 1)], P[Math.max(0, i - 1)]).normalize().clone());
			for (let i = 0; i < N - 1; i++) { const k0 = i / (N - 1), k1 = (i + 1) / (N - 1), w0 = wid(k0), w1 = wid(k1), a0 = al(k0), a1 = al(k1); if (a0 + a1 < 1e-4) continue; vert(P[i], TT[i], -1, w0, c, a0); vert(P[i], TT[i], 1, w0, c, a0); vert(P[i + 1], TT[i + 1], 1, w1, c, a1); vert(P[i], TT[i], -1, w0, c, a0); vert(P[i + 1], TT[i + 1], 1, w1, c, a1); vert(P[i + 1], TT[i + 1], -1, w1, c, a1); }
		},
	};
})();

///////////////////////////////////////////////////////////////////////////////
// СИЛА ИЗ КУЛАКОВ: тонкие лучи веером, трещины-молнии, блёстки
const vv = V3(), vw = V3(), va = V3(), vb = V3();
const raySets = [0, 1, 2].map((s) => [-1, 1].map((side) => { const rnd = rngOf(100 + s * 7 + side), L = []; for (let i = 0; i < 96; i++) { const out = rnd() < 0.62, a = out ? (rnd() - 0.5) * 2.5 : rnd() * 6.283, z = (rnd() - 0.5) * 0.75; L.push({ d: V3(Math.cos(a) * side, Math.sin(a), z).normalize(), len: (out ? 5 : 3) + 30 * rnd() ** 2.6 * (out ? 1 : 0.55), w: 0.012 + 0.075 * rnd() ** 3, b: 0.35 + 0.65 * rnd(), dl: rnd() * 0.05, st: 0.72 + 0.9 * rnd() ** 2, f: rnd() * 9 }); } return L; }));
const boltSets = [0, 1, 2].map((s) => [-1, 1].map((side) => bolts(300 + s * 13 + side, s === 0 ? 15 : 9, s === 0 ? 17 : 12, 1)));
const glit = []; { const rnd = rngOf(77); for (let i = 0; i < 260; i++) glit.push({ side: i % 2 ? 1 : -1, a: rnd() < 0.7 ? (rnd() - 0.5) * 2.6 : rnd() * 6.283, d: 0.9 + 15 * rnd() ** 1.5, z: (rnd() - 0.5) * 3, s: rnd(), f: rnd() * 9, v: rnd() }); }
const PULSES = [T.strike, T.strike + 0.42, T.strike + 0.86];
function stepFists(t) {
	if (!hero) return; const F = [hero.fist(-1), hero.fist(1)];
	// сбор силы: искры стягиваются к скрещенным кулакам
	if (t > T.cut1 - 0.5 && t < T.strike) {
		const k = ss(T.cut1 - 0.3, T.strike - 0.1, t); vb.copy(F[0]).add(F[1]).multiplyScalar(0.5);
		for (let i = 0; i < 150; i++) { const o = glit[i], ph = (o.f + t * (1.1 + o.v)) % 1, r = (1 - ph) ** 1.6 * (3.2 + 2.5 * o.v) + 0.35; vv.set(Math.cos(o.f * 9) * Math.cos(o.a) * r, Math.sin(o.a) * r, Math.sin(o.f * 9) * r - 0.4).add(vb); vw.copy(vb).sub(vv).normalize().multiplyScalar(0.10 + 0.35 * (1 - ph)); const q = k * ph * (0.6 + 0.8 * o.s); dots.add(vv, 0.018 + 0.02 * o.v, 1.6 * q, 3.2 * q, 3.8 * q, 1, 0, 0, 0, vw); }
		if (t > T.cut1) for (let i = 0; i < 2; i++) { const fl = 0.75 + 0.25 * noise1(t * 40 + i * 9); flares.add(vv.copy(F[i]).setZ(F[i].z - 0.5), (0.35 + 0.75 * k) * fl, 0.22 * k, 0.42 * k, 0.52 * k, 1, 90, 0.8, 0.8); }
		for (let s = 0; s < 2; s++) { const n = Math.floor(t * 14) + s * 50; if (noise1(n * 3.7) > 0.4 - k) { const set = boltSets[1 + (n % 2)][s].filter((b) => b.at === 0), B = set[(n * 7) % set.length]; const P = B.pts.slice(0, 9).map((p) => V3(p[0] * 0.30, p[1] * 0.30, p[2] * 0.3 - 0.35).add(F[s])); rib.line(P, (q) => 0.013 * (1 - q), [1.2, 2.6, 3.2, 0.35], (q) => k * (1 - q) * 1.2); } }
	}
	// удар и два отголоска
	if (t >= T.strike && t < T.cut3) PULSES.forEach((p0, s) => {
		const a = t - p0; if (a < 0) return; const main_ = s === 0, amp = main_ ? 1 : 0.8 - 0.15 * s;
		for (let q = 0; q < 2; q++) {
			const C = F[q], side = q ? 1 : -1; const hold = Math.exp(-Math.max(0, a - (main_ ? 0.30 : 0.10)) * (main_ ? 3.2 : 5)) * amp, tick = Math.floor(t * 15);
			if (hold > 0.02) for (const o of raySets[s][q]) { const g = clamp((a - o.dl) / 0.055); if (g <= 0) continue; const fl = 0.55 + 0.45 * noise1(tick * 1.7 + o.f * 13), L = o.len * (1 - (1 - g) ** 2) * (1 + 0.10 * a), st = o.st + a * 2.2 * o.b; va.copy(C).addScaledVector(o.d, st); vb.copy(C).addScaledVector(o.d, st + L); const P = [0, 0.12, 0.3, 0.6, 1].map((k) => va.clone().lerp(vb, k)); rib.line(P, (k) => o.w * Math.min(1, k * 9 + 0.15) * (1 - k) * (0.6 + 0.4 * hold), [0.75, 1.25, 1.7, 0.16], (k) => o.b * fl * hold * 3.6 * (1 - k * 0.55)); }
			// трещины остаются в воздухе и дрожат светом
			const life = main_ ? 1 - ss(T.cut3 - 0.35, T.cut3 + 0.1, t) : Math.exp(-Math.max(0, a - 0.2) * 2.6); if (life > 0.02) for (const b of boltSets[s][q]) {
				const g = clamp((a / 0.16 - b.at) / (1 - b.at + 0.05)); if (g <= 0) continue; const n = Math.max(2, Math.ceil(b.pts.length * g)); const P = b.pts.slice(0, n).map((p) => V3(p[0] * side, p[1], p[2] - 0.12).add(C)); const fl = 0.6 + 0.4 * noise1(tick * 2.3 + b.seed * 50), hot = 0.38 + 1.9 * Math.exp(-a * 3.4);
				rib.line(P, (k) => 0.050 * b.w * (1 - k * 0.85 * (n === b.pts.length ? 1 : 0.4)), [0.62, 1.20, 1.65, 0.26], (k) => life * amp * hot * fl * (1 - 0.6 * k) * 1.9);
			}
		}
	});
	if (t >= T.strike && t < T.cut3) {
		const a = t - T.strike; for (const o of glit) { const C = F[o.side > 0 ? 1 : 0], g = out3(a * 3.2), r = o.d * g * (1 + 0.12 * a); vv.set(C.x + Math.cos(o.a) * r * o.side, C.y + Math.sin(o.a) * r - 0.35 * a * a * o.v, C.z + o.z * 0.4 * g); const tw = Math.max(0, Math.sin(t * (9 + 9 * o.v) + o.f * 7)) ** 3, k = tw * (0.5 + 0.9 * o.s) * (1 - ss(T.cut3 - 0.5, T.cut3, t)); if (k > 0.03) flares.add(vv, 0.10 + 0.30 * o.s ** 3, 1.2 * k, 1.6 * k, 1.9 * k, 1, 120, 1.0, 0.3); }
		PULSES.forEach((p0, s) => { const b = t - p0; if (b < 0) return; const k = Math.exp(-b * 6) * (s ? 0.6 : 1); for (const C of F) { flares.add(vv.copy(C), 4.2 * (0.7 + 0.5 * k), 1.7 * k, 2.2 * k, 2.7 * k, 1, 70, 1.6, 1.2); } });
		for (const C of F) { const fl = 0.8 + 0.2 * noise1(t * 33 + C.x); flares.add(vv.copy(C), 1.05 * fl, 0.42, 0.62, 0.78, 1, 60, 0.8, 0.9); }
	}
	// в остальное время кулаки просто светятся
	if (t >= T.cut3 && t < T.hit) for (const C of F) { const fl = 0.8 + 0.2 * noise1(t * 33 + C.x), k = t < T.cut4 ? 2.2 : 1; flares.add(vv.copy(C), 0.9 * fl * k, 0.7, 1.1, 1.35, 1, 60, 0.6, 0.9); }
	if (t >= T.cut5 && t < T.hit) for (let q = 0; q < 2; q++) { const n = Math.floor(t * 15) + q * 40, set = boltSets[1 + (n % 2)][q]; for (let i = 0; i < 4; i++) { const b = set[(n * 5 + i * 3) % set.length]; const P = b.pts.slice(0, 12).map((p) => V3(p[0] * (q ? 1 : -1) * 0.34, p[1] * 0.34, p[2] * 0.4).add(F[q])); rib.line(P, (k) => 0.022 * (1 - k), [0.7, 1.5, 2.0, 0.25], (k) => (1 - k) * 1.5); } }
	const gr = t < T.strike || t >= T.cut3 ? 0 : 15 * out3((t - T.strike) / 0.22); glass.forEach((m, i) => { m.visible = gr > 0; const U = m.material.uniforms; U.uAt.value.copy(F[i]); U.uGrow.value = gr; U.uFall.value = Math.max(0, t - (T.cut3 - 0.42)) * 1.6; U.uGl.value = 0.55 + 0.6 * Math.exp(-(t - T.strike) * 2.2) + 0.25 * Math.exp(-Math.max(0, t - PULSES[1]) * 6) * (t > PULSES[1] ? 1 : 0); });
}

// ВОДЯНАЯ ПЫЛЬ И БРЫЗГИ
const spray = []; { const rnd = rngOf(3); for (let i = 0; i < 700; i++) spray.push({ a: rnd(), b: rnd(), c: rnd(), d: rnd(), e: rnd(), f: rnd() }); }
const jets = []; { const rnd = rngOf(17); for (let i = 0; i < 5200; i++) { const a = rnd() * 6.283, el = Math.asin(0.15 + 0.85 * rnd() ** 0.7); jets.push({ d: V3(Math.cos(a) * Math.cos(el), Math.sin(el), Math.sin(a) * Math.cos(el)), v: 60 + 250 * rnd() ** 1.4, s: 0.12 + 0.55 * rnd() ** 3, r: rnd(), q: rnd() }); } }
const blast = []; { const rnd = rngOf(9); for (let i = 0; i < 330; i++) { const kind = i < 26 ? 0 : i < 60 ? 1 : 2, a = rnd() * 6.283; let d, v, s; if (kind === 0) { const k = rnd() * 0.42; d = V3(Math.cos(a) * k, 1, Math.sin(a) * k).normalize(); v = 90 + 230 * rnd(); s = 9 + 15 * rnd(); } else if (kind === 1) { const el = 0.2 + 0.75 * rnd(); d = V3(Math.cos(a) * Math.cos(el), Math.sin(el), Math.sin(a) * Math.cos(el)); v = 30 + 70 * rnd(); s = 8 + 9 * rnd(); } else { d = V3(Math.cos(a), 0.06 + 0.12 * rnd(), Math.sin(a)); v = 25 + 190 * rnd(); s = 4.5 + 7 * rnd() ** 2; } blast.push({ d, v, s, kind, seed: rnd(), life: 1.1 + 1.7 * rnd() }); } }
// струи: пальцы воды из места удара
const arms = []; { const rnd = rngOf(29); for (let i = 0; i < 44; i++) { const a = (i + rnd() * 0.8) / 44 * 6.283, el = 0.42 + 0.85 * rnd(); arms.push({ d: V3(Math.cos(a) * Math.cos(el), Math.sin(el), Math.sin(a) * Math.cos(el)), v: 95 + 150 * rnd(), s: 0.7 + 0.8 * rnd(), f: rnd() }); } }
const beams = []; { const rnd = rngOf(53); for (let i = 0; i < 120; i++) { const a = rnd() * 6.283; beams.push({ x: Math.cos(a), y: Math.sin(a), r: 26 + 40 * rnd(), l: 60 + 330 * rnd() ** 1.6, w: 0.25 + 1.5 * rnd() ** 3, b: 0.4 + 0.6 * rnd(), z: (rnd() - 0.5) * 60 }); } }
const slam = [bolts(911, 16, 230, 0), bolts(912, 14, 200, 0)];
const waveTop = (side, z, t, to) => { const gap = G.uGap.value * (1 - G.uShut.value * (1 - ss(-620, -90, z))) + G.uOpenV.value * Math.max(z + 50, 0) * 0.55, Hh = G.uH.value * ss(G.uNear.value, G.uNear.value - 70, z) * mix(0.55, 1, ss(G.uFar.value, G.uFar.value + 260, z)); return to.set(side * (gap - 0.32 * Hh), G.uSea.value + 0.93 * Hh, z); };
function stepSpray(t, cam) {
	const a = t - T.hit;
	// тихий вечер: золотые точки в воздухе
	if (t < T.cut1) for (let i = 0; i < 120; i++) { const o = spray[i]; vv.set((o.a - 0.5) * 40, 0.2 + 9 * o.b + 0.25 * Math.sin(t + o.c * 9), (o.d - 0.5) * 60 + 6); const k = 0.35 + 0.65 * Math.sin(t * 2 + o.e * 30) ** 2; dots.add(vv, 0.02 + 0.03 * o.f, 2.4 * k, 1.1 * k, 0.4 * k); }
	// удар: воздух бьёт по воде вокруг скалы
	if (t >= T.strike && t < T.cut3) { const b = t - T.strike; for (let i = 0; i < 110; i++) { const o = spray[i], sd = i % 2 ? 1 : -1, r = 9 + 34 * out3(b * 1.1) * (0.3 + o.a); vv.set(sd * r, SEA + 0.4 + 5.5 * o.b * out3(b * 2) - 1.4 * b * b, -9 + 26 * o.c); puffs.add(vv, 1.4 + 2.6 * o.d + 2.4 * b, 0.62, 0.72, 0.80, 0.55 * ss(0, 0.08, b) * (1 - ss(0.7, 1.7, b + 0.4 * o.e)), o.f, 0, b); } for (let i = 0; i < 520; i++) { const o = spray[i % 700], sd = i % 2 ? 1 : -1, v = 8 + 26 * o.a; vv.set(sd * (6.5 + v * b), SEA + (6 + 13 * o.b) * b - 11 * b * b, -8 + 20 * o.c - 3 * b); if (vv.y < SEA) continue; vw.set(sd * v, 6 + 13 * o.b - 22 * b, 0).multiplyScalar(0.018); const k = 0.8 + 0.8 * o.d; drops.add(vv, 0.03 + 0.05 * o.e, 0.5 * k, 0.75 * k, 0.95 * k, 0.8, 0, 0.6, 0, vw); } }
	// фронты уходят к горизонтам
	if (t >= T.cut3 && t < T.cut4) for (const P of [G.uPulse.value, G.uPulse2.value]) { if (P.z < 0.01) continue; for (let i = 0; i < 200; i++) { const o = spray[i], sd = i % 2 ? 1 : -1, z = 90 - 460 * o.a; vv.set(sd * (P.x + 6 * noise1(z * 0.021 + 3) + 5 * (o.b - 0.5)), SEA + P.z * (0.7 + 0.7 * o.c), z); puffs.add(vv, 3.5 + 7 * o.d, 0.72, 0.80, 0.86, 0.60, o.e, 0, t * 2 + o.f); } }
	// гребни: ветер срывает пену, у подошвы кипит
	if (t >= T.cut4 && t < T.hit) {
		const E = t < T.cut5, zc = E ? -20 : -120, zr = E ? 260 : 460; for (let i = 0; i < 330; i++) { const o = spray[i], sd = E ? 1 : i % 2 ? 1 : -1, ph = (o.b + t * (0.5 + 0.5 * o.c)) % 1, z = zc + zr * (o.a - 0.5) * (o.a < 0.5 ? 1.3 : 0.7); waveTop(sd, z, t, vv); const Hh = vv.y - G.uSea.value; if (Hh < 5) continue; vv.x += sd * (ph * 0.35 - 0.10) * Hh * 0.6 - sd * 0.12 * Hh; vv.y += Hh * (0.02 + 0.20 * ph * o.d * o.d - 0.02 * o.e); const sz = Hh * (0.014 + 0.10 * ph * o.e * o.e + 0.02 * o.f); puffs.add(vv, sz, 0.66, 0.76, 0.82, 0.30 * (1 - ph) * ss(0, 0.12, ph), o.f, 0, t + o.a * 9, vw.set(-sd * -0.2, 0.05, 0.9).multiplyScalar(sz * (0.6 + 1.6 * o.c))); }
		for (let i = 0; i < 150; i++) { const o = spray[i + 330], sd = E ? 1 : i % 2 ? 1 : -1, z = zc + zr * (o.a - 0.5) * (o.a < 0.5 ? 1.3 : 0.7); waveTop(sd, z, t, vv); const Hh = (vv.y - G.uSea.value) / 0.93; if (Hh < 5) continue; vv.x = sd * (Math.abs(vv.x) - 0.42 * Hh + 0.32 * Hh * 0 - 6 * o.b); vv.x = sd * Math.abs(vv.x); vv.y = G.uSea.value + 2 + 9 * o.c * Math.abs(Math.sin(t * 2 + o.d * 9)); if (vv.distanceTo(cam) < (E ? 40 : 90)) continue; puffs.add(vv, 3 + 6 * o.e, 0.66, 0.76, 0.82, 0.42, o.f, 0.7, t * 1.5); }
		for (let i = 0; i < 1500; i++) { const o = spray[i % 700], q = spray[(i * 7 + 3) % 700], sd = E ? 1 : i % 2 ? 1 : -1, z = zc + zr * (q.a - 0.5), ph = (o.b + q.c + t * (0.4 + 0.5 * o.c)) % 1; waveTop(sd, z, t, vv); const Hh = vv.y - G.uSea.value; if (Hh < 5) continue; vv.x += -sd * Hh * (0.02 + 0.16 * ph * q.d); vv.y -= Hh * (ph * ph * 0.85) - Hh * 0.08 * Math.sin(ph * 3); const k = 0.55 + 0.7 * o.e; drops.add(vv, 0.05 + 0.28 * q.f ** 3 + Hh * 0.0008, 0.42 * k, 0.60 * k, 0.70 * k, 0.8 * (1 - ph), 0, 0.7, 0, vw.set(-sd * 0.10, -0.25 - 1.3 * ph, 0).multiplyScalar(0.4 + Hh * 0.006)); }
	}
	if (a >= 0 && a < 0.75) { // вспышка столкновения: лучи и молнии от места удара
		const ink = INK(t) > 0, k = ink ? 1 : Math.exp(-a * 7), k2 = ink ? 1 : Math.exp(-a * 3.2), cy = ink ? 14 : 46; if (ink) dots.add(vv.set(0, 7.4, -14), 19, 9, 9, 9, 1, 0, 6); else dots.add(vv.copy(HIT).setY(cy), 120 + 260 * a, 2.6 * k, 3.4 * k, 3.8 * k, 1, 0, -2);
		if (k > 0.02) for (const o of beams) { const r0 = o.r * (1 + 5 * a), L = o.l * (1 + 1.2 * a); rib.line([0, 0.15, 0.4, 0.7, 1].map((q) => V3(HIT.x + o.x * (r0 + L * q), cy + o.y * (r0 + L * q), HIT.z + o.z)), (q) => o.w * Math.min(1, q * 7 + 0.1) * (1 - q), [0.8, 1.3, 1.6, 0.2], (q) => o.b * k * 4 * (1 - 0.6 * q)); }
		if (k2 > 0.03) for (const b of slam[Math.floor(t * 15) % 2]) { const g = clamp((a / 0.07 - b.at) / (1.05 - b.at)); if (g <= 0 && !ink) continue; const n = ink ? b.pts.length : Math.max(2, Math.ceil(b.pts.length * g)); rib.line(b.pts.slice(0, n).map((p) => V3(HIT.x + p[0] * 1.25, cy + p[1], HIT.z + 20 + p[2])), (q) => 0.85 * b.w * (1 - q * 0.9), [0.7, 1.3, 1.7, 0.25], (q) => k2 * 2.6 * (1 - 0.6 * q)); }
	}
	if (a >= 0) {
		if (t < T.cut6 || t >= T.cut7 && t < T.cut8) arms.forEach((o, i) => { // струя: пучок длинных капель, к хвосту шире и темнее
			for (let j = 0; j < 210; j++) { const q = spray[(i * 37 + j * 11) % 700], q2 = spray[(i * 53 + j * 29 + 7) % 700], f = a - j * 0.0037 * (0.6 + 0.8 * o.f); if (f <= 0) break; const at = (f, to) => { const d = o.v * (1 - Math.exp(-f * 0.5)) / 0.5; to.copy(HIT).addScaledVector(o.d, 22 + d); const w = (1.6 + 10 * f + j * 0.045) * o.s; to.x += (q.a + q2.a - 1) * w; to.y += (q.b + q2.b - 1) * w - 34 * f * f; to.z += (q.c + q2.c - 1) * w; return to; }; at(f, vv); if (vv.y < SEA) continue; const dc = vv.distanceTo(cam); if (dc < (t < T.cut6 ? 14 : 55)) continue; const ax = at(f + 0.05, vb).sub(vv).multiplyScalar((0.55 + 0.5 * q2.d) * (1 - 0.35 * ss(0.8, 2, a))), far = Math.min(1.3, (dc / 150) ** 0.7), k = mix(1.15, 0.55, j / 210) * (0.75 + 0.5 * q.e), W = t >= T.cut7, tl = (q.f < 0.4 ? 1 : 0) * (W ? 0.45 : 0.8); if (W) ax.multiplyScalar(2.1); drops.add(vv, (0.20 + 0.75 * q2.f ** 3) * far * (1 + 0.005 * j) * (W ? 0.42 : 0.85), mix(0.74, 0.16, tl) * k, mix(0.86, 0.56, tl) * k, mix(0.93, 0.64, tl) * k, (W ? 0.62 : 0.92) * (1 - ss(1.5, 2.6, a)), 0, 0.85, 0, ax); }
		});
		const k0 = G.uBlCol.value.z * 0.05;
		if (t < T.cut6 || t >= T.cut7 && t < T.cut8) for (const o of blast) { const near = t < T.cut6; if (near && o.kind !== 2) continue; const sl = 1.7, dd = o.v * (1 - Math.exp(-a * sl)) / sl * 1.3, k = a / o.life; if (k > 1.6) continue; vv.copy(HIT).addScaledVector(o.d, 18 + dd); vv.y += o.kind === 2 ? 4 : 12 * a - (o.kind === 1 ? 20 * a * a : 6 * a * a); const gr = o.s * (0.6 + 1.1 * out3(a * 1.2) + 0.35 * a); if (vv.y < gr * 0.35) vv.y = gr * 0.35; if (vv.z > cam.z - gr * 0.9 && Math.abs(vv.x - cam.x) < gr) continue; puffs.add(vv, gr, 0.74, 0.83, 0.88, (near ? 0.6 : 0.5) * ss(0, 0.05, a + 0.02) * (1 - ss(0.55, 1.6, k)), o.seed, near ? 0.12 : 0.40, a * 1.3); }
		if (t < T.cut6 || t >= T.cut7 && t < T.cut8) for (const o of jets) { const g = 70, f = a; const pos = (f, to) => { const d = o.v * (1 - Math.exp(-f * 0.6)) / 0.6; return to.copy(HIT).addScaledVector(o.d, 20 + d).add(vw.set(0, -0.5 * g * f * f, 0)); }; pos(f, vv); if (vv.y < SEA || t >= T.cut7 && vv.distanceTo(cam) < 45) continue; const q = pos(f + 0.02, vb).sub(vv); const far = Math.max(1, vv.distanceTo(cam) / 90); const k = 0.7 + 0.9 * o.r + k0; const W = t >= T.cut7; drops.add(vv, o.s * far ** 0.55 * (W ? 0.38 : 1), 0.62 * k, 0.80 * k, 0.92 * k, W ? 0.65 : 0.9, 0, 0.7, 0, q.multiplyScalar(W ? 2.6 : 0.8)); }
	}
	// лицо против взрыва: вода и ветер летят мимо него
	if (t >= T.cut6 && t < T.cut7) { for (let i = 0; i < 900; i++) { const o = spray[i % 700], q = spray[(i * 11 + 5) % 700], z = ((o.b * 97 + q.d * 41 + t * (44 + 50 * o.c)) % 52) - 24, x = (o.a - 0.5) * 30, y = 0.1 + 12 * q.a; if (Math.hypot(x, z) < 2.4 || Math.hypot(x - cam.x, y - cam.y, z - cam.z) < 2.2 || z < 0.5 && z > cam.z && Math.hypot(x - cam.x * (-z / 7), y - 3) < 2.6) continue; vv.set(x + 0.5 * Math.sin(t * 7 + i), y, z); const k = 0.6 + 0.9 * q.c; drops.add(vv, 0.018 + 0.040 * q.e ** 2, 0.75 * k, 1.0 * k, 1.15 * k, 0.75, 0, 0.5, 0, vw.set(0.02, 0.04, 0.45 + 0.5 * o.c)); } for (let i = 0; i < 0; i++) { const o = spray[i], z = ((o.b * 60 + t * (30 + 20 * o.c)) % 50) - 14; vv.set((o.a < 0.5 ? -1 : 1) * (5 + 14 * o.d), 0.5 + 9 * o.e, z); if (z < 5) continue; puffs.add(vv, 2 + 3 * o.f, 0.6, 0.7, 0.78, 0.22 * ss(5, 11, z), o.a, 0.6, t); } }
	// дождь из морской воды: сначала тяжёлый, потом редкий и золотой
	if (t >= T.cut8) { const f = t - T.cut8, k = 1 - ss(0.4, 1.9, f); for (let i = 0; i < 1500; i++) { const o = spray[i % 700], q = spray[(i * 13 + 7) % 700]; if (o.f > k + 0.10) continue; const y = 26 - ((q.b * 26 + t * (24 + 8 * o.c)) % 26); vv.set((o.a - 0.5) * 60 + cam.x * 0.5, y + SEA, (q.a - 0.5) * 70 - 14); if (vv.distanceTo(cam) < 3) continue; dots.add(vv, 0.016 + 0.018 * o.e, 2.3, 1.55, 1.0, 1, 0, 0, 0, vw.set(0.02, 0.42, 0)); } for (let i = 0; i < 40; i++) { const o = spray[i]; vv.set((o.a - 0.5) * 420, 2 + 12 * o.b, -90 - 220 * o.c); puffs.add(vv, 22 + 26 * o.d, 0.62, 0.62, 0.66, 0.20 * (1 - ss(0.2, 2, f)), o.e, 0, t * 0.5); } }
}

///////////////////////////////////////////////////////////////////////////////
// СВЕТ И СОСТОЯНИЕ МИРА в момент t
const col = (v, r, g, b, k = 1) => v.value.set(r * k, g * k, b * k);
function world(t) {
	const a = t - T.hit, s = t - T.strike; G.uTime.value = t; if (hero) hero.at(t);
	const F0 = hero ? hero.fist(-1) : V3(), F1 = hero ? hero.fist(1) : V3(); G.uFL.value.copy(F0); G.uFR.value.copy(F1); if (t < T.strike) { G.uFL.value.z -= 0.9; G.uFR.value.z -= 0.9; } else { G.uFL.value.z -= 0.5; G.uFR.value.z -= 0.5; }
	// сила: светят кулаки
	let p = 0; if (t < T.strike) p = 0.17 * ss(T.cut1 - 0.3, T.strike, t) * (0.85 + 0.15 * noise1(t * 40)); else if (t < T.cut3) { for (const q of PULSES) if (t >= q) p += 5.5 * Math.exp(-(t - q) * 5) * (q === T.strike ? 1 : 0.55); p += 0.75 * (0.9 + 0.1 * noise1(t * 30)); } else if (t < T.hit) p = 1.0; else p = 0.9 * Math.exp(-a * 1.2);
	col(G.uFCol, 0.62, 1.05, 1.4, p * 1.45); G.uHeat.value = hero ? hero.heat : 0; G.uRockK.value = t < T.strike ? 0 : 0.35 + 0.65 * out3(s / 0.5);
	// закат, потом тучи и темнота, потом чистый вечер
	const storm = t < T.strike ? 0 : t < T.cut8 ? 0.35 + 0.65 * ss(T.strike, T.cut4, t) : 0.25; G.uStorm.value = storm;
	let sun = t < T.strike ? mix(1, 0.62, ss(T.cut1, T.strike, t)) : t < T.cut3 ? 0.10 : t < T.cut4 ? 0.42 : t < T.cut5 ? 0.62 : 0.85; if (a >= 0) sun = t < T.cut6 ? 0.55 : t < T.cut8 ? 0.6 : 1;
	const dark = t < T.hit ? ss(T.dark - 0.22, T.dark, t) : 0; G.uSunK.value = sun * (1 - 0.6 * dark); G.uDark.value = (t >= T.strike && t < T.cut3 ? mix(0.35, 0.8, ss(0, 0.9, s)) : 1) * (1 - 0.86 * dark);
	const D = 1 - 0.88 * dark; G.uFlash.value = t >= T.strike && t < T.cut3 ? PULSES.reduce((q, x) => q + (t >= x ? Math.exp(-(t - x) * 5) : 0), 0) * 0.9 : a >= 0 ? 1.6 * Math.exp(-a * 2.2) : 0;
	// дыра в облаках: первая от удара кулаками, вторая от столба воды
	if (t < T.hit) { G.uHoleC.value.set(0, 1.75); G.uHoleR.value = t < T.strike || t >= T.cut3 ? 0 : 1.15 * (1 - Math.exp(-s * 2.4)); G.uDawn.value = 0.10; } else { G.uHoleR.value = t < T.cut6 ? 0.10 + 0.55 * out3(a / 1.2) : t < T.cut7 ? 0 : t < T.cut8 ? 0.42 + 0.22 * ss(T.cut7, T.cut8, t) : 1.5; if (t >= T.cut8) G.uHoleC.value.set(0.3, -2.0); G.uDawn.value = t < T.cut7 ? 0.35 : t < T.cut8 ? 1 : 0.28; }
	// ключ: низкое солнце спереди от героя. Заполнение: холодное небо сзади
	const kc = t < T.cut1 ? 1.5 : t < T.strike ? 0.95 : t < T.cut3 ? 0.28 : t < T.cut5 ? 1.0 : t < T.hit ? 1.25 : t < T.cut7 ? 0.5 : t < T.cut8 ? 1.2 : 1.5; G.uKeyDir.value.set(t < T.cut2 && t >= T.cut1 ? -0.62 : -0.30, 0.26, -0.92).normalize(); col(G.uKeyCol, 1.55, 0.66, 0.26, kc * (t >= T.strike && t < T.cut3 ? 1 : 1) * D);
	G.uFillDir.value.set(0.5, 0.45, 0.75).normalize(); col(G.uFillCol, 0.16, 0.24, 0.46, (t < T.cut1 ? 0.22 : t < T.strike ? 0.55 : t < T.cut3 ? 0.35 : t >= T.cut8 ? 0.35 : 0.6) * D); const am = (t < T.cut1 ? 0.42 : t < T.strike ? 0.7 : t < T.cut3 ? 0.45 : t >= T.cut8 ? 0.55 : 1) * D; col(G.uAmbUp, 0.075, 0.085, 0.165, am); col(G.uAmbDn, 0.045, 0.030, 0.045, am);
	// взрыв светит бело-голубым изнутри воды
	G.uBl.value.copy(HIT).setY(70); const bk = a >= 0 ? 9 * Math.exp(-a * 5) + 1.6 * Math.exp(-a * 1.1) : 0; col(G.uBlCol, 0.75, 1.0, 1.15, t >= T.cut6 && t < T.cut7 ? 1.0 * (0.9 + 0.1 * noise1(t * 21)) * (1 - 0.4 * lin(T.cut6, T.cut7, t)) : t >= T.cut7 && t < T.cut8 ? 0.95 * (1 - ss(T.cut7 + 0.4, T.cut8, t)) + 0.35 : bk);
	col(G.uFogCol, 0.055 + 0.10 * G.uSunK.value, 0.055 + 0.022 * G.uSunK.value, 0.095, D * (t >= T.strike && t < T.cut3 ? 0.35 : 1)); G.uFogK.value = t < T.cut3 ? 0.0010 : t < T.cut5 ? 0.0011 : t < T.cut7 ? 0.0013 : 0.0009;
	// море
	const drain = t < T.cut3 ? 0 : t < T.hit ? 4.6 * ss(T.cut3 + 0.25, T.cut4, t) : 4.6 * (1 - out3(a / 0.7)); G.uSea.value = SEA - drain; G.uBuzz.value = t < T.strike ? ss(T.cut1 - 0.5, T.strike, t) : t < T.cut3 ? 0.7 : 0; G.uChop.value = t < T.strike ? 0.10 : t < T.cut3 ? 0.55 : t < T.hit ? 0.62 : t < T.cut8 ? 1.0 : mix(0.75, 0.24, ss(T.cut8, T.end, t)); G.uSwell.value = t < T.strike ? 0.02 : t < T.cut5 ? 0.5 : t < T.hit ? 0.9 : t < T.cut8 ? 1.6 : mix(0.9, 0.25, ss(T.cut8, T.end, t));
	const b = t - T.cut3; if (t >= T.strike && t < T.cut3) { G.uPulse.value.set(9 + 60 * s, 2.4, 1.3 * Math.exp(-s * 0.9)); G.uPulse2.value.set(9 + 60 * Math.max(0, s - 0.86), 2.2, s > 0.86 ? 0.9 : 0); } else if (t >= T.cut3 && t < T.cut4) { G.uPulse.value.set(34 + 330 * b, 9 + 5 * b, 9 + 7 * b); G.uPulse2.value.set(8 + 250 * b, 6, 5); } else { G.uPulse.value.z = 0; G.uPulse2.value.z = 0; }
	G.uSeaFoam.value = t < T.strike ? 0 : t < T.cut3 ? 0.15 : t < T.cut5 ? 0.35 : t < T.hit ? 0.5 : t < T.cut8 ? 1.0 : mix(0.85, 0.22, ss(T.cut8, T.end - 0.4, t)); if (a >= 0 && t < T.cut8) G.uRing.value.set(30 + 250 * a, 16 + 18 * a, 26 * Math.exp(-a * 0.75), 0); else G.uRing.value.set(0, 1, 0, 0);
	const bz = t - T.cut8; G.uBeast.value.set(26 - 62 * bz ** 1.15, 21, t < T.cut8 ? 0 : ss(0.15, 0.7, bz));
	// волны
	const k = lin(T.cut5, T.hit, t), q = lin(T.cut4, T.cut5, t); G.uWob.value = 1; G.uBack.value = 0; waveObj.forEach((m) => { m.visible = t >= T.cut4 && t < T.hit; }); G.uEye.value = 0; G.uWFoam.value = 0.12; G.uRag.value = 1; G.uGlowW.value = 1;
	if (t < T.cut5) { G.uH.value = mix(52, 128, q ** 0.85); G.uGap.value = mix(128, 112, q); G.uCurl.value = mix(0.15, 0.95, ss(0.1, 1, q)); G.uNear.value = 260; G.uFar.value = -900; G.uOpenV.value = 0; G.uShut.value = 0; G.uWob.value = 0.4; G.uBack.value = 1; G.uEye.value = q; G.uBeastX.value = -34 - 42 * q; }
	else if (t < T.hit) { G.uH.value = mix(92, 176, k ** 0.8); G.uGap.value = mix(178, 0.30 * 176, k ** 1.9); G.uCurl.value = mix(0.35, 1.0, k); G.uNear.value = 70; G.uFar.value = -1100; G.uOpenV.value = 1.0; G.uShut.value = k ** 1.5; G.uEye.value = 0.0; G.uWFoam.value = 0.10 + 0.15 * k; G.uGlowW.value = 1 + 0.5 * k; }
	else { G.uH.value = 62 * Math.exp(-a * 2.4); G.uGap.value = 20; G.uCurl.value = 0.2; G.uShut.value = 0; G.uNear.value = -20; G.uFar.value = -1100; G.uWFoam.value = 1; G.uOpenV.value = 0.5; G.uGlowW.value = 1; }
	const up = a >= 0 && !INK(t) && (t < T.cut6 || t >= T.cut7) && t < T.cut8 + 0; tower.forEach((m, i) => { m.visible = up; const U = m.material.uniforms; U.uAge.value = Math.max(0, a); U.uTop.value = 40 + 270 * out3(a / 0.95) + 24 * a; U.uWide.value = (30 + 16 * out3(a / 0.6)) * (1 - 0.15 * ss(1, 2.4, a)); U.uFade.value = 0.30 * ss(1.4, 2.6, a); }); crown.forEach((m) => { m.visible = false; m.material.uniforms.uAge.value = Math.max(0.01, a * 0.95); });
	if (hero) { hero.uni.uRim.value = t >= T.strike && t < T.cut3 ? 1.6 : t >= T.cut5 && t < T.hit ? 2.4 : 1.5; const w = t < T.cut1 ? 0.10 : t < T.strike ? 0.16 : t < T.cut3 ? 0.24 + 0.25 * Math.exp(-s * 2) : t < T.hit ? 0.26 : t < T.cut8 ? 0.42 : mix(0.30, 0.10, ss(T.cut8, T.end, t)); hero.uni.uCloth.value = w; }
	stepLift(t); const ink = INK(t); if (ink) { G.uDark.value = 0; col(G.uKeyCol, 0, 0, 0); col(G.uFillCol, 0, 0, 0); col(G.uAmbUp, 0, 0, 0); col(G.uAmbDn, 0, 0, 0); col(G.uFogCol, 0, 0, 0); G.uFogK.value = 0; if (a >= 0) { col(G.uBlCol, 0, 0, 0); waveObj.forEach((m) => { m.visible = false; }); } }
}
// ЧЕРНИЛЬНЫЕ КАДРЫ: два кадра в двух цветах в миг удара. 1: белые линии на чёрном, 2: наоборот
const INK = (t) => { const s = t - T.strike, a = t - T.hit; if (s >= 0.032 && s < 0.066) return 1; if (s >= 0.066 && s < 0.099) return 2; if (a >= 0.032 && a < 0.066) return 3; if (a >= 0.066 && a < 0.099) return 4; return 0; };

const cam = new THREE.PerspectiveCamera(50, W / H, 0.1, 9000), mirror = new THREE.PerspectiveCamera(), sunCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 200); mirror.matrixWorldAutoUpdate = false;
function shadowPass(center, size) {
	sunCam.left = sunCam.bottom = -size; sunCam.right = sunCam.top = size; sunCam.near = 1; sunCam.far = 160; sunCam.position.copy(center).addScaledVector(G.uKeyDir.value, 70); sunCam.up.set(0, 1, 0); sunCam.lookAt(center); sunCam.updateMatrixWorld(); sunCam.updateProjectionMatrix(); G.uShA.value.multiplyMatrices(sunCam.projectionMatrix, sunCam.matrixWorldInverse);
	const vis = scene.children.map((o) => o.visible), old = casters.map((m) => m.material); scene.children.forEach((o) => { if (!casters.includes(o)) o.visible = false; }); casters.forEach((m) => { m.material = m.userData.depth; }); gl.setRenderTarget(shT); gl.clear(); gl.render(scene, sunCam); casters.forEach((m, k) => { m.material = old[k]; }); scene.children.forEach((o, k) => { o.visible = vis[k]; });
}
function reflectPass() { // то же самое, но вверх ногами под водой: отражение в море
	const y = G.uSea.value, M = new THREE.Matrix4().set(1, 0, 0, 0, 0, -1, 0, 2 * y, 0, 0, 1, 0, 0, 0, 0, 1); mirror.projectionMatrix.copy(cam.projectionMatrix); mirror.projectionMatrixInverse.copy(cam.projectionMatrixInverse); mirror.matrixWorldInverse.copy(cam.matrixWorldInverse).multiply(M); mirror.matrixWorld.copy(mirror.matrixWorldInverse).invert();
	const eye = G.uCam.value.clone(); G.uCam.value.y = 2 * y - eye.y; G.uClipY.value = y + 0.02; G.uMir.value = -1; const vis = seaObj.map((o) => o.visible); seaObj.forEach((o) => { o.visible = false; }); gl.setRenderTarget(refl); gl.clear(); gl.render(scene, mirror); seaObj.forEach((o, i) => { o.visible = vis[i]; }); G.uCam.value.copy(eye); G.uClipY.value = -999; G.uMir.value = 1;
}

///////////////////////////////////////////////////////////////////////////////
// СБОРКА КАДРА
const LV = 7, bl = [], bl2 = []; for (let i = 0; i < LV; i++) { const w = Math.max(2, W >> (i + 1)), h = Math.max(2, H >> (i + 1)); bl.push(rt(w, h)); bl2.push(rt(w, h)); }
const mDown = full(`uniform sampler2D tA; uniform vec2 uPx; uniform float uFirst; void main(){ vec3 s=vec3(0.); float w=0.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ float k=(2.-abs(float(i)))*(2.-abs(float(j))); vec3 c=texture(tA,vUv+vec2(i,j)*uPx).rgb; if(uFirst>.5){ float l=max(c.r,max(c.g,c.b)); c*=smoothstep(.55,2.2,l); c=min(c,vec3(16.)); } s+=c*k; w+=k; } o=vec4(s/w,1.); }`, { tA: u(null), uPx: u(v2(0, 0)), uFirst: u(0) });
const mUp = full(`uniform sampler2D tA,tB; uniform vec2 uPx; uniform float uK; void main(){ vec3 s=vec3(0.); float w=0.; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ float k=(2.-abs(float(i)))*(2.-abs(float(j))); s+=texture(tB,vUv+vec2(i,j)*uPx).rgb*k; w+=k; } o=vec4(texture(tA,vUv).rgb+s/w*uK,1.); }`, { tA: u(null), tB: u(null), uPx: u(v2(0, 0)), uK: u(0.85) });
const ray = [rt(W >> 2, H >> 2), rt(W >> 2, H >> 2)];
const mRay = full(`uniform sampler2D tA; uniform vec2 uSrc; uniform float uK; void main(){ vec3 s=vec3(0.); float w=0.; vec2 d=(uSrc-vUv)*uK; float j=h21(gl_FragCoord.xy); for(int i=0;i<28;i++){ float k=(float(i)+j)/28.; vec2 q=vUv+d*k; vec3 c=texture(tA,q).rgb; c*=step(0.,q.x)*step(q.x,1.)*step(0.,q.y)*step(q.y,1.); float f=1.-k*.75; s+=min(c,vec3(3.))*f; w+=f; } o=vec4(s/w,1.); }`, { tA: u(null), uSrc: u(v2(0, 0)), uK: u(0.8) });
const mFinal = full(`uniform sampler2D tA,tB,tR; uniform float uBloom,uRays,uExp,uWhite,uBlack,uInk,uAb,uSeed,uSat; uniform vec2 uRes;
vec3 aces(vec3 x){ return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.); }
void main(){ vec2 c=vUv-.5; vec3 a; if(uAb>.0001){ a=vec3(texture(tA,vUv+c*uAb).r,texture(tA,vUv).g,texture(tA,vUv-c*uAb).b); } else a=texture(tA,vUv).rgb;
 a+=texture(tB,vUv).rgb*uBloom; a+=texture(tR,vUv).rgb*uRays; a*=uExp; float v=dot(c*vec2(1.,.78),c*vec2(1.,.78)); a*=1.-v*1.05;
 float l=dot(a,vec3(.3,.55,.15)); a=max(mix(vec3(l),a,uSat),0.); a=aces(a*.92); a=mix(a,a*a*(3.-2.*a),.28); a=pow(a,vec3(1./2.2)); a+=vec3(.004,.008,.018)*(1.-a);
 if(uInk>.5){ vec3 q=texture(tA,vUv).rgb; float g=dot(q,vec3(.3,.4,.3)); float k=smoothstep(.30,.52,g); vec3 dk=vec3(.012,.02,.05),wh=vec3(.97,.99,1.),re=vec3(.86,.10,.12); if(uInk<1.5) a=mix(dk,wh,k); else if(uInk<2.5) a=mix(wh,dk,k); else if(uInk<3.5) a=mix(dk,wh,k); else a=mix(vec3(.60,.95,1.),dk,k); }
 a+=(h21(gl_FragCoord.xy+uSeed*61.7)-.5)*.020*(1.-min(uInk,1.)*.5); a=mix(a,vec3(.97,.99,1.),uWhite); a*=1.-uBlack; o=vec4(a,1.); }`, { tA: u(acc.texture), tB: u(null), tR: u(null), uBloom: u(0.07), uRays: u(0), uExp: u(1), uWhite: u(0), uBlack: u(0), uInk: u(0), uAb: u(0), uSeed: u(0), uSat: u(1.08) });
const HALTON = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
const subs = (t) => { if (SUB < 2) return 1; let k = 1; if (t >= T.strike - 0.05 && t < T.strike + 0.2) k = 2.5; else if (t >= T.cut3 && t < T.cut4) k = 2; else if (t >= T.clap - 0.05 && t < T.hit) k = 2; else if (t >= T.hit && t < T.cut6) k = 2.5; else if (t >= T.cut6 && t < T.cut7) k = 2.5; else if (t >= T.cut8) k = 1.5; return Math.round(SUB * k); };
let NS = 1;
function sub(t, dt, j) {
	world(t); const s = shot(t, hero); cam.fov = s.fov; cam.position.copy(s.eye); cam.up.set(0, 1, 0); cam.lookAt(s.at); cam.rotateZ(s.roll || 0); cam.near = s.near || 0.12; cam.far = 9000; cam.updateProjectionMatrix();
	if (NS > 1) { cam.projectionMatrix.elements[8] += (HALTON(j + 1, 2) - 0.5) * 2 / W; cam.projectionMatrix.elements[9] += (HALTON(j + 1, 3) - 0.5) * 2 / H; cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert(); }
	cam.updateMatrixWorld(); const e = cam.matrixWorld.elements; G.uRight.value.set(e[0], e[1], e[2]); G.uUp.value.set(e[4], e[5], e[6]); G.uFwd.value.set(-e[8], -e[9], -e[10]); G.uCam.value.copy(s.eye); G.uNF.value.set(cam.near, cam.far); const th = Math.tan(s.fov * Math.PI / 360); skyMesh.material.uniforms.uTanH.value.set(th * W / H, th);
	if (t >= T.hit && t < T.cut8) { const d = HIT.clone().setY(t < T.cut6 ? 270 : 190).sub(s.eye).normalize(); G.uHoleC.value.set(d.x, d.z).divideScalar(d.y + 0.16); }
	if (s.shadow !== 0) { if (j % 4 === 0) shadowPass(s.focus || V3(0, 3, 0), s.shadow || 14); G.uShOn.value = 1; } else G.uShOn.value = 0;
	G.uRefOn.value = s.mirror === 0 ? 0 : 1; if (s.mirror !== 0) reflectPass();
	gl.setRenderTarget(main); gl.clear(); gl.render(scene, cam); fsMesh.material = skyMesh.material; gl.render(fsScene, fsCam);
	for (const q of [puffs, dots, drops, flares, rib]) q.clear(); stepFists(t); stepSpray(t, s.eye); for (const q of [puffs, dots, drops, flares, rib]) q.done(); if (INK(t) >= 3) puffs.mesh.visible = false;
	gl.setRenderTarget(fxT); gl.clear(); gl.render(fx, cam); gl.setRenderTarget(sharp); gl.clear(); gl.render(crisp, cam); mComp.uniforms.uK.value = 1 / NS; pass(mComp, acc);
}
const mComp = full(`uniform sampler2D tA,tF,tS; uniform float uK; void main(){ vec3 a=min(texture(tA,vUv).rgb,vec3(60.)); vec4 f=texture(tF,vUv),s=texture(tS,vUv); a=a*(1.-clamp(f.a,0.,1.))+f.rgb; a=a*(1.-clamp(s.a,0.,1.))+s.rgb; o=vec4(min(max(a,0.),vec3(60.))*uK,1.); }`, { tA: u(main.texture), tF: u(fxT.texture), tS: u(sharp.texture), uK: u(1) }, { transparent: true, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor });
function frame(t) {
	const end = CUTS.find((c) => c > t + 1e-6) ?? T.end, shut = (t >= T.hit && t < T.cut7 ? 0.35 : 0.55) / FPS; let stop = end - 1e-3; for (const h of [T.strike, T.hit]) if (t < h && t + shut > h) stop = Math.min(stop, h - 1e-4);
	gl.setRenderTarget(acc); gl.setClearColor(0, 0); gl.clear(); NS = subs(t); for (let j = 0; j < NS; j++) sub(Math.min(t + (INK(t) ? 0 : shut * j / NS), stop), 1 / FPS, j);
	let src = acc.texture, sw = W, sh = H; for (let i = 0; i < LV; i++) { mDown.uniforms.tA.value = src; mDown.uniforms.uPx.value.set(1 / sw, 1 / sh); mDown.uniforms.uFirst.value = i ? 0 : 1; pass(mDown, bl[i]); src = bl[i].texture; sw = bl[i].width; sh = bl[i].height; }
	let up = bl[LV - 1]; for (let i = LV - 2; i >= 0; i--) { mUp.uniforms.tA.value = bl[i].texture; mUp.uniforms.tB.value = up.texture; mUp.uniforms.uPx.value.set(1 / up.width, 1 / up.height); pass(mUp, bl2[i]); up = bl2[i]; }
	const F = mFinal.uniforms, a = t - T.hit, s = t - T.strike; F.tB.value = up.texture;
	const src3 = a >= 0 && t < T.cut8 ? HIT.clone().setY(t < T.cut6 ? 60 : 190) : G.uCam.value.clone().addScaledVector(SUN, 3000), p = src3.project(cam), front = p.z < 1; mRay.uniforms.uSrc.value.set(p.x * 0.5 + 0.5, p.y * 0.5 + 0.5); mRay.uniforms.tA.value = bl[1].texture; mRay.uniforms.uK.value = 0.85; pass(mRay, ray[0]); mRay.uniforms.tA.value = ray[0].texture; mRay.uniforms.uK.value = 0.22; pass(mRay, ray[1]); F.tR.value = ray[1].texture;
	F.uRays.value = front ? (a >= 0 && t < T.cut8 ? (t < T.cut6 ? 0.22 * Math.exp(-a * 1.5) : 0.35) : t < T.cut1 ? 0.10 : t >= T.cut8 ? 0.14 : 0.36) : 0; F.uBloom.value = t < T.cut1 ? 0.05 : 0.075; F.uSeed.value = t; F.uExp.value = t < T.cut1 ? 1.05 : t < T.cut2 ? 1.15 : t < T.cut3 ? 1.3 : t < T.cut8 ? 1.35 : 1.1;
	F.uInk.value = INK(t); F.uWhite.value = s >= 0 && s < 0.032 ? 0.94 : a >= 0 && a < 0.032 ? 1 : a >= 0.099 && t < T.cut6 ? 0.45 * Math.exp(-(a - 0.099) * 9) : s >= 0.099 && t < T.cut2 + 9 && t < T.cut3 ? 0.22 * Math.exp(-(s - 0.099) * 12) : 0;
	F.uAb.value = s >= 0.09 && t < T.cut3 ? 0.0015 + 0.010 * Math.exp(-s * 4) : a >= 0.09 && t < T.cut6 ? 0.010 * Math.exp(-a * 4) : 0.0012; F.uBlack.value = Math.max(1 - ss(0, 0.40, t), ss(T.end - 0.42, T.end - 0.04, t)); if (INK(t)) F.uAb.value = 0;
	pass(mFinal, null);
}
const px = new Uint8Array(W * H * 4);
window.renderFrame = async (t, send) => { frame(t); const c = gl.getContext(); c.bindFramebuffer(c.FRAMEBUFFER, null); c.readPixels(0, 0, W, H, c.RGBA, c.UNSIGNED_BYTE, px); if (send) await fetch('/frame?' + send, { method: 'POST', body: px }); return true; };
loadHero().then(() => { window.ready = true; }).catch((e) => { console.error('load', e.stack); });
