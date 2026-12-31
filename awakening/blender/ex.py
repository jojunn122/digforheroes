# Тело, штаны, чешуя, меч, земля -> сетки под Roblox + движение 60 раз в секунду
import bpy, numpy as np, cv2, json, os, sys, math, struct
from mathutils import Vector, Matrix
from scipy.spatial import cKDTree
sys.path.insert(0,'.'); import motion as MO
OUT='rbx'; os.makedirs(OUT,exist_ok=True); SC=3.2
C=lambda a: np.stack([-a[...,0],a[...,2],a[...,1]],-1)*SC      # Blender -> Roblox
Cn=lambda a: np.stack([-a[...,0],a[...,2],a[...,1]],-1)
bpy.ops.wm.open_mainfile(filepath='body.blend'); S=bpy.context.scene; O=bpy.data.objects
body=O['Body']; me=body.data; vt=np.load('vt.npy'); fu=np.load('faces_uv.npy'); uv=me.uv_layers.new(name='UV'); flat=[]
for p,q in zip(me.polygons,fu): flat+=[vt[q[i]] for i in range(p.loop_total)]
uv.data.foreach_set('uv',np.array(flat).ravel())
bones=[b.name for b in O['Rig'].data.bones]; rest={x.name:(x.parent.name if x.parent else None,np.array(x.matrix_local),np.array(x.head_local),np.array(x.tail_local)) for x in O['Rig'].data.bones}
arr=lambda o,a,n,at: (lambda z:(o.foreach_get(at,z),z.reshape(-1,n))[1])(np.zeros(a*n))
def ev(ob,lv):
    for m in ob.modifiers:
        if m.type=='ARMATURE': m.show_viewport=False
        if m.type=='SUBSURF': m.levels=lv
    bpy.context.view_layer.update(); e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); return bpy.data.meshes.new_from_object(e)
ex=dict(rage=dict(browDownLeft=.95,browDownRight=.95,eyeSquintLeft=.35,eyeSquintRight=.35,mouthFrownLeft=.3,mouthFrownRight=.3,jawForward=.25),snarl=dict(cheekSquintLeft=.7,cheekSquintRight=.7,noseSneerLeft=.95,noseSneerRight=.95,mouthUpperUpLeft=.8,mouthUpperUpRight=.8,mouthLowerDownLeft=.85,mouthLowerDownRight=.85,mouthStretchLeft=.45,mouthStretchRight=.45),open=dict(jawOpen=.95))
def morphs(ob,lv):
    kb=ob.data.shape_keys.key_blocks; out={}
    base=ev(ob,lv); b=arr(base.vertices,len(base.vertices),3,'co')
    for g,d in ex.items():
        for k,v in d.items():
            if k in kb: kb[k].value=v
        m=ev(ob,lv); out[g]=arr(m.vertices,len(m.vertices),3,'co')-b
        for k in d:
            if k in kb: kb[k].value=0
    return base,b,out
LV=2; hi,P0,D=morphs(body,LV); print('высокая',len(hi.vertices),flush=True)
L=np.zeros(len(hi.loops),int); hi.loops.foreach_get('vertex_index',L); U=arr(hi.uv_layers['UV'].data,len(hi.loops),2,'uv'); vuv=np.zeros((len(P0),2)); vuv[L]=U
H=cv2.imread('m_height.png',-1).astype(np.float32)/65535; CR=cv2.imread('m_crack.png',-1).astype(np.float32)/65535
def samp(im,uv):
    R=im.shape[0]; n=len(uv); w=1024; h=(n+w-1)//w; x=np.zeros(w*h,np.float32); y=x.copy(); x[:n]=uv[:,0]*R-.5; y[:n]=R-uv[:,1]*R-.5; return cv2.remap(im,x.reshape(h,w),y.reshape(h,w),cv2.INTER_LINEAR).ravel()[:n]
