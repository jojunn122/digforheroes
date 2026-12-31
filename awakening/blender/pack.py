# Готовые сетки rbx/*.bin + небо и паутина -> куски base64 для Roblox (StringValue не длиннее 200 000 знаков)
import numpy as np, struct, os, json, base64, glob, sys
from scipy.spatial import Voronoi
SC=3.2; I='rbx/'; OUT='/home/user/digforheroes/awakening/data/'; GAME='game' in sys.argv
if GAME: OUT='/home/user/digforheroes/assets/reckon/'
def read(f):
    b=open(f,'rb').read(); nv,nf,nb,nm=struct.unpack_from('<IIII',b,0); at=16+24; head=b[16:40]; mid=np.frombuffer(b,'<f4',3,16); half=np.frombuffer(b,'<f4',3,28)
    P=np.frombuffer(b,'<i2',nv*3,at).reshape(-1,3)/32767*half+mid; at+=nv*6; N=np.frombuffer(b,'i1',nv*3,at).reshape(-1,3)/127; at+=nv*3; C=np.frombuffer(b,'u1',nv*3,at).reshape(-1,3)/255; at+=nv*3; F=np.frombuffer(b,'<u2',nf*3,at).reshape(-1,3); at+=nf*6; return P,N,C,F,b[at:],nb,nm
def enc(P,N,C,F,tail=b'',nb=0,nm=0):
    mn,mx=P.min(0),P.max(0); mid=(mn+mx)/2; half=np.maximum((mx-mn)/2,1e-3); seq=len(F)*3==len(P) and (F.ravel()==np.arange(len(P))).all()
    N=N/np.maximum(1e-9,np.linalg.norm(N,axis=1,keepdims=True)); assert len(F)<=20000 and len(P)<=60000,(len(F),len(P))
    fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); fn/=np.maximum(1e-12,np.linalg.norm(fn,axis=1,keepdims=True)); flat=GAME and seq and not nb and np.median((np.repeat(fn,3,0)*N).sum(1))>.99 and ((np.repeat(fn,3,0)*N).sum(1)>.97).mean()>.98
    return struct.pack('<IIII',len(P),len(F)|(1<<31 if seq else 0)|(1<<30 if flat else 0),nb,nm)+struct.pack('<6f',*mid,*half)+np.round((P-mid)/half*32767).astype('<i2').tobytes()+(b'' if flat else np.round(N*127).astype('i1').tobytes())+np.clip(np.round(C*255),0,255).astype('u1').tobytes()+(b'' if seq else F.astype('<u2').tobytes())+tail
D={}; HAND=1.5
for f in sorted(glob.glob(I+'*.bin')):
    n=os.path.basename(f)[:-4]
    if n in('track','land'): continue
    if GAME and not n.startswith(('far','rocks','tower','mv','deb')): continue
    P,N,C,F,t,nb,nm=read(f)
    if n=='cracks': # на пальцах трещин нет: там они сливались в пятно; цвет краснее
        C=C*[1,.42,.45]; F=F[(np.abs(P[F][...,0]).max(1)<HAND)]
    D[n]=enc(P,N,C,F,t,nb,nm)
# клинок: мельче и с выщербинами, царапинами и светлой кромкой
if GAME: # дальняя земля мелкими кусками: игра собирает их по одному, без рывков
    lands=[]
    for n in [n for n in D if n.startswith('far')]:
        P,N,C,F,*_=read(I+n+'.bin'); del D[n]
        for a in range(0,len(F),4500): G=F[a:a+4500]; q=G.ravel(); lands.append(f'{n}_{a}'); D[lands[-1]]=enc(P[q],N[q],C[q],np.arange(len(q)).reshape(-1,3))
P,N,C,F,*_=read(I+'blade.bin'); Q=P[F]; NN=N[F]
for _ in range(3): m=(Q+np.roll(Q,-1,1))/2; mn=(NN+np.roll(NN,-1,1))/2; Q=np.concatenate([np.stack([Q[:,0],m[:,0],m[:,2]],1),np.stack([m[:,0],Q[:,1],m[:,1]],1),np.stack([m[:,2],m[:,1],Q[:,2]],1),m]); NN=np.concatenate([np.stack([NN[:,0],mn[:,0],mn[:,2]],1),np.stack([mn[:,0],NN[:,1],mn[:,1]],1),np.stack([mn[:,2],mn[:,1],NN[:,2]],1),mn])
print('клинок',len(Q)); B_=dict(Q=Q.reshape(-1,3),N=NN.reshape(-1,3))
P,N,C,F,*_=read(I+'land.bin'); c=P[F].mean(1); k=0
for s in(0,1): # пополам: в одной сетке не больше 20 000 треугольников
    G=F[(c[:,2]>0)==s]; u,ix=np.unique(G,return_inverse=True); D[f'land{s}']=enc(P[u],N[u],C[u],ix.reshape(-1,3))
