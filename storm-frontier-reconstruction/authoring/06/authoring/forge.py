"""Small metric mesh authoring kit. All artwork is original to Portal Market.
Object space: x right, y up, z front. Coordinates are for a game, not plans.
Receives CCW oriented quads, writes Godot's CW front indices, retains creases &
continuous texture space across curve segments, exact UV2 animation tracks.
"""
from pathlib import Path
from math import sqrt,sin,cos,pi,atan2,acos
import json
import numpy as np
TAU=2*pi
BASE=Path(__file__).resolve().parents[1]
OUT=BASE/'qa'
class V(tuple):
    __slots__=()
    def __new__(cls,x=0.,y=0.,z=0.):
        return tuple.__new__(cls,(x,y,z))
    def __add__(a,b): return V(a[0]+b[0],a[1]+b[1],a[2]+b[2])
    def __sub__(a,b): return V(a[0]-b[0],a[1]-b[1],a[2]-b[2])
    def __neg__(a): return V(-a[0],-a[1],-a[2])
    def __mul__(a,k): return V(a[0]*k,a[1]*k,a[2]*k)
    __rmul__=__mul__
    def dot(a,b): return sum(x*y for x,y in zip(a,b))
    def cross(a,b): return V(a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
    def len(a): return sqrt(a.dot(a))
    def unit(a): return a*(1./max(1e-12,a.len()))
    def lerp(a,b,u): return a+(b-a)*u
    def around(a,t,axis):
        return a*cos(t)+axis.cross(a)*sin(t)+axis*(axis.dot(a)*(1-cos(t)))
    def plane(a,axis): return (a-axis*a.dot(axis)).unit()
O=V();X=V(1);Y=V(0,1);Z=V(0,0,1)
def polar(t): return X*cos(t)+Z*sin(t)
def axes(h,ref=X):
    h=h.unit()
    if abs(ref.dot(h))>.995: ref=X if abs(h.dot(X))<.8 else Y
    a=ref.plane(h)
    return a,h.cross(a),h
def bez(a,b,c,d,t):
    s=1-t
    return a*(s*s*s)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t*t*t)
def cubic(a,b,c,d,n): return [bez(a,b,c,d,i/n) for i in range(n+1)]
def steps(n): return [i/n for i in range(n+1)]
def color(h,k):
    return (*[x/255 for x in bytes.fromhex(h)],k/16.)
