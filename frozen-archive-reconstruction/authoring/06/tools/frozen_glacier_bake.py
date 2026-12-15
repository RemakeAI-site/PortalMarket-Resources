"""Portal Market, ID5. Bake original dual-surface glacier, collision and hand-authored machinery.
From project root: python tools/frozen_glacier_bake.py
Requires Python 3, numpy, scipy and Pillow. No source art downloads.
Writes only scripts/frozen_glacier.bin and a local inspection map work/frozen_glacier_mask.png.
Lengths in metres. mesh ids match NAMES in scripts/frozen_glacier.gd."""
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
import struct,zlib,math
from PIL import Image,ImageDraw
from collections import defaultdict
rng = np.random.default_rng(5913113)
PI=np.pi
TAU=2*PI
Y=np.array([0.,1.,0.])
X=np.array([1.,0.,0.])
Z=np.array([0.,0.,1.])
v=np.array
def normalize(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),.0000001)
def mix(a,b,x):
    return a+(b-a)*x
def ss(a,b,v):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3.-2*t)
def smin(a,b,r):
    return np.minimum(a,b)-.25*r*np.maximum(1.-np.abs(a-b)/r,0)**2
def smax(a,b,r):
    return -smin(-a,-b,r)
def hue(h):
    if isinstance(h,str): return np.frombuffer(bytes.fromhex(h),np.uint8).astype(float)/255.
    return np.asarray(h,float)
def sample(x,y,z,period=1):
    return (np.sin(x/period+1.47*np.sin((y-.4*z)/period))*np.cos((z-.64*x)/period)+.62*np.cos((y+.76*z)/period))
mesh=defaultdict(list)
physical=[]
extra_masks=[]
pressure_masks=[]
def normals(p,t):
    n=np.zeros_like(p,dtype=float)
    a,b,c=p[t].transpose((1,0,2))
    face=np.cross(b-a,c-a)
    for k in range(3): np.add.at(n,t[:,k],face)
    return normalize(n)
def add(id,p,t,col,kind=2.,em=0.,n=None,opaque=1.,phys=False):
    p=np.asarray(p,dtype=float).reshape(-1,3)
    t=np.asarray(t,int).reshape(-1,3)
    if n is None:n=normals(p,t)
    if phys:physical.append(p[t])
    c=np.empty((len(p),4))
    c[:,:3]=hue(col)
    c[:,3]=opaque
    uv=np.empty((len(p),2));uv[:,0]=kind;uv[:,1]=em
    mesh[id].append((p,n,c,uv,t))
def field(x,y,z):
    # Higher-frequency rippling above the accessible zone, with creases cut along the flow.
    a=ss(1.35,6,y)
    bed=(.28*sample(x,.7*y,z,1.35)+.12*sample(x,y,z,.58)+.06*sample(x,y,z,.226))
    shear=ss(2.42,6.1,y)*(.26*np.sin(3.43*z+x*.47-y*.27)+.14*np.sin(8.7*z+.23*y)+.24*np.abs(np.sin(1.82*x+z*.91)))
    xi=x+shear+bed*(.51+a*.68)-a*(y-4)*.042
    zi=z+shear*.54+.41*bed+.115*np.cos(x*1.55+y*.43)
    # Irregular coalescing ice buttresses. Superelliptic cross-sections, taper and shear.
    def fin(cx,cz,rx,rz,h,skew,lean=.0,e=2.9):
        taper=1.+.11*a*np.maximum(y-4.,0.)/h*3.
        u=(xi-cx+skew*(zi-cz)+lean*y)/rx*taper
        w=(zi-cz)/rz*taper
        side=(np.power(abs(u)**e+abs(w)**e,1/e)-1)*min(rx,rz)
        top=y-h+.58*bed+.77*u+.46*w+.23*np.sin(zi*2.7+xi)
        return smax(side,top,.64)
    rim=fin(16.6,-7.42,5.25,8.03,5.62,.015,.0,5.3)
    for spec in [
        (14.63,-3.64,1.24,2.18,7.94,-.245,-.015),
        (16.71,-4.88,1.44,2.42,9.71,-.32,.067),
        (16.58,-10.16,1.27,2.39,10.48,-.29,.109),
        (13.19,-9.54,1.31,1.49,8.48,-.14,.033),
        (11.94,-3.15,.88,2.53,6.52,.045,-.012),
        (12.52,-5.52,1.48,2.41,7.71,-.16,-.079),
        (13.52,-7.41,1.41,2.31,7.58,.22,-.031),
        (13.13,-1.66,1.93,2.50,5.68,.22,.038),
        (16.12,-1.8,2.33,2.51,7.56,-.30,-.064),
        (18.89,-2.62,2.20,3.06,9.12,-.17,-.036),
        (20.27,-5.62,1.76,3.67,11.9,-.08,.029),
        (17.91,-7.75,2.42,3.81,10.8,.34,-.065),
        (14.84,-5.38,1.95,2.66,7.44,-.15,-.015),
        (12.85,-8.70,1.49,2.16,6.52,.17,-.021),
        (13.34,-11.63,2.02,2.92,8.13,-.085,-.061),
        (16.16,-12.45,2.65,3.48,7.39,.175,-.059),
        (19.55,-12.8,2.14,2.69,8.72,-.155,.035),
        (20.14,-10.11,1.76,2.37,9.96,.122,.053)]:
        rim=smin(rim,fin(*spec),.41)
    # Split the crown into two nested crevasses, with wind sculpting.
    trench=np.abs(xi+.24*zi-15.09+.18*np.sin(zi*2.1))-(y-6.38)*.17
    rim=smax(rim,-np.maximum(trench,6.53-y),.32)
    trough=np.abs(zi-.39*xi+13.50+.06*np.sin(xi*5.))-(y-7.5)*.177
    rim=smax(rim,-np.maximum(trough,7.66-y),.23)
    # The playable boundary of this component belongs to the thin eastern
    # strip. Clip only the outside skin, never the carved distance field.
    pressure=np.clip(.041*bed,-.035,.035)
    rim=smax(rim,11.082-x+pressure,.23)
    rim=smax(rim,x-21.921+pressure,.23)
    rim=smax(rim,z-.91+pressure,.26)
    rim=smax(rim,-15.918-z+pressure,.28)
    rim=np.maximum(rim,-.92-y)
    # Hollow out two raised vaults and a constricted ice saddle, joined by arched throats.
    j=.064*sample(x,.9*y,z,.56)+.067*sample(x,y,z,.91)+.033*sample(x,y,z,.217)
    u=x+j
    w=z+.7*j+.036*np.sin(y*3.-x)
    def dome(cx,cz,rx,rz,h,k=1.2):
        return (np.sqrt(((u-cx)/rx)**2+((w-cz)/rz)**2+(np.maximum(y-k,0)/(h-k))**2)-1)*min(rx,rz)
    def conduit(ax,az,bx,bz,r,h,k=.99):
        t=np.clip(((u-ax)*(bx-ax)+(w-az)*(bz-az))/((bx-ax)**2+(bz-az)**2),0,1)
        return (np.sqrt(((u-mix(ax,bx,t))/r)**2+((w-mix(az,bz,t))/r)**2+(np.maximum(y-k,0)/(h-k))**2)-1)*r
    void=dome(16.22,-5.05,4.12,3.73,5.41)
    for d in [dome(18.14,-6.95,3.08,2.37,8.24,2.47),
              dome(17.27,-3.22,3.29,1.85,4.94),
              conduit(13.01,2.5,13.15,-2.96,1.25,3.89),
              conduit(13.48,-1.69,15.46,-2.96,1.08,3.54),
              conduit(13.11,-2.29,13.25,-5.44,1.16,4.54),
              conduit(8.,-6.98,15.85,-6.83,1.375,4.47),
              conduit(15.53,-6.73,15.49,-11.65,1.34,3.88),
              dome(17.32,-12.45,3.69,2.45,5.65),
              conduit(16.59,-12.46,16.46,-18.48,1.29,3.45),
              conduit(15.55,-10.88,12.97,-11.03,.82,2.91),
              conduit(12.97,-11.03,13.19,-13.02,.86,2.82),
              conduit(13.19,-13.02,15.55,-13.52,.92,3.28)]:
        void=smin(void,d,.42)
    # Closed, elevated viewing aperture punched westward from the Heart of the Glacier.
    eye=np.sqrt(((z+6.85+.22*bed)/1.84)**2+((y-4.1)/1.84)**2)-1
    void=smin(void,np.maximum(eye*2,x-18.36),.43)
    # Irregular shaft in the ceiling, above the suspension yoke.
    shaft=np.sqrt(((xi-18.13)/1.69)**2+((zi+6.86)/1.28)**2)-1
    void=smin(void,np.maximum(shaft,5.63-y),.54)
    # Single crooked pillar in the rear chapel, shaped by the two flows.
    pillar=np.sqrt(((u-14.14)/.49)**2+((w+12.02)/.61)**2)-1
    void=smax(void,-pillar*.53,.38)
    return smax(rim,-void,.29)+.046*sample(x,y,z,.145), void, rim
