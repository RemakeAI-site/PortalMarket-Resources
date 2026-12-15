"""Generate the ID5 wear/normal/dendrite tile. No stock images or imported media.
Run using 'python authoring/frozen_materials_bake.py' in the worktree.
Raw RGBA8 (non-colour); mipmaps are generated once when this level is mounted.
"""
from pathlib import Path
import math
import numpy as np
from scipy.ndimage import gaussian_filter as blur
from scipy.spatial import cKDTree
R=Path(__file__).resolve().parents[1]
n=192
g=np.random.default_rng(815209)
Y,X=np.indices((n,n),dtype=float)
def noise(sigma):
    p=blur(g.normal(size=(n,n)),sigma,mode="wrap")
    return (p-p.mean())/p.std()
def clip(x):
    return np.clip(x,0.,1.)
def sm(x):
    t=clip(x)
    return t*t*(3.-2.*t)
def segment(array,x,y,x2,y2,radius,value,end=.23):
    # Rasterize periodic line segments with subpixel tapered ends.
    steps=max(3,int(2.*math.hypot(x2-x,y2-y)))
    rr=int(math.ceil(radius+1.))
    u=np.linspace(.0,1.,steps)
    xq=x+(x2-x)*u
    yq=y+(y2-y)*u
    for j in range(-rr,rr+1):
        for i in range(-rr,rr+1):
            ix=np.rint(xq+i).astype(int); iy=np.rint(yq+j).astype(int)
            d=np.hypot(ix-xq,iy-yq)
            w=clip(radius*(1.-(1.-end)*u)+.61-d)*value
            np.maximum.at(array,(iy%n,ix%n),w)
def ray(a,pt,az,length,r,v,end):
    tail=pt+np.array((math.cos(az),math.sin(az)))*length
    segment(a,*pt,*tail,r,v,end)
    return tail
# Directional sanding and unpainted gouges follow the wiped-down face.
coarse=noise(12.)
mottle=noise(3.2)
grain=noise(.49)
wear=noise((.52,5.7))
grit=noise(1.05)
flakes=sm((.64*mottle+.53*grit+.29*grain+.57*coarse-1.6)*2.1)
scrape=np.zeros((n,n))
for _ in range(25):
    start=g.uniform(0.,n,2)
    a=g.uniform(-.7,.7)
    for k in range(g.integers(1,5)):
        ray(scrape,start+g.uniform(-4.,4.,2),a+g.normal(0,.034),g.uniform(3.,21.),g.uniform(.24,.89),g.uniform(.63,.98),.16)
# Veined chips originate at irregular junctions in a worn enamel layer.
pts=g.uniform(0,n,(137,2))
d,_=cKDTree(pts,boxsize=n).query(np.stack([(X+1.7*noise(4.))%n,(Y+1.9*noise(4.))%n],axis=-1),k=2)
veins=sm(1.-(d[:,:,1]-d[:,:,0])*.68)*sm(.45+.56*mottle-.42*coarse+.19*grain)
scar=clip(.94*scrape+.69*flakes+.42*veins)
coat=clip(.47+.076*coarse+.073*mottle+.047*grit+.044*grain+.042*wear+.59*scar)
h=blur(.061*grit+.039*grain+.05*wear+.097*mottle-.49*scar,.43,mode="wrap")
dx=(np.roll(h,1,1)-np.roll(h,-1,1))*.83
dy=(np.roll(h,1,0)-np.roll(h,-1,0))*.83
# Lacy ice ferns. Six-fold habit locally, but irregular fronds and
# veil lengths rather than a repeating six-point snowflake stamp.
crystal=np.zeros((n,n))
def fern(p,az,length,weight,phase):
    q=p
    nseg=max(4,round(length*.31))
    for k in range(nseg):
        t=k/nseg
        a=az+.081*math.sin(phase+t*4.)+.032*g.normal()
        radius=weight*(1.-t*.71)
        q=ray(crystal,q,a,length/nseg,radius,.98-.21*t,.86)
        for side in (-1,1):
            if k>nseg-2 or g.random()<.14:continue
            u=a+side*(math.pi/3.+g.normal(0,.069))
            b=(1.-t)*length*g.uniform(.22,.49)
            ray(crystal,q,u,b,.52*radius,.88-t*.24,.18)
            if b>6.:
                for s in (.29,.54,.73):
                    ray(crystal,q+np.array((math.cos(u),math.sin(u)))*b*s,u-side*math.pi/3,b*(1.-s)*.46,.36,.83,.15)
for _ in range(31):
    p=g.uniform(0.,n,2)
    az=g.uniform(0.,math.tau)
    for j in range(g.integers(1,5)):
        fern(p,az+j*math.pi/3.,g.uniform(14.,42.),g.uniform(.58,1.),g.uniform(.0,math.tau))
for _ in range(360):
    ray(crystal,g.uniform(0.,n,2),math.pi/3.*g.integers(6)+g.normal(0.,.144),g.uniform(.94,4.),.48,g.uniform(.44,.94),.16)
rime=clip(crystal+.52*blur(crystal,1.04,mode='wrap')+.18*flakes)
tile=np.dstack((coat,.50+dx,.50+dy,rime))
tile=np.rint(clip(tile)*255.).astype('uint8')
(R/'scripts/frozen_materials_cast.bin').write_bytes(tile.tobytes())
for channel in range(4):print(channel,np.percentile(tile[:,:,channel],[0,2,25,50,75,95,98,100]))
