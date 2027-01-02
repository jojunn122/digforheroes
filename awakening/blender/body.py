import bpy, gzip, json, sys, numpy as np
from pathlib import Path
from mathutils import Vector, Matrix
D=Path('pk/A/anny/data'); T=D/'mpfb2/targets'
V=[];F=[];FG=[];g=''
for l in open(D/'mpfb2/3dobjs/base.obj'):
    if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('g '): g=l.split()[1]
    elif l.startswith('f '): F.append([int(t.split('/')[0])-1 for t in l.split()[1:]]); FG.append(g)
V=np.array(V)
def tgt(p):
    p=Path(p); f=gzip.open(p,'rt') if p.suffix=='.gz' else open(p); d=np.zeros_like(V)
    for l in f:
        s=l.split()
        if len(s)==4 and s[0].isdigit(): d[int(s[0])]=[float(x) for x in s[1:]]
    return d
def m(sub,name,k):
    p=T/sub/(name+'.target.gz')
    if not p.exists(): print('нет',name); return
    global V; V=V+tgt(p)*k
m('macrodetails','universal-male-young-maxmuscle-averageweight',1.0)
m('macrodetails','caucasian-male-young',.6); m('macrodetails','african-male-young',.4)
for sub,name,k in json.loads(Path('morph.json').read_text()): m(sub,name,k)
units={p.stem:tgt(p) for p in (D/'faceunits01/targets/faceunits').glob('*.target')}
C=lambda a: np.stack([a[...,0],-a[...,2],a[...,1]],-1)*.1
vg=json.load(open(D/'mpfb2/mesh_metadata/basemesh_vertex_groups.json'))
def rng(n): return {i for a,b in vg[n] for i in range(a,b+1)}
rig=json.load(open(D/'mpfb2/rigs/standard/rig.game_engine.json')); W=json.load(open(D/'mpfb2/rigs/standard/weights.game_engine.json'))['weights']
def pos(j):
    s=j['strategy']
    if s=='CUBE': return V[sorted(rng(j['cube_name']))].mean(0)
    if s=='MEAN': return V[j['vertex_indices']].mean(0)
    return V[j['vertex_index']]
floor=V[:13380,1].min(); V[:,1]-=floor
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
arm=bpy.data.objects.new('Rig',bpy.data.armatures.new('Rig')); S.collection.objects.link(arm); bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode='EDIT')
for k,b in rig.items():
    e=arm.data.edit_bones.new(k); e.head=C(pos(b['head'])); e.tail=C(pos(b['tail'])); e.roll=b['roll']
for k,b in rig.items():
    if b['parent']: arm.data.edit_bones[k].parent=arm.data.edit_bones[b['parent']]
bpy.ops.object.mode_set(mode='OBJECT')
def part(name,ids,smooth=2,keys=True):
    ids=sorted(ids); at={v:i for i,v in enumerate(ids)}
    fs=[[at[v] for v in f] for f in F if all(v in at for v in f)]
    me=bpy.data.meshes.new(name); me.from_pydata(C(V[ids]).tolist(),[],fs); o=bpy.data.objects.new(name,me); S.collection.objects.link(o)
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    if keys:
        o.shape_key_add(name='Basis')
        for n,d in units.items():
            dd=d[ids]
            if np.abs(dd).max()>1e-4:
                k=o.shape_key_add(name=n); k.data.foreach_set('co',C(V[ids]+dd).ravel()); k.slider_max=2; k.value=0
    for b,ws in W.items():
        l=[(at[i],w) for i,w in ws if i in at]
        if l:
            gr=o.vertex_groups.new(name=b)
            for i,w in l: gr.add([i],w,'REPLACE')
    o.parent=arm; a=o.modifiers.new('Rig','ARMATURE'); a.object=arm; a.use_deform_preserve_volume=True
    if smooth:
        s=o.modifiers.new('Sub','SUBSURF'); s.levels=1; s.render_levels=smooth
    return o
part('Body',rng('body')); part('Teeth',rng('helper-upper-teeth')|rng('helper-lower-teeth'),1); part('Eyes',rng('helper-l-eye')|rng('helper-r-eye'),1); part('Tongue',rng('helper-tongue'),1)
part('Tights',rng('helper-tights'),2,False)
bpy.ops.wm.save_as_mainfile(filepath=str(Path('body.blend').resolve()))
print('рост',V[:13380,1].max()*.1, 'кости',len(rig))