Nn=arr(hi.vertices,len(P0),3,'normal'); hs=samp(cv2.GaussianBlur(H,(0,0),1.6),vuv); h=(hs-.5)*.03; crk=samp(cv2.GaussianBlur(CR,(0,0),2.),vuv)
P1=P0+Nn*(h*1.25)[:,None]; hi.vertices.foreach_set('co',P1.ravel()); hi.update()
# впадины темнее, выпуклости светлее: рельеф читается и без текстуры
big=samp(cv2.GaussianBlur(H,(0,0),14),vuv); cav=np.clip((hs-big)*14,-1,1)
W=np.zeros((len(P0),len(bones)),np.float32); src=ev(body,LV); vg={g.index:g.name for g in body.vertex_groups}
for v in src.vertices:
    for g in v.groups: W[v.index,bones.index(vg[g.group])]=g.weight
W/=np.maximum(1e-6,W.sum(1,keepdims=True)); tree=cKDTree(P1); n1=arr(hi.vertices,len(P0),3,'normal')
def ao(P,N,scene): # рассеянная тень лучами
    from mathutils.bvhtree import BVHTree
    t=BVHTree.FromPolygons([tuple(p) for p in P1],[tuple(p.vertices) for p in hi.polygons]); r=np.random.default_rng(1); dirs=r.normal(0,1,(40,3)); dirs/=np.linalg.norm(dirs,axis=1,keepdims=True); o=[]
    for p,n in zip(P,N):
        k=0
        for d in dirs:
            d=d if d@n>0 else -d; 
            if t.ray_cast(Vector(p+n*.004),Vector(d),.22)[0] is not None: k+=1
        o.append(1-k/len(dirs))
    return np.array(o)
def cut(name,keep,tris,extra=None,inflate=0,mats=None):
    import bmesh
    m=hi.copy(); ob=bpy.data.objects.new(name,m); S.collection.objects.link(ob); bm=bmesh.new(); bm.from_mesh(m); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not keep[v.index]],context='VERTS'); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(m); bm.free(); d=ob.modifiers.new('d','DECIMATE'); d.ratio=min(1,tris/max(1,len(m.polygons))); e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=bpy.data.meshes.new_from_object(e); P=arr(q.vertices,len(q.vertices),3,'co'); F=np.array([list(p.vertices) for p in q.polygons]); return P,F
def lookup(P): d,i=tree.query(P,3); w=1/(d+1e-6); w/=w.sum(1,keepdims=True); return i,w
def write(name,P,N,col,F,Wt=None,morph=None):
    mn,mx=P.min(0),P.max(0); mid=(mn+mx)/2; half=np.maximum((mx-mn)/2,1e-4); f=open(f'{OUT}/{name}.bin','wb')
    f.write(struct.pack('<IIII',len(P),len(F),len(bones) if Wt is not None else 0,len(morph) if morph else 0)); f.write(struct.pack('<6f',*mid,*half)); f.write(np.round((P-mid)/half*32767).astype('<i2').tobytes()); f.write(np.round(N*127).astype('i1').tobytes()); f.write(np.clip(np.round(col*255),0,255).astype('u1').tobytes()); f.write(F.astype('<u2').tobytes())
    if Wt is not None:
        o=np.argsort(-Wt,1)[:,:4]; w=np.take_along_axis(Wt,o,1); w/=w.sum(1,keepdims=True); f.write(o.astype('u1').tobytes()); f.write(np.round(w*255).astype('u1').tobytes())
    if morph:
        for mo,mn_ in morph: k=max(1e-6,np.abs(mo).max()); f.write(struct.pack('<f',k)); f.write(np.round(mo/k*32767).astype('<i2').tobytes()); f.write(np.clip(np.round(mn_*64),-127,127).astype('i1').tobytes())
    f.close(); print(name,len(P),len(F),os.path.getsize(f'{OUT}/{name}.bin')//1024,'КБ',flush=True)
def vnormals(P,F):
    a=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); n=np.zeros_like(P)
    for k in range(3): np.add.at(n,F[:,k],a)
    return n/np.maximum(1e-12,np.linalg.norm(n,axis=1,keepdims=True))