# ---------- небо: тёмные рваные тучи. Подробно там, куда смотрит камера
def vnoise(x,y,z,seed=0):
    def h(i,j,k): n=(i*374761393+j*668265263+k*2147483647+seed*974711)&0xffffffff; n=((n^(n>>13))*1274126177)&0xffffffff; return ((n^(n>>16))&0xffff)/65535.
    X,Y,Z=[np.floor(a).astype(np.int64) for a in(x,y,z)]; f=[a-np.floor(a) for a in(x,y,z)]; f=[a*a*a*(a*(a*6-15)+10) for a in f]; o=0
    for i in(0,1):
        for j in(0,1):
            for l in(0,1): o=o+h(X+i,Y+j,Z+l)*(f[0] if i else 1-f[0])*(f[1] if j else 1-f[1])*(f[2] if l else 1-f[2])
    return o
def fbm(p,s,o=6,seed=0,rid=False):
    v=0;a=.5;w=0
    for i in range(o):
        n=vnoise(p[...,0]*s,p[...,1]*s,p[...,2]*s,seed+i)
        if rid: n=1-abs(2*n-1)
        v=v+a*n; w+=a; a*=.52; s*=2.07
    return v/w
ss=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
R=950.
def dome(name,az,el):
    A,E=np.meshgrid(az,el); d=np.stack([np.sin(A)*np.cos(E),np.sin(E),np.cos(A)*np.cos(E)],-1); P=d*R
    # тучи лежат плоско: чем ниже к горизонту, тем сильнее сжаты
    q=np.stack([d[...,0]*1.,d[...,1]*2.6,d[...,2]*1.],-1); w=np.stack([fbm(q+9.1,2.2,4,3),fbm(q+4.7,2.2,4,5),fbm(q+1.3,2.2,4,7)],-1)-.5; q2=q+w*.75
    n=fbm(q2,2.4,7,11); r=fbm(q2*1.1,4.2,6,31,True); c_=ss(.32,.70,n*.72+r*.30); lum=.055+.26*c_**1.7+.10*ss(.62,.9,r)*c_
    hor=ss(.30,0,E)*.10; lum=lum*(.55+.45*ss(-.02,.35,E))+hor*.55*(.6+.8*n); g=lum[...,None]*np.array([.80,1.0,1.04])
    # красные тучи: светятся снизу и рваными просветами
    e=ss(.40,.74,fbm(q2+3,3.1,7,51)*.6+r*.42); back=np.exp(-((A-0.05)/1.25)**2)+.75*np.exp(-((np.abs(A)-1.75)/.7)**2); hot=e**2.1*(.35+.9*np.exp(-((E-.20)/.24)**2))*np.clip(back,.25,1.2)
    rd=np.stack([.075+.62*hot,.028+.13*hot**1.5,.034+.15*hot**1.5],-1)*(.55+.6*c_)[...,None]; rd=np.clip(rd,0,1)
    m,k=len(el),len(az); i=np.arange(m-1)[:,None]*k+np.arange(k-1)[None]; i=i.ravel(); F=np.concatenate([np.stack([i,i+1,i+k+1],1),np.stack([i,i+k+1,i+k],1)])
    PP=P.reshape(-1,3); nn=np.cross(PP[F[0,1]]-PP[F[0,0]],PP[F[0,2]]-PP[F[0,0]]); F=F[:,::-1] if nn@PP[F[0,0]]>0 else F
    D['sky_'+name]=enc(PP,-d.reshape(-1,3),g.reshape(-1,3),F); D['red_'+name]=enc(PP*.985,-d.reshape(-1,3),rd.reshape(-1,3),F); print(name,len(F))
