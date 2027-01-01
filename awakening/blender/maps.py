import numpy as np, cv2, time
from scipy.spatial import cKDTree
R=4096; z=np.load('rest.npz'); co,no=z['co'],z['no']; N=len(co)
VT=[];F=[]
for l in open('pk/A/anny/data/mpfb2/3dobjs/base.obj'):
    if l.startswith('vt '): VT.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('f '):
        t=[tuple(int(q)-1 for q in p.split('/')[:2]) for p in l.split()[1:]]
        if all(a<N for a,_ in t): F.append(t)
VT=np.array(VT); np.save('faces_uv.npy',np.array([[b for _,b in (f if len(f)==4 else f+[f[-1]])] for f in F])); np.save('vt.npy',VT)
P=np.zeros((R,R,3),np.float32); Nn=np.zeros((R,R,3),np.float32); M=np.zeros((R,R),bool)
for f in F:
    for tri in ((0,1,2),(0,2,3))[:len(f)-2]:
        v=[f[i][0] for i in tri]; u=VT[[f[i][1] for i in tri]]*R; u[:,1]=R-u[:,1]
        x0,y0=np.floor(u.min(0)-1.5).astype(int); x1,y1=np.ceil(u.max(0)+1.5).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,R),min(y1,R)
        d=(u[1,0]-u[0,0])*(u[2,1]-u[0,1])-(u[2,0]-u[0,0])*(u[1,1]-u[0,1])
        if abs(d)<1e-9 or x1<=x0 or y1<=y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5)
        b=((X-u[0,0])*(u[2,1]-u[0,1])-(u[2,0]-u[0,0])*(Y-u[0,1]))/d; c=((u[1,0]-u[0,0])*(Y-u[0,1])-(X-u[0,0])*(u[1,1]-u[0,1]))/d; a=1-b-c
        e=-.12; k=(a>e)&(b>e)&(c>e)
        w=np.stack([a,b,c],-1)[k]; sub=(slice(y0,y1),slice(x0,x1))
        P[sub][k]=w@co[v]; Nn[sub][k]=w@no[v]; M[sub][k]=True
idx=np.nonzero(M); p=P[idx]; n=Nn[idx]; print('тексели',len(p),flush=True)
ax=np.abs(p[:,0]); X=ax; Z=p[:,2]; front=np.clip(-n[:,1]*3+.6,0,1); back=np.clip(n[:,1]*3+.6,0,1)
H=np.zeros(len(p),np.float32)
def smooth(pts,k=14):
    pts=np.array(pts,float)
    if len(pts)<3: return pts
    q=np.vstack([2*pts[0]-pts[1],pts,2*pts[-1]-pts[-2]]); out=[]
    for i in range(1,len(q)-2):
        for t in np.linspace(0,1,k,endpoint=False): out.append(.5*((2*q[i])+(-q[i-1]+q[i+1])*t+(2*q[i-1]-5*q[i]+4*q[i+1]-q[i+2])*t*t+(-q[i-1]+3*q[i]-3*q[i+1]+q[i+2])*t**3))
    return np.array(out+[pts[-1]])
def dist(pts,Q):
    d=np.full(len(Q),9.,np.float32)
    for a,b in zip(pts[:-1],pts[1:]):
        ab=b-a; t=np.clip(((Q-a)@ab)/max(1e-12,ab@ab),0,1); d=np.minimum(d,np.linalg.norm(Q-a-t[:,None]*ab,axis=1))
    return d
def line(pts,w,h,side='F',lim=None):
    pts=smooth(pts); m=(X>pts[:,0].min()-4*w)&(X<pts[:,0].max()+4*w)&(Z>pts[:,1].min()-4*w)&(Z<pts[:,1].max()+4*w)&((front if side=='F' else back)>0)
    if lim: m&=lim(p)
    if not m.any(): return
    d=dist(pts,np.stack([X[m],Z[m]],-1)); H[m]+=h*np.exp(-(d/w)**2)*(front if side=='F' else back)[m]