def extract(val,step,offset):
    # Dual surface net; each sign-changing edge is shared by four adjacent cells.
    v=val<0
    mask=nd.maximum_filter(v,size=2)!=nd.minimum_filter(v,size=2)
    mask[[0,-1],:,:]=False
    mask[:,[0,-1],:]=False
    mask[:,:,[0,-1]]=False
    ids=np.full(val.shape,-1,int)
    ids[mask]=np.arange(mask.sum())
    points=np.zeros((mask.sum(),3))
    count=np.zeros(mask.sum())
    faces=[]
    for i in range(3):
        vec=np.eye(3,dtype=int)[i]
        j=np.roll(vec,1);k=np.roll(vec,2)
        cuts=(v!=np.roll(v,-1,axis=i))
        cuts[tuple([slice(0,-1) if g!=i else -1 for g in range(3)])]=False
        start=np.array(np.where(cuts)).T
        a=val[tuple(start.T)];b=val[tuple((start+vec).T)]
        crossing=start+(a/(a-b))[:,None]*vec
        q=np.array([ids[tuple((start+delta).T)] for delta in [vec,vec+j,vec+j+k,vec+k]]).T
        valid=np.all(q>=0,axis=1)
        q=q[valid];crossing=crossing[valid]
        for c in range(4):
            np.add.at(points,q[:,c],crossing)
            np.add.at(count,q[:,c],1)
        q[a[valid]>0]=q[a[valid]>0,::-1]
        faces.extend([q[:,[0,1,2]],q[:,[0,2,3]]])
    p=offset+points/np.maximum(count[:,None],1)*step
    f=np.vstack(faces)
    keep=np.bincount(f.ravel(),minlength=len(p))>0
    p=p[keep];f=(np.cumsum(keep)-1)[f]
    # Slight fairing where multiple joins converge; keep layered ice spurs.
    assoc=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]])
    for fac in [.33,-.105]:
        mean=np.zeros_like(p)
        np.add.at(mean,assoc[:,0],p[assoc[:,1]])
        p=mix(p,mean/np.maximum(np.bincount(assoc[:,0])[:,None],1),fac)
    return p,f
def glacier():
    step=.326
    origin=np.array([9.08,-1.7,-17.65])
    x,y,z=np.ogrid[origin[0]:23.95:step,origin[1]:14.0:step,origin[2]:2.53:step]
    full,_,_=field(x,y,z)
    assert not np.any(full[[0,-1],:,:]<0) and not np.any(full[:,[0,-1],:]<0) and not np.any(full[:,:,[0,-1]]<0)
    p,t=extract(full,step,origin)
    # Cull the buried underside, keep a skirt penetrating the adjoining snow.
    t=t[np.max(p[t,1],axis=1)>-.33]
    keep=np.bincount(t.ravel(),minlength=len(p))>0
    p=p[keep];t=(np.cumsum(keep)-1)[t]
    n=normals(p,t)
    x,y,z=p.T
    _,cave,rim=field(x,y,z)
    inside=ss(.43,-.93,cave+rim)
    turbulence=sample(x,y,z,.71)*.14+sample(x,y,z,.23)*.09
    flow=y-.185*x-.109*z+.45*np.sin(x*.73+z*.48)+.18*sample(x,y,z,1.32)
    # Bake interstratal colour and light wells; atmospheric scattering is shader-side.
    ice=mix(hue("215d83"),hue("9bdef0"),np.clip(.46+.22*np.sin(flow*2.94)+turbulence+.25*n[:,1],0,1)[:,None])
    deep=mix(hue("102147"),hue("2188ac"),np.clip(.48+.19*np.sin(flow*3.48)+turbulence+.055*n[:,1],0,1)[:,None])
    deep+=hue("308075")*np.exp(-((x-17.7)**2+(y-4.)**2+(z+7.)**2)[:,None]*.17)
    deep+=hue("461873")*np.exp(-((x-15.4)**2+(y-1.6)**2+(z+12.65)**2)[:,None]*.133)
    c=mix(ice,deep,inside[:,None])
    snow=np.maximum(ss(-.06,.82,n[:,1]+turbulence*1.07)*ss(.86,4.89,y),ss(.76,-.06,y)*(.94+turbulence))
    snow*=1.-inside*.83
    ao=ss(.04,1.17,y)*.28+.72
    c=mix(c,hue('e5f4fb'),snow[:,None])*ao[:,None]
    add(0,p,t,c,0.,.047+.132*inside,n,snow)
    # Keep only faces that a character can contact. No hidden full-resolution roof physics.
    # The simplified standable profile is fitted below during legacy-mask export.
    global outer_p,outer_t
    outer_p,outer_t=p,t
    print('ice extent' ,p.min(0).round(2),p.max(0).round(2),'triangles',len(t))
    # Thin, smoothly graded lens of clear pressure ice; no abrupt step over the terrain.
    i,j=np.mgrid[0:33,0:51]
    x=10.62+i*.352;z=-16.38+j*.351
    _,cave,rim=field(x,0,z)
    depth=ss(.54,-.58,rim)
    y=-.06+.116*depth+.008*np.sin(2.2*x+.29*z)
    y+=.016*np.exp(-((x-18.4)**2)/3.45)
    p=np.stack([x,y,z],-1).reshape(-1,3)
    k=(i[:-1,:-1]*51+j[:-1,:-1]).ravel()
    t=np.concatenate([np.stack([k,k+1,k+52],1),np.stack([k,k+52,k+51],1)])
    t=t[np.max(p[t,1],axis=1)>-.007]
    shade=ss(.4,-1.1,cave)
    c=mix(hue("123654"),hue("458db1"),(.12+.73*shade+.09*sample(x,0,z,1))[:,:,None])
    c+=hue('3b9c9b')*np.exp(-((x-17.9)**2+(z+6.93)**2)[:,:,None]*.61)
    c+=hue('64359c')*np.exp(-((x-13.2)**2+(z+11.52)**2)[:,:,None]*.57)
    c=mix(hue('cde5ef'),c,depth[:,:,None])
    add(1,p,t,c.reshape(-1,3),1.,.112,n=np.tile(Y,(len(p),1)))