def bodypart(name,keep,tris,morph=False):
    P,F=cut(name,keep,tris); i,w=lookup(P); N=(n1[i]*w[...,None]).sum(1); N/=np.linalg.norm(N,axis=1,keepdims=True); g=.60*(1+.38*(cav[i]*w).sum(1))*(.35+.65*ao(P,N,None)); g=np.clip(g,0,1); col=np.stack([g,g*.985,g*.965],1); Wt=(W[i]*w[...,None]).sum(1); mo=None
    if morph:
        mo=[]
        for k in('rage','snarl','open'): d=(D[k][i]*w[...,None]).sum(1); mo.append((C(d),Cn(vnormals(P+d,F)-vnormals(P,F))))
    write(name,C(P),Cn(N),col,F,Wt,mo); return P,F
z=P1[:,2]; arm=np.abs(P1[:,0])>.24
bodypart('head',z>1.520,11500,True); bodypart('torso',(z>.985)&(z<1.532),19600); bodypart('feet',z<.24,2600)
# трещины: полоски поверх кожи, светятся сами
keep=(crk>.33)&(z>.99); n_=P1+n1*.0022; hi.vertices.foreach_set('co',n_.ravel()); hi.update(); P,F=cut('cr',keep,15500); i,w=lookup(P); N=(n1[i]*w[...,None]).sum(1); N/=np.linalg.norm(N,axis=1,keepdims=True); k=np.clip(((crk[i]*w).sum(1)-.3)*1.6,0,1); write('cracks',C(P),Cn(N),np.stack([np.ones_like(k),.10+.75*k**2,.07+.60*k**2],1),F,(W[i]*w[...,None]).sum(1))
hi.vertices.foreach_set('co',P1.ravel()); hi.update()
def plain(ob,lv,name,colf,weights=True,morph=False):
    if morph: m,P,Dm=morphs(ob,lv)
    else: m=ev(ob,lv); P=arr(m.vertices,len(m.vertices),3,'co')
    F=[]; 
    for p in m.polygons: v=list(p.vertices); F+=[(v[0],v[j],v[j+1]) for j in range(1,len(v)-1)]
    F=np.array(F); N=arr(m.vertices,len(P),3,'normal'); Wt=np.zeros((len(P),len(bones)),np.float32); vg={g.index:g.name for g in ob.vertex_groups}
    for v in m.vertices:
        for g in v.groups:
            if vg[g.group] in bones: Wt[v.index,bones.index(vg[g.group])]=g.weight
    Wt/=np.maximum(1e-6,Wt.sum(1,keepdims=True)); write(name,C(P),Cn(N),colf(P,N),F,Wt,[(C(Dm[k]),np.zeros_like(P)) for k in('rage','snarl','open')] if morph else None)
flatc=lambda c:(lambda P,N:np.tile(np.array(c,float),(len(P),1)))
plain(O['Teeth'],0,'teeth',flatc((.86,.82,.72)),morph=True); plain(O['Tongue'],0,'tongue',flatc((.42,.14,.14)),morph=True); plain(O['Eyes'],1,'eyes',flatc((1,1,1)))
json.dump(dict(bones=bones,heads=[C(rest[b][2]).tolist() for b in bones]),open(f'{OUT}/rig.json','w'))
# штаны, пояс, чешуя, меч, земля из готовой сцены
bpy.ops.wm.open_mainfile(filepath='cine60.blend'); S=bpy.context.scene; O=bpy.data.objects
def evs(o):
    for m in o.modifiers:
        if m.type=='ARMATURE': m.show_viewport=False
    bpy.context.view_layer.update(); return bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
for m in O['Tights'].modifiers:
    if m.type=='SOLIDIFY': m.show_viewport=False
