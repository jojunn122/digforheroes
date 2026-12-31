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

z=P1[:,2]
# рот при упрощении открыт, иначе губы слипаются перемычками
OP=D['open']*1.0+D['snarl']*.6; P2=P1+OP; hi.vertices.foreach_set('co',P2.ravel()); hi.update(); n2=arr(hi.vertices,len(P0),3,'normal')
Po,F=cut('head',z>1.520,11500); t2=cKDTree(P2); d,i=t2.query(Po,3)
# соседей берём только с той же губы: иначе точка нижней губы поедет за верхней
w=1/(d+1e-6); w/=w.sum(1,keepdims=True)
P=Po-(OP[i]*w[...,None]).sum(1); hi.vertices.foreach_set('co',P1.ravel()); hi.update()
N=(n1[i]*w[...,None]).sum(1); N/=np.linalg.norm(N,axis=1,keepdims=True); g=.60*(1+.38*(cav[i]*w).sum(1))*(.35+.65*ao(P,N,None)); g=np.clip(g,0,1); col=np.stack([g,g*.985,g*.965],1); Wt=(W[i]*w[...,None]).sum(1); mo=[]
for k in('rage','snarl','open'): dd=(D[k][i]*w[...,None]).sum(1); mo.append((C(dd),Cn(vnormals(P+dd,F)-vnormals(P,F))))
write('head',C(P),Cn(N),col,F,Wt,mo)
