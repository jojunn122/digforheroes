import bpy, math, sys, json, numpy as np, os
from mathutils import Vector, Matrix
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE); os.chdir(HERE)
import motion as MO
from scipy.spatial import Voronoi
FPS=int(os.environ.get('FPS','30')); N=10*FPS
bpy.ops.wm.open_mainfile(filepath='body.blend'); S=bpy.context.scene; O=bpy.data.objects; rng=np.random.default_rng(5)
S.render.fps=FPS; S.frame_start=1; S.frame_end=N
def T(f): return (f-1)/FPS
def newmat(n):
    m=bpy.data.materials.new(n); m.use_nodes=True; return m,m.node_tree,m.node_tree.nodes['Principled BSDF']
def node(nt,t,**k):
    n=nt.nodes.new(t)
    for a,v in k.items():
        if a.startswith('_'): n.inputs[a[1:].replace('_',' ')].default_value=v
        else: setattr(n,a,v)
    return n
def keyval(sock,fn,a='default_value'):
    for f in range(1,N+1): sock.default_value=fn(T(f)); sock.keyframe_insert(a,frame=f)
# ---------- тело
body=O['Body']; me=body.data; vt=np.load('vt.npy'); fu=np.load('faces_uv.npy'); uv=me.uv_layers.new(name='UV')
flat=[]; 
for p,q in zip(me.polygons,fu): flat+=[vt[q[i]] for i in range(p.loop_total)]
uv.data.foreach_set('uv',np.array(flat).ravel())
def tex(nt,f):
    n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(os.path.join(HERE,f),check_existing=True); n.image.colorspace_settings.name='Non-Color'; return n
m,nt,b=newmat('Skin'); L=nt.links.new
hgt,crk,wid,area=(tex(nt,f) for f in ('m_height.png','m_crack.png','m_wide.png','m_area.png'))
bump=node(nt,'ShaderNodeBump',_Strength=1.0,_Distance=.03); L(hgt.outputs[0],bump.inputs['Height'])
bump2=node(nt,'ShaderNodeBump',_Strength=0,_Distance=.006,invert=True); L(crk.outputs[0],bump2.inputs['Height']); L(bump.outputs[0],bump2.inputs['Normal']); L(bump2.outputs[0],b.inputs['Normal'])
wk=node(nt,'ShaderNodeValue'); wk.name='wake'
dark=node(nt,'ShaderNodeMix',data_type='RGBA'); dark.inputs[6].default_value=(.27,.265,.26,1); dark.inputs[7].default_value=(.085,.030,.028,1); L(wk.outputs[0],dark.inputs[0])
soot=node(nt,'ShaderNodeMix',data_type='RGBA'); soot.inputs[7].default_value=(.012,.008,.009,1); mm=node(nt,'ShaderNodeMath',operation='MULTIPLY'); L(wid.outputs[0],mm.inputs[0]); L(wk.outputs[0],mm.inputs[1]); L(mm.outputs[0],soot.inputs[0]); L(dark.outputs[2],soot.inputs[6]); L(soot.outputs[2],b.inputs['Base Color'])
b.inputs['Roughness'].default_value=.46; b.inputs['Specular IOR Level'].default_value=.45
# раскалённые трещины: пульс и фронт, который бежит от груди
em=node(nt,'ShaderNodeMath',operation='MULTIPLY'); L(crk.outputs[0],em.inputs[0]); L(wk.outputs[0],em.inputs[1]); ge=node(nt,'ShaderNodeMath',operation='POWER'); L(em.outputs[0],ge.inputs[0]); ge.inputs[1].default_value=2.2
gm=node(nt,'ShaderNodeMath',operation='MULTIPLY'); gm.inputs[1].default_value=3.2; L(ge.outputs[0],gm.inputs[0]); L(gm.outputs[0],b.inputs['Emission Strength']); b.inputs['Emission Color'].default_value=(1,.055,.03,1)
keyval(wk.outputs[0],MO.wake); keyval(bump2.inputs['Strength'],lambda t:MO.wake(t)*1.0)
me.materials.append(m)
m,nt,b=newmat('Teeth'); b.inputs['Base Color'].default_value=(.62,.58,.5,1); b.inputs['Roughness'].default_value=.25; O['Teeth'].data.materials.append(m)
m,nt,b=newmat('Tongue'); b.inputs['Base Color'].default_value=(.16,.05,.05,1); b.inputs['Roughness'].default_value=.3; O['Tongue'].data.materials.append(m)
m,nt,b=newmat('Eyes'); b.inputs['Base Color'].default_value=(.5,.5,.5,1); b.inputs['Roughness'].default_value=.2; b.inputs['Emission Color'].default_value=(1,.05,.05,1); keyval(b.inputs['Emission Strength'],lambda t:14*MO.face['eye'](t)**2); O['Eyes'].data.materials.append(m)
# штаны: ткань по форме ног, шире книзу
ti=O['Tights']; tm=ti.data; co=np.zeros(len(tm.vertices)*3); tm.vertices.foreach_get('co',co); co=co.reshape(-1,3)
import bmesh
bm=bmesh.new(); bm.from_mesh(tm); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z>1.03 or v.co.z<.17 or abs(v.co.x)>.33],context='VERTS'); bm.normal_update()
for v in bm.verts:
    z=v.co.z; k=.012+.030*(1-abs(z-.45)/.6)+(.03 if z<.4 else 0)*(1-z/.4); w=.010*math.sin(z*42+math.atan2(v.co.y,abs(v.co.x)-.13)*3)*(1 if z<.9 else 0)
    v.co+=v.normal*(k+w)
