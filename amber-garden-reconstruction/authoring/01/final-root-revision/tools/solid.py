"""Small offline loft & sweep modeller; no runtime mesh generation."""
import numpy as np
from scipy.interpolate import CubicHermiteSpline
from chart import QA,OUT,height
import json
from functools import lru_cache

TAU=2*np.pi
X=np.array([1.,0.,0.]);Y=np.array([0.,1.,0.]);Z=np.array([0.,0.,1.])
SOIL,SLATE,WOOD,MOSS,HONEY,WATER,GLEN,CLAY,BLOOM=range(9)
rng=np.random.default_rng(85509)
def unit(v):
    v=np.asarray(v,float);return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def tri_grid(grid):
    a=grid[:-1,:-1].ravel(); b=grid[:-1,1:].ravel()
    c=grid[1:,:-1].ravel(); d=grid[1:,1:].ravel()
    return np.stack((a,b,c,b,d,c),axis=1).reshape(-1,3)
def ring_indices(n,k,step=1,axisstep=1):
    g=np.arange(n*k).reshape(n,k)
    return tri_grid(g[np.r_[0:n-1:axisstep,n-1]][:,np.r_[0:k:step,0]])
@lru_cache(maxsize=256)
def tint(rgb):return np.array([int(rgb[i:i+2],16)/255 for i in [0,2,4]])
def rgb(c):return tint(c) if isinstance(c,str) else np.asarray(c)
def floor(x,z,dy=0):return np.array([x,float(height(x,z))+dy,z])
def norm(p,idx):
    # Godot's front convention is clockwise.
    a,b,c=p[idx].transpose((1,0,2))
    n=np.cross(c-a,b-a)
    nn=np.zeros_like(p)
    for i in range(3):np.add.at(nn,idx[:,i],n)
    return unit(nn)