def packed(a,code):
    a=np.asarray(a)
    if code==30:a=a.ravel().astype('<i4')
    else:a=a.astype('<f4')
    return struct.pack('<III',8+a.nbytes,code,len(a))+a.tobytes()
def stress():
    # 3D surface uses this seamless, four-channel ice/air/cracking map for every sector.
    pr=np.random.default_rng(433)
    y,x=np.mgrid[0:192,0:192]
    def noise(h,w):
        a=pr.normal(size=(h,w))
        return nd.map_coordinates(a,[y*h/192,x*w/192],mode='grid-wrap',order=3)
    g=sum([noise(i,i)*s for i,s in [(4,.51),(8,.25),(16,.14),(35,.1),(69,.075),(121,.042)]])
    warp=noise(7,7)*1.3+noise(24,24)*.69+noise(112,112)*.22
    p=np.asarray(pr.uniform(0,192,(17,2)))
    delta=np.abs((np.stack((x+warp,y+1.24*warp),-1)[:,:,None,:]-p+96)%192-96)
    d=np.sqrt(np.sum(delta**2,axis=-1))
    d.sort(axis=-1)
    split=np.clip((1.-ss(.33,1.73,d[:,:,1]-d[:,:,0]))*(.81+noise(21,21)*.21),0,1)
    ripples=noise(48,9)*.157+noise(121,23)*.114
    bubbles=pr.uniform(0.,1.,(192,192))
    result=np.uint8(np.clip(np.stack((.48+.22*g,split,.5+ripples,bubbles),-1),0,1)*255)
    return struct.pack('<III',8+result.nbytes,29,result.nbytes)+result.tobytes()
def export():
    # 10 cm legacy-save cells; conservative character-sized clearance around authored solids.
    z,x=np.mgrid[-17.2:2.26:.1,9.8:23.21:.1]
    assert x.shape==(195,135)
    profile=np.min([field(x,y,z)[0] for y in [.26,.82,1.51,1.71]],axis=0)
    for mask in pressure_masks:profile=np.minimum(profile,mask(x,z))
    contour(x,z,profile-.027)
    occ=profile<.42
    for func in extra_masks:occ|=func(x,z)
    payload=stress()+struct.pack('<I',len(mesh))
    for k,items in sorted(mesh.items()):
        p,n,c,uv,t=zip(*items)
        offsets=np.cumsum([0]+[len(g) for g in p])
        tri=np.concatenate([b+a for a,b in zip(offsets,t)])
        print(k,'verts',offsets[-1],'triangles',len(tri))
        payload+=struct.pack('<I',k)
        for a,code,quant in [(p,36,2048),(n,36,512),(c,37,255),(uv,35,512)]:
            data=np.vstack(a)
            if code==37:data=np.clip(data,0.,1.)
            assert np.all(np.isfinite(data))
            payload+=packed(np.round(data*quant)/quant,code)
        payload+=packed(tri[:,::-1],30)
    col=np.vstack(physical).reshape(-1,3,3)[:,::-1,:]
    payload+=packed(np.round(col.reshape(-1,3)*2048)/2048,36)
    file=struct.pack('<4sI',b'FGA1',len(payload))+occ.astype('uint8').tobytes()+zlib.compress(payload,9)
    Path('scripts/frozen_glacier.bin').write_bytes(file)
    print('collision faces',len(col),'compressed',len(file),'raw',len(payload))
    pic=Image.fromarray(np.uint8(np.where(occ,44,210))).convert('RGB').resize((540,780),0)
    pen=ImageDraw.Draw(pic)
    for cx,cz in [(13,.7),(11,-7),(16.5,-15.8),(15.5,-9.6),(18.45,-3.85),(18.35,-11.2)]:
        px=(cx-9.75)*40;py=(cz+17.25)*40
        pen.ellipse([px-6,py-6,px+6,py+6],fill='red')
    pic.save('work/frozen_glacier_mask.png')


# ---------------------------------------------------------------------------
# Geometry operators. Positive Y is up; all mesh winding is converted to
# Godot clockwise at final serialization.
def grid(m,n,loop=True):
    i,j=np.mgrid[0:m-1,0:(n if loop else n-1)]
    a=(i*n+j).ravel()
    b=(i*n+(j+1)%n).ravel()
    return np.concatenate([np.stack([a,a+n,b+n],1),np.stack([a,b+n,b],1)])
def lathe(id,o,profile,sides,col,kind=2.,em=.0,start=.0,stretch=1.,axis=Y,phys=False,lean=(0.,0.)):
    # Radius-height sections can contain undercuts. Each ring has its own tint.
    o=np.asarray(o)
    axis=normalize(np.array(axis))
    r=normalize(np.cross(axis,Z if abs(axis[2])<.9 else X))
    side=np.cross(r,axis)
    a=np.linspace(0,TAU,sides,endpoint=False)+start
    ring=np.cos(a)[:,None]*r+stretch*np.sin(a)[:,None]*side
    coords=[];tint=[]
    for j,item in enumerate(profile):
        rad,y=item[:2]
        coords.append(o+ring*rad+y*(axis+lean[0]*X+lean[1]*Z))
        tint.extend([hue(item[2] if len(item)>2 else col)]*sides)
    add(id,np.vstack(coords),grid(len(profile),sides),tint,kind,em,phys=phys)