bm.to_mesh(tm); bm.free()
m,nt,b=newmat('Cloth'); b.inputs['Base Color'].default_value=(.045,.045,.05,1); b.inputs['Roughness'].default_value=.95; ns=node(nt,'ShaderNodeTexNoise',_Scale=60.,_Detail=6.); bp=node(nt,'ShaderNodeBump',_Strength=.5,_Distance=.004); nt.links.new(ns.outputs[0],bp.inputs['Height']); nt.links.new(bp.outputs[0],b.inputs['Normal']); tm.materials.append(m)
so=ti.modifiers.new('So','SOLIDIFY'); so.thickness=.008
# пояс: скрученная ткань с узлом и свисающими концами
belt=[]
def wrap(n,z,rx,ry,th,mat,cy=.0):
    v,fc=[],[]; K=72; A=8
    for i in range(K):
        a=i/K*2*math.pi; c_=np.array([math.sin(a)*rx,cy-math.cos(a)*ry,z+.006*math.sin(a*3)]); d=np.array([math.sin(a),-math.cos(a),0])
        for j in range(A): b_=j/A*2*math.pi; r_=th*(1+.18*math.sin(b_*2+a*18)); v.append(c_+d*math.cos(b_)*r_*.62+np.array([0,0,1])*math.sin(b_)*r_*1.5)
    for i in range(K): fc+=[(i*A+j,i*A+(j+1)%A,((i+1)%K)*A+(j+1)%A,((i+1)%K)*A+j) for j in range(A)]
    q=bpy.data.meshes.new(n); q.from_pydata([tuple(map(float,x)) for x in v],[],fc); o=bpy.data.objects.new(n,q); S.collection.objects.link(o); q.materials.append(mat); q.polygons.foreach_set('use_smooth',[True]*len(q.polygons)); g=o.vertex_groups.new(name='pelvis'); g.add(range(len(v)),.6,'REPLACE'); g=o.vertex_groups.new(name='spine_01'); g.add(range(len(v)),.4,'REPLACE'); o.parent=O['Rig']; o.modifiers.new('Rig','ARMATURE').object=O['Rig']
m2_,nt2,b2=newmat('Sash'); b2.inputs['Base Color'].default_value=(.30,.29,.27,1); b2.inputs['Roughness'].default_value=.9
from scipy.spatial import cKDTree as _K
_co=np.load('rest.npz')['co']; _w=_co[(abs(_co[:,2]-1.03)<.03)&(abs(_co[:,0])<.22)]
for k_,(dz,t_) in enumerate(((0,.013),(.021,.011),(-.019,.0105))): wrap(f'Belt{k_}',1.018+dz,abs(_w[:,0]).max()+.014,(np.ptp(_w[:,1]))/2+.016,t_,m2_,(_w[:,1].max()+_w[:,1].min())/2)
# ---------- кости
arm=O['Rig']; rest={x.name:(x.parent.name if x.parent else None,np.array(x.matrix_local),np.array(x.head_local),np.array(x.tail_local)) for x in arm.data.bones}
B=MO.Body(rest); order=[]
def walk(x):
    order.append(x.name); [walk(c) for c in x.children]
[walk(x) for x in arm.data.bones if not x.parent]
def solve(t):
    W=B.solve(t)
    return W
loc={b:[] for b in order}; quat={b:[] for b in order}; track=dict(t=[],cam=[],base=[],tip=[],edge=[],eyeL=[],eyeR=[],head=[],chest=[],shL=[],elL=[],haL=[],hR=[],faceDir=[])
FR=list(range(1,N+1))
eyeL=rest['head'][2]+np.array([.031,-.092,.038]); eyeR=eyeL*np.array([-1,1,1])
swM=[]
bmats={b:[] for b in order}
for f in FR:
    t=T(f); W=solve(t)
    for bn in order:
        M=W[bn][0]; bmats[bn].append(M); par=rest[bn][0]; R=rest[bn][1]
        base=W[par][0]@np.linalg.inv(rest[par][1])@R if par else R
        l,q,_=Matrix(np.linalg.inv(base)@M).decompose()
        if quat[bn] and q.dot(quat[bn][-1])<0: q.negate()
        loc[bn].append(l); quat[bn].append(q)
    hp,d,e=B.sword; M=np.eye(4); M[:3,1]=d; M[:3,2]=-e; M[:3,0]=np.cross(d,-e); M[:3,3]=hp; swM.append(M)
    hr=W['head']; pt=lambda p:(hr[2]+hr[1]@(p-rest['head'][2])).tolist()
    c,l,fl,ro=MO.camera(t); track['t'].append(t); track['cam'].append([*c,*l,fl,ro]); track['base'].append((hp+d*.17).tolist()); track['tip'].append((hp+d*1.42).tolist()); track['edge'].append(e.tolist())
    track['eyeL'].append(pt(eyeL)); track['eyeR'].append(pt(eyeR)); track['head'].append(pt(rest['head'][2]+np.array([0,0,.06]))); track['chest'].append(W['spine_03'][2].tolist()); track['shL'].append(W['upperarm_l'][2].tolist()); track['elL'].append(W['lowerarm_l'][2].tolist()); track['haL'].append(W['hand_l'][2].tolist()); track['hR'].append(hp.tolist()); track['faceDir'].append((hr[1]@np.array([0,-1,0])).tolist())
json.dump(track,open(f'track{FPS}.json','w'))
def curves(owner,paths):
    ad=owner.animation_data_create(); act=bpy.data.actions.new(owner.name); ad.action=act
    for path,vals,grp in paths:
        vals=np.atleast_2d(np.array(vals,float)); vals=vals if vals.shape[0]==len(FR) else vals.T
        for i in range(vals.shape[1]):
            c=act.fcurve_ensure_for_datablock(owner,path,index=i,group_name=grp) if vals.shape[1]>1 else act.fcurve_ensure_for_datablock(owner,path,index=-1 if False else 0,group_name=grp)
            c.keyframe_points.add(len(FR)); c.keyframe_points.foreach_set('co',np.stack([FR,vals[:,i]],1).ravel()); c.keyframe_points.foreach_set('interpolation',[1]*len(FR)); c.update()
