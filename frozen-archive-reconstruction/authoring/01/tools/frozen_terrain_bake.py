"""Offline authoring source for the three ranges and Janus hanging valley.
Run beside project.godot, then tools/frozen_terrain_pack.gd with Godot 4.7.
No scipy, tesselation or material authoring pass runs in-game.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter as blur, map_coordinates
from scipy.interpolate import CubicSpline

Path(".local").mkdir(exist_ok=True)
TAU = np.pi * 2
RNG = np.random.default_rng(95179)
O = np.array([0., -8.])
POLY = np.array([[-7,13],[8,13],[15,9],[22,6],[23,1],[23,-7],[22.8,-16.5],[21,-21],[20,-28],[13,-30],[3,-30],[-5,-30],[-14,-29],[-18,-27],[-18.5,-21],[-16,-16],[-17,-12],[-22,-7],[-23,0],[-21,7],[-14,10]])
BORDER = (np.array([.89,.11])[:,None] * POLY[:,None,:]+np.array([.11,.89])[:,None]*np.roll(POLY,-1,axis=0)[:,None,:]).reshape(-1,2)

def sat(x):return np.clip(x,0.,1.)
def sm(a,b,x):
    t=sat((x-a)/(b-a))
    return t*t*(3.-2.*t)
def blend(a,b,t):return a+(b-a)*t
def ink(name):return np.array(list(bytes.fromhex(name)))/255.
def wash(a,b,t):return blend(ink(a) if isinstance(a,str) else a,ink(b) if isinstance(b,str) else b,np.array(t)[...,None])
def unit(a):return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-10)
def terrain_uv(k,w):
    k,w=np.broadcast_arrays(k,w)
    return np.stack((k,w),axis=-1)
def paint(c):
    return np.concatenate([sat(c),np.ones(c.shape[:-1]+(1,))],axis=-1)
def coord(x,y,z):return np.stack(np.broadcast_arrays(x,y,z),axis=-1)

def standard(x):return (x-np.mean(x))/max(np.std(x),1e-10)
def noise(seed,shape,sigma):
    n=np.random.default_rng(seed).standard_normal(shape)
    return standard(blur(n,sigma,mode='wrap'))
def polar(angle):
    return np.stack([np.sin(angle),np.cos(angle)],axis=-1)
def profile(degrees, values):
    x=np.array([i[0] for i in values]+[360])
    y=np.array([i[1] for i in values]+[values[0][1]])
    return CubicSpline(x,y,bc_type="periodic")(degrees%360)
def crest(d,c,w):return np.exp(-np.power(np.abs((d-c+180)%360-180)/w,2.))
def distance(X,Z,pts):
    near=np.zeros_like(X)+1e6
    for p,q in zip(pts,pts[1:]):
        a,b=p; dx,dz=np.subtract(q,p)
        t=sat(((X-a)*dx+(Z-b)*dz)/(dx*dx+dz*dz))
        near=np.minimum(near,np.hypot(X-a-dx*t,Z-b-dz*t))
    return near
def ring_dist(X,Z):
    pts=list(BORDER)+[BORDER[0]]
    near=distance(X,Z,pts)
    inside=np.zeros_like(X,dtype=bool)
    for (x0,z0),(x1,z1) in zip(pts,pts[1:]):
        if abs(z0-z1)>1.e-6:inside ^= ((Z>z0)!=(Z>z1)) & (X < x0 + (Z-z0)*(x1-x0)/(z1-z0))
    return np.where(inside,near,-near)
def profile_radius(t):
    # The playable contour is star shaped from the heart of the valley.
    pts=BORDER-O
    phi=np.arctan2(pts[:,0],pts[:,1])%TAU
    ix=np.argsort(phi)
    k=np.searchsorted(phi[ix],t%TAU)
    p=pts[ix[(k-1)%len(ix)]]
    q=pts[ix[k%len(ix)]]
    dx,dz=np.moveaxis(q-p,-1,0)
    return (p[...,0]*dz-p[...,1]*dx)/(np.sin(t)*dz-np.cos(t)*dx)

# Assemble all disconnected components into a single opaque surface. A node
# per snow cap is very expensive in the GL compatibility renderer.
P=[]; N=[]; C=[]; UV=[]; I=[]
def append(v,idx,colors,uv,normals=None):
    v=np.asarray(v).reshape(-1,3)
    idx=idx.reshape(-1,3)
    if normals is None:
        a,b,c=np.moveaxis(v[idx],1,0)
        fn=unit(np.cross(c-a,b-a))
        normals=np.zeros_like(v)
        for k in range(3):np.add.at(normals,idx[:,k],fn)
        normals=unit(normals)
    else:normals=normals.reshape(-1,3)
    offset=sum(map(len,P))
    P.append(v);N.append(normals);C.append(paint(colors).reshape(-1,4));UV.append(uv.reshape(-1,2));I.append(idx+offset)
def grid_topology(rows,cols,loop=True,cells=None,swap=None):
    g=np.arange(rows*cols).reshape(rows,cols)
    if loop:g=np.column_stack([g,g[:,0]])
    a,b,c,d=g[:-1,:-1],g[:-1,1:],g[1:,:-1],g[1:,1:]
    if swap is not None:
        a,b,d,c=[np.where(swap,m,n) for m,n in ((b,a),(d,b),(c,d),(a,c))]
    triangles=np.stack((a,b,c,b,d,c),axis=-1)
    if cells is not None:triangles=triangles[cells]
    return triangles.reshape(-1,3)
def winding(rows,cols,v):
    # Prefer the shorter diagonal of a talus quad, avoiding a single
    # radial grain across the whole mountain.
    a,b=v[:-1],v[1:]
    dist=lambda t:np.linalg.norm(t,axis=-1)
    return grid_topology(rows,cols,swap=dist(np.roll(b,-1,axis=1)-a)<dist(b-np.roll(a,-1,axis=1)))
def sky_normals(v,idx):
    flat=v.reshape(-1,3)
    a,b,c=np.moveaxis(flat[idx],1,0)
    fn=unit(np.cross(c-a,b-a))
    n=np.zeros_like(flat)
    for k in range(3):np.add.at(n,idx[:,k],fn)
    return unit(n).reshape(v.shape)

# Powder atlas. R: wind ripples sharpened to a lip by windward erosion;
# GB: signed slope; A: fractured shale and granular inclusions.
def powder():
    shape=(256,256); z,x=np.indices(shape)
    base=noise(64,shape,29)*.7+noise(72,shape,13)*.32+noise(99,shape,5)*.11
    warp=noise(108,shape,(10,30))*.8+noise(340,shape,(6,19))*.24+base*.49
    ridges=np.zeros_like(base)
    for k in range(4):
        wave=noise(20+k,shape,(4.3/2**k,35./2**k))
        wave=map_coordinates(wave,(z+8.*warp,x+3.*base),order=1,mode='grid-wrap')
        ridges+=(1.-np.exp(-2.*np.abs(wave)))*(.47**k)
    ridges=standard(ridges)
    wind=base*.42+noise(84,shape,(5,25))*.29+ridges*.35+noise(91,shape,(1.6,6))*.19+noise(111,shape,.36)*.19
    gz,gx=[np.roll(wind,1,axis=k)-np.roll(wind,-1,axis=k) for k in (0,1)]
    rock=np.zeros(shape)
    for i in range(5):rock+=(.69**i)*np.abs(noise(700+i,shape,11./(2**i)))
    shale=standard(rock)*.85+noise(76,shape,.3)*.26
    rgba=np.stack((.5+.172*standard(wind),.5+.158*standard(gx),.5+.158*standard(gz),.5+.171*shale),axis=-1)
    (sat(rgba)*255.+.5).astype('u1').tofile('scripts/frozen_terrain_snow.bin')

def floor_mesh():
    z,x=np.mgrid[-31.:15.01:.5,-24.:24.01:.5]
    edge=ring_dist(x,z)
    # The surveyed sites themselves must stay level; the ribs between are
    # accessible ridges, not walk-through instances.
    def oval(cx,cz,rx,rz,yaw=0.):
        a,b=np.cos(yaw),np.sin(yaw)
        u=(x-cx)*a-(z-cz)*b;v=(x-cx)*b+(z-cz)*a
        return np.exp(-((u/rx)**2+(v/rz)**2))
    def pad(x0,x1,z0,z1):
        xm=np.maximum(np.maximum(x0-x,x-x1),0)
        zm=np.maximum(np.maximum(z0-z,z-z1),0)
        return np.hypot(xm,zm)
    coords=[(-3.15,3.15,-15.,14.),(-21.,-9.,-6.,4.),(-17.,-7.5,-28.,-18.5),
        (10.5,22.,-16.5,1.5),(-6.,6.,-29.,-15.),(4.5,11.5,3.5,10.5),(-20.,20.,3.,5.),
        (12.5,15.5,-25.,-22.5),(5.,7.,-1.,1.),(-18.,21.,-10.,-9.),(-9.5,-7.5,1.,3.),(7.,9.5,-6.,-3.5)]
    buffer=np.minimum.reduce([pad(*p) for p in coords])
    H=.176+.11*np.sin(x*.81-z*.42)+.06*np.cos(z*1.67+x*.8)
    H+=.068*noise(35,x.shape,(1.8,4.2))+.023*noise(76,x.shape,(1.1,2.5))
    H+=1.25*oval(-14.,-14.5,4.8,2.5,.18)+1.16*oval(-9.,9.9,5.5,3.4,.22)
    H+=1.48*oval(19.2,-26.5,3.8,6.8,-.4)+1.03*oval(13.6,-19.8,4.6,2.6,.19)
    H+=.79*oval(7.,-11.6,2.1,4.,-.3)+.55*oval(-6.9,-4.4,2.,4.,.23)
    H+=.56*oval(-5.3,-13.6,2.4,2.4,-.17)+.52*oval(9.,-1.6,1.5,4.,.5)
    H+=.5*oval(16.2,7.8,3.5,2.8,-.43)+.35*oval(16.1,-28.3,4.,1.2,.35)
    # Folded meltwater groove just west of the bank road.
    H-=.72*oval(-9.6,-14.,1.55,3.9,.45)
    H-=.56*oval(9.7,-23.,1.86,6.,-.15)
    H*=sm(.02,1.87,buffer)
    H=np.clip(H,-.41,.335*buffer)
    # Keep every traversable diagonal under the character's slope limit.
    for _ in range(6):
        H=blur(H,.45,mode='nearest')
        H=np.where(buffer<.005,0.,H)
        for axis in (0,1):
            for d in (-1,1):
                q=np.roll(H,d,axis=axis)
                H=np.clip(H,q-.226,q+.226)
    H=np.round(H,5)
    dz,dx=np.gradient(H,.5)
    normals=unit(coord(-dx,1.,-dz))
    base=noise(358,x.shape,3)*.38+noise(481,x.shape,8)*.55
    # Two distinct winter routes, with fading junctions rather than a grid.
    tread=np.minimum.reduce([
      distance(x,z,[(0,11.9),(-.21,7.2),(.07,3.),(-.44,-1.2),(.16,-6.9),(.11,-12.1),(-.73,-14.5),(-.3,-17.)]),
      distance(x,z,[(-15.3,3.6),(-10.2,4.2),(-5.1,4.72),(0.,4.),(4.3,2.72),(7.7,2.57),(13.,2.15),(15.8,3.8)]),
      distance(x,z,[(-4.3,4.7),(-6.3,2.9),(-7.3,-.4),(-7.1,-5.7),(-7.4,-9.6),(-8.1,-13.34),(-11.5,-17.),(-12.4,-19.2)]),
      distance(x,z,[(.12,-6.8),(3.,-6.3),(6.1,-7.),(8.7,-6.71),(11.3,-7.2)]),
      distance(x,z,[(13.9,-23.9),(10.75,-22.3),(8.2,-19.7),(7.98,-14.6),(8.7,-6.71)])])
    track=1.-sm(.34,1.47,tread+.23*base)
    ice=sat(.21+.11*base+.57*track-.35*H+.41*sm(.7,-.12,edge))
    # Blue recesses, shadow where coatings touch the buildings.
    cool=sm(-.42,1.3,H+.42*base+.3*normals[...,0])
    snow=wash('a8c6df','ebf2f1',cool)
    slate=wash('80a5ba','b1cdda',.49+.21*base)
    tint=wash(snow,slate,ice*.8)
    shadow=np.minimum.reduce([pad(*coords[i]) for i in (1,2,3,4)])
    tint*=1.-.145*(1.-sm(.07,1.1,shadow[...,None]))
    tint*=1.+.037*sm(.5,1.32,edge[...,None])
    uv=terrain_uv(ice,track)
    v=coord(x,H,z)
    mask=np.maximum.reduce([edge[:-1,:-1],edge[1:,:-1],edge[:-1,1:],edge[1:,1:]])>-.26
    idx=grid_topology(*x.shape,loop=False,cells=mask)
    append(v,idx,tint,uv,normals)
    print('valley:', np.min(H),np.max(H),'max slope',np.max(np.hypot(dz,dx)),'cells',mask.sum())
    return H

def lookup(h,x,z):
    i=np.clip((x+24)*2.,0,95.999999);j=np.clip((z+31)*2.,0,91.999999)
    a=i.astype(int);b=j.astype(int); u=i-a;v=j-b
    return np.where(u+v<=1., h[b,a]*(1-u-v)+h[b,a+1]*u+h[b+1,a]*v,h[b+1,a+1]*(u+v-1)+h[b,a+1]*(1-v)+h[b+1,a]*(1-u))

def export(h):
    if len(P)>4:
        rocks=np.concatenate(P[4:])
        clearance=-np.max(ring_dist(rocks[:,0],rocks[:,2]))
        print('minimum clearance for exterior boulders and ice arches',clearance)
        assert clearance>.48
    p,n,c,uv,ix=[np.concatenate(lst) for lst in [P,N,C,UV,I]]
    # Strip unused grid vertices unlike a blanket rectangular overhang.
    keep,indices=np.unique(ix.reshape(-1),return_inverse=True)
    p,n,c,uv=[a[keep] for a in (p,n,c,uv)]
    assert np.isfinite(np.column_stack([p,n,c,uv])).all()
    assert np.all(np.linalg.norm(n,axis=1)>.91)
    with open('.local/frozen_terrain_raw.dat','wb') as f:
        np.asarray(h,'<f4').tofile(f)
        np.array([len(p),indices.size],dtype='<u4').tofile(f)
        for a in [p,n,c,uv]:np.asarray(a,'<f4').tofile(f)
        np.asarray(indices,'<i4').tofile(f)
    print('compact:',len(p),'vertices',indices.size//3,'triangles')

def moraine(h):
    # A rift rather than a ring wall. North, south and NW sides are actual
    # overlooks; the east is compressed into the flank of the Great Glacier.
    n=272
    pp=np.arange(n)*TAU/n
    corners=np.arctan2(*(BORDER-O).T)%TAU
    # Include every bevel exactly so the toe can never cross an open seam.
    pp=pp[np.min(np.abs((pp[:,None]-corners+np.pi)%TAU-np.pi),axis=1)>.006]
    a=np.sort(np.r_[pp,corners])
    d=np.degrees(a)
    k=len(d)
    R=profile_radius(a)
    flank=profile(d,[(0,.2),(13,.54),(34,1.34),(56,.55),(75,.42),(100,.95),(117,1.1),(140,.37),(161,.8),(181,1.13),(199,.68),(223,.3),(242,.94),(256,1.27),(277,.29),(302,.52),(319,1.42),(345,.46)])
    flank=np.maximum(.17,flank)
    lip=profile(d,[(0,.25),(16,.55),(27,.44),(38,.22),(54,.66),(76,.78),(98,.34),(121,.51),(139,.25),(159,.73),(176,.32),(195,.49),(214,.23),(244,.89),(266,.61),(280,.28),(312,.55),(335,.22)])
    ledge=lip*(.91+.24*noise(37,k,3)+.09*noise(38,k,.54))
    cut=.65*noise(87,k,6)+.61*noise(113,k,2)+.55*noise(123,k,.56)
    wide=profile(d,[(0,1.2),(27,.52),(59,1.19),(89,.38),(117,.8),(156,1.4),(201,.69),(228,.87),(258,.59),(278,1.24),(320,.87),(340,1.46)])
    rift=sat(.38+.81*crest(d,0,19)+.65*crest(d,68,22)+.73*crest(d,154,14)+.46*crest(d,276,24))
    valley=-2.-4.7*rift+.07*cut
    rock=sat(.35+.91*crest(d,256,17)+.52*crest(d,32,14)+.51*crest(d,144,10)+.67*crest(d,319,17)+.19*cut)
    toe=np.maximum(.13,ledge)
    flow=.53*noise(212,k,3)+.2*noise(211,k,.63)
    low=sat(.89*crest(d,8,19)+.68*crest(d,60,15)+.85*crest(d,142,17)+.65*crest(d,222,21)+.81*crest(d,274,11))
    bluff=np.maximum(.42,(flank*4.12+flow*1.35+cut*.71)*(1.-low))
    close=np.minimum(bluff*.78,np.maximum(.25,flank*1.31+cut*.34-.7*rift))
    shelf=.62+.24*np.sin(5*a)+.14*flow
    # Each row: radius, rise and snow / moraine / blue ice tints. Hard
    # edges are small bevels with their own highlight, never floating decals.
    rows=[
      (-.6,-.21,1.,.51),(-.045,-.075,1.,.63),(.24,toe*.6,.98,.12),
      (.46+.09*shelf,toe,.99,.32),(.68+.21*shelf,toe*.95,.94,.33),
      (.81+.19*shelf,toe*.8-.12,.13,.06),(.78+.3*shelf,valley*.43,.01,.14),
      (.9+.19*shelf,valley,.0,.09),
      (1.7+1.14*wide,valley*.93,0.,.04),(1.72+1.12*wide,valley*.35,.05,.22),
      (1.86+1.24*wide,close*.73-.21,.08,.51),(1.79+1.16*wide,close-.11,.14,.53),
      (1.82+1.2*wide,close,.89,.73),(2.14+1.15*wide,close+.11,.98,.77),
      (2.78+1.38*wide,close+.17,.86,.54),(3.61+1.57*wide,bluff*.5+.03,.33,.31),
      (4.+1.68*wide,bluff*.64,.22,.46),(4.48+1.8*wide,bluff*.67,.82,.6),
      (4.72+1.76*wide,bluff*.72,.31,.48),(5.15+1.9*wide,bluff*.93,.12,.43),
      (5.03+1.99*wide,bluff*.993,.84,.83),(5.32+2.01*wide,bluff*1.02,.99,.88),
      (6.36+1.54*wide,bluff*.96,.79,.64),(8.11+1.3*wide,bluff*.61,.75,.49),
      (11.4+.88*wide,-1.7-.41*flow,.03,.1)]
    verts=[]; colors=[]; tex=[]
    for j,(r,y,snow,silt) in enumerate(rows):
        shift=sm(2.,11.,j)*(.28*flow+.05*cut)+sm(14.,21.,j)*.95*flow
        phi=a+.0032*sm(2.,6.,j)*np.sin(.41*j+2.1*d)+.019*sm(14.,22.,j)*np.sin(a*6.)
        rad=R+r+shift
        xy=O+polar(phi)*rad[:,None]
        x,z=xy.T
        base=lookup(h,x,z)
        y=y+base*(1.-sm(4.,14.,j))
        verts.append(coord(x,y,z))
        mottled=sat(silt+.19*flow+.076*cut)
        ice=wash('1c536e','86c9da',mottled)
        stone=wash('202f48','6e8093',mottled)
        ratio=rock if j>=14 else .14*rock
        body=wash(ice,stone,ratio)
        top=wash('a8c9da','eff5f5',sat(.35+.27*flow+.25*silt+.13*cut))
        shine=np.clip(snow+.15*cut*sm(13.,20.,j)-.46*sm(13.,18.,j)*sat(.49+flow),0.,1.)
        if j<3: top*=np.array([.782,.82,.872])
        color=wash(body,top,shine)
        ao=sm(-4.3,.21,y)*.62+.38
        colors.append(color*ao[...,None])
        tex.append(terrain_uv(2.+shine+0.*d,ratio))
    verts=np.array(verts)
    idx=winding(len(rows),k,verts)
    append(verts,idx,np.array(colors),np.array(tex))

FAR=[(0,22),(8,19),(13,20),(21,14),(30,14),(41,19),(47,25),(51,18),(64,12),(74,16),(79,19),(87,14),(102,17),(114,21),(123,16),(132,15),(145,22),(155,25.5),(161,18),(178,13),(185,14),(195,21),(205,23),(214,17),(219,16),(231,22),(245,18),(258,13),(270,16),(280,18),(287,14),(304,17),(318,23),(329,16),(338,12),(344,13),(352,17)]
MID=[(0,6),(15,8.5),(24,15),(46,8),(63,10),(77,13),(101,11),(113,16),(132,10),(142,9),(156,13),(168,18),(179,15),(191,8),(207,10),(221,16),(235,11),(257,13),(265,14),(282,8),(294,6),(306,12),(333,14),(346,9)]

def range_mesh(far):
    # Two families of asymmetric hanging valleys, not rotated cones.
    # Columns follow an individual downhill gully. Fold corridors meet
    # along a sharp rock divide, with snow held on the lee side.
    n=368 if far else 324
    steps=np.array([0.,.135,.24,.373,.49,.59,.664,.732,.8,.861,.916,.961,1.])
    if not far: steps=np.r_[steps,1.18]
    a=np.arange(n)*TAU/n
    d=np.degrees(a)
    s=91 if far else 192
    crag=noise(s,n,1.1)
    cleavage=noise(s+1,n,4.)
    vein=noise(s+2,n,.53)
    trend=profile(d,FAR if far else MID)
    peak=trend*(1.+.066*cleavage+.039*crag+.02*vein)-.69*np.abs(vein)
    # Strong snow horns just beyond the north saddle and southern rift.
    horns=(np.maximum.reduce([np.maximum(0.,1.-np.abs((d-c+180)%360-180)/w)*h for c,w,h in (
        [(3.,5.,4.7),(47.,2.8,4.),(74.,4.,3.),(117.,9.,3.4),(156.,4.,4.1),(198.,5.,5.6),(209.,3.,5.8),(233.,5.,3.8),(280.,4.,3.9),(318.,6.,4.4),(350.,3.,4.9)] if far else [(26.,4.,2.),(87.,6.,3.),(146.,7.,2.6),(165.,3.,3.2),(221.,4.,2.7),(265.,4.,2.9),(322.,11.,3.)])]))
    passes=[(21,25,.31),(64,11,.36),(134,15,.53),(181,13,.4),(216,13,.28),(258,19,.49),(300,14,.62)] if far else [(10,14,.36),(42,11,.58),(117,13,.24),(137,14,.55),(196,18,.66),(245,15,.52),(284,23,.54),(335,20,.43)]
    valleys=np.maximum.reduce([crest(d,c,w)*depth for c,w,depth in passes])
    peak=np.minimum(peak+horns,26.8 if far else 17.)*(1.-valleys)
    fold=.7*cleavage+.48*crag+.13*vein
    root=40.2 if far else 30.
    # Remain inside the camera's 83 m far plane even as seen from the
    # opposite playable corner. Undulation makes exposed saddle lines.
    rcrest=(47.8 if far else 36.5)+1.2*np.sin(a*7.+s)+.83*noise(s+5,n,8.)+.79*fold
    rcrest=np.minimum(rcrest,50.4 if far else 39.8)
    ice=sat(.47+.25*noise(s+4,n,6)+.23*np.sin(2.*a)+.15*cleavage)
    flow=.12*np.sin(6.*a+s)+.045*np.cos(a*11.+s)+.033*noise(s+7,n,6.)
    land=[]
    for j,t in enumerate(steps):
        p=min(t,1.)
        grain=noise(s+107+j,n,.82)
        b=np.sin(np.pi*p)
        if t>1.:
            r=rcrest+3.1
            y=-1.+.71*fold
            phi=a
        else:
            r=blend(root,rcrest,p**.76)+b*(.71*fold-.34*np.abs(vein)+.2*grain)
            y=blend(-2.61,peak,p**1.05)+b*(.89*fold+.32*grain+.62*ice-.88*np.abs(crag))
            phi=a+flow*(1.-p)**1.39+.015*b*np.sin(13.*a+s)+.002*grain
        if not far:
            # Front of the outer mountain belt cannot cut through a shelf,
            # even along the long N/E spur of the playable contour.
            clearance=profile_radius(phi)+8.97+3.46*p
            r=.5*(clearance+r+np.hypot(clearance-r,1.4))
        xy=O+polar(phi)*r[:,None]
        land.append(coord(xy[:,0],y,xy[:,1]))
    v=np.array(land)
    idx=winding(len(steps),n,v)
    normal=sky_normals(v,idx)
    # Back of the middle shelf is deliberately hidden; still give the ridge a
    # real upper-facing normal instead of smoothing a 160 degree silhouette.
    if not far:normal[-2]=unit(normal[-3]+np.array([0,.31,0]))
    y=v[...,1]
    sunlight=.72*normal[...,0]+.37*normal[...,1]-.42*normal[...,2]
    warmth=sat(.11+sunlight*.89+sm(12.,24.,y)*.38)
    level=sm(-1.,17. if far else 11.,y)
    slope=normal[...,1]
    rough=noise(s+90,v.shape[:2],(.57,.72))
    tide=.59*level+.21*ice+.15*rough+.081*fold
    frost=sat(.05+.72*sm(.21,.89,slope*.74+tide*.68)+.17*level-.072*rough)
    # Lean slate shadowing and warm silver rims keep the two ranges separate
    # in the compressed palette of the twilight weather state.
    if far:
        stone=wash('4c5573','7687a5',sat(.29+.29*fold+.29*level))
        cap=wash('a3b7d1','fff1dc',warmth)
    else:
        stone=wash('263846','667795',sat(.26+.18*rough+.28*fold+.3*level))
        cap=wash('8bb0cb','f8f3e7',warmth)
    color=wash(stone,cap,frost)
    color*=np.clip(.952+.063*rough+.097*sunlight-.096*(1.-level),.72,1.08)[...,None]
    # Unwrap offline and duplicate only the seam, avoiding both atan() per
    # fragment and the opposite-side derivative stripe on WebGL.
    azimuth=np.unwrap(np.arctan2(v[...,0],v[...,2]+8.),axis=1)*12./TAU
    uv=terrain_uv(4.+frost,azimuth)
    def with_seam(a):return np.concatenate((a.reshape(-1,a.shape[-1]),a[:,0]),axis=0)
    uv=with_seam(uv)
    uv[-len(steps):,1]+=12.
    seam=(np.ptp(idx%n,axis=1)>1)[:,None] & (idx%n==0)
    idx=np.where(seam,n*len(steps)+idx//n,idx)
    append(with_seam(v),idx,with_seam(color),uv,with_seam(normal))

def rock(az,dist,lateral,rx,rz,h,base,stone,rng,shape=0):
    # A trimmed wind shear face: split normals along the long edges and
    # graduate the shorter bevels into a snow-capped inclined upper lip.
    theta=np.radians(az)
    u=polar(theta+np.pi/2.)
    w=polar(theta)
    o=O+w*(profile_radius(theta)+dist)+u*lateral
    boundary=np.array([[-.76,-.8],[.27,-1.],[.86,-.68],[1.,-.01],[.81,.61],[-.2,.86],[-.89,.57],[-1.,-.17]])
    boundary*=rng.uniform(.78,1.18,size=(len(boundary),1))
    yaw=rng.uniform(-.35,.35)
    boundary=boundary@np.array([[np.cos(yaw),np.sin(yaw)],[-np.sin(yaw),np.cos(yaw)]])
    boundary[:,0]*=rx;boundary[:,1]*=rz
    # Offset, scale, rise, snow and brightness. Faces have a thinner,
    # offset overhanging crust on their exposed nose.
    sec=[(1.13,-.29,.0,.58),(1.,.11,.02,.65),(.93,.51,.04,.74),(.825,.76,.17,.73),(.77,.84,.03,.77),(.78,.89,.54,.79),(.735,.93,.97,.88),(.58,.959,1.,.93),(.27,.988,1.,1.),(.008,1.,1.,1.)]
    if shape==1:
        sec=[(1.37,-.34,.0,.58),(1.,.165,.04,.74),(.79,.24,.63,.94),(.81,.26,.88,.98),(.74,.27,.12,.87),(.69,.61,.09,.89),(.43,.88,.26,.91),(.38,.93,.97,.95),(.21,.98,1.,1.),(.02,1.,1.,1.)]
    if shape==2:
        sec=[(1.09,-.37,.0,.58),(1.2,.22,.07,.74),(.914,.39,.18,.81),(.77,.49,.59,.87),(.75,.51,.51,.68),(.68,.53,.04,.64),(.795,.78,.05,.81),(.756,.84,.83,.94),(.53,.93,.99,.97),(.03,.987,1.,.97)]
    if shape==3:
        sec=[(1.25,-.61,.0,.52),(1.02,.16,.09,.71),(.97,.41,.11,.73),(.965,.62,.48,.77),(.82,.76,.98,.89),(.5,.91,1.,1.),(.01,.973,1.,1.)]
    p=[];tint=[];uv=[]
    lean=rx*rng.uniform(-.81,.81)
    if shape==1:lean=rx*(rng.choice([-1,1])*rng.uniform(.79,1.19))
    if shape==2:lean=rx*(-.41+.84*np.sin(theta*4.3))
    slope=rng.uniform(-.63,.65)
    long=rng.uniform(-.15,.25)
    tinting=rng.uniform(.8,1.15)
    facets=rng.uniform(-.22,.19,len(boundary))
    for j,(scale,rise,frost,bright) in enumerate(sec):
        t=boundary*scale
        t[:,0]+=lean*rise
        t[:,1]+=rz*.064*np.sin(9.*rise+facets*6.)*scale
        t[:,1]+=rz*(long*rise)
        xy=o+np.outer(t[:,0],u)+np.outer(t[:,1],w)
        ht=h*rise+base + t[:,0]*slope+.23*t[:,1]+facets*h*.39*scale
        if j==0:ht[:]=-7.64
        if j==len(sec)-1:ht+=.065*h
        p.append(coord(xy[:,0],ht,xy[:,1]))
        body=wash('208da9','3b4658',stone)
        snow=ink('d3e6ee')
        coat=wash(body,snow,frost)
        tint.append(coat*bright*tinting*(1.+facets[:,None]*.92))
        uv.append(terrain_uv(2.+frost,stone+facets*.04))
    p,tint,uv=[np.array(a) for a in (p,tint,uv)]
    # Split vertical facets. Undersides are wholly inside the moraine.
    order=np.column_stack([np.arange(8),np.roll(np.arange(8),-1)]).reshape(-1)
    mask=np.tile(np.arange(15)%2==0,(len(sec)-1,1))
    indices=grid_topology(len(sec),16,loop=False,cells=mask)
    cap=(len(sec)-1)*16+np.array([[0,2*i,2*i+2] for i in range(1,7)])
    # Keep even the undercut roots outside the exact beveled containment.
    direction=unit(p[1:,:,(0,2)].mean(axis=(0,1))-O)
    direction=w if not np.all(np.isfinite(direction)) else direction
    for _ in range(3):
        penetration=np.max(ring_dist(p[...,0],p[...,2]))+.55
        if penetration<.001:break
        p[...,0]+=direction[0]*(.025+1.6*penetration)
        p[...,2]+=direction[1]*(.025+1.6*penetration)
    append(p[:,order],np.vstack([indices,cap]),tint[:,order],uv[:,order])

def natural_bridge(az,dist,span,rise,section,stone,seed):
    # Oblique sandstone and blue-firn bridges across two scoured outfalls.
    # The soffit, shoulder, steep face, drift and top are one manifold.
    rng=np.random.default_rng(seed)
    theta=np.radians(az)
    u=polar(theta+np.pi/2.)
    w=polar(theta)
    o=O+w*(profile_radius(theta)+dist)
    rim=[[-.78,.41,.81],[-.92,.17,.18],[-.96,-.17,.07],[-.68,-.65,.08],[-.23,-.83,0.],[.45,-.69,0.],[.81,-.26,.12],[.91,.38,.16],[.73,.63,.94],[.26,.78,.99],[-.51,.7,.98]]
    parts=np.array(rim)
    p=[];tint=[];uv=[]
    cols=len(rim)
    m=29
    ts=np.linspace(-np.pi*.54,np.pi*.54,m)
    shear=noise(64+seed,m,1.1)*.063
    split=noise(33+seed,cols,.55)*.082
    for j,t in enumerate(ts):
        localup=unit(np.array([rise*np.sin(t),span*np.cos(t)]))
        width=section*(.81+.51*(np.sin(t)**2)+shear[j]+split*.42)
        drift=parts[:,1]*width*(1.+split*.4)
        along=span*np.sin(t)+drift*localup[0]+.13*np.cos(5.3*t)
        outward=parts[:,0]*width+.35*np.sin(3*t)+.21*along
        y=-.72+rise*np.cos(t)+drift*localup[1]+.3*np.sin(4.2*t)+.25*shear[j]
        xy=o+np.outer(along,u)+np.outer(outward,w)
        p.append(coord(xy[:,0],y,xy[:,1]))
        snow=parts[:,2]*(.36+.64*sm(-.07,.75,localup[1]))
        occlusion=.61+.34*sm(-.63,.18,parts[:,1])
        base=wash('3795af','424d5c',stone)
        c=wash(base,'daebf2',snow)*occlusion[:,None]*(1.+shear[j])
        tint.append(c)
        uv.append(terrain_uv(2.+snow,stone))
    idx=grid_topology(m,cols)
    append(np.array(p),idx,np.array(tint),np.array(uv))

def ridges():
    # A few authored motifs with very different scales and negative spaces.
    rng=np.random.default_rng(9542)
    for az,dist,w,b,h,rockiness,count in [
        (24,6.45,1.95,1.54,2.06,.91,3), (47,5.51,1.11,1.12,3.98,.16,4),
        (74,5.67,1.68,1.16,3.46,.18,3),(118,4.56,1.65,1.36,5.56,.33,5),
        (159,5.27,1.36,1.34,4.21,.24,4),(201,4.95,2.12,1.35,4.87,.33,4),
        (237,4.95,1.76,1.28,5.9,.85,3),(256,5.54,1.58,1.47,4.49,.94,3),
        (286,6.72,1.86,1.7,2.52,.87,3),(318,4.86,1.21,1.1,4.7,.76,4),
        (344,4.97,1.24,1.33,3.94,.18,4)]:
        for i in range(count):
            frac=i/(count-1)-.5
            size=rng.uniform(.68,1.19)
            style={24:3,47:1,74:2,118:1,159:1,201:2,237:2,256:2,286:3,318:1,344:1}[az]
            if i==0 and az not in [24,286]:style=0
            rock(az,dist+rng.uniform(-.62,.39),frac*w*count*1.1,w*size,b*size,h*(1.15-.86*abs(frac)+rng.uniform(-.29,.29)),.06,rockiness,rng,style)
        # Dislodged, half-buried toe slabs taper the contact with the shelf.
        if az not in [24,286]:
            for i in range(2 if az in [47,159,318] else 3):
                off=rng.uniform(-w*count*.42,w*count*.42)
                rock(az,dist-1.42+rng.uniform(-.28,.17),off,w*rng.uniform(.51,.91),b*.79,h*rng.uniform(.27,.44),.24,sat(rockiness+rng.uniform(-.18,.27)),rng,3)
    natural_bridge(5.9,5.4,4.7,4.68,1.17,.16,19)
    natural_bridge(274.5,5.36,3.83,5.53,1.47,.85,25)

if __name__=="__main__":
    powder()
    h=floor_mesh()
    moraine(h)
    range_mesh(False)
    range_mesh(True)
    ridges()
    export(h)
