"""Generate periodic tile noise channels. R: sediment, G: capillaries,
B: weathered fibre, A: microfacet relief. No third-party textures."""
import numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
from chart import OUT
rng=np.random.default_rng(95476);n=128
def field(r):
    a=gaussian_filter(rng.normal(size=(n,n)),r,mode='wrap')
    return (a-a.mean())/a.std()
def clamp(v):return np.clip(v,0,1)
y,x=np.indices((n,n))
sed=field(6)*.123+field(2)*.098+field(.64)*.114+field(.23)*.045
offset=field(7)*1.3+field(1.7)*.35
xx=x+offset;yy=y+field(4.5)*.8
pts=rng.uniform(0,n,(51,2))
d=np.sort(np.array([(np.minimum(abs(xx-u),n-abs(xx-u))**2+np.minimum(abs(yy-v),n-abs(yy-v))**2)**.5 for (u,v) in pts]),axis=0)
fracture=np.exp(-(d[1]-d[0])*1.9)*clamp(field(9)*.35+.64)
grain=map_coordinates(field((5.,.66)),[y,x+offset*1.52],order=1,mode='grid-wrap')
fibre=grain*.13+field((12.,1.35))*.075+field(.34)*.043
relief=sed*.66+fracture*.23+field(.83)*.06+clamp(field(.4)*.68-1.42)*.24
data=np.stack([.5+sed,fracture,.5+fibre,.5+relief],axis=2)
np.rint(clamp(data)*255).astype('u1').tofile(OUT/'amg_terrain_weave.bin')