for p in arm.pose.bones: p.rotation_mode='QUATERNION'
curves(arm,[(f'pose.bones["{b}"].location',[list(v) for v in loc[b]],b) for b in order]+[(f'pose.bones["{b}"].rotation_quaternion',[list(v) for v in quat[b]],b) for b in order])
# лицо
F=MO.face
ex=dict(browDownLeft=('rage',.95),browDownRight=('rage',.95),eyeSquintLeft=('rage',.35),eyeSquintRight=('rage',.35),cheekSquintLeft=('snarl',.7),cheekSquintRight=('snarl',.7),noseSneerLeft=('snarl',.95),noseSneerRight=('snarl',.95),mouthUpperUpLeft=('snarl',.8),mouthUpperUpRight=('snarl',.8),mouthLowerDownLeft=('snarl',.85),mouthLowerDownRight=('snarl',.85),mouthStretchLeft=('snarl',.45),mouthStretchRight=('snarl',.45),jawOpen=('open',.95),mouthFrownLeft=('rage',.3),mouthFrownRight=('rage',.3),jawForward=('rage',.25))
for ob in ('Body','Teeth','Tongue'):
    sk=O[ob].data.shape_keys; pp=[]
    for k,(src,g) in ex.items():
        if k in sk.key_blocks: pp.append((f'key_blocks["{k}"].value',[[min(1.9,F[src](T(f))*g)] for f in FR],k))
    curves(sk,pp)
# ---------- меч: широкая плита с выщербинами и обломанным остриём
prof=[(.17,.060,-.075),(.24,.068,-.095),(.36,.070,-.108),(.44,.071,-.086),(.50,.072,-.113),(.70,.074,-.122),(.79,.075,-.096),(.86,.076,-.126),(1.04,.078,-.134),(1.12,.076,-.106),(1.19,.074,-.136),(1.30,.045,-.130),(1.37,.0,-.115),(1.43,-.062,-.090)]
v,fc=[],[]
for y,a,c in prof:
    mz=c+(a-c)*.42; th=.013*(1-.45*y)
    v+=[(0.004,y,a),(th,y,a-.012),(th,y,mz),(0,y,c),(-th,y,mz),(-th,y,a-.012),(-.004,y,a)]
for i in range(len(prof)-1):
    for j in range(7): fc.append((i*7+j,i*7+(j+1)%7,(i+1)*7+(j+1)%7,(i+1)*7+j))
fc+=[tuple(range(6,-1,-1)),tuple(range((len(prof)-1)*7,len(prof)*7))]
def obj(n,v,fc,mat,smooth=False):
    q=bpy.data.meshes.new(n); q.from_pydata([tuple(map(float,x)) for x in v],[],fc); q.update(); o=bpy.data.objects.new(n,q); S.collection.objects.link(o); q.materials.append(mat)
    if smooth: q.polygons.foreach_set('use_smooth',[True]*len(q.polygons))
    return o
m,nt,b=newmat('Steel'); L=nt.links.new; b.inputs['Metallic'].default_value=1; b.inputs['Base Color'].default_value=(.42,.41,.42,1)
tc=node(nt,'ShaderNodeTexCoord'); mp=node(nt,'ShaderNodeMapping'); mp.inputs['Scale'].default_value=(30,3,40); L(tc.outputs['Object'],mp.inputs[0]); n1=node(nt,'ShaderNodeTexNoise',_Scale=2.,_Detail=9.,_Roughness=.7); L(mp.outputs[0],n1.inputs['Vector']); rr=node(nt,'ShaderNodeMapRange'); rr.inputs[3].default_value=.22; rr.inputs[4].default_value=.62; L(n1.outputs[0],rr.inputs[0]); L(rr.outputs[0],b.inputs['Roughness'])
vo=node(nt,'ShaderNodeTexVoronoi',feature='DISTANCE_TO_EDGE',_Scale=7.); L(tc.outputs['Object'],vo.inputs['Vector']); bu=node(nt,'ShaderNodeBump',_Strength=.16,_Distance=.01); mx=node(nt,'ShaderNodeMath',operation='MINIMUM'); mx.inputs[1].default_value=.03; L(vo.outputs[0],mx.inputs[0]); ad=node(nt,'ShaderNodeMath',operation='MULTIPLY_ADD'); ad.inputs[1].default_value=12.; L(mx.outputs[0],ad.inputs[0]); L(n1.outputs[0],ad.inputs[2]); L(ad.outputs[0],bu.inputs['Height']); L(bu.outputs[0],b.inputs['Normal'])
st=m; blade=obj('Blade',v,fc,st)
m,nt,b=newmat('Grip'); b.inputs['Base Color'].default_value=(.05,.045,.045,1); b.inputs['Roughness'].default_value=.8; gm_=m
m,nt,b=newmat('Iron'); b.inputs['Base Color'].default_value=(.10,.095,.09,1); b.inputs['Metallic'].default_value=1; b.inputs['Roughness'].default_value=.45; iron=m
def tube(n,ys,mat,sq=1.,k=10):
    v,fc=[],[]
    for y,r in ys: v+=[(math.cos(i/k*2*math.pi)*r,y,math.sin(i/k*2*math.pi)*r*sq) for i in range(k)]
    for i in range(len(ys)-1): fc+=[(i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j) for j in range(k)]
    fc+=[tuple(range(k-1,-1,-1)),tuple(range((len(ys)-1)*k,len(ys)*k))]; return obj(n,v,fc,mat,True)