def bar(id,a,b,w,h,col,kind=2.,em=.0,up=Y,phys=False):
    a,b=np.array(a),np.array(b)
    dr=normalize(b-a)
    if abs(np.dot(dr,up))>.98:up=X if abs(dr[0])<.85 else Z
    r=normalize(np.cross(dr,up))*w/2
    s=normalize(np.cross(r,dr))*h/2
    pts=np.array([a-r-s,a+r-s,a+r+s,a-r+s,b-r-s,b+r-s,b+r+s,b-r+s])
    quads=np.array([[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])
    t=np.array([[0,1,2],[0,2,3]])
    pp=pts[quads].reshape(-1,3)
    ff=np.concatenate([t+4*i for i in range(6)])
    add(id,pp,ff,col,kind,em,phys=phys)
def tube(id,control,r,col,kind=2.,em=.0,sides=6,loop=False):
    p=np.asarray(control,float)
    if loop:
        dp=normalize(np.roll(p,-1,axis=0)-np.roll(p,1,axis=0))
    else:dp=normalize(np.gradient(p,axis=0))
    base=X if abs(dp[0,0])<.84 else Y
    offsets=[]
    for d in dp:
        base=normalize(base-d*np.dot(base,d))
        side=np.cross(base,d)
        a=np.linspace(0,TAU,sides,endpoint=False)
        offsets.append(np.cos(a)[:,None]*base+np.sin(a)[:,None]*side)
    off=np.array(offsets)
    if loop:
        off=np.concatenate([off,off[:1]])
        p=np.concatenate([p,p[:1]])
    add(id,p[:,None,:]+off*r,grid(len(p),sides),col,kind,em,n=off.reshape(-1,3))
def torus(id,o,r,w,col,kind=2.,em=0.,axis=Y,sides=24,minor=5):
    axis=normalize(np.asarray(axis))
    u=normalize(np.cross(axis,Z if abs(axis[2])<.89 else X))
    wdir=np.cross(u,axis)
    a=np.linspace(0,TAU,sides,endpoint=False)
    tube(id,np.asarray(o)+r*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*wdir),w,col,kind,em,sides=minor,loop=True)
def surface(id,pts,col,kind=2.,em=.0,phys=False):
    pts=np.asarray(pts)
    tris=np.array([[0,1,2],[0,2,3]])
    add(id,pts,tris,col,kind,em,phys=phys)
def shell(pts):
    physical.append(np.array(pts)[[[0,1,2],[0,2,3]]])
def occupancy(x1,x2,z1,z2,pad=.32):
    extra_masks.append(lambda x,z:(x>x1-pad)&(x<x2+pad)&(z>z1-pad)&(z<z2+pad))
def cyl_hit(o,r,h,count=12):
    a=np.linspace(0,TAU,count,endpoint=False)
    base=o+r*(np.cos(a)[:,None]*X+np.sin(a)[:,None]*Z)
    physical.append(np.vstack([base,base+Y*h])[grid(2,count)])
    extra_masks.append(lambda x,z:(x-o[0])**2+(z-o[2])**2<(r+.36)**2)
def ramp():
    # Projecting field observatory, its walkable surface and rail collision.
    iron='21384b';bronze='b66936';steel='a3bbc4';rail='e6a558';dark='11253a'
    ox=13.22
    za=-2.69;zb=-4.89;zc=-5.99
    el=1.045
    path=[(za,.014,.565),(zb,el,.565),(zb-.19,el,.77),(zc+.19,el,.77),(zc,el,.57)]
    for j in range(len(path)-1):
        a,b=path[j:j+2]
        z1,y1,w1=a;z2,y2,w2=b
        pts=np.array([[ox-w1,y1,z1],[ox+w1,y1,z1],[ox+w2,y2,z2],[ox-w2,y2,z2]])
        surface(3,pts,iron,phys=True)
        for k,m in [(0,3),(2,1)]+([(3,2)] if j==len(path)-2 else []):
            edge=np.array([pts[m],pts[k],pts[k]-Y*.19,pts[m]-Y*.19])
            surface(3,edge,dark)
            slab=[pts[k]+Y*1.01,pts[m]+Y*1.01,pts[m]*[1,0,1]-Y*.07,pts[k]*[1,0,1]-Y*.07]
            shell(slab)
            bar(3,pts[m]-Y*.064,pts[k]-Y*.064,.077,.089,bronze)
            # Rails broken at track changes; inset lamps mark the way without blocking the view.
            for height,thick,c in [(.94,.052,rail),(.48,.034,steel)]:
                tube(3,[pts[m]+Y*height,pts[k]+Y*height],thick*.63,c)
            bar(3,pts[k],pts[k]+Y*.94,.065,.065,steel)
            if j==len(path)-2:bar(3,pts[m],pts[m]+Y*.94,.07,.07,steel)
            bar(3,pts[m]+Y*.075,pts[k]+Y*.075,.038,.034,'ffbc69',3,.67)
    for side in (-1,1):
        for x,z,y in [(ox+.51*side,za-.025,.025),(ox+.52*side,zb+.32,el-.14),(ox+.65*side,zc+.32,el)]:
            if y>.1:
                bar(3,[x,.012,z],[x,y,z],.13,.14,iron)
                lathe(3,[x,0,z],[(.21,.042),(.21,.10),(.16,.18),(.10,.19)],8,'5b8394')
            if y>.8:
                lathe(3,[x,y+.86,z],[(.075,-.09),(.084,-.04),(.082,.065),(.046,.09),(.003,.095)],8,'ffbc72',3,.48)
                bar(3,[x,y+.56,z],[x,y+.83,z],.08,.08,'465758')
        bar(3,[ox+.61*side,.02,zb+.3],[ox+.61*side,el-.13,zc+.34],.075,.068,'587990')
        bar(3,[ox+.61*side,el-.13,zb+.31],[ox+.61*side,.04,zc+.29],.075,.068,'587990')
        p=np.array([ox+.554*side,(el+.014)/2,(za+zb)/2])
        bar(3,p-Y*.07,p+Y*.94,.066,.066,steel)
    for i in range(18):
        t=(i+.45)/18
        y=mix(.014,el,t)+.007
        z=mix(za,zb,t)
        bar(3,[ox-.498,y,z],[ox+.498,y,z],.061,.014,'688599' if i%4 else 'cba170')
    for i in range(7):
        z=zb-.116-i*.146
        bar(3,[ox-.52,el+.004,z],[ox+.52,el+.004,z],.052,.012,'6b96ac')
    # Table with engraved reactor schematic, grounded under the central front top rail.
    bar(3,[ox,el-.11,zc+.046],[ox,el+.872,zc+.046],.106,.094,dark)
    bar(3,[ox-.42,el+.83,zc+.05],[ox+.42,el+.83,zc+.05],.196,.13,iron)
    for i in range(6):
        x=ox-.27+.108*i
        bar(3,[x-.02,el+.835,zc+.152],[x+.02,el+.835,zc+.152],.014,.052,'61e1ef' if i<4 else 'ffc569',3,.56)
    occupancy(12.62,13.82,zb,za);occupancy(12.43,14.,zc,zb)