def fold(P,N): a=np.arctan2(P[:,1],np.abs(P[:,0])-.13); g=.17+.05*np.sin(P[:,2]*42+a*3)+.03*np.sin(P[:,2]*90+a*7); return np.stack([g,g,g*1.08],1)
plain(O['Tights'],1,'pants',fold)
for k in range(3): plain(O[f'Belt{k}'],0,f'belt{k}',flatc((.55,.53,.49)))
def one(o,name,colf):
    m=evs(o); P=arr(m.vertices,len(m.vertices),3,'co'); F=[]
    for p in m.polygons: v=list(p.vertices); F+=[(v[0],v[j],v[j+1]) for j in range(1,len(v)-1)]
    F=np.array(F); # грани с острыми рёбрами: у каждой свои вершины
    Q=P[F].reshape(-1,3); G=np.arange(len(Q)).reshape(-1,3); fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); fn/=np.maximum(1e-12,np.linalg.norm(fn,axis=1,keepdims=True)); vn=vnormals(P,F)[F].reshape(-1,3); fr=np.repeat(fn,3,0); N=np.where(((vn*fr).sum(1)>.80)[:,None],vn,fr); write(name,C(Q),Cn(N),colf(Q,N),G)
one(O['Blade'],'blade',lambda P,N:(lambda g:np.stack([g,g*.98,g],1))(np.clip(.62+.22*(P[:,2]<-.07)-.12*(np.sin(P[:,1]*37)*np.sin(P[:,2]*61+P[:,1]*20)>.4),0,1)))
for a in('GripM','Pom','Gu'): one(O[a],a.lower(),flatc((.16,.14,.14)))
rk=lambda P,N:(lambda g:np.stack([g,g*.94,g*.92],1))(np.clip(.34+.22*np.sin(P[:,0]*210+P[:,1]*70)*np.sin(P[:,1]*160+P[:,2]*90)+.2*(P[:,1]>.07),.08,.8))
LG=json.load(open('log.json')); V={}; vl=[]
dims=lambda o:np.ptp(arr(o.data.vertices,len(o.data.vertices),3,'co'),axis=0)
st_=[]
for d in LG['stick']:
    o=O[d['n']]; kind,nv=('plate',6) if d['n'][0]=='P' else ('horn',3); key=f"{kind}{int(d['n'][1:])%nv}"
    if key not in V: V[key]=dims(o); one(o,key,rk)
    st_.append(dict(v=key,s=(dims(o)/V[key]).round(3).tolist(),b=d['bone'],m=np.round(d['m'],5).tolist(),t0=round(d['t0'],3),g=d['grow']))
gnd=lambda P,N:(lambda g:np.stack([g,g*.985,g*.97],1))(np.clip(.36+.10*np.sin(P[:,0]*9+np.sin(P[:,1]*7)*2)+.07*np.sin(P[:,0]*31+P[:,1]*23)+.12*(N[:,2]>.6)-.10*(N[:,2]<.2),.05,.9))
far=[]; pl=[]; mv={d['n']:d for d in LG['plates']}
import re
def geo(o): m=o.data; P=arr(m.vertices,len(m.vertices),3,'co'); F=[]; [F.extend([(p.vertices[0],p.vertices[j],p.vertices[j+1]) for j in range(1,len(p.vertices)-1)]) for p in m.polygons]; return P,np.array(F)
S.frame_set(1)
def sharp(P,F): Q=P[F].reshape(-1,3); fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); fn/=np.maximum(1e-12,np.linalg.norm(fn,axis=1,keepdims=True)); return Q,np.repeat(fn,3,0),np.arange(len(Q)).reshape(-1,3)
def batch(name,obs,col,mxt=19000):
    k=0; buf=[[],[],[],0]
    def fl():
        nonlocal k,buf
        if buf[3]: P=np.concatenate(buf[0]); N=np.concatenate(buf[1]); write(f'{name}{k}',C(P),Cn(N),col(P,N),np.concatenate(buf[2]))
        k+=1; buf=[[],[],[],0]
    for o in obs:
        P,F=geo(o); M=np.array(o.matrix_world); Q,N,Gx=sharp(P@M[:3,:3].T+M[:3,3],F)
        if buf[3]+len(F)>mxt: fl()
        off=sum(len(x) for x in buf[0]); buf[0].append(Q); buf[1].append(N); buf[2].append(Gx+off); buf[3]+=len(F)
    fl(); return k
