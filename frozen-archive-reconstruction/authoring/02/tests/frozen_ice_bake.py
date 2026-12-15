"""Generate numeric masks for Portal Market's ice shaders (no third-party assets).
Run in the isolated project's root, then run tests/frozen_ice_store.gd via Godot.
R = fracture line opacity. G = trapped air. B = bronze relic. A = light windows.
The grain tile holds rolling cloud density, craze, definition and granular normal.
"""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi

rng = np.random.default_rng(515081)
out = Path("tmp")
out.mkdir(exist_ok=True)

def unit(t): return np.clip(t, 0., 1.)
def sq(t): return t * t

def grid(n):
    z,x = np.indices((n,n),dtype=np.float32)
    return (x + .5)/n, (z + .5)/n

def field(n, k, ratio=1):
    cloud = rng.standard_normal((round(k*ratio), k))
    return ndi.zoom(cloud, np.array([n,n])/cloud.shape, mode='grid-wrap',grid_mode=True,order=3).astype(np.float32)

def dump(title,*layers):
    packed = (unit(np.stack(layers,axis=2))*255 + .5).astype('uint8')
    (out / f"frozen_ice_{title}.raw").write_bytes(packed.tobytes())

def noise_tile(n=192):
    u,v = grid(n)
    cloud = field(n,4)*.68 + field(n,9)*.26 + field(n,17)*.18 + field(n,35)*.11 + field(n,71)*.05
    # Soft cellular faults: differences of nearest and second nearest cells.
    x = u + cloud*.014
    y = v + field(n,9)*.007
    xy = np.array([x,y],dtype=np.float32)
    cells = rng.random((29,2,1,1))
    d = abs(cells-xy)
    d = np.sqrt(np.sum(sq(np.minimum(d,1-d)),axis=1))
    ds = np.partition(d, 1, axis=0)
    seam = unit(1.-(ds[1]-ds[0])*(90.+22.*cloud))
    seam *= unit(.60+field(n,11)*.34)
    powder = rng.standard_normal((n,n))
    depth = .50+.30*field(n,13) + .09*field(n,32) + .07*field(n,64)
    dump("grain", .50+.28*cloud, seam, depth, .48+.18*powder)