def heart():
    O=np.array([18.14,0,-7.04])
    metal='395765';ink='172d43';pearl='a8cad3';gold='ca7834';cream='f5bb78';aqua='54e3f7';jade='32a3ad'
    # Fractured octagonal coolant pedestal with recessed luminous seams.
    lathe(2,O,[(1.36,-.09,ink),(1.32,.18),(1.08,.34,pearl),(1.08,.47),(1.19,.51,ink),(1.19,.61),(1.12,.66,pearl),(.95,.68),(.84,1.04,ink),(.83,1.41),(.76,1.58,pearl),(.024,1.59,ink)],12,metal)
    cyl_hit(O,1.325,2.4)
    for y,r,tint,w,k,e in [(.41,1.098,aqua,.027,3.,.78),(.55,1.2,gold,.04,2.,0.),(.77,1.064,cream,.039,2.,0.),(1.37,.89,aqua,.034,3.,.7)]:
        torus(2,O+Y*y,r,w,tint,k,e,sides=18)
    # Continuous sculptural cryostat through the shaft, mirrored upper hood and basal cup.
    for sign,origin in [(1,1.45),(-1,6.45)]:
        section=[(.42,.0),(.72,.02,pearl),(.85,.21),(.88,.31,gold),(1.11,.41,ink),(1.22,.58),(1.24,.72,pearl),(1.08,.78),(.94,.76,ink),(.86,.66,gold),(.53,.65),(.025,.66,ink)]
        if sign==-1:section=section[::-1]
        lathe(2,O+Y*origin,[(a[0],sign*a[1],a[2] if len(a)>2 else metal) for a in section],16,metal)
        torus(2,O+Y*(origin+sign*.61),1.209,.057,gold,sides=24)
        torus(2,O+Y*(origin+sign*.73),.904,.044,aqua,3,.74,sides=22)
        for j in range(8):
            a=TAU*(j+.5)/8
            radial=np.cos(a)*X+np.sin(a)*Z
            p=O+Y*origin
            bar(2,p+radial*.77+Y*(sign*.11),p+radial*1.21+Y*(sign*.55),.15,.095,pearl)
            bar(2,p+radial*.82+Y*(sign*.12),p+radial*1.20+Y*(sign*.46),.055,.052,'ffb755',3,.73)
    # Three alternating winding blades cage the hot geometric seed.
    for k in range(3):
        t=np.linspace(0,1,25)
        a=TAU*k/3+t*2.47
        r=.36+.43*np.sin(PI*t)**.86
        h=2.11+t*3.67
        path=O+np.stack([r*np.cos(a),h,r*np.sin(a)],1)
        tube(2,path,.082,'1e8298',sides=6)
        tube(2,path+np.stack([.076*np.cos(a),np.zeros_like(a),.076*np.sin(a)],1),.023,'85f9ff',3,.82,sides=4)
    lathe(2,O,[(.107,2.17),(.254,2.52,'32badf'),(.213,2.88),(.371,3.27,'eaffe4'),(.526,3.89,'ffda66'),(.418,4.27,'ffe986'),(.237,4.72,'7af4f5'),(.28,5.25),(.135,5.85)],7,'35ffff',3,.84,.19)
    for s in (-1.,1.):
        axis=normalize(np.array([.176*s,1.,.254*s]))
        torus(2,O+Y*(3.92+s*.5),1.19,.075,metal,axis=axis,sides=32)
        torus(2,O+Y*(3.92+s*.5),1.235,.035,'63f7ef',3,.89,axis=axis,sides=32)
        torus(2,O+Y*(3.92+s*.5),1.108,.023,gold,axis=axis,sides=24)
    # Ducting sits off the aperture centre. The uninterrupted view is from -X.
    for j in range(4):
        a=TAU*(j+.5)/4
        d=np.cos(a)*X+np.sin(a)*Z
        s=np.cross(d,Y)
        def pole(g,h,l=0): return O+g*d+h*Y+l*s
        pts=[pole(1.16,.19),pole(1.17,.73),pole(.91,1.24),pole(.98,1.86),pole(1.43,2.41),pole(1.51,3.50),pole(1.49,4.67),pole(1.38,5.43),pole(.97,5.96),pole(.96,6.26),pole(1.19,6.69),pole(1.29,7.23),pole(2.42,8.48)]
        tube(2,pts,.128,ink,sides=7)
        tube(2,np.array(pts)+d*.091,.052,cream if j%2 else jade,sides=5)
        for i in [3,4,6,7,9,10]:
            direct=normalize(pts[i+1]-pts[i-1])
            lathe(2,pts[i],[(.13,-.111),(.17,-.075),(.17,.074),(.13,.104)],7,gold if i%2 else pearl,axis=direct)
        for z in (-.10,.10):
            bar(2,pole(1.04,1.97,z),pole(1.44,2.36,z),.069,.072,metal)
            bar(2,pole(1.44,5.43,z),pole(1.04,5.86,z),.062,.081,metal)
        for i in range(4):
            h=2.48+i*.18
            bar(2,pole(1.445,h,-.16),pole(1.445,h,.16),.23,.077,pearl)
        bar(2,pole(1.51,3.19),pole(1.52,4.78),.205,.195,metal,up=d)
        bar(2,pole(1.62,3.29),pole(1.63,4.71),.054,.043,'ffa055' if j%2 else '59f3f4',3,.67,up=d)
    # A segmented upper thrust ring and insulated pipe clusters disappear into the roof.
    lathe(2,O,[(.42,6.26),(.72,6.46,pearl),(.84,6.67,metal),(.8,6.83,ink),(.62,6.98,pearl),(.53,7.67),(.39,8.03,ink),(.13,8.07)],12,metal)
    for j in range(5):
        a=TAU*j/5
        d=np.cos(a)*X+np.sin(a)*Z
        pts=[O+d*.39+Y*7.7,O+d*.71+Y*8.15,O+d*1.02+Y*8.31,O+d*2.26+Y*8.71]
        tube(2,pts,.094,metal)
        tube(2,np.array(pts)-.105*Y,.034,'eea66d')
    for i in [6.64,6.85,7.17,7.48]:
        torus(2,O+Y*i,.86 if i<7 else .63,.042,cream if i<7 else aqua,3,.42,sides=18)
    # Encased in a heavily cleaved translucent block, not a second opaque ice wall.
    lathe(7,O,[(1.19,.08),(1.38,.63),(1.12,1.56),(1.36,2.33),(1.67,3.34),(1.55,4.56),(1.69,5.25),(1.36,6.33),(1.24,7.35),(1.61,8.59)],11,'79e9ef',start=.13)
    for j in range(6):
        a=TAU*(j+.27)/6;d=np.cos(a)*X+np.sin(a)*Z
        tube(2,[O+d*1.05+Y*.2,O+d*.97+Y*1.13,O+d*.84+Y*1.32],.061,metal)
        bar(2,O+d*1.14+Y*.71,O+d*.93+Y*1.27,.118,.089,gold,up=d)