class Batch:
    batches=[]
    shapes={}
    def __init__(self,name,grade=0,end=0,threshold=(.017,.043),shadow=False):
        self.name=name;self.end=end;self.grade=grade;self.threshold=threshold;self.shadow=shadow
        self.n=0;self.parts=[];self.faces=[[],[],[]]
        self.batches.append(self)
    def mesh(self,points,indices,c,mode,uv=None,n=None,lod=(),hit=None):
        p=np.asarray(points,float).reshape(-1,3)
        idx=np.asarray(indices,int).reshape(-1,3)
        count=len(p)
        if n is None:n=norm(p,idx)
        if uv is None:uv=np.zeros((count,2))
        color=np.empty((count,4))
        color[:,:3]=np.clip(rgb(c),.0,1.);color[:,3]=mode/10
        self.parts.append((p,np.asarray(n).reshape(-1,3),color,np.asarray(uv).reshape(-1,2)))
        for i,k in enumerate([idx]+[(lod[min(j,len(lod)-1)] if len(lod) else idx) for j in [0,1]]):
            self.faces[i].append(np.asarray(k,dtype=int).reshape(-1,3)+self.n)
        self.n+=count
        if hit:self.collider(hit,p[idx])
    @classmethod
    def collider(cls,key,faces):
        cls.shapes.setdefault(key,[]).append(np.asarray(faces,float).reshape(-1,3,3))
    def ring(self,p,c,kind,uv=None,closed=True,hit=None,axis_reduce=True,lod=True,smooth=None):
        p=np.array(p,float);n,k,_=p.shape
        idx=ring_indices(n,k);lv=[]
        # Reduce columns and contour density at distance; preserve end loops.
        if lod and k>=6:
            for d in [2,3]:
                step=max(1,min(d,k//4))
                lv.append(ring_indices(n,k,step,(min(d,2) if axis_reduce and n>=6 else 1)))
        if np.sum(np.cross(p[1,0]-p[0,0],p[0,1]-p[0,0])*(p[0,0]-p[0].mean(axis=0)))<0:
            idx=idx[:,::-1]
            lv=[ii[:,::-1] for ii in lv]
        if closed:
            caps=[]
            for row,dy in [(0,-1),(n-1,1)]:
                v=np.arange(1,k-1)+row*k
                f=np.stack([v*0+row*k,v,v+1],axis=1)
                a,b,e=p.reshape(-1,3)[f[0]]
                direct=p[row].mean(axis=0)-p[row-dy].mean(axis=0)
                if np.cross(e-a,b-a).dot(direct)<0:f=f[:,::-1]
                caps.append(f)
            idx=np.concatenate([idx]+caps)
            lv=[np.concatenate([ii]+caps) for ii in lv]
        c=np.broadcast_to(rgb(c),(n,k,3)).reshape(-1,3)
        self.mesh(p,idx,c,kind,uv,n=smooth,lod=lv,hit=hit)
    def rock(self,base,size,color='6b796b',twist=0,n=7,crown='85a744',hull=False,kind=SLATE,slant=None,low=False):
        # Inclined sheared shelves with overhanging lips and a moss cap.
        x,h,z=size;u=np.arange(n)*(TAU/n)+rng.uniform(-.135,.135,n)
        scale=rng.uniform(.85,1.11,n)
        t=np.array([0.,.68,.93,1.] if not low else [0.,.76,1.])[:,None]
        profile=np.array([1.,1.03,.82,.57] if not low else [1.,.96,.68])[:,None]
        phi=u[None,:]+twist+t*rng.uniform(-.13,.14)
        r=scale*profile*rng.uniform(.94,1.07,phi.shape)
        bias=rng.uniform(-.18,.18,2) if slant is None else np.array(slant)
        xx=x*(np.cos(phi)*r+t*bias[0]);zz=z*(np.sin(phi)*r+t*bias[1])
        y=h*(t+(rng.uniform(-.045,.045,(1,n))+np.cos(phi)*.046)*t)
        p=np.stack([xx,y,zz],axis=2)+base
        v=rgb(color)*(rng.uniform(.82,1.11,(1,n,1))*(.67+.44*t[:,:,None]))
        if crown is not None:v[-1]=rgb(crown)*rng.uniform(.81,1.07,(n,1))
        self.ring(p,v,kind,hit=('AmberTufa' if hull else None),axis_reduce=False,lod=False)
    def stem(self,path,radii,c='805036',kind=WOOD,k=8,sub=2,key=0.,ribs=.09,hit=None,lod=True,closed=True,squash=1.):
        # Arc-length Hermite interpolation and parallel-transported cross
        # sections give a continuous grain winding around the buttress.
        p=np.asarray(path,float);ra=np.broadcast_to(radii,len(p)).astype(float)
        if sub>1 and len(p)>2:
            t=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
            d=np.gradient(p,t,axis=0)
            s=np.interp(np.arange((len(p)-1)*sub+1)/sub,np.arange(len(p)),t)
            p=CubicHermiteSpline(t,p,unit(d))(s);ra=np.interp(s,t,ra)
        n=len(p);b=unit(np.gradient(p,axis=0))
        v=np.zeros_like(b)
        v[0]=unit(np.cross(b[0],Z if abs(b[0,2])<.9 else X))
        for i in range(1,n):v[i]=unit(v[i-1]-np.dot(v[i-1],b[i])*b[i])
        w=np.cross(b,v)
        length=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))][:,None]
        angle=TAU*np.arange(k)[None,:]/k+key
        t=angle+.13*np.sin(length*.77+key)+length*.12
        furrow=np.sin(5*t+.61*length)+.51*np.sin(3*t-.25*length)
        r=ra[:,None]*(1+ribs*furrow)
        shell=p[:,None,:]+v[:,None,:]*(np.cos(t)*r)[:,:,None]+w[:,None,:]*(np.sin(t)*r*squash)[:,:,None]
        val=(1+(.085+min(.12,ribs))*furrow+.048*np.sin(length*1.63+t*2.7))[:,:,None]
        cc=rgb(c)*val
        uv=np.stack([np.broadcast_to(angle/TAU,t.shape)*3.,np.broadcast_to(length,t.shape)*.39],axis=-1)
        self.ring(shell,cc,kind,uv,closed,hit,lod=lod)
        return shell
    def berry(self,at,r,h,c='ffc864',kind=HONEY,n=5):
        a=np.arange(n)*TAU/n
        q=np.stack((np.cos(a),np.zeros(n),np.sin(a)),axis=1)
        p=[at+v*Y*h+rr*r*q for v,rr in [(-.56,.12),(-.21,1.),(.19,.88),(.7,.19)]]
        self.ring(p,c,kind,lod=False)
    def leaf(self,at,az,length,width,rise,base='598840',tip='cede6f',mode=MOSS):
        u=X*np.cos(az)+Z*np.sin(az);v=np.cross(u,Y)
        p=np.array([at,at+u*length*.34+v*width+Y*(rise*.5+length*.16),at+u*length*.43+Y*(rise*.6+length*.26),at+u*length*.4-v*width+Y*(rise*.5+length*.14),at+u*length+Y*rise])
        idx=np.array([[0,1,2],[0,2,3],[2,1,4],[3,2,4]])
        if np.cross(p[2]-p[0],p[1]-p[0])[1]<0:idx=idx[:,::-1]
        colors=[rgb(base)*.68,rgb(base),rgb(tip)*.91,rgb(base)*.94,rgb(tip)]
        self.mesh(p,idx,colors,mode,[[.5,0],[0,.4],[.5,.4],[1,.4],[.5,1]])
    def fern(self,p,r=1,k=7,a=0):
        for j in range(k):
            t=a+2.39996*j
            self.leaf(p,t,r*rng.uniform(.28,.65),r*rng.uniform(.08,.14),r*rng.uniform(.10,.51))
    @classmethod
    def write(cls):
        doc={'mesh':[],'collision':[]}
        with (QA/'bake.tmp').open('wb') as out:
            for b in cls.batches:
                if not b.parts:continue
                idx=[np.concatenate(q,axis=0) for q in b.faces]
                p,n,c,uv=(np.concatenate(q,axis=0) for q in zip(*b.parts))
                assert np.isfinite(p).all() and np.isfinite(n).all()
                n[np.linalg.norm(n,axis=1)<.01]=Y
                for a in [p,n,c,uv]:out.write(a.astype('<f4').tobytes())
                counts=[]
                for q in idx:
                    if counts and len(q)>=counts[-1]*.969:continue
                    counts.append(len(q));out.write(q.astype('<i4').tobytes())
                doc['mesh'].append(dict(name=b.name,n=len(p),tri=counts,minimum=b.grade,maximum=b.end,dist=b.threshold,shadow=b.shadow))
                print(b.name,len(p),counts)
            for name,tris in cls.shapes.items():
                soup=np.concatenate(tris)
                out.write(soup.astype('<f4').tobytes())
                doc['collision'].append(dict(name=name,n=len(soup)))
                print(name,len(soup),'physics')
        (QA/'bake.json').write_text(json.dumps(doc))
