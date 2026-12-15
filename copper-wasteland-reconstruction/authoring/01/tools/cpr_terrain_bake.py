"""Original Oxide Basin terrain for Portal Market 2.10. No external art.
Run from the project dir with python3 then run cpr_terrain_pack.gd.  NV, NI,
xyz, nx ny nz, rgba, params and indices are little endian. Geometry uses
Godot clockwise fronts. x east, -z north. Camera far >= 90; centre at (0,-8).
"""
from pathlib import Path
import argparse, subprocess
import numpy as np
from scipy.ndimage import gaussian_filter as blur
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator

PI=np.pi; TAU=2*PI
O=np.array((0.,-8.))
POLY=np.array([[-7,13],[8,13],[16,10],[25,6],[25,0],[25,-7],[23,-17],
    [22.5,-21],[22,-25],[20,-29],[14,-32],[3,-31],[-6,-28],[-11,-22],
    [-16,-16],[-21,-12],[-25,-5],[-24,4],[-18,9]],dtype=float)
P=[];N=[];C=[];UV=[];I=[]
def s(v):return np.clip(v,0.,1.)
def ease(a,b,v):
    f=s((v-a)/(b-a));return f*f*(3.-2.*f)
def vec(*args):return np.stack(np.broadcast_arrays(*args),axis=-1)
def normal(v):return v/np.maximum(1.e-9,np.linalg.norm(v,axis=-1,keepdims=True))
def rgb(a):
    if isinstance(a,str):return np.array(list(bytes.fromhex(a)),dtype=float)/255.
    return a
def mix(a,b,f):return rgb(a)+(rgb(b)-rgb(a))*np.asarray(f)[...,None]
def noise(shape,seed,sigma):
    p=blur(np.random.default_rng(seed).normal(size=shape),sigma,mode='wrap')
    return p/max(p.std(),1.e-9)
def distance(x,z,pts):
    d=np.ones_like(x)*1.e5
    for (a,b),(c,e) in zip(pts,pts[1:]):
        u=c-a;v=e-b
        t=s(((x-a)*u+(z-b)*v)/(u*u+v*v))
        d=np.minimum(d,np.hypot(x-a-u*t,z-b-v*t))
    return d
def inside(x,z):
    polygon=np.vstack((POLY,POLY[:1]))
    flag=np.zeros_like(x,dtype=bool)
    for (a,b),(c,d) in zip(polygon,polygon[1:]):
        if b!=d:flag^=((z>b)!=(z>d))&(x<a+(z-b)*(c-a)/(d-b))
    return distance(x,z,polygon)*np.where(flag,1.,-1.)
def ring_radius(t):
    # Azimuth 0 north, clockwise to east.
    pts=POLY-O
    order=np.argsort(np.arctan2(pts[:,0],-pts[:,1])%TAU)
    k=np.searchsorted((np.arctan2(pts[:,0],-pts[:,1])%TAU)[order],t%TAU)
    p=pts[order[(k-1)%len(pts)]]
    q=pts[order[k%len(pts)]]
    dx,dz=np.moveaxis(q-p,-1,0)
    return (p[...,0]*dz-p[...,1]*dx)/(np.sin(t)*dz+np.cos(t)*dx)
def radial(t,r,h):return vec(r*np.sin(t),h,O[1]-r*np.cos(t))
def triangles(n,m,loop=False,cells=None,flip=False):
    ix=np.arange(n*m).reshape(n,m)
    if loop:ix=np.column_stack([ix,ix[:,0]])
    a=ix[:-1,:-1];b=ix[:-1,1:];c=ix[1:,:-1];d=ix[1:,1:]
    if flip:a,b,c,d=b,a,d,c
    both=np.stack((a,b,c,b,d,c),axis=-1)
    if cells is not None:both=both[cells]
    return both.reshape(-1,3)
def normals(v,faces):
    pt=v.reshape(-1,3)
    a,b,c=np.moveaxis(pt[faces],1,0)
    fn=normal(np.cross(c-a,b-a))
    norm=np.zeros_like(pt)
    for k in range(3):np.add.at(norm,faces[:,k],fn)
    return normal(norm).reshape(v.shape)
def append(v,faces,color,uv,n=None):
    v=np.asarray(v)
    faces=np.asarray(faces).reshape(-1,3)
    if n is None:n=normals(v,faces)
    col=np.broadcast_to(rgb(color),v.shape).reshape(-1,3)
    p=np.broadcast_to(uv,v.shape[:-1]+(2,)).reshape(-1,2)
    offset=sum(len(block) for block in P)
    P.append(v.reshape(-1,3));N.append(n.reshape(-1,3))
    C.append(np.column_stack((s(col),np.ones(len(col)))));UV.append(p)
    I.append(faces+offset)