# ---------------------------------------------------------------------------
def needle(id,origin,axis,r,h,tint='59c9ee',tip='dafaff',sides=5,shine=.078):
    # Faceted, not rotationally uniform: grow short twins along slip lines.
    axis=normalize(np.array(axis))
    r1=normalize(np.cross(axis,X));r2=np.cross(r1,axis)
    a=np.linspace(0,TAU,sides,endpoint=False)+rng.uniform(0,TAU)
    wedge=np.cos(a)[:,None]*r1+np.sin(a)[:,None]*r2
    d=rng.uniform(.82,1.15,(sides,1))
    u=origin+.036*h*r1
    base=origin+wedge*r*d
    mid=origin+axis*.34*h+wedge*r*.63*d
    top=u+axis*.81*h+wedge*r*.22*d
    crown=u+h*axis+.035*r*r1
    p=np.vstack([base,mid,top,crown])
    t=np.vstack([grid(3,sides),[[2*sides+i,3*sides,2*sides+(i+1)%sides] for i in range(sides)]])
    colors=np.concatenate([np.tile(hue(tint),(sides,1)),np.tile(mix(hue(tint),hue(tip),.39),(sides,1)),np.tile(hue(tip),(sides+1,1))])
    add(id,p,t,colors,4.,shine)

def canopy():
    # Project actual ceiling trias rather than guessing an arch height. This
    # keeps the icicle clusters attached even when changing the outer flow.
    tri=outer_p[outer_t]
    p,q,r=tri[:,0],tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]
    den=q[:,0]*r[:,2]-r[:,0]*q[:,2]
    inv=1./np.where(abs(den)>.000001,den,np.inf)
    def roof(x,z):
        dx=x-p[:,0];dz=z-p[:,2]
        u=(dx*r[:,2]-dz*r[:,0])*inv
        v=(dz*q[:,0]-dx*q[:,2])*inv
        y=p[:,1]+u*q[:,1]+v*r[:,1]
        hits=y[(u>=0)&(v>=0)&(u+v<=1)&(y>2.32)&(den>.000001)]
        return np.min(hits) if len(hits) else .0
    points=[(13.13,-.39,.93,.29,.88,11),(12.16,-6.92,.17,1.51,1.18,13),
            (14.,-6.98,.17,1.45,.9,7),(15.66,-8.84,.93,.17,.79,9),
            (16.71,-14.92,.87,.17,.69,9),(17.65,-13.1,.82,.39,.86,6),
            (19.58,-3.71,.41,.72,.69,5),(12.99,-11.63,.37,.45,.45,4),
            (15.66,-4.05,.48,.78,1.34,6),(15.01,-11.53,.39,.53,.74,6),
            (20.11,-7.77,.25,.69,1.35,6)]
    for x,z,w,d,amp,count in points:
        for i in range(count):
            u=rng.uniform(-1,1)
            px=x+u*w+rng.normal()*.088;pz=z+u*d+rng.normal()*.095
            roof_y=roof(px,pz)
            if roof_y < 2.67 or roof_y>7.93:continue
            min_y=3.63 if px<14.3 and -6.31<pz<-2.55 else 2.43
            h=min(amp*rng.uniform(.45,1.38),roof_y-min_y)
            if h<.22:continue
            needle(6,[px,roof_y+.156,pz],[rng.normal()*.018,-1.,rng.normal()*.032],.045+h*.087,h+.15,'338dbc','dbf8fe')
def frosted_relic():
    # Broken astronomical timepiece sealed behind a convex, faulted window.
    O=np.array([17.97,0.,-13.882])
    axis=normalize(-.38*X+.18*Y+Z)
    tangent=normalize(np.cross(Y,axis))
    vertical=np.cross(axis,tangent)
    lathe(4,O,[(.75,-.08,'19375c'),(.74,.132),(.61,.251,'99bee0'),(.474,.279),(.36,.443),(.023,.44)],9,'406392')
    cyl_hit(O,.726,1.77)
    C=O+Y*.916
    for radius,thick,c,style,lit in [(.515,.063,'70412e',2,0),(.551,.03,'e69553',2,.06),(.433,.027,'f5d485',2,.02),(.382,.016,'ffb258',3,.63),(.227,.018,'b9def1',2,0)]:
        torus(4,C+axis*.014,radius,thick,c,style,lit,axis=axis,sides=23,minor=5)
    for i in range(12):
        a=TAU*i/12+.16
        d=np.cos(a)*tangent+np.sin(a)*vertical
        bar(4,C+d*.39+axis*.073,C+d*.503+axis*.073,.04,.055,'ffc484' if i%3==0 else 'df9150',3,.26)
        if i%3==0:bar(4,C+d*.05,C+d*.449,.033,.031,'c7964f')
    d=normalize(.64*tangent+vertical)
    bar(4,C+axis*.04-d*.256,C+axis*.04+d*.395,.05,.06,'ff8061',3,.44)
    lathe(4,C,[(.084,-.057),(.128,.02),(.118,.09),(.084,.142),(.001,.158)],7,'86fff1',3,.39,axis=axis)
    lathe(7,O,[(.69,.13),(.67,.46),(.747,.88),(.64,1.449),(.511,1.628),(.043,1.756)],8,'78aeed',start=.21,stretch=.83,lean=(.037,-.015))
    for j in range(6):
        a=j*TAU/6
        needle(4,O+np.cos(a)*X*.565+np.sin(a)*Z*.51,[.18*np.cos(a),1,.21*np.sin(a)],.097,.42+.14*(1+np.cos(a)),tint='4e66ac',tip='a7eaf8')
    # The hidden tunnel has an amber vein in the pillar at eye level.
    for j in range(11):
        a=rng.uniform(0,TAU);r=rng.uniform(.125,.22)
        point=np.array([14.14+r*np.cos(a),rng.uniform(.34,1.35),-12.02+r*np.sin(a)])
        needle(6,point,[1.16*np.cos(a),.58,1.22*np.sin(a)],.182,.68+.13*rng.random(),'754377','ffd58d',shine=.33)