t=lambda q:np.abs(q[:,0])<.27
G=-.0045
# пресс, грудь, рёбра
line([(0,1.46),(0,1.36),(0,1.285)],.010,G*1.3); line([(0,1.28),(0,1.15),(0,1.0)],.0075,G*1.1)
line([(.004,1.292),(.05,1.272),(.11,1.279),(.17,1.308),(.222,1.352)],.009,G*1.7)
for zz,w in ((1.238,.066),(1.187,.072),(1.133,.074)): line([(.004,zz),(.03,zz+.004),(w,zz+.010)],.0075,G*1.15)
line([(.07,1.272),(.083,1.215),(.084,1.15),(.078,1.08),(.058,.99)],.009,G*1.25)
for a,b in (((.13,1.283),(.205,1.318)),((.118,1.252),(.19,1.283)),((.108,1.22),(.17,1.248)),((.1,1.188),(.15,1.21))): line([a,((a[0]+b[0])/2,(a[1]+b[1])/2-.006),b],.007,G*.95)
line([(.15,1.075),(.125,1.02),(.085,.965),(.045,.915)],.010,G*1.4)
line([(.015,1.468),(.08,1.474),(.15,1.483),(.21,1.478)],.008,.004); line([(.03,1.455),(.09,1.46),(.15,1.466)],.007,G*.7)
line([(.135,1.462),(.175,1.425),(.21,1.385),(.232,1.35)],.008,G*1.2)
for q in range(5): line([(.02,1.44-.032*q),(.09,1.43-.022*q),(.18,1.405-.012*q)],.0045,-.0011)
line([(.01,1.475),(.028,1.515),(.05,1.565),(.062,1.61)],.007,.0042); line([(.004,1.48),(.006,1.52),(.01,1.55)],.005,-.0025)
# руки
line([(.262,1.375),(.292,1.345),(.33,1.345),(.35,1.36)],.008,G*1.1); line([(.268,1.335),(.32,1.285),(.37,1.235)],.008,G*1.1); line([(.335,1.352),(.37,1.30),(.405,1.255)],.007,G*.8)
line([(.40,1.225),(.45,1.17),(.50,1.12)],.006,G*.7); line([(.425,1.245),(.47,1.19),(.52,1.135)],.006,G*.7)
line([(.235,1.462),(.262,1.425),(.29,1.385)],.006,G*.45); line([(.265,1.468),(.295,1.43),(.32,1.385)],.006,G*.45)
# спина
line([(0,1.52),(0,1.3),(0,1.02)],.011,G*1.5,'B'); line([(.035,1.49),(.05,1.42),(.045,1.33),(.02,1.22)],.010,G,'B'); line([(.07,1.40),(.12,1.375),(.19,1.385),(.23,1.40)],.009,G*1.2,'B')
line([(.08,1.36),(.11,1.31),(.17,1.30),(.21,1.325)],.010,G*1.2,'B'); line([(.03,1.2),(.07,1.25),(.13,1.27)],.009,G*.9,'B'); line([(.045,1.18),(.05,1.1),(.04,1.03)],.012,G*.9,'B')
line([(.25,1.44),(.28,1.39),(.30,1.345)],.008,G*.9,'B'); line([(.30,1.36),(.345,1.30),(.375,1.25)],.008,G,'B')
# вены
rng=np.random.default_rng(4)
def vein(pts,w=.0021,h=.0017,side='F',j=.004):
    pts=[(a+rng.normal(0,j),b+rng.normal(0,j)) for a,b in pts]; line(pts,w,h,side)