ys=[]
for i in range(29): ys.append((-.30+.44*i/28,.0122+.0015*(i%2)))
parts=[blade,tube('GripM',ys,gm_,1.15),tube('Pom',[(-.36,.012),(-.355,.026),(-.32,.028),(-.30,.018)],iron),tube('Gu',[(.135,.03),(.14,.062),(.165,.066),(.175,.035)],iron,1.55,8)]
sw=bpy.data.objects.new('Sword',None); S.collection.objects.link(sw); sw.rotation_mode='QUATERNION'
for p in parts: p.parent=sw
ql=[]; 
for M in swM:
    q=Matrix(M).to_quaternion()
    if ql and q.dot(ql[-1])<0: q.negate()
    ql.append(q)
curves(sw,[('location',[M[:3,3] for M in swM],'l'),('rotation_quaternion',[list(q) for q in ql],'r')])
# ---------- каменная чешуя: левое плечо и рука, рога. Растёт волной от плеча к кисти
m,nt,b=newmat('Rock'); L=nt.links.new; tc=node(nt,'ShaderNodeTexCoord'); no=node(nt,'ShaderNodeTexNoise',_Scale=28.,_Detail=10.,_Roughness=.7); L(tc.outputs['Object'],no.inputs['Vector']); vo=node(nt,'ShaderNodeTexVoronoi',feature='DISTANCE_TO_EDGE',_Scale=15.,_Randomness=1.); L(tc.outputs['Object'],vo.inputs['Vector'])
cr=node(nt,'ShaderNodeValToRGB'); cr.color_ramp.elements[0].color=(.02,.018,.02,1); cr.color_ramp.elements[1].color=(.17,.155,.15,1); L(no.outputs[0],cr.inputs[0]); L(cr.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.75
bu=node(nt,'ShaderNodeBump',_Strength=.9,_Distance=.012); L(no.outputs[0],bu.inputs['Height']); L(bu.outputs[0],b.inputs['Normal'])
lt=node(nt,'ShaderNodeMapRange'); lt.inputs[1].default_value=.0; lt.inputs[2].default_value=.05; lt.inputs[3].default_value=1; lt.inputs[4].default_value=0; L(vo.outputs[0],lt.inputs[0]); n2=node(nt,'ShaderNodeTexNoise',_Scale=6.); L(tc.outputs['Object'],n2.inputs['Vector']); ms=node(nt,'ShaderNodeMapRange'); ms.inputs[1].default_value=.52; ms.inputs[2].default_value=.66; L(n2.outputs[0],ms.inputs[0]); mu=node(nt,'ShaderNodeMath',operation='MULTIPLY'); L(lt.outputs[0],mu.inputs[0]); L(ms.outputs[0],mu.inputs[1]); m2=node(nt,'ShaderNodeMath',operation='MULTIPLY'); m2.inputs[1].default_value=4; L(mu.outputs[0],m2.inputs[0]); L(m2.outputs[0],b.inputs['Emission Strength']); b.inputs['Emission Color'].default_value=(1,.06,.03,1); rock=m
def plate(n,ln,wd,th,seed,curve=.35):
    r=np.random.default_rng(seed); v,fc=[],[]; K=6; A=7
    for i in range(K):
        u=i/(K-1); w=wd*(math.sin(math.pi*min(1,.28+.72*u))**.7)*(1 if i<K-1 else .12)
        for j in range(A):
            a=j/(A-1)*2-1; h=th*(1-a*a)*(1-.55*u)+th*.9*(1-abs(a))*(j==3); v.append((a*w*(1+r.normal(0,.05)),u*ln+r.normal(0,.03)*ln,h+curve*ln*u*u+r.normal(0,.06)*th))
        for j in range(A): a=j/(A-1)*2-1; v.append((a*w*.96,u*ln,curve*ln*u*u-th*.35))
    q=2*A
    for i in range(K-1):
        for j in range(A-1): fc+=[(i*q+j,i*q+j+1,(i+1)*q+j+1,(i+1)*q+j),(i*q+A+j,(i+1)*q+A+j,(i+1)*q+A+j+1,i*q+A+j+1)]
        fc+=[(i*q,(i+1)*q,(i+1)*q+A,i*q+A),(i*q+A-1,i*q+q-1,(i+1)*q+q-1,(i+1)*q+A-1)]
    e=(K-1)*q; fc+=[tuple(range(A-1,-1,-1))+tuple(range(A,2*A)),tuple(range(e,e+A))+tuple(range(e+2*A-1,e+A-1,-1))]
    o=obj(n,v,fc,rock,True); mod=o.modifiers.new('b','BEVEL'); mod.width=.003; return o
def hornm(n,ln,w,seed):
    r=np.random.default_rng(seed); v,fc=[],[]; k=9; R=12
    for i in range(R):
        u=i/(R-1); rad=w*(1-u)**.8*(1+.10*(i%2))+.001; cx=ln*.35*u*u
        for j in range(k): a=j/k*2*math.pi; v.append((cx+math.cos(a)*rad*(1+r.normal(0,.05)),math.sin(a)*rad*(1+r.normal(0,.05)),ln*u))
    for i in range(R-1): fc+=[(i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j) for j in range(k)]
    fc+=[tuple(range(k-1,-1,-1)),tuple(range((R-1)*k,R*k))]; return obj(n,v,fc,rock,True)
LOG=dict(stick=[],plates=[],debris=[],rocks=[])
def stick(o,bone,P,Y,Z,t0,grow=.32): # P, Y (вдоль), Z (наружу) в покое; едет за костью
    Z=MO.nrm(Z); Y=MO.nrm(np.array(Y)-Z*(np.array(Y)@Z)); M=np.eye(4); M[:3,0]=np.cross(Y,Z); M[:3,1]=Y; M[:3,2]=Z; M[:3,3]=P
    LOG['stick'].append(dict(n=o.name,bone=bone,m=M.tolist(),t0=float(t0),grow=float(grow)))
    rel=np.linalg.inv(rest[bone][1])@M; o.rotation_mode='QUATERNION'; l,q,s=[],[],[]
    for f,bm_ in zip(FR,bmats[bone]):
        w=Matrix(bm_@rel); a,c,_=w.decompose()
        if q and c.dot(q[-1])<0: c.negate()
        u=np.clip((T(f)-t0)/grow,0,1); k=max(1e-3,1+2.2*(u-1)**3+1.2*(u-1)**2) if u>0 else 1e-3
        l.append(list(a)); q.append(c); s.append([k]*3)
    curves(o,[('location',l,'l'),('rotation_quaternion',[list(c) for c in q],'r'),('scale',s,'s')])
co=np.load('rest.npz'); bv,bn=co['co'],co['no']
from scipy.spatial import cKDTree
kd=cKDTree(bv)
def surf(p): # ближайшая точка тела снаружи
    _,i=kd.query(p,6); return bv[i].mean(0),MO.nrm(bn[i].mean(0))
A0,E0,H0=(rest[x][2] for x in ('upperarm_l','lowerarm_l','hand_l')); k=0
def ring(bone,a,b,us,n,arc,ln,wd,t0,lift=0.0):
    global k
    ax=MO.nrm(b-a); out=MO.nrm(np.array([.6,.05,.75])-ax*(np.array([.6,.05,.75])@ax)); sd_=np.cross(ax,out)
    for iu,u in enumerate(us):
        for j in range(n):
            g=((j+.5*(iu%2))/(n-1)*2-1)*arc if n>1 else 0; d=out*math.cos(g)+sd_*math.sin(g); p,nn=surf(a+(b-a)*u+d*.07); z=MO.nrm(d*.6+nn*.4); y=MO.nrm(ax+z*.34)
            o=plate(f'P{k}',ln*rng.uniform(.8,1.2),wd*rng.uniform(.85,1.2),.018*rng.uniform(.8,1.4),k,-.12); stick(o,bone,p+z*(.004+lift),y,np.cross(np.cross(y,z),y),t0+.045*iu+rng.uniform(0,.05)); k+=1
ring('upperarm_l',A0+np.array([-.03,0,.0]),E0,(-.16,.0,.16,.33,.50,.66,.80),6,1.45,.105,.036,2.62)
ring('lowerarm_l',E0,H0,(.05,.22,.4,.58,.76,.9),6,1.9,.085,.028,2.92)
ring('clavicle_l',np.array([.10,.0,1.47]),A0+np.array([0,0,.03]),(.15,.5,.85),4,1.0,.10,.038,2.5,.002)
ax=MO.nrm(E0-A0)
for p,d,ln,w,t0 in ((A0+[.005,0,.05],[.18,.05,1],.25,.038,2.78),(A0+[.055,-.03,.02],[.75,-.12,.75],.17,.028,2.86),(A0+[.05,.05,.02],[.7,.35,.75],.19,.030,2.84),(A0+[-.06,.03,.05],[-.08,.2,1],.15,.026,2.8),(E0+[.02,.04,-.0],[.45,.85,.1],.16,.026,3.0),((E0+H0)/2+[.03,.02,.02],[.75,.35,.45],.12,.02,3.08)):
    q,_=surf(np.array(p)); o=hornm(f'H{k}',ln,w,k); d=MO.nrm(d); stick(o,'upperarm_l' if k<200 and p[0]<.36 else 'lowerarm_l',q-d*.02,np.cross(d,[1,0,.3]),d,t0,.4); k+=1
print('чешуя',k,flush=True)
# ---------- земля: настоящие плиты вокруг, дальше поле с рельефом
m,nt,b=newmat('Ground'); L=nt.links.new; tc=node(nt,'ShaderNodeNewGeometry'); n1=node(nt,'ShaderNodeTexNoise',_Scale=1.7,_Detail=12.,_Roughness=.68); L(tc.outputs['Position'],n1.inputs['Vector']); cr=node(nt,'ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.3; cr.color_ramp.elements[0].color=(.020,.020,.021,1); cr.color_ramp.elements[1].position=.75; cr.color_ramp.elements[1].color=(.105,.10,.097,1); L(n1.outputs[0],cr.inputs[0]); L(cr.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.82
n2=node(nt,'ShaderNodeTexNoise',_Scale=9.,_Detail=12.,_Roughness=.7); L(tc.outputs['Position'],n2.inputs['Vector']); vo=node(nt,'ShaderNodeTexVoronoi',feature='DISTANCE_TO_EDGE',_Scale=2.3); wv=node(nt,'ShaderNodeVectorMath',operation='MULTIPLY_ADD'); wv.inputs[1].default_value=(.25,.25,.25); L(n1.outputs[1],wv.inputs[0]); L(tc.outputs['Position'],wv.inputs[2]); L(wv.outputs[0],vo.inputs['Vector']); mr=node(nt,'ShaderNodeMapRange'); mr.inputs[2].default_value=.05; L(vo.outputs[0],mr.inputs[0]); ad=node(nt,'ShaderNodeMath',operation='MULTIPLY_ADD'); ad.inputs[1].default_value=1.1; L(n2.outputs[0],ad.inputs[0]); L(mr.outputs[0],ad.inputs[2]); bu=node(nt,'ShaderNodeBump',_Strength=.8,_Distance=.05); L(ad.outputs[0],bu.inputs['Height']); L(bu.outputs[0],b.inputs['Normal']); ground=m
hit=np.array([0,-1.62]); track_hit=hit.tolist()
pts=[]; r=np.random.default_rng(12)
for _t in range(26000):
    p=r.uniform(-1,1,2)*13; d=min(np.linalg.norm(p),np.linalg.norm(p-hit)); 
    if all((p[0]-q[0])**2+(p[1]-q[1])**2>(.17+.075*d)**2 for q in pts): pts.append(p)
pts=np.array(pts); vor=Voronoi(pts); npl=0; plates=[]
for i,p in enumerate(pts):
    reg=vor.regions[vor.point_region[i]]
    if -1 in reg or len(reg)<3: continue
    poly=vor.vertices[reg]
    if np.abs(poly).max()>14: continue
    c=poly.mean(0); an=np.argsort(np.arctan2(*(poly-c).T[::-1])); poly=poly[an]; q=[]
    for a,bb in zip(poly,np.roll(poly,-1,0)): # рваные края
        for s_ in (0,.33,.66): q.append(a+(bb-a)*s_+r.normal(0,.012,2)*(s_>0)*min(1,np.linalg.norm(bb-a)/.4))
    q=np.array(q); sc=1-.018/max(.1,np.linalg.norm(q-c,axis=1).mean()); q=(q-c)*sc; n=len(q); size=np.linalg.norm(q,axis=1).mean(); h=.10+.12*min(1,size)
    v=[(x,y,0) for x,y in q*.97]+[(x,y,-.018) for x,y in q]+[(x*.9,y*.9,-h) for x,y in q]; fc=[tuple(range(n)),tuple(range(3*n-1,2*n-1,-1))]
    for a in (0,1): fc+=[(a*n+j,(a+1)*n+j,(a+1)*n+(j+1)%n,a*n+(j+1)%n) for j in range(n)]
    o=obj(f'G{npl}',v,fc,ground); npl+=1; z0=r.normal(0,.010); e0=r.normal(0,.013,2); plates.append((o,c,size,z0,e0))
G=9.8
def anim_plate(o,c,size,z0,e0):
    d0=np.linalg.norm(c); dh=np.linalg.norm(c-hit); base=np.array([*c,z0]); L_,R_=[],[]
    mv=d0<2.6 or dh<4.2
    if not mv: o.location=base; o.rotation_euler=(e0[0],e0[1],0); return
    rr=np.random.default_rng(int(1e4*abs(c[0])+77*abs(c[1]))); dirb=np.array([*(c/max(d0,.05)),0]); ax1=np.cross([0,0,1],dirb); kb=(1-MO.ss(.5,2.5,d0)) if d0>.42 else 0; up=rr.uniform(.12,.42)*kb*(1 if c[1]>-.4 else .35); tilt=rr.uniform(.25,.8)*kb*(1 if c[1]>-.4 else .4)*min(1,.32/size)
    dirh=np.array([*((c-hit)/max(dh,.05)),0]); axh=MO.nrm(np.cross([0,0,1],dirh)+rr.normal(0,.3,3)); kh=1-MO.ss(.6,3.6,dh); toc=max(0,float(dirh@np.array([-.94,-.33,0]))); v0=dirh*rr.uniform(1.5,5.5)*kh*(1-.6*toc)+np.array([0,0,rr.uniform(2.5,7.5)*kh*(1-.62*toc)]); w0=rr.uniform(2,9)*kh; fly=dh<2.4 and size<.75; t1=MO.H+dh/22; t0=2.05+d0/14; LOG['plates'].append(dict(n=o.name,base=base.tolist(),e=e0.tolist(),size=float(size),dirb=dirb.tolist(),ax1=ax1.tolist(),kb=float(kb),up=float(up),tilt=float(tilt),dirh=dirh.tolist(),axh=axh.tolist(),kh=float(kh),v0=v0.tolist(),w0=float(w0),fly=bool(fly),t0=float(t0),t1=float(t1)))
    for f in FR:
        t=T(f); p=base.copy(); Rm=np.array(Matrix.Rotation(e0[0],3,'X')@Matrix.Rotation(e0[1],3,'Y'))
        if t>t0 and kb>0:
            u=t-t0; q=(1-math.exp(-u*14))*(1-.55*MO.ss(.5,1.6,u)); p+=dirb*.10*kb*q; p[2]+=up*.42*q; Rm=MO.rot(ax1,-tilt*q)@Rm
        if t>t1 and kh>0:
            u=t-t1
            if fly:
                p=p+v0*u; p[2]-=.5*G*u*u; p[2]=max(p[2],size*.12-.1); Rm=MO.rot(axh,w0*min(u,1.6))@Rm
            else: q=1-math.exp(-u*13); p=p+dirh*.12*kh*q; p[2]+=.22*kh*q; Rm=MO.rot(np.cross([0,0,1],dirh),-.55*kh*q)@Rm
        L_.append(p); R_.append(Matrix(Rm).to_quaternion())
    for a in range(1,len(R_)):
        if R_[a].dot(R_[a-1])<0: R_[a].negate()
    o.rotation_mode='QUATERNION'; curves(o,[('location',L_,'l'),('rotation_quaternion',[list(q) for q in R_],'r')])
for p in plates: anim_plate(*p)
u=np.linspace(-1,1,121); gx,gy=np.meshgrid(np.sign(u)*np.abs(u)**2.2*190,np.sign(u)*np.abs(u)**2.2*190); rr=np.hypot(gx,gy)
def fbm(x,y,s,o=5):
    z=0;a=1
    for i in range(o): z=z+a*(np.sin(x*s+1.7*i+np.sin(y*s*.7+i)*1.3)*np.cos(y*s*.9-2.1*i+np.sin(x*s*.6)*1.1)); s*=2.03; a*=.5
    return z
gz=-.17+MO.ss(9,40,rr)*fbm(gx,gy,.09)*.55+MO.ss(45,120,rr)*np.maximum(0,fbm(gx,gy,.035)+.35)*11
n=121; v=np.stack([gx,gy,gz],-1).reshape(-1,3); fc=[(i*n+j,i*n+j+1,(i+1)*n+j+1,(i+1)*n+j) for i in range(n-1) for j in range(n-1)]; obj('Land',v,fc,ground,True)
# руины и валуны
def boulder(n,p,sz,seed,mat=ground,flat_=.7):
    r=np.random.default_rng(seed); bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1)
    pl=[(MO.nrm(r.normal(0,1,3)),r.uniform(.55,.9)) for _ in range(11)]
    for vv in bm.verts:
        c=np.array(vv.co)
        for nn,d in pl:
            k=c@nn-d
            if k>0: c=c-nn*k
        vv.co=Vector(c*np.array([1,1,flat_])+r.normal(0,.012,3))
    q=bpy.data.meshes.new(n); bm.to_mesh(q); bm.free(); o=bpy.data.objects.new(n,q); S.collection.objects.link(o); q.materials.append(mat); o.location=p; o.scale=(sz,)*3; o.rotation_euler=r.uniform(0,6,3); return o
for i in range(110):
    a,d=r.uniform(0,6.28),3.2+22*r.random()**1.4; boulder(f'B{i}',(math.cos(a)*d,math.sin(a)*d,-.02),r.uniform(.05,.35)*(1+d*.06),i)
def tower(x,y,h,w,seed):
    r=np.random.default_rng(seed); V_,F_=[],[]
    def block(cx,cy,z0,z1,a,b,yaw):
        n=len(V_); K=5
        for i in range(K+1):
            u=i/K
            for sx,sy in ((-1,-1),(-.2,-1.06),(1,-1),(1.05,.1),(1,1),(0,1.05),(-1,1),(-1.05,0)):
                k=1-.16*u+r.normal(0,.05); px,py=sx*a*k,sy*b*k; V_.append((x+cx+px*math.cos(yaw)-py*math.sin(yaw),y+cy+px*math.sin(yaw)+py*math.cos(yaw),z0+(z1-z0)*u+(r.uniform(-.16,.06)*(z1-z0) if i==K else 0)))
        for i in range(K): F_.extend([(n+i*8+j,n+i*8+(j+1)%8,n+(i+1)*8+(j+1)%8,n+(i+1)*8+j) for j in range(8)])
        F_.append(tuple(n+K*8+j for j in range(8)))
    for c in range(6): t_=h*(1,.72,.45,.6,.25,.16)[c]; block((c-2)*w*.8+r.normal(0,.2),r.normal(0,w*.5),-1,t_,w*r.uniform(.32,.55),w*r.uniform(.3,.5),r.normal(0,.25))
    block(-w*.9,0,h*.40,h*.52,w*1.2,w*.28,.05); o=obj(f'Tw{seed}',V_,F_,ground)
tower(26,42,15,2.6,1); tower(-30,55,11,2.4,2); tower(58,-14,17,3.0,3); tower(50,16,10,2.6,4); tower(-14,70,9,2.4,5)
# ---------- обломки: рвёт силой в 2.05 и мечом в 9.0
def debris(n,t0,src,sp,seed,sz,hang=0.):
    r=np.random.default_rng(seed)
    for i in range(n):
        a=r.uniform(0,6.28)
        if hang and math.sin(a)<-.45: a=-a
        s=sz*r.uniform(.25,1)**2.0*1.6+.012; p0=np.array([src[0]+math.cos(a)*r.uniform(.1,.9),src[1]+math.sin(a)*r.uniform(.1,.9),.02]); v=np.array([math.cos(a)*r.uniform(.2,1),math.sin(a)*r.uniform(.2,1),r.uniform(.45,1.5)])*sp*(1-.35*min(1,s/sz)); ax=r.normal(0,1,3); w=r.uniform(2,12)*(1-.5*min(1,s/sz)); o=boulder(f'D{seed}_{i}',(0,0,-5),s,seed*1000+i); LOG['debris'].append(dict(p=p0.tolist(),v=v.tolist(),ax=ax.tolist(),w=float(w),s=float(s),t=0.,set=seed)); o.rotation_mode='QUATERNION'; L_,R_,Sc=[],[],[]; g=G*(.32 if hang else 1); drag=1.4 if hang else .35; tt=t0+r.uniform(0,.12); LOG['debris'][-1]['t']=float(tt); p=p0.copy(); vv=v.copy(); on=False; ang=0
        for f in FR:
            t=T(f)
            if t>=tt:
                dt=1/FPS; vv=vv*(1-drag*dt); vv[2]-=g*dt; p=p+vv*dt
                if p[2]<s*.4 and vv[2]<0: p[2]=s*.4; vv=vv*np.array([.45,.45,-.28]); w*=.5
                ang+=w*dt
            L_.append(p.copy() if t>=tt else np.array([p0[0],p0[1],-3])); R_.append(Matrix.Rotation(ang,3,Vector(ax)).to_quaternion())
        for q in range(1,len(R_)):
            if R_[q].dot(R_[q-1])<0: R_[q].negate()
        curves(o,[('location',L_,'l'),('rotation_quaternion',[list(q) for q in R_],'r')])
debris(90,2.06,(0,0),3.4,21,.085,1); debris(150,9.0,hit,8.2,22,.17)
print('плиты',npl,flush=True)
json.dump(LOG,open('log.json','w'))
# ---------- свет
def area(n,p,e,s,c,at=(0,0,1.2)):
    l=bpy.data.lights.new(n,'AREA'); l.size=s; l.color=c; q=bpy.data.objects.new(n,l); q.location=p; q.rotation_euler=(Vector(at)-q.location).to_track_quat('-Z','Y').to_euler(); S.collection.objects.link(q)
    if callable(e): curves(l,[('energy',[[e(T(f))] for f in FR],'e')])
    else: l.energy=e
    return q
def pw(t): return .10*MO.ss(.9,1.5,t)+.35*MO.ss(1.4,2.0,t)+.55*MO.ss(2.03,2.12,t)
BOLTS=json.load(open('bolts.json'))
def fl(t,side=None): return sum(b[4]*math.exp(-(t-b[0])*9)*(.7+.3*math.sin((t-b[0])*95)) for b in BOLTS if 0<=t-b[0]<.7 and (side is None or (b[1]>0)==side))
def blast(t): return (math.exp(-(t-2.05)*3.2) if t>=2.05 else 0)*1.0+(math.exp(-(t-9)*3.2) if t>=9 else 0)*1.6
area('Key',(-2.4,-3.4,4.2),lambda t:150*(1-.35*pw(t)),1.6,(.72,.90,1)); area('Fill',(3.5,-3,1.6),14,3,(.6,.78,.85)); area('Top',(0,2.2,5),110,2.4,(.62,.82,.9))
area('RimL',(2.6,2.3,2.3),lambda t:14+75*pw(t)+150*fl(t,True)+110*blast(t),1.1,(1,.07,.06)); area('RimR',(-2.6,2.3,2.1),lambda t:14+75*pw(t)+150*fl(t,False)+110*blast(t),1.1,(1,.07,.06)); area('Under',(0,-1.9,.25),lambda t:1+6*pw(t)+34*blast(t),1.4,(1,.09,.06),(0,0,1.3))
def point(n,pos,en,c,rad=.08):
    l=bpy.data.lights.new(n,'POINT'); l.color=c; l.shadow_soft_size=rad; q=bpy.data.objects.new(n,l); S.collection.objects.link(q); curves(q,[('location',pos,'l')]); curves(l,[('energy',[[en(T(f))] for f in FR],'e')])
tr=track; fd=np.array(tr['faceDir']); flick=lambda t:1+.22*math.sin(t*31)+.14*math.sin(t*53+1)
for s_ in ('eyeL','eyeR'): point(s_,np.array(tr[s_])+fd*.035+np.array([0,0,.006]),lambda t:.05*MO.face['eye'](t)**2*flick(t),(1,.04,.04),.012)
bs,tp=np.array(tr['base']),np.array(tr['tip'])
for i,k_ in enumerate((.3,.65,.95)): point(f'Fire{i}',bs+(tp-bs)*k_+np.array([0,-.16,.16]),lambda t,i=i:2.0*MO.fire(t)*flick(t+i),(1,.10,.08),.09)
hp_=[[hit[0],hit[1],1.1]]*len(FR); point('Blast',hp_,lambda t:(900*math.exp(-(t-9)*7)+90*math.exp(-(t-9)*1.6)*flick(t*1.3)) if t>=9 else 0,(1,.16,.07),.5)
point('Boom',[[0,.4,.9]]*len(FR),lambda t:(170*math.exp(-(t-2.05)*6)+14*math.exp(-(t-2.05)*1.5)) if t>=2.05 else 0,(1,.05,.05),.4)
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.030,.042,.046,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
# ---------- камера
cd=bpy.data.cameras.new('Cam'); c=bpy.data.objects.new('Cam',cd); S.collection.objects.link(c); S.camera=c; c.rotation_mode='QUATERNION'; cd.clip_start=.02; cd.clip_end=600; ls,qs,ln,fo=[],[],[],[]; cams=[]
for f in FR:
    p,l,fl_,ro=MO.camera(T(f)); q=(Vector(l)-Vector(p)).to_track_quat('-Z','Y')@Matrix.Rotation(ro,3,'Z').to_quaternion()
    if qs and q.dot(qs[-1])<0: q.negate()
    ls.append(p); qs.append(q); ln.append([fl_]); hh=np.array(tr['head'][f-1])+fd[f-1]*.09; fo.append([max(.3,float(np.linalg.norm(hh-p)))]); cams.append(np.array(q.to_matrix()).ravel().tolist()+list(map(float,p))+[fl_])
curves(c,[('location',ls,'l'),('rotation_quaternion',[list(q) for q in qs],'r')]); cd.dof.use_dof=True; cd.dof.aperture_fstop=3.2; curves(cd,[('lens',ln,'l'),('dof.focus_distance',fo,'f')])
track['cams']=cams; track['hit']=track_hit; json.dump(track,open(f'track{FPS}.json','w'))
# ---------- рендер
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=int(os.environ.get('SPP','20')); S.cycles.use_denoising=True; S.cycles.max_bounces=3; S.cycles.diffuse_bounces=1; S.cycles.glossy_bounces=2; S.cycles.sample_clamp_indirect=3; S.cycles.use_adaptive_sampling=True
S.render.film_transparent=True; S.render.use_motion_blur=True; S.render.motion_blur_shutter=.5; S.view_settings.view_transform='Raw'; S.render.resolution_x,S.render.resolution_y=1280,720; S.render.use_persistent_data=True
S.view_layers[0].use_pass_z=True
S.render.image_settings.media_type='MULTI_LAYER_IMAGE' if hasattr(S.render.image_settings,'media_type') else None
S.render.image_settings.file_format='OPEN_EXR_MULTILAYER'; S.render.image_settings.color_depth='16'; S.render.image_settings.exr_codec='DWAA' if 'DWAA' in [e.identifier for e in S.render.image_settings.bl_rna.properties['exr_codec'].enum_items] else 'ZIP'
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE,f'cine{FPS}.blend'),compress=True); print('сцена готова')