def export(heights):
    p,n,c,uv,ix=[np.concatenate(blocks) for blocks in [P,N,C,UV,I]]
    used,ix=np.unique(ix.reshape(-1),return_inverse=True)
    p=p[used];n=n[used];c=c[used];uv=uv[used]
    ix=ix.reshape(-1,3)
    a,b,d=np.moveaxis(p[ix],1,0)
    area=np.linalg.norm(np.cross(b-a,d-a),axis=-1)/2
    print('Sections',len(P),'count',len(p),'vertices',len(ix),'faces','min area',area.min())
    print('Radial extent',np.max(np.hypot(p[:,0],p[:,2]+8.)))
    assert np.all(area>1.e-9)
    assert np.isfinite(p).all() and np.isfinite(n).all() and np.isfinite(c).all()
    assert np.min(np.linalg.norm(n,axis=-1))>.999
    if not ARGS.floor and not ARGS.draft:
        src=Path('tools/cpr_terrain_ao.cpp')
        exe=Path('.local/terrain_ao')
        if not exe.exists() or exe.stat().st_mtime < src.stat().st_mtime:
            subprocess.run(['g++','-O3','-std=c++17',str(src),'-o',str(exe)],check=True)
        arrays=[np.array([len(p),len(ix)],dtype='<i4'),p.astype('<f8'),n.astype('<f8'),ix.astype('<i4')]
        raw=subprocess.run([str(exe)],input=b''.join(a.tobytes() for a in arrays),check=True,stdout=subprocess.PIPE).stdout
        loss=np.frombuffer(raw,dtype='<f4')
        print('Occlusion samples',len(loss),'mean',loss.mean(),'max',loss.max())
        strength=np.where((uv[:,0]<3.5)|(uv[:,0]>7.5),.79,.32)
        tint=np.array([1.01,.89,.63])[None,:]
        c[:,:3]*=1.-(loss*strength)[:,None]*tint
    with open('.local/basin.dat','wb') as f:
        heights.astype('<f4').tofile(f)
        np.array((len(p),ix.size),dtype='<i4').tofile(f)
        for block in (p,n,c,uv):block.astype('<f4').tofile(f)
        ix.astype('<i4').tofile(f)

def atlas():
    # Tileable quartz, compacted clay fissures, lee ripples and their normal.
    D=256
    shape=(D,D);z,x=np.indices(shape,dtype=float)
    warp=noise(shape,716,24)
    coarse=noise(shape,715,8)
    ridges=noise(shape,714,(3,10))
    grain=noise(shape,713,.37)
    fines=noise(shape,712,1.5)
    drift=TAU*(z*14+x*2)/D+.76*warp+.72*coarse+.23*ridges+.056*fines
    sharp=.61*np.sin(drift)+.36*np.sin(drift*2-.86)+.13*np.cos(drift*3)
    h=.49+.194*sharp+.083*coarse+.046*ridges+.034*fines+.039*grain
    # Irregular, toroidal mud polygons of varying width.
    points=np.random.default_rng(6003).uniform(0,D,size=(154,2))
    xy=vec(x+3*coarse+.52*fines,z+2.2*ridges+.64*fines)%D
    d=cKDTree(points,boxsize=D).query(xy,k=2)[0]
    fissure=(1.-ease(.28,2.24,d[...,1]-d[...,0]))*ease(-1.1,.47,warp+grain*.21)
    # Pebbles are irregular chips with a dark outer cavity and bright core.
    rng=np.random.default_rng(636)
    chips=rng.uniform(0,D,size=(371,2))
    grit_xy=vec(x+.94*ridges+.38*fines,z+.7*coarse+.4*fines)%D
    dist,indices=cKDTree(chips,boxsize=D).query(grit_xy)
    radii=rng.uniform(.65,2.53,len(chips))
    quartz=(1.-ease(.38,1.09,dist/radii[indices]))*ease(-.93,.14,coarse)
    pocket=(1.-ease(.72,1.50,dist/radii[indices]))*ease(-.85,.04,coarse)
    angular=.53+.069*coarse+.057*grain+.064*fines+.064*ridges-.43*fissure+.61*quartz-.33*pocket
    relief=blur(h-.057*fissure+.065*quartz,.64,mode='wrap')
    dx=np.roll(relief,1,axis=1)-np.roll(relief,-1,axis=1)
    dz=np.roll(relief,1,axis=0)-np.roll(relief,-1,axis=0)
    out=vec(h,.5+dx*2.23,.5+dz*2.23,angular)
    (s(out)*255+.5).astype('u1').tofile("scripts/cpr_terrain_silt.bin")