def cascade():
    # Polyphonic falls, equally tied into the actual ceiling and the pressure
    # lens. Adjacent columns merge at the lip but separate as the ice flowed.
    O=np.array([19.58,0,-13.325])
    face=normalize(-X+.74*Z)
    across=np.cross(face,Y)
    for j in range(16):
        t=(j-7.5)/7.5
        centre=O+across*t*1.03+face*(.013+rng.uniform(-.041,.083)-.245*t*t)
        rad=.128+rng.random()*.031
        rise=rng.uniform(4.0,4.87)
        steps=[(.0,-.04,.74),(.123,.14,1.22),(.172,.25,1.06),(.164,.47,.89),(.095,1.11,.94),(.106,1.92,.88),(-.007,2.14,.91),(-.152,2.37,1.02),(-.176,2.97,1.1),(-.211,rise,1.29)]
        p=[]
        sides=6
        color=[]
        for k,(b,y,s) in enumerate(steps):
            a=np.linspace(0,TAU,sides,endpoint=False)+.07*np.cos(y*4)
            axis=np.cos(a)[:,None]*X+np.sin(a)[:,None]*Z
            spread=(.36*ss(1.97,.1,y)+.19*ss(2.95,4.,y))*t
            bend=.15*np.sin(y*2.7+j*.14)+.13*np.cos(j*.8)
            pts=centre+axis*rad*s*1.16+face*(b+.076*np.sin(y*4.+j*.3)+bend)+Y*(y+.057*np.sin(j)) + across*spread
            p.append(pts)
            value=.45+.21*np.sin(y*2.7+j*.07)+.066*rng.random()
            tint=mix(hue('1b6799'),hue('b9effe'),value)
            if k in [1,2,7]:tint=mix(tint,hue("dbf9fc"),.63)
            color.extend([tint]*sides)
        add(5,np.vstack(p),grid(len(steps),sides),color,4.,.106)
        if j%2==0:
            needle(6,centre+face*.19+Y*2.33,-Y,.059,rng.uniform(.55,1.23),'61bae3','ebffff')
        if j%3==1:
            raw=centre+face*.017+across*.042
            tube(5,[raw+face*.266+Y*.27,raw+face*.223+Y*1.09,raw+face*.225+Y*1.83,raw+face*.137+Y*2.07,raw-face*.037+Y*2.44],.019,'bcf4ff',4,.41,sides=4)
    for j in range(6):
        p=O+across*(j-2.5)*.352+face*.106
        cyl_hit(p,.308,2.46,6)
    # Snow-piled froth, fine prismatic tips and radiating breaks in the frozen basin.
    for i in range(15):
        p=O+across*rng.uniform(-1.1,1.08)+face*rng.uniform(.125,.52)
        w=rng.uniform(.11,.35)
        lathe(5,p,[(w,-.03),(w,.122),(w*.71,.16+w*.42),(w*.115,.224+w*.55)],6,'c1e3f0',0,.055,stretch=.79)
        if i%3==0:needle(6,p+Y*.099,[rng.uniform(-.49,.35),1,rng.uniform(.01,.56)],.14,rng.uniform(.42,.79),'3277ae','c7f5ff')
    # Frozen jets captured halfway over the ledges.
    for layer in range(2):
        for i in range(9):
            u=(i-4.)/4.
            centre=O+across*u*(1.17+.115*layer)+face*(.025-.27*u*u)
            height=3.12-.52*layer-.48*abs(u)+.14*np.cos(1.3*i)
            lip=np.array([centre+Y*height,centre+Y*(height-.17)+face*.26,centre+Y*(height-.38)+face*.32,centre+Y*(height-.79)*.975+face*.34])
            tube(5,lip,.075,'87cbdc',4,.049,sides=5)
            needle(6,lip[-1]+Y*.16,-Y,.073,.47+.51*rng.random(),'63b6db','b7eeff')
    # A deep blue crack with a narrow ice bridge and under-surface light.
    raw=np.array([[19.22,-12.99],[18.87,-12.57],[18.31,-12.62],[18.11,-12.36],[17.71,-12.24],[17.28,-12.44],[16.53,-12.1],[16.23,-12.21],[15.67,-12.02]])
    a=np.linspace(0,PI,len(raw));r=.155*np.sin(a)**1.17+.007
    xy=np.stack([raw[:,0],np.zeros(len(raw)),raw[:,1]],1)
    w=normalize(np.cross(np.gradient(xy,axis=0),Y))
    colour=[hue(x) for x in ['71c0dc','23548f','0b2344','13466f','8cdaed']]
    p=[];c=[]
    for i,(k,d) in enumerate(zip(xy,w)):
        for f,col in zip([-1.0,-.81,-.19,.7,1.],colour):
            p.append(k+d*r[i]*f+Y*(.089-.008*(1.-abs(f))))
            c.append(col)
    add(5,p,grid(len(xy),5,False)[:,::-1],c,4,.063)
def vents():
    # Compact billowing cells on the cold return union. Shader advects the
    # entire fan, not the world geometry, with zero callbacks or per-frame CPU.
    O=np.array([18.14,0,-7.04])
    for a in [2.26,3.98,5.08]:
        d=np.cos(a)*X+np.sin(a)*Z
        s=np.cross(d,Y)
        valve=O+1.23*d+Y*.63
        tube(2,[valve-d*.24,valve,valve+Y*.183],.068,'ad8e61')
        torus(2,valve+Y*.18,.079,.016,'7dcec7',sides=9,minor=4)
        for k in range(3):
            phase=k/3.+a*.37
            pts=[];vis=[]
            for j in range(6):
                h=j*.125
                width=.08+.21*h
                for i in [-1,0,1]:
                    pts.append(valve+Y*(.104+h)+s*(i*width+.09*np.sin(k+h*5.))+d*(.14*h+i*i*.061))
                    vis.append(np.sin(PI*j/5)*(1.-abs(i)))
            add(8,pts,grid(6,3,False),'a7f4ff',phase,np.array(vis))


# ---------------------------------------------------------------------------
def contour(x,z,height):
    # Union of capsule-height slices. Trace and simplify the horizontal
    # boundary; only the 3 traversable approaches need full collision.
    density=nd.gaussian_filter(height,.7)
    links=defaultdict(list)
    locations={}
    h,w=x.shape
    for i,j in zip(*np.where((nd.maximum_filter(density,size=2)>0)&(nd.minimum_filter(density,size=2)<0))):
        if i==0 or j==0:continue
        sq=[(i-1,j-1),(i-1,j),(i,j),(i,j-1)]
        at=[]
        for a,b in zip(sq,sq[1:]+sq[:1]):
            if (density[a]>0)==(density[b]>0): continue
            edge=tuple(sorted([a,b]))
            if edge not in locations:
                u=density[a]/(density[a]-density[b])
                locations[edge]=mix(np.array([x[a],z[a]]),np.array([x[b],z[b]]),u)
            at.append(edge)
        for k in range(0,len(at),2):
            a,b=at[k:k+2]
            links[a].append(b)
            links[b].append(a)
    for k in links:assert len(links[k])==2
    def rdp(p):
        if len(p)<3:return p
        d=p[-1]-p[0]
        u=np.clip(((p-p[0])@d)/max(.000001,d@d),0,1)
        dist=np.linalg.norm(p-p[0]-u[:,None]*d,axis=1)
        j=dist.argmax()
        if dist[j]<.035:return p[[0,-1]]
        return np.vstack((rdp(p[:j+1])[:-1],rdp(p[j:])))
    remaining=set(links)
    while remaining:
        a=min(remaining);seq=[a]
        while a in remaining:
            remaining.remove(a)
            neighbours=links[a]
            a=neighbours[0] if len(seq)==1 or neighbours[1]==seq[-2] else neighbours[1]
            seq.append(a)
        assert seq[0]==seq[-1]
        p=rdp(np.asarray([locations[j] for j in seq]))
        for a,b in zip(p,p[1:]):
            lo,hi=-.22,2.78
            shell([[a[0],lo,a[1]],[a[0],hi,a[1]],[b[0],hi,b[1]],[b[0],lo,b[1]]])