def lake(n=768):
    u,v = grid(n)
    # A thin set of curved branching fractures. Each main crack was composed in
    # six-metre lake coordinates; side branches taper and stop at an advancing tip.
    cracks = np.zeros_like(u)
    def segment(a,b,w0,w1,brightness):
        ma = max(w0,w1)+2.
        start,end = np.floor(np.minimum(a,b)-ma).astype(int).clip(0,n),np.ceil(np.maximum(a,b)+ma).astype(int).clip(0,n)
        if np.any(end <= start): return
        dest = np.s_[start[1]:end[1], start[0]:end[0]]
        dx,dy = (u[dest]*n-a[0]),(v[dest]*n-a[1])
        vx,vy = b-a
        g = unit((dx*vx+dy*vy)/(vx*vx+vy*vy+1.e-6))
        radius = np.sqrt(sq(dx-g*vx)+sq(dy-g*vy))
        value = unit((w0+(w1-w0)*g-radius+.66)/1.32)*brightness
        np.maximum(cracks[dest], value, out=cracks[dest])
    def split(a,b,w0,w1,gain,depth=0):
        d = b-a
        length = np.linalg.norm(d)
        if length < 11.:
            segment(a,b,w0,w1,gain)
            return
        m = a + d*rng.uniform(.34,.66) + np.array([-d[1],d[0]])*rng.uniform(-.097,.097)
        w = (w0+w1)*.5*rng.uniform(.73,1.22)
        split(a,m,w0,w,gain,depth)
        split(m,b,w,w1,gain,depth)
        if depth<2 and length>33. and rng.uniform() < .58:
            end = m+d*rng.uniform(.14,.66) + np.array([-d[1],d[0]])*rng.choice([-1.,1.])*rng.uniform(.19,.62)
            split(m,end,w*.65,.05,gain*.87,depth+1)
    def vein(points, size):
        chain = np.array(points)*n/6
        for a,b in zip(chain,chain[1:]):
            split(a,b,size*rng.uniform(.72,1.23),size*rng.uniform(.71,1.13),rng.uniform(.75,.99))
    vein([(0,3.8),(1.2,3.52),(1.83,2.81),(3.10,2.36),(4.17,1.7),(6.,1.45)],1.60)
    vein([(1.83,2.81),(2.55,3.54),(2.78,4.76),(2.5,6.)],.92)
    vein([(3.10,2.36),(2.64,1.34),(2.61,.62),(2.04,.0)],.82)
    vein([(4.17,1.7),(4.56,2.38),(4.77,3.75),(5.9,4.7)],.85)
    vein([(2.78,4.76),(3.93,4.46),(4.77,3.75)],.46)
    vein([(0.,1.1),(1.45,1.42),(2.64,1.34)],.54)
    vein([(1.2,3.52),(1.28,4.3),(0.,5.6)],.58)
    # Small trapped bubbles deposited in moving streams with clustered satellites.
    air = np.zeros_like(u)
    for count,(x,y) in enumerate([(0.37,.68),(.62,.27),(.22,.40),(.76,.55),(.39,.25),(.71,.81),(.25,.55),(.54,.51),(.56,.85),(.44,.60),(.61,.43),(.79,.33)]):
        for j in range(52):
            cx,cy = int((x+rng.normal()*.037)*n), int((y+rng.normal()*.049)*n)
            r = rng.uniform(.002,.021)*n*(.14 if j>16 else .62 if j>4 else 1.)
            strength = rng.uniform(.22,.85)
            area = np.s_[max(0,cy-int(r)-2):cy+int(r)+3,max(0,cx-int(r)-2):cx+int(r)+3]
            val = np.sqrt(sq((u[area]*n-cx)/1.06)+sq((v[area]*n-cy)*1.1))
            opacity = unit(r+.64-val) * (.58+.40*unit(1.0-abs(val-r+.58))+.12*(v[area]*n-cy)/r)
            np.maximum(air[area], strength*opacity, out=air[area])
    # Broken bearing of an older survey wheel, frozen under two layers of ice.
    # Radial divisions, jagged breakaway sectors, off-centre instrument and bolts.
    x,y = u*6.-3.55,v*6.-3.37
    x,y = (x*.9 + y*.435),(-x*.435+y*.9)*1.28
    r = np.hypot(x,y)
    a = np.arctan2(y,x)/(np.pi*2.)
    def smooth(radius,width):
        return unit((width-abs(radius)) / .009 + .5)
    def arc(radius,width):
        return smooth(r-radius,width)
    def sector(n):
        return abs(((a*n+.5)%1.)-.5)
    def window(n,length):
        return unit((length-sector(n))*26.+.5)
    bronze = np.zeros_like(u)
    light = np.zeros_like(u)
    for element in (
        arc(.69,.021),arc(.625,.019)*.94,arc(.66,.043)*.42,
        arc(.725,.022)*window(48,.30)*.8,arc(.77,.009)*window(12,.42),
        arc(.558,.014)*window(6,.43)*.84,arc(.573,.044)*window(12,.143),
        arc(.436,.20)*window(6,.047)*.74,arc(.465,.150)*window(6,.092)*.36,
        arc(.436,.009),arc(.258,.036)*.69,arc(.234,.019),arc(.298,.038)*window(12,.18),
        arc(.165,.008)*window(6,.43)*.92,arc(.120,.024)*window(8,.42),
        arc(.085,.012)*.48,arc(.032,.025),arc(.50,.024)*window(36,.077)*.7):
        np.maximum(bronze,element,out=bronze)
    for element in (
        arc(.657,.013)*window(24,.23), arc(.737,.015)*window(12,.14)*.72,
        arc(.436,.110)*window(6,.009)*.80,arc(.255,.013)*window(12,.28),arc(.043,.027),
        arc(.119,.01)*window(8,.26)*.72,arc(.57,.011)*window(12,.035)):
        np.maximum(light,element,out=light)
    damage = unit(170.*(abs(a+.22+field(n,16)*.004)-.066) + (r<.31)*40.)
    damage *= unit(170.*(abs(a-.40+field(n,20)*.012)-.032) + (r<.46)*40.)
    # Low blur: appears separated from the surface, and free from minification crawl.
    dump("lake",cracks,air,ndi.gaussian_filter(bronze*damage,.78),ndi.gaussian_filter(light*damage,1.2))
if __name__=="__main__":
    noise_tile()
    lake()