gs=[o for o in O if re.fullmatch(r'G\d+',o.name)]; cnt={}
cnt['far']=batch('far',[o for o in gs if o.name not in mv],gnd)
# подвижные плиты: каждая в своих осях, все в одном файле подряд
i0=0
for o in gs:
    if o.name in mv:
        P,F=geo(o); Q,N,Gx=sharp(P,F); w_=np.array(mv[o.name]['base']); write(f'mv{i0}',C(Q),Cn(N),gnd(Q+w_,N),Gx); d=mv[o.name]; pl.append({k:(np.round(v,4).tolist() if not isinstance(v,(bool,str)) else v) for k,v in d.items() if k!='n'}); i0+=1
bs=[o for o in O if re.fullmatch(r'B\d+',o.name)]; cnt['rocks']=batch('rocks',bs,gnd); cnt['tower']=batch('tower',[o for o in O if o.name.startswith('Tw')],lambda P,N:gnd(P,N)*.55)
for k in range(5): one(O[f'D22_{k}'],f'deb{k}',gnd); 
ld=O['Land']; P,F=geo(ld); r_=np.hypot(P[:,0],P[:,1]); write('land',C(P),Cn(arr(ld.data.vertices,len(P),3,'normal')),gnd(P*np.array([.25,.25,1]),arr(ld.data.vertices,len(P),3,'normal'))*(.75-.45*np.clip((P[:,2]-1)/9,0,1))[:,None],F)
B=MO.Body(rest); tr=json.load(open('track60.json')); n=600; Dq=np.zeros((n,len(bones),4)); Dp=np.zeros((n,len(bones),3)); Mx=np.array([[-1,0,0],[0,0,1],[0,1,0.]])
sw=np.zeros((n,7)); cams=np.zeros((n,8)); last=None
def q_(R,pr): q=Matrix(R).to_quaternion(); q=np.array(q); return -q if pr is not None and q@pr<0 else q
for i in range(n):
    W_=B.solve(i/60)
    for j,b in enumerate(bones): Dq[i,j]=q_(Mx@W_[b][1]@Mx.T,Dq[i-1,j] if i else None); Dp[i,j]=C(W_[b][2])
    hp,d,e=B.sword; M=np.stack([np.cross(d,-e),d,-e],1); sw[i,:3]=C(hp); sw[i,3:]=q_(Mx@M@Mx.T,sw[i-1,3:] if i else None)
    c=np.array(tr['cams'][i]); cams[i,:3]=C(c[9:12]); cams[i,3:7]=q_(Mx@c[:9].reshape(3,3),cams[i-1,3:7] if i else None); cams[i,7]=2*np.degrees(np.arctan(36*9/16/2/c[12]))
open(f'{OUT}/track.bin','wb').write(struct.pack('<II',n,len(bones))+np.round(np.concatenate([Dq*32767,Dp/16*32767],2)).astype('<i2').tobytes()+sw.astype('<f4').tobytes()+cams.astype('<f4').tobytes())
fc=np.array([[MO.face[k](i/60) for k in('rage','snarl','open','eye')]+[MO.wake(i/60),MO.fire(i/60)] for i in range(n)]).round(4)
json.dump(dict(stick=st_,plates=pl,debris=[{k:np.round(v,4).tolist() for k,v in d.items()} for d in LG['debris']],cnt=cnt,hit=C(np.array([*tr['hit'],0.])).tolist(),bolts=json.load(open('bolts.json')),face=fc.tolist(),scale=SC),open(f'{OUT}/show.json','w'))
print('готово',i0,cnt)