def floor_mesh():
    x,z=np.meshgrid(np.arange(-26.,26.01,.5),np.arange(-33.,15.01,.5))
    def box(a,b,c,d):return np.hypot(np.maximum(0,np.maximum(a-x,x-b)),np.maximum(0,np.maximum(c-z,z-d)))
    def mound(a,b,dx,dz,theta):
        u=(x-a)*np.cos(theta)+(z-b)*np.sin(theta)
        v=-(x-a)*np.sin(theta)+(z-b)*np.cos(theta)
        return np.exp(-(u/dx)**2-(v/dz)**2)
    zones=[(-4.5,4.5,5,13.5),(-3.15,3.15,-14.,12.),(-16,19,3.,5.),
        (-20.25,-4.,-4.5,3.5),(-16.,-8.,-7.5,-4.),(-7.,-5.,3.,5.),
        (12.,25.,-7.,6.),(5.,7.,-1.5,1.5),(-1.5,12.,-29.5,-13.),
        (12.,23.,-29.5,-19.),(2.5,12.5,-5.5,-3.5),
        (-3.75,3.75,-2.5,-1.),(9.8,12.,-19.,-7.)]
    hard=np.minimum.reduce([box(*r) for r in zones])
    edge=inside(x,z)
    sediment=.102*noise(x.shape,124,3.2)+.047*noise(x.shape,122,1.45)
    # Three eroded pit benches wrap around a central ramp on the NW side.
    ox=x+12.4;oz=z+18.8
    cuts=.59*ox+.79*oz+.38*np.sin(oz*1.15)+.72*np.cos(ox*.76)+sediment
    h=.21+sediment+.069*np.sin(x*1.73+z*.84)
    h+=.57*ease(6.0,3.7,cuts)+.94*ease(1.9,-.5,cuts)+.47*ease(-1.9,-4.2,cuts)
    h+=.34*mound(-15.2,-17.6,4.,5.6,-.38)
    h-=.72*mound(-9.3,-15.75,1.58,7.7,-.74)
    h+=1.51*mound(-21.8,-9.1,5.1,2.4,.26)
    h+=1.03*mound(-23.7,.5,2.2,6.,.48)
    h+=.97*mound(-15.4,9.8,5.9,2.3,.18)+.59*mound(-9.1,8.8,3.9,1.7,.18)
    h+=.96*mound(11.1,8.5,5.6,1.62,-.46)+.54*mound(6.8,9.8,2.7,1.5,-.25)
    h+=.76*mound(7.9,-8.3,2.,2.8,.54)-.47*mound(6.6,-10.1,1.3,3.9,-.35)
    h+=.75*mound(9.,1.28,1.55,2.41,.49)+.42*mound(-6.6,-9.3,1.2,4.5,-.27)
    h*=ease(0.,1.95,hard)
    h=np.clip(h,-.46,.40*hard)
    for _ in range(3):
        h=np.where(hard<=0.,0.,blur(h,.52,mode='nearest'))
        for axis in [0,1]:
            for side in [-1,1]:
                adj=np.roll(h,side,axis=axis)
                h=np.clip(h,adj-.232,adj+.232)
    # Rail cut: polynomial min delivers a continuous walking ramp from x12
    # to x15.75. North and south banks smoothly converge at the two corners.
    def smin(a,b,k):
        return np.minimum(a,b)-k*.25*np.maximum(0,1.-np.abs(a-b)/k)**2
    ramp=np.maximum(x-12.,0.)*.812
    fan=ease(15.75,20.,x)*ease(6.0,3.1,np.abs(z+13.))
    contour=np.abs(z+13.+fan*.15*np.sin(x*1.3))
    channel=(6.-contour)*.62+fan*.063*np.sin(z*1.4+x*.76)*ease(1.,2.,contour)
    cut=np.maximum(0,smin(smin(ramp,channel,.895),2.90,.4))
    # Slight scouring on exposed salt ridges outside the west entrance.
    cut+=fan*(.052*sediment+.047*np.sin(x*.97+z*2.06))*ease(.25,1.5,cut)
    h=np.where((x>=12.)&(z<=-7.)&(z>=-19.),-cut,h)
    h=np.where((x>=12.)&((z==-7.)|(z==-19.)),0.,h)
    h=np.round(h,5)
    # Per-triangle stats, not a central-difference approximation.
    dz=np.diff(h,axis=0)*2;dx=np.diff(h,axis=1)*2
    slope=np.maximum(np.hypot(dx[:-1],dz[:,:-1]),np.hypot(dx[1:],dz[:,1:]))
    j,i=np.unravel_index(np.argmax(slope),slope.shape)
    print("Ground",h.min(),h.max(),"worst slope",slope[j,i],"at",x[j,i],z[j,i])
    print("Max visible height",np.max(h[edge>0]),"bad pad", np.max(np.abs(h[hard<=0.])))
    print("Ramp", [(a,round(float(sample(h,a,-13.)),3)) for a in [12,13,14,14.85,15.7,16.88,18,20.55,23]])
    assert slope.max()<.91 and h.min()>-3.34 and abs(h[hard<=0.]).max()<1.e-6
    dy,dx=np.gradient(h,.5)
    normals0=normal(vec(-dx,1.,-dy))
    # Pale paths on dark red soil; slight cool contact at the building foot.
    access=np.minimum.reduce([
        distance(x,z,[(0,12),(.08,7),(-.26,2.4),(.16,-4.3),(-.04,-10),(.39,-14.9),(-.24,-18)]),
        distance(x,z,[(-19.6,3.4),(-14.6,3.8),(-10.5,4.7),(-6,4.4),(1.8,4.38),(6.7,3.62),(13.1,3.0),(17.2,4),(21.3,3.4)]),
        distance(x,z,[(-15.7,3.8),(-16.1,.4),(-16.1,-4.7),(-14.2,-6.3),(-9.,-5.8),(-3.6,-6.6),(2.9,-5.25),(8.,-4.13),(13.74,-4.)]),
        distance(x,z,[(-16.,-4.),(-15.,-10.5),(-12.,-13.8),(-9.,-16.8),(-5.4,-18.2),(-1.2,-18.9)]),
        distance(x,z,[(6.1,3.7),(6.07,0.),(5.,-3.6)]),
        distance(x,z,[(13.,3.1),(13.47,-3.9),(15.5,-6.6)]),
        distance(x,z,[(11.,-20.),(13.8,-21.9),(15.8,-19.4)]),
    ])
    glaze=noise(x.shape,555,2.6)
    tint=noise(x.shape,551,5.1)*.5+glaze*.47+noise(x.shape,552,.74)*.26
    path=1-ease(.38,1.39,access+.16*glaze)
    pavement=1.-ease(.22,1.21,np.minimum.reduce([box(*zones[i]) for i in (3,4,6,8,9)]))
    lean=ease(.01,.42,np.hypot(dx,dy))
    iron=s(.23+.23*tint+.43*lean+.4*pavement-.21*path)
    ash=1.-ease(0.,.73,box(16.75,20.77,-27.,-3.8))
    coral=mix('b45738','dfa469',s(.49+.211*tint+.18*h-.128*lean))
    clay=mix(coral,'793e39',iron*.62)
    clay=mix(clay,mix('ba704c','e0b17d',s(.52+.23*glaze)),.74*path)
    clay=mix(clay,'573a39',.34*ash)
    # Interrupted salt wash winds below the rail viaduct.
    etched=1.-ease(.06,1.02,np.abs(z+13.+.38*np.sin(x*1.05)+glaze*.103))
    in_cut=ease(-.21,-1.9,h)
    talus=mix('7e3f36','964b37',s(.52+tint*.28))
    salts=mix('b37859','e2b783',s(.68+glaze*.28))
    clay=mix(clay,mix(talus,salts,etched),in_cut)
    clay*=1.-.19*pavement[...,None]-.17*ease(.65,-.2,edge[...,None])-.09*in_cut[...,None]
    col0=clay
    params=vec(s(iron+.18*ash),s(path+.41*etched*in_cut))
    selected=np.maximum.reduce([edge[:-1,:-1],edge[1:,:-1],edge[:-1,1:],edge[1:,1:]])>=-.115
    idx=triangles(*x.shape,cells=selected)
    append(vec(x,h,z),idx,col0,params,normals0)
    return h