vein([(.27,1.41),(.295,1.37),(.32,1.32),(.352,1.29),(.38,1.25),(.41,1.215),(.44,1.18),(.475,1.145),(.51,1.11)]); vein([(.352,1.29),(.37,1.29),(.40,1.25),(.44,1.21),(.48,1.165)]); vein([(.41,1.215),(.43,1.17),(.47,1.12)]); vein([(.44,1.18),(.46,1.185),(.50,1.13),(.53,1.10)])
vein([(.03,1.50),(.045,1.54),(.052,1.575),(.06,1.60)],.002,.0016,j=.002); vein([(.16,1.46),(.13,1.42),(.10,1.40),(.08,1.36)],.002,.001); vein([(.07,1.06),(.09,1.02),(.085,.98),(.1,.95)],.002,.0013)
# лицо: складки ярости
f=lambda q:q[:,1]<-.08
def fl(pts,w,h): line(pts,w,h,'F',f)
fl([(.005,1.683),(.007,1.693),(.006,1.700)],.0030,-.0013); fl([(.0125,1.686),(.014,1.697),(.0145,1.703)],.0030,-.0009)
for k,zz in enumerate((1.712,1.722,1.732,1.741)): fl([(0,zz-.003),(.02,zz),(.04,zz+.0015),(.055,zz-.002)],.0030,-.0007*(1-.15*k))
fl([(.0175,1.632),(.026,1.622),(.032,1.607),(.034,1.590),(.031,1.578)],.0036,-.0026); fl([(.012,1.654),(.02,1.650),(.034,1.650),(.044,1.655)],.0018,-.0014); fl([(.013,1.650),(.024,1.643),(.038,1.645)],.0018,-.0010)
for a in range(4): fl([(.045,1.664-.003*a),(.052,1.666-.006*a),(.058,1.668-.009*a)],.0011,-.0009)
for a in range(3): fl([(.006,1.668-.004*a),(.0095,1.671-.004*a)],.0011,-.0010)
fl([(.04,1.632),(.043,1.612),(.041,1.595)],.0035,-.0016); fl([(.0,1.575),(.012,1.573),(.02,1.568)],.002,-.0012)
# поры и мелкая фактура
def noise3(q,s,seed):
    r=np.random.default_rng(seed); g=r.random((64,64,64),np.float32); u=q*s; i=np.floor(u).astype(int); w=u-i; w=w*w*(3-2*w); o=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): o=o+g[(i[:,0]+a)%64,(i[:,1]+b)%64,(i[:,2]+c)%64]*np.where(a,w[:,0],1-w[:,0])*np.where(b,w[:,1],1-w[:,1])*np.where(c,w[:,2],1-w[:,2])
    return o
H+=.0006*(noise3(p,300,1)-.5)+.0009*(noise3(p,110,2)-.5)+.0016*(noise3(p,38,3)-.5)
# трещины: границы ячеек на поверхности
def cells(n,seed,warp):
    r=np.random.default_rng(seed); s=p[r.integers(0,len(p),n)]; q=p+warp*np.stack([noise3(p,45,seed+k)-.5 for k in range(3)],-1)
    d,_=cKDTree(s).query(q,2,workers=-1); return d[:,1]-d[:,0]
e1,e2=cells(420,7,.05),cells(1500,8,.03); area=noise3(p,9,12)*.7+noise3(p,22,13)*.3
face_=np.clip((Z-1.50)/.05,0,1)*.13; area=area-face_
crack=np.exp(-(e1/.0030)**2)*np.clip((area-.50)*8,0,1)+.75*np.exp(-(e2/.0015)**2)*np.clip((area-.60)*9,0,1)
wide=np.exp(-(e1/.016)**2)*np.clip((area-.46)*6,0,1)
def out(v,name,sc,of=0):
    im=np.zeros((R,R),np.float32); im[idx]=v*sc+of; cv2.imwrite(name,np.clip(im*65535,0,65535).astype(np.uint16))
out(H,'m_height.png',1/.03,.5); out(np.clip(crack,0,1),'m_crack.png',1); out(np.clip(wide,0,1),'m_wide.png',1); out(area,'m_area.png',1)
print('готово')