rad=np.radians
dome('a',np.linspace(rad(-48),rad(2),126),np.linspace(rad(-4),rad(26),78)); dome('b',np.linspace(rad(2),rad(52),126),np.linspace(rad(-4),rad(26),78))
dome('c',np.linspace(rad(-48),rad(52),130),np.linspace(rad(26),rad(62),46)); dome('d',np.linspace(rad(-150),rad(-48),140),np.linspace(rad(-4),rad(62),66)); dome('e',np.linspace(rad(52),rad(210),90),np.linspace(rad(-4),rad(62),34)); dome('f',np.linspace(-np.pi,np.pi,60),np.linspace(rad(62),rad(90),10))
q=B_['Q']; g=.56+.05*(fbm(q*[1,1,.25],3.2,5,71)-.5)*2+.07*(fbm(q*[1,8,.8],2.,3,73)-.5)*2; cr=fbm(q,2.1,6,77,True); g-=.30*ss(.80,.90,cr); g-=.05*ss(.62,.75,fbm(q,7.,3,79)); g+=.26*ss(-.24,-.36,q[:,1]); D['blade']=enc(q,B_['N'],np.clip(g,.06,.95)[:,None]*np.array([1,.97,.97]),np.arange(len(q)).reshape(-1,3))
# ---------- паутина за головой: чёрная плёнка с дырами, край дыр горит
def field(f,x0,x1,n,cols,level=0.):
    g=np.linspace(x0,x1,n); X,Y=np.meshgrid(g,g); Z=f(X,Y); V=[];key={};F=[]
    def vert(a,b):
        k_=(min(a,b),max(a,b))
        if k_ in key: return key[k_]
        (i,j),(p,q)=k_; za,zb=Z[i,j],Z[p,q]; u=0 if a==b else (level-za)/(zb-za); V.append((X[i,j]+(X[p,q]-X[i,j])*u,Y[i,j]+(Y[p,q]-Y[i,j])*u)); key[k_]=len(V)-1; return key[k_]
    for i in range(n-1):
        for j in range(n-1):
            for tri in(((i,j),(i,j+1),(i+1,j+1)),((i,j),(i+1,j+1),(i+1,j))):
                poly=[]
                for a in range(3):
                    A_,B_=tri[a],tri[(a+1)%3]; ia,ib=Z[A_]>=level,Z[B_]>=level
                    if ia: poly.append(vert(A_,A_))
                    if ia!=ib: poly.append(vert(A_,B_))
                for a in range(1,len(poly)-1): F.append((poly[0],poly[a],poly[a+1]))
    V=np.array(V); F=np.array(F); return V,F
rng=np.random.default_rng(4); pts=[]
for ring,(r,m) in enumerate(((.18,3),(.52,9),(.86,14),(1.25,19),(1.72,23),(2.3,26),(3.,29),(3.7,31))): a=np.arange(m)/m*2*np.pi+rng.uniform(0,1); pts+=list(np.stack([np.cos(a)*r,np.sin(a)*r],1)+rng.normal(0,.05+.05*r,(m,2)))
pts=np.array(pts)
def web(X,Y,grow=0.):
    d=np.sqrt((X[...,None]-pts[:,0])**2+(Y[...,None]-pts[:,1])**2); d.sort(-1); r=np.hypot(X,Y); edge=(d[...,1]-d[...,0])*.5; tri=(d[...,2]-d[...,0])*.5; a=np.arctan2(Y,X)
    w=(.022+.06*np.exp(-(tri/.10)**2)+.012*np.sin(X*9+Y*7))*(1-ss(1.6,3.1+.5*np.sin(a*5)+.3*np.sin(a*11),r))*(.55+.6*ss(.25,1.,r)); return np.where(r<.34,-1,w+grow-edge-.012)
def flat(name,gr,n,colf,z=0.):
    V,F=field(lambda X,Y:web(X,Y,gr),-3.4,3.4,n,None); P=np.stack([V[:,0],V[:,1],np.full(len(V),z)],1); F=np.concatenate([F,F[:,::-1]]) ; print(name,len(V),len(F)); D[name]=enc(P,np.tile([0,0,-1.],(len(P),1)),colf(V),F)
flat('web',0,112,lambda V:np.tile([.03,.008,.012],(len(V),1))); flat('webglow',.5,60,lambda V:(lambda r:np.stack([np.ones_like(r),.12+.25*np.exp(-r),.14+.2*np.exp(-r)],1))(np.hypot(V[:,0],V[:,1])))
# ---------- движение и числа сцены
s=json.load(open(I+'show.json'))
if GAME: s={k:s[k] for k in('plates','debris','bolts','face','hit','scale')}; s['lands']=['land0','land1','rocks0','tower0']+lands; del D['blade']
else: D['track']=open(I+'track.bin','rb').read(); s['rig']=json.load(open(I+'rig.json'))
D['show']=json.dumps(s,separators=(',',':')).encode()
idx={};blob=b''
for k,v in D.items(): idx[k]=[len(blob),len(v)]; blob+=v+b'\0'*(-len(v)%4)
h=json.dumps(idx,separators=(',',':')).encode(); blob=struct.pack('<II',len(h),len(blob))+h+blob
for f in glob.glob(OUT+'*'): os.remove(f)
CH=142500; n=0
for i in range(0,len(blob),CH): open(f'{OUT}d{n:03d}.txt','w').write(base64.b64encode(blob[i:i+CH]).decode()); n+=1
print('кусков',n,'МБ',len(blob)/1e6)