def sample(h,x,z):
    u=np.clip((np.asarray(x)+26.)*2,0.,103.999999)
    v=np.clip((np.asarray(z)+33.)*2,0.,95.999999)
    i=u.astype('int32');j=v.astype('int32')
    u-=i;v-=j
    return np.where(u+v<=1.,h[j,i]*(1-u-v)+h[j,i+1]*u+h[j+1,i]*v,
        h[j+1,i+1]*(u+v-1.)+h[j+1,i]*(1.-u)+h[j,i+1]*(1.-v))

def knots(pairs,deg):
    x,y=np.array(pairs,float).T
    f=PchipInterpolator(np.r_[x[-2:]-360,x,x[:2]+360],np.r_[y[-2:],y,y[:2]])
    return f(deg%360.)
def rock_paint(points,n,seed,rim=0.):
    # Unconformity model: warped units of different thicknesses. Reds,
    # graphite sandstone and ochre caprock are lithologies, not paint stripes.
    x,y,z=np.moveaxis(points,-1,0)
    grain=noise(x.shape,1401+seed,(1.7,2.2))
    broken=noise(x.shape,1403+seed,(.63,.95))
    face=n[...,1]
    f=y+.55*np.sin(x*.263+z*.081)+.29*np.cos(x*.094-z*.45)+.034*x+.071*z
    f+=.14*grain+.07*broken
    red=s(.52+.24*np.sin(.93*f)+.23*grain+.11*broken)
    ox=mix('633038','af4632',red)
    fall=ease(.08,.72,np.cos(f*.52+.12*grain)-.34*np.sin(f*.24))
    ochre=mix('8a3a32','ce6736',s(.54+.21*broken+.12*grain))
    ox=mix(ox,ochre,fall*.88)
    # Deep wine-red fracture pockets cut into iron-rich, ochre sandstone.
    jaw=ease(.03,.67,-face-.13*grain)
    ox=mix(ox,'452b31',jaw*.77)
    bench=ease(.3,.8,face+broken*.072)
    ox=mix(ox,mix('ab583d','d28952',s(.57+grain*.19)),bench*.68)
    ox*=1.+.023*broken[...,None]+.048*grain[...,None]
    ox*=.77+.23*ease(-2.15,5.15,y[...,None])
    ox*=1.-.095*np.asarray(rim)[...,None]
    return ox,vec(2.+s(.43+.17*red+.17*fall+.135*broken+.17*bench),s(.39+.26*grain))

def boundary(ix):
    pairs=np.vstack([ix[:,[0,1]],ix[:,[1,2]],ix[:,[2,0]]])
    lines,count=np.unique(np.sort(pairs,axis=1),axis=0,return_counts=True)
    assert np.max(count)==2
    return lines[count==1]