# Matte slate, painted alloys, nickel, copper inlays, ceramics and inserts.
SLATE=color('394455',0);ASPHALT=color('253044',0);SMOKE=color('233447',1)
INK=color('152435',1);BLUE=color('355376',1);FJORD=color('507788',1)
DARK=color('32485d',2);STEEL=color('638599',2);NICKEL=color('a0b7bc',2)
PEARL=color('c7d7d1',2);BROWN=color('814936',3);COPPER=color('cb7f4e',3)
GOLD=color('ecad61',3);PATINA=color('4e877f',3);CLAY=color('d0eae5',4)
GLAZE=color('72bbc7',4);RUBBER=color('162339',5);AMBER=color('ffb24c',6)
GLINT=color('fff2bd',6);CYAN=color('44ceff',7);LILAC=color('b998ff',7)
MINT=color('b3fcf4',7);NEBULA=color('8dcbf7',7)
def tint(c,m): return (min(c[0]*m,1.),min(c[1]*m,1.),min(c[2]*m,1.),c[3])
# Track identifiers used in the shader. Varying second UV controls length.
NO=(0.,0.)
def fx(tag,t=0.): return (float(tag),float(t))
class Part:
    def __init__(self,name,tier=0,origin=O):
        self.name=name;self.level=tier;self.origin=origin
        self.v=[]; self.ids={};self.i=[]
    def vert(self,p,n,c,uv,f):
        k=(*[round(float(x),6) for x in p-self.origin],*[round(float(x),5) for x in n],
            *c,round(uv[0],5),round(uv[1],5),round(f[0],5),round(f[1],5))
        ix=self.ids.get(k)
        if ix is None:
            ix=len(self.v);self.ids[k]=ix;self.v.append(k)
        return ix
    def surface(self,points,c,n=None,uv=None,f=NO):
        if not n:
            normal=(points[1]-points[0]).cross(points[-1]-points[0]).unit()
            n=[normal]*len(points)
        if not uv:
            d=(points[1]-points[0]).unit();v=n[0].cross(d).unit()
            uv=[((p-points[0]).dot(d),(p-points[0]).dot(v)) for p in points]
        if not isinstance(f,list): f=[f]*len(points)
        ii=[self.vert(p,h,c,u,t) for p,h,u,t in zip(points,n,uv,f)]
        for j in range(1,len(ii)-1):
            self.i += [ii[0],ii[j+1],ii[j]]
    def loft(self,center,axis,rings,mats,n=12,ref=X,phase=0,smooth=True,tag=NO,caps=True,shape=None):
        """Manufactured lathe or polygonal spread, with custom section option."""
        u,v,w=axes(axis,ref)
        if shape is None: xy=[(cos(TAU*i/n+phase),sin(TAU*i/n+phase)) for i in range(n)]
        else: xy=shape;n=len(shape);smooth=False
        radial=[u*x+v*y for x,y in xy]
        circles=[[center+d*r+w*h for d in radial] for r,h in rings]
        ru=sum(r[0] for r in rings)/len(rings)
        s=0
        for j,((r,h),(rr,hh)) in enumerate(zip(rings,rings[1:])):
            dt=sqrt((rr-r)**2+(hh-h)**2)
            assert dt>0 and min(r,rr)>0
            c=mats[j%len(mats)] if isinstance(mats,list) else mats
            aa,bb=circles[j:j+2]
            norms=[(d*(hh-h)-w*(rr-r)).unit() for d in radial] if smooth else []
            fs=[tag(h),tag(h),tag(hh),tag(hh)] if callable(tag) else tag
            for i in range(n):
                k=(i+1)%n
                nn=[norms[i],norms[k],norms[k],norms[i]] if smooth else None
                a=TAU*ru*i/n;b=TAU*ru*(i+1)/n
                self.surface([aa[i],aa[k],bb[k],bb[i]],c,n=nn,uv=[(a,s),(b,s),(b,s+dt),(a,s+dt)],f=fs)
            s+=dt
        if caps:
            for j in [0,-1]:
                a=circles[j] if j else circles[j][::-1]
                mat=mats[j] if isinstance(mats,list) else mats
                self.surface(a,mat,f=tag(rings[j][1]) if callable(tag) else tag)
    def ring(self,p,axis,r,R,h,c,n=12,ref=X,tag=NO):
        self.loft(p,axis,[(r,-h*.5),(R,-h*.5),(R,h*.5),(r,h*.5),(r,-h*.5)],c,n,ref,tag=tag,caps=False)
    def crown(self,p,axis,r,h,c,n=10,ref=X,tag=NO):
        self.loft(p,axis,[(r,-h*.5),(r,h*.5)],c,n,ref,tag=tag)
    def clip(self,p,axis,r,h,c,n=6,ref=X,tag=NO):
        self.loft(p,axis,[(r,0),(r,.78*h),(.8*r,h)],c,n,ref,smooth=False,tag=tag)
    def spar(self,a,b,width,depth,c,ref=X,tag=NO,bevel=0.,cap=True):
        """Chamfered beam with specified local width axis."""
        d=b-a;u,v,w=axes(d,ref);x=width*.5;y=depth*.5
        sec=[(-x,-y),(x,-y),(x,y),(-x,y)]
        if bevel:
            i=min(x*.7,y*.7,bevel)
            sec=[(-x+i,-y),(x-i,-y),(x,-y+i),(x,y-i),(x-i,y),(-x+i,y),(-x,y-i),(-x,-y+i)]
        aa=[a+u*x+v*y for x,y in sec];bb=[b+m-a for m in aa]
        L=d.len()
        for i in range(len(aa)):
            j=(i+1)%len(aa);s=(aa[j]-aa[i]).len()
            col=c[i%len(c)] if isinstance(c,list) else c
            self.surface([aa[i],aa[j],bb[j],bb[i]],col,uv=[(0,0),(s,0),(s,L),(0,L)],f=tag)
        if cap:
            self.surface(aa[::-1],c[0] if isinstance(c,list) else c,f=tag)
            self.surface(bb,c[-1] if isinstance(c,list) else c,f=tag)
    def panel(self,p,axis,broad,tall,d,c,ref=X,bevel=.04,tag=NO):
        self.spar(p-axis*(d*.5),p+axis*(d*.5),broad,tall,c,ref,tag,bevel)
    def pipe(self,path,r,c,n=6,ref=X,tag=NO,caps=True):
        """Parallel-transported duplex sleeve. Parametric station UV."""
        directions=[(path[min(len(path)-1,j+1)]-path[max(0,j-1)]).unit() for j in range(len(path))]
        loops=[];normals=[];prev=ref
        for i,(p,w) in enumerate(zip(path,directions)):
            u,v,w=axes(w,prev);prev=u
            normals.append([u*cos(TAU*j/n)+v*sin(TAU*j/n) for j in range(n)])
            radius=r[i] if isinstance(r,list) else r
            loops.append([p+d*radius for d in normals[-1]])
        s=0;radius=r[0] if isinstance(r,list) else r
        for i,(aa,bb) in enumerate(zip(loops,loops[1:])):
            ds=(path[i+1]-path[i]).len();na=normals[i];nb=normals[i+1]
            fs=[tag(i),tag(i),tag(i+1),tag(i+1)] if callable(tag) else tag
            for j in range(n):
                k=(j+1)%n
                a=TAU*radius*j/n;b=TAU*radius*(j+1)/n
                self.surface([aa[j],aa[k],bb[k],bb[j]],c,[na[j],na[k],nb[k],nb[j]],[(a,s),(b,s),(b,s+ds),(a,s+ds)],f=fs)
            s+=ds
        if caps:
            self.surface(loops[0][::-1],c,f=tag(0) if callable(tag) else tag)
            self.surface(loops[-1],c,f=tag(len(path)-1) if callable(tag) else tag)
    def blade(self,rows,c,tag=NO):
        """Section rails for a tapered, twisted, hard-edged forged fantasy vane.
        Each row = center, longitudinal edge-to-edge vector, transverse thickness."""
        loops=[];along=[0.]
        for i,(p,x,y) in enumerate(rows):
            if i: along.append(along[-1]+(p-rows[i-1][0]).len())
            if (x.cross(y)).dot(rows[min(i+1,len(rows)-1)][0]-rows[max(0,i-1)][0])<0: y=-y
            loops.append([p+x*a+y*b for a,b in [(-.5,0),(-.32,-.5),(.34,-.5),(.5,0),(.34,.5),(-.32,.5)]])
        for i,(a,b) in enumerate(zip(loops,loops[1:])):
            fs=[tag(i),tag(i),tag(i+1),tag(i+1)] if callable(tag) else tag
            for j in range(6):
                k=(j+1)%6;u=(a[k]-a[j]).len()
                self.surface([a[j],a[k],b[k],b[j]],c[j%len(c)],uv=[(0,along[i]),(u,along[i]),(u,along[i+1]),(0,along[i+1])],f=fs)
        self.surface(loops[0][::-1],c[0],f=tag(0) if callable(tag) else tag)
        self.surface(loops[-1],c[-1],f=tag(len(rows)-1) if callable(tag) else tag)
    def emit(self,f):
        a=np.array(self.v,dtype='<f4')
        b=np.array(self.i,dtype='<i4').reshape(-1,3)
        ia,ib,ic=a[b[:,0],:3],a[b[:,1],:3],a[b[:,2],:3]
        nn=np.cross(ic-ia,ib-ia)
        norm=np.linalg.norm(nn,axis=1)
        assert np.isfinite(a).all() and (np.linalg.norm(a[:,3:6],axis=1)>.94).all(),self.name
        assert norm.min()>1e-7,(self.name,'degenerate',ia[norm<1e-7][:4])
        for i,j in [(0,3),(3,6),(6,10),(10,12),(12,14)]: a[:,i:j].copy().tofile(f)
        b.tofile(f)
        return dict(name=self.name,tier=self.level,origin=list(self.origin),v=len(a),tri=len(b))
def write(parts,meta):
    with (OUT/'stf_power.raw').open('wb') as f: rows=[p.emit(f) for p in parts]
    (OUT/'stf_power.json').write_text(json.dumps(dict(parts=rows,meta=meta),indent=2,ensure_ascii=False))
    print('%s vertices, %s triangles across %s clusters.'%(sum(r['v'] for r in rows),sum(r['tri'] for r in rows),len(rows)))
    for row in rows: print('   %-20s%6d'%(row['name'],row['tri']))