# ---------------------------------------------------------------------------
def talus():
    # Ice plates stranding at the pressure foot. Each has a dark base, an
    # exposed bevel and a separate, wind-polished cap rather than a broad
    # decal. All bases intersect the snowpack, including the smallest chips.
    def plate(x,z,rx,rz,h,angle,lean=(0.,0.),hit=False):
        a=np.linspace(0,TAU,8,endpoint=False)+rng.uniform(-.16,.16,8)
        d=rng.uniform(.85,1.,8)
        ring=np.stack([rx*np.cos(a)*d,np.zeros_like(d),rz*np.sin(a)*d],1)
        cs=np.cos(angle);sn=np.sin(angle)
        ring[:,[0,2]]=ring[:,[0,2]]@np.array([[cs,sn],[-sn,cs]])
        p=np.array([x,0.,z])
        l=lean[0]*X+lean[1]*Z
        rows=[p+ring-Y*.112,p+ring*.95+Y*h*.29+l*.13,
              p+ring*.71+Y*h*.72+l*.65,p+ring*.68+Y*.82*h+l*.79,
              p+ring*.42+Y*h*.965+l,p+l+Y*h]
        pts=np.vstack(rows[:5]+[rows[-1][None,:]])
        pts[16:40,1]+=np.tile(.068*h*np.cos(a+.15),3)
        idx=np.vstack([grid(5,8),[[32+i,40,32+(i+1)%8] for i in range(8)]])
        shade=np.repeat([hue(c) for c in ['214663','39739b','5caccc','afe1ef','e5f1f5','ecf8ff']],[8,8,8,8,8,1],axis=0)
        snow=np.repeat([.04,.12,.19,.39,.91,1.],[8,8,8,8,8,1])
        add(0,pts,idx,shade,0.,.061,opaque=snow)
        if hit:
            # Fuse into the perimeter rather than overlapping dozens of
            # collision bodies at the player-height band.
            pressure_masks.append(lambda a,b:(np.sqrt(((a-x)/rx)**2+((b-z)/rz)**2)-.925)*min(rx,rz))
    # South and north faces are staggered, not mirrored.
    clusters=[(15.62,.50,.53,.42,1.58,.12,(.41,-.49)),
              (16.248,.52,.52,.448,.85,.10,(.08,-.12)),
              (16.87,.484,.741,.418,.52,.07,(.11,-.19)),
              (18.89,.44,.74,.46,1.25,-.1,(.05,-.51)),
              (19.57,.14,.56,.63,2.52,.132,(-.27,-.67)),
              (20.11,-.12,.644,.855,1.48,-.06,(-.06,-.27)),
              (20.74,-.21,.52,.61,.41,.19,(-.03,-.21)),
              (12.07,-13.68,.64,1.17,2.63,-.16,(.18,.06)),
              (11.52,-12.97,.41,.81,1.89,-.06,(.11,.16)),
              (11.52,-12.19,.47,.86,1.14,.02,(.30,.18)),
              (11.38,-11.63,.32,.54,.79,.07,(.18,.16)),
              (11.69,-9.41,.63,.733,2.28,-.015,(.47,-.39)),
              (11.34,-8.93,.31,.375,.63,.02,(.16,-.138)),
              (11.38,-4.76,.36,.38,.77,.13,(.24,.08)),
              (11.39,-3.96,.355,.78,1.67,-.032,(.35,.03)),
              (11.372,-3.19,.32,.52,1.05,.049,(.14,.12)),
              (11.411,-1.62,.38,.61,1.34,.0,(.26,.14)),
              (11.53,-1.02,.413,.59,.56,.022,(.13,.14)),
              (12.43,-14.75,.71,.76,1.44,.16,(.41,.33)),
              (13.34,-15.27,.85,.59,1.04,-.2,(.41,.23)),
              (14.33,-15.38,.54,.42,.49,.11,(.06,.08)),
              (18.65,-15.39,.721,.51,.86,-.11,(.32,.56)),
              (19.41,-15.11,.91,.72,1.67,.17,(.09,.61)),
              (20.14,-14.94,.39,.58,.52,.33,(.03,.22))]
    for j,item in enumerate(clusters):
        x,z,rx,rz,h,angle,lean=item
        plate(*item,True)
        for k in range(2 if h>.97 else 1):
            u=np.clip(x+rng.uniform(-rx,rx),11.19,21.8)
            w=np.clip(z+rng.uniform(-rz,rz),-15.73,.78)
            plate(u,w,.199,.208,rng.uniform(.19,.36),angle+.13)
    # Fracture spines higher than the lip, connected into the upper buttresses.
    for p,r,h,tilt in [([17.1,6.12,-4.02],.93,4.14,[-.14,1.,-.16]),
                       ([17.62,6.81,-4.42],.61,4.67,[-.18,1.,-.09]),
                       ([13.59,4.21,-10.78],.77,4.98,[-.20,1.,-.25]),
                       ([13.38,4.31,-11.57],.67,4.21,[-.20,1.,-.19]),
                       ([19.85,7.83,-5.24],1.13,5.92,[.17,1.,-.20]),
                       ([19.66,6.35,-4.31],.911,4.9,[.16,1.,-.22]),
                       ([18.87,6.63,-10.34],.81,5.25,[.11,1.,.04])]:
        # Ensure a contact patch before generating any elevated ice blade.
        # If a cut changes, lower the root to the nearest solid layer.
        while p[1]>2.5 and field(*p)[0]>.05:
            p[1]-=.19
            h+=.19
        assert field(*p)[0] <= .05, 'detached pressure spine'
        needle(0,p,tilt,r,h,'427da6','daeff6',8,.061)

if __name__=="__main__":
    Path("scripts").mkdir(exist_ok=True)
    Path("work").mkdir(exist_ok=True)
    glacier()
    ramp()
    heart()
    canopy()
    frosted_relic()
    cascade()
    vents()
    talus()
    export()