def join_toe(point,colors,params,norm):
    # Delaunay zipper around the exact outside of the grid. No planar
    # apron below the rim: contact edges share positions AND normals.
    from scipy.spatial import Delaunay
    edges=boundary(I[0])
    refs,lines=np.unique(edges,return_inverse=True)
    n=len(refs);m=len(point)
    v=np.vstack((P[0][refs],point))
    g=UV[0][refs].copy();q=params.copy();q[:,0]-=2.;q[:,1]=0.
    uv=np.vstack((g,q));uv[:,0]+=8.
    col=np.vstack((C[0][refs,:3],colors))
    j=Delaunay(v[:,[0,2]]).simplices
    cent=v[j].mean(axis=1)
    x,z=cent[:,0],cent[:,2]
    angle=np.arctan2(x,-z-8.)
    rings=ring_radius(angle)
    covered=np.zeros((96,104),bool)
    roots=I[0][::2,0]
    covered[roots//105,roots%105]=True
    ix=np.floor((x+26.)*2.).astype(int);iz=np.floor((z+33.)*2.).astype(int)
    valid=(ix>=0)&(ix<104)&(iz>=0)&(iz<96)
    inside_floor=valid.copy()
    inside_floor[valid]=covered[iz[valid],ix[valid]]
    selected=(~inside_floor)&(np.hypot(x,z+8.)<rings+1.56)
    faces=j[selected]
    # Every grid edge appears once and only once, as does every radial
    # edge; no dropped corners or open seams. A future ring edit that
    # violates this invariant must fail the offline bake.
    actual=set(map(tuple,boundary(faces)))
    expected=set(map(tuple,lines.reshape(-1,2)))|{tuple(sorted((n+i,n+(i+1)%m))) for i in range(m)}
    extra=actual^expected
    assert not extra,('Unstitched seam',len(extra),list(extra)[:12])
    print('Joined perimeter',n,'terrain edges to',m,'rim edges;',len(faces),'no open seam')
    middle=normals(v,faces)
    N[0][refs]=normal(N[0][refs]+middle[:n])
    norm[:]=normal(norm+middle[n:])
    append(v,faces,col,uv,np.vstack((N[0][refs],norm)))

def outer_rim(h):
    # The blind bends of the river and four low saddles interrupt the tall
    # walls, opening long views to the ore viaduct and the western span.
    m=336
    t=np.arange(m)*TAU/m;d=t*180/PI
    u=noise((m,),771,5.5);v=noise((m,),872,2.3);w=noise((m,),973,.63)
    r=ring_radius(t)
    edge=radial(t,r,0.)
    y0=sample(h,edge[:,0],edge[:,2])
    ridgeline=[(0,10.9),(8,12.4),(17,10.6),(23,13.45),(31,11.75),
        (40,5.55),(48,3.28),(55,8.7),(61,9.1),(67,5.8),(70,2.3),
        (77,.85),(82,1.22),(89,3.1),(94,8.5),(100,8.9),(108,6.8),
        (116,10.6),(127,7.7),(133,3.2),(142,2.7),(149,5.2),(156,8.9),
        (165,6.7),(171,3.4),(179,2.0),(189,2.5),(195,6.9),(206,8.4),
        (212,4.7),(220,3.4),(229,5.3),(237,9.4),(249,5.3),(255,8.2),
        (263,9.3),(271,5.4),(278,2.3),(288,1.25),(297,2.15),(304,4.25),
        (311,9.85),(318,8.3),(328,5.8),(335,3.5),(342,5.1),(353,10.2)]
    summit=knots(ridgeline,d)
    cap=summit*(1.+.059*u+.069*v+.033*w)
    toe=np.array([-.18,.34,.94,1.62,1.94,1.83,2.08,2.76,2.94,3.12,3.08,3.52,4.22,4.38,4.26,4.52,5.43,5.26,5.50,6.1,7.63,8.24,10.6,14.1])[:,None]
    a=np.array([-.04,.013,.074,.135,.215,.279,.304,.337,.367,.481,.51,.541,.582,.635,.734,.803,.824,.927,.98,1.,1.011,.924,.43,-.09])[:,None]
    n=len(a)
    f=noise((n,m),39,(4.,1.9));g=noise((n,m),58,(2.73,.61))
    hsh=noise((n,m),75,(.8,.77))
    drag=.9+np.clip(u*.14+v*.083,.0,.42)
    delta=.294*u+.355*v+.32*w+.43*f+.21*g+.099*hsh
    radius=r+toe*drag+delta*ease(.63,2.34,toe)
    # Crease and brecciation on the same lateral stations create erosion
    # pockets without breaking the silhouette into same-sized spokes.
    deviation=(.018*f+.018*g+.024*hsh)*np.minimum(s(a),1.-a*.73)
    y=y0+(a+deviation)*cap
    radius+=1.28*(1.-ease(2.6,6.,toe))
    radius[0]=r+1.56
    y[0]=y0+.22+.066*u+.075*w+.082*v
    radius[1]=r+1.96+.12*w
    y[1]=y0+.32+.068*w+.035*v
    radius[2:]=np.maximum(radius[2:],r+2.06+np.arange(n-2)[:,None]*.025)
    y[2:19]=np.maximum(y[2:19],y0+.38+.017*np.arange(17)[:,None])
    y[-2]=np.minimum(y[-3]-.41,y0+cap*.41)
    y[-1]=np.minimum(y[-2]-.54,y0-1.02)
    # Preserve continuity at the eastern dry canyon without raising the far
    # bank over the line of sight to the trestle structure.
    point=radial(t,radius,y)
    idx=triangles(n,m,True,flip=True)
    nrm=normals(point,idx)
    col,uv=rock_paint(point,nrm,6001)
    # Sample actual transition tint at the toe of the scarp. This avoids
    # the stark straight seam of a separate horizontal floor and perimeter.
    px=point[:4,:,0];pz=point[:4,:,2]
    source=C[0].reshape(97,105,4)
    apron=vec(*[sample(source[:,:,k],px,pz) for k in range(3)])
    col[:4]=mix(apron,col[:4],ease(.37,1.8,toe[:4]))
    uv[:4,:,1]=ease(-.20,1.34,toe[:4])-1.
    uv[0,:,0]=2.+sample(UV[0][:,0].reshape(97,105),px[0],pz[0])
    join_toe(point[0],col[0],uv[0],nrm[0])
    append(point,idx,col,uv,nrm)
    print("Rim: minimum distance from seam",(-inside(point[1:,:,0],point[1:,:,2])).min(),
          "relative height",cap.min(),cap.max())

def monolith(seed,center,radii,azimuth,base,top,kind=0,res=17):
    # A pedestal, wind-cut neck, and cap of variable angular fracture.
    # Every monolith has a bespoke plan and leaning axis.
    rng=np.random.default_rng(73000+seed)
    t=np.arange(res)*TAU/res
    t+=rng.uniform(-.16,.16,res)*(TAU/res)
    f=noise((res,),450+seed,1.24)
    if kind==0: # broad mesas
        levels=[(0,1.21),(.22,1.045),(.39,.97),(.45,.77),(.57,.795),(.67,.72),(.715,.56),(.85,.59),(.965,.52),(.99,.438),(1.,.166)]
    elif kind==1: # chimney
        levels=[(0,1.18),(.29,.81),(.36,.73),(.49,.72),(.56,.58),(.645,.61),(.77,.49),(.82,.45),(.94,.488),(.988,.38),(1.,.19)]
    elif kind==2: # cliff/slot
        levels=[(0,1.17),(.33,1.03),(.42,.98),(.47,.945),(.62,.93),(.70,.77),(.84,.82),(.95,.74),(.995,.562),(1.,.24)]
    else: # flank
        levels=[(0,1.21),(.23,.86),(.48,.76),(.74,.59),(.88,.41),(.97,.22),(1.,.095)]
    lev,profile=np.array(levels).T;lev=lev[:,None];profile=profile[:,None]
    n=len(lev)
    rr=(1.+.12*f+.043*noise((n,res),300+seed,(1.45,.62))+.026*rng.normal(size=(n,res)))
    lean=rng.uniform(-.28,.28,2)
    e=.75 if kind==2 else .84
    carve=lambda u:np.sign(u)*abs(u)**e
    x=radii[0]*(rr*profile*carve(np.cos(t))+lev*lean[0])
    z=radii[1]*(rr*profile*carve(np.sin(t))+lev*lean[1])
    y=base+(top-base)*(lev+(.018*np.sin(t+.16*seed)+.01*rng.normal(size=(n,res)))*(.84+.17*lev))
    theta=azimuth*PI/180.
    pos=vec(center[0]+x*np.cos(theta)-z*np.sin(theta),y,center[1]+z*np.cos(theta)+x*np.sin(theta))
    idx=triangles(n,res,True)
    ix=np.arange((n-1)*res,n*res)
    lid=np.stack((ix[:1].repeat(res-2),ix[1:-1],ix[2:]),axis=-1)
    idx=np.vstack((idx,lid))
    norm=normals(pos,idx)
    col,uv=rock_paint(pos,norm,seed+100)
    gap=-np.max(inside(pos[...,0],pos[...,2]))
    assert gap>.50, ('monolith out of play',seed,gap)
    append(pos,idx,col,uv,norm)

def arch():
    # Broad lithic lintel between two fault pillars. The foot is buried;
    # the keyed section narrows overhead and sheds two ventral spurs.
    n=30;m=14
    a=np.linspace(0.,PI,n)[:,None]
    t=np.arange(m)*TAU/m
    b=np.sin(a);e=np.cos(a)
    wind=noise((n,m),720,(2.,.8))
    rust=noise((n,m),722,(.56,.71))
    width=2.5-1.34*b+.35*e+.18*np.sin(a*8.3)
    width=width+.14*wind+.063*rust
    flex=.62*np.sin(a*4.2)+.14*np.cos(a*9.)
    # The long axis is tangent to an arc centred on the western approach.
    along=(7.74+width*np.cos(t))*e
    h=-2.5+(14.7+1.13*width*np.cos(t))*b+.42*e+.12*rust
    deep=width*1.67*np.sin(t)+flex
    p=vec(-28.85+.393*along+.92*deep,h,-16.9-.92*along+.393*deep)
    faces=triangles(n,m,True)
    norm=normals(p,faces)
    # Orient consistently toward the exterior of the bent lintel.
    centre=p.mean(axis=1,keepdims=True)
    if np.mean(np.sum(norm*(p-centre),axis=-1))<0:
        faces=faces[:,::-1];norm=-norm
    col,uv=rock_paint(p,norm,1217)
    append(p,faces,col,uv,norm)

def crags():
    start=len(P)
    # west / north flank
    arch()
    forms=[
      ((-25.5,-25.1),(6.4,4.7),-24,-4.,14.9,2,20),
      ((-22.2,-23.5),(3.5,3.3),-13,-3.,15.75,1,15),
      ((-32.1,-9.4),(5.4,4.4),26,-3.,9.33,0,19),
      ((-30.0,-8.25),(3.5,2.7),-12,-3.,13.55,1,17),
      ((-31.25,-.5),(4.2,4.7),-12,-2.3,8.47,3,16),
      ((-34.2,5.6),(5.7,3.96),-14,-2.3,16.2,0,23),
      ((-27.5,11.25),(5.2,3.75),-42,-3.8,11.7,2,18),
      ((-19.5,15.35),(4.18,3.4),17,-3.5,7.8,3,16),
      ((-10.9,23.1),(7.1,5.1),16,-4.4,12.4,0,20),
      ((-8.4,19.45),(1.65,2.6),-8,-3.4,13.4,1,13),
      ((13.95,21.65),(7.5,6.6),-28,-4.6,15.12,2,18),
      ((17.35,17.62),(2.62,2.8),12,-3.4,12.85,1,14),
      ((26.5,13.44),(4.62,3.8),-27,-4.4,9.6,0,17),
      ((32.1,6.85),(5.25,4.44),12,-4.4,15.65,2,21),
      ((32.55,-2.75),(4.82,4.55),-34,-4.4,12.18,0,18),
      ((29.48,-2.53),(2.24,3.12),17,-4.,15.47,1,15),
      ((31.82,-23.62),(4.65,4.38),-16,-5.1,14.47,2,18),
      ((27.11,-23.65),(2.31,3.6),18,-3.1,11.32,1,17),
      ((35.05,-29.3),(3.5,5.7),28,-4.3,18.6,0,18),
      ((18.9,-36.6),(6.9,3.97),24,-3.6,15.41,2,20),
      ((16.4,-35.6),(2.58,2.),0,-3.3,16.8,1,15),
      ((6.2,-39.5),(6.35,4.),33,-4.,11.7,0,21),
      ((-6.0,-36.3),(4.6,4.8),22,-4.,13.67,2,18),
      ((-18.04,-33.71),(5.45,5.42),17,-4.4,17.67,0,19),
      ((-13.9,-31.2),(2.5,2.3),13,-3.4,13.56,1,14),
    ]
    for seed,row in enumerate(forms):monolith(seed,*row)
    pts=np.concatenate(P[start:])
    print('Arch & buttes: min distance to player limit',-np.max(inside(pts[:,0],pts[:,2])))

def horizon():
    # Distant relief is a shallow horizon shell, not a sky texture. The two
    # chains disagree in both azimuth and height, exposing long valley views.
    for tier,m in enumerate([268,214]):
        t=np.arange(m)*TAU/m
        d=t*180/PI
        k=1+tier
        peaks=[(0,10),(15,12.1),(23,16.8),(31,15.8),(35,11.9),(41,18.9),
          (48,20.),(56,13.1),(65,16.9),(73,11.8),(82,12.4),(89,17.4),
          (98,13.2),(108,9.2),(119,14.8),(129,18.1),(140,11.2),(146,12.9),
          (159,15.8),(170,11.),(175,7.8),(183,8.1),(190,13.9),(197,14.3),
          (207,19.),(214,12.9),(226,8.4),(236,11.8),(247,20.6),(253,16.9),
          (261,15.5),(274,12.4),(285,7.9),(297,8.6),(306,13.),(322,16.4),
          (331,11.9),(341,17.4),(351,11.2)]
        height=knots(peaks,d+tier*24.5)*(.53+.22*tier)
        height*=1.+.092*noise((m,),346+k,2.35)+.029*noise((m,),432+k,.54)
        a=np.array([0.,.24,.49,.74,.89,.98,1.])[:,None]
        n=len(a)
        f=noise((n,m),1500+k,(2.4,1.65));g=noise((n,m),1800+k,(.93,.65))
        # A continuous, buried base closes downlook gaps between the mesas.
        r=36.+tier*7.4+6.65*a+1.26*f+.68*g
        r=np.minimum(53.2,r)
        r[0]=32.+8.*tier
        y=-5.+a*(height+5.)+(.85*f+.34*g)*(1.-.74*a)
        y[0]=-5.5;y[-1]=height+.24*g[-1]
        p=radial(t,r,y)
        ix=triangles(n,m,True,flip=True)
        nrm=normals(p,ix)
        # Distinct atmospheric ranges, subtler contrast at the horizon.
        tint=s(.41+.21*nrm[...,1]+.113*f+.059*g+.11*a)
        col=mix('653c43','b76c52',tint) if tier==0 else mix('694c66','b4837f',tint)
        # Unwrap the cylindrical striae across a hidden seam.
        pv=np.concatenate([p,p[:,:1]],axis=1)
        nc=np.concatenate([nrm,nrm[:,:1]],axis=1)
        cv=np.concatenate([col,col[:,:1]],axis=1)
        iw=triangles(n,m+1,flip=True)
        uv=vec(4.+tier*.6+np.zeros((n,1)),np.arange(m+1)*18./m)
        append(pv,iw,cv,uv,nc)
def headworks():
    # Beyond the walkable contour, two stranded feeders tell the story of
    # the missing sections of track: east headspan and south bucket ropeway.
    # They are part of the distant mesh, not a second interactive system.
    steel='343443';rust='70392d';iron='44383b';verdigris='345959';matte='5b4948';trim='ae6241'
    def stock(a,b,w,h,color,glow=0.,taper=1.,twist=0.,edges=4):
        a=np.array(a);b=np.array(b)
        t=normal(b-a)
        u=np.array([0.,1.,0.]) if abs(t[1])<.99 else np.array([0.,0.,1.])
        x=normal(np.cross(u,t))
        y=np.cross(t,x)
        phi=np.arange(edges)*TAU/edges+PI/edges+twist
        fac=.5/np.cos(PI/edges)
        ext=fac*(np.cos(phi[:,None])*w*x+np.sin(phi[:,None])*h*y)
        pts=np.stack((a+ext,b+ext*taper))
        side=triangles(2,edges,True,flip=True)
        m=np.arange(edges)
        cap=np.stack((m[:1].repeat(edges-2),m[1:-1],m[2:]),axis=1)
        faces=np.vstack((side,cap,cap[:,::-1]+edges))
        append(pts,faces,color,(6.,glow))
    def bar(a,b,r,paint=steel):stock(a,b,r,r,paint)
    # Lowered span across an abandoned ore chute. Both ends penetrate
    # the respective northern and southern rock masses.
    x=31.65
    z0,z1=-24.2,-2.3
    y=5.65
    stock((x,y,z0),(x,y,z1),1.88,.39,iron)
    for k,z in enumerate([-20.9,-17.45,-8.15,-4.77]):
        stock((x,-5.,z),(x,y-.24,z),2.43,1.14,matte,0.,.62)
        stock((x,y-.59,z),(x,y-.12,z),2.31,1.27,steel)
        stock((x,1.07,z),(x,1.52,z),2.44,1.25,rust)
        for side in [-1.,1.]:
            bar((x-.67,y-2.,z),(x-.67,y-.17,z+side*1.55),.26,rust)
    for side in [-1.,1.]:
        xx=x+side*.803
        for level in [y+.76,y-1.27]:
            bar((xx,level,z0),(xx,level,z1),.143,steel)
        bar((xx,y+.28,z0),(xx,y+.28,z1),.105,trim)
        for i in range(16):
            z=z0+(z1-z0)*i/16.
            bar((xx,y+.82,z),(xx,y-1.33,z),.114,steel)
            bar((xx,y-.24 if i%2 else y-1.26,z),(xx,y-1.26 if i%2 else y-.24,z+(z1-z0)/16.),.129,verdigris)
    for z in [-17.45,-11.82,-8.15]:
        bar((x-.75,y,z),(x-.75,y+2.32,z),.115,steel)
        bar((x-.92,y+2.27,z),(x+.9,y+2.27,z),.13,rust)
        stock((x-.75,y+2.32,z),(x-.75,y+2.57,z),.23,.22,'ee9a5b',.72)
    # Distant south loading cradle. Cables slope between the two sheaves;
    # buckets are attached at sampled coordinates on the same catenary.
    z=23.02;centres=[-11.3,14.2];levels=[14.53,16.05]
    for x,y in zip(centres,levels):
        for dx in [-1.,1.]:
            bar((x+2.65*dx,-3.,z),(x+.67*dx,y,z),.5,iron)
            bar((x+1.5*dx,y-5.,z),(x-.58*dx,y-.84,z),.2,steel)
        stock((x,y-.87,z),(x,y-.42,z),3.36,2.5,verdigris)
        stock((x,y-.42,z),(x,y+.3,z),2.55,1.72,rust)
        bar((x-1.4,y+.28,z),(x+1.4,y+.28,z),.32,steel)
        stock((x,y+.25,z),(x,y+.65,z),.38,.38,'ffb474',.41)
    def cable(t,off=0.):
        return np.array([-11.3+25.5*t,14.53+1.52*t-7.62*t*(1.-t),z+off])
    for off in [-.32,.32]:
        for k in range(12):
            bar(cable(k/12.,off),cable((k+1.)/12.,off),.075,steel)
    for k in [2,4,8,10]:
        x,y,z0=cable(k/12.)
        bar((x,y,z-.51),(x,y,z+.51),.19,steel)
        bar((x,y,z),(x,y-1.2,z),.103,iron)
        bar((x-.58,y-1.18,z),(x+.58,y-1.18,z),.17,iron)
        stock((x,y-2.1,z),(x,y-1.23,z),.86,.86,verdigris if k in [2,8] else rust,0.,1.51)
        stock((x,y-1.48,z),(x,y-1.33,z),1.37,1.37,trim)
        stock((x,y-2.17,z),(x,y-2.06,z),1.02,1.02,iron)


def main():
    Path('.local').mkdir(exist_ok=True)
    h=floor_mesh();atlas()
    if not ARGS.floor:
        outer_rim(h);crags();headworks();horizon()
    export(h)

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--draft',action='store_true')
    p.add_argument('--floor',action='store_true')
    ARGS=p.parse_args()
    main()
