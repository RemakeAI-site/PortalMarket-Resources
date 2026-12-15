"""Last Survey • authored world-space terrain insets & scatters; ID 5 only.

Input: 0.5 m triangulated terrain of the current level, not a resampled DEM.
Output: little-endian arrays for frozen_detail_pack.gd. No Python in game.
"""
from pathlib import Path
from math import sin,cos,pi,sqrt,hypot,floor,ceil
from functools import lru_cache
import random, struct, collections
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.interpolate import CubicSpline

PATH=Path('.local/frozen_detail_work.bin')
F=np.fromfile(PATH,dtype='<f4').reshape(93,97)
R=random.Random(995241)
u=R.uniform
tau=pi*2
wind=(.913,.408)
SAMPLES=[(-10.69,8.35),(-7.88,-14.7),(7.22,-11.63),(13.66,-19.09),(-3.55,9.2),
         (16.92,6.42),(-21.33,3.54),(8.64,-2.14),(-6.77,-4.41),(14.54,-26.43)]
SITES=[(-8.55,2.1),(8.35,-4.8),(-6,4),(6,0),(0,-8),(0,11.55),(8,7),
       (-15,2.74),(-12.4,-18.92),(0,-15.65),(13,.7),(11,-7),(16.5,-15.8),
       (-1.15,6.35),(0,-11),(2.22,9.3),(-2.2,8.2),(2.4,6.6),(-2.45,1.3),(2.5,-3.3),(-2.33,-5.7),
       (2.3,-12.1),(-2.5,-12.4),(-15,3.8),(16,3.85),(13.9,-23.85),(-17.32,4.52)]
def height(x,z):
    i=(x+24)*2; j=(z+31)*2
    a,b=floor(i),floor(j)
    assert 0<=a<96 and 0<=b<92
    w,v=i-a,j-b
    if w+v<=1:
        return float(F[b,a])*(1-w-v)+float(F[b,a+1])*w+float(F[b+1,a])*v
    return float(F[b+1,a+1])*(w+v-1)+float(F[b,a+1])*(1-v)+float(F[b+1,a])*(1-w)
def floorpt(x,z,up=0): return x,height(x,z)+up,z
def delta(a,b):return tuple(x-y for x,y in zip(a,b))
def plus(a,b):return tuple(x+y for x,y in zip(a,b))
def mul(a,q):return tuple(x*q for x in a)
def lerp(a,b,q):return tuple(x+(y-x)*q for x,y in zip(a,b))
def norm(a):return sqrt(sum(x*x for x in a))
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def unit(a):return mul(a,1/max(1e-10,norm(a)))
def cross(a,b):return a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]
def rotate(x,z,angle):return x*cos(angle)-z*sin(angle),z*cos(angle)+x*sin(angle)
def turn(p,t):return rotate(p[0],p[1],t)
def sat(x):return np.clip(x,0.,1.)
@lru_cache(None)
def rgb(code):return tuple(x/255. for x in bytes.fromhex(code))
def tint(c,m,k=1.):
    if isinstance(c,str): c=rgb(c)
    return tuple(min(1.,x*k) for x in c)+(m,)
Y=(0.,1.,0.)
X=(1.,0.,0.)
Z=(0.,0.,1.)
# Paint keys, not opacity. Keep the range >.71 free for rooted swaying leaves.
STONE=.04; SNOW=.08; ICE=.20; METAL=.40; ENAMEL=.54; COAL=.67
IRON='364458'; BLACK='202b38'; BLUE='345369'; SILV='9eb3bd'
TIN='768a96'; DARK='4a5a68'; RUST='8c5841'; BRASS='c4874f'
PAINT='b95829'; GOLD='efac55'; BONE='dfd2af'; PEARL='e5eff1'
SHADOW='76a1bd'; FROST='b9dae8'; GLASS='569abb'; TEAL='3f7b7d'
# Coordinates are only reused at identical normal and pigment. Edges remain
# crisply cut; Godot receives a shared indexed mesh for each sightline.
class Batch:
    def __init__(self,name):
        self.name=name; self.verts={}; self.near=[]; self.far=[]
    def v(self,p,n,c,uv=(0.,0.)):
        key=(tuple(p),tuple(n),tuple(c),tuple(uv))
        return self.verts.setdefault(key,len(self.verts))
    def tri(self,a,b,c,detail=False):
        if len({a,b,c})<3:return
        self.near.extend((a,b,c))
        if not detail:self.far.extend((a,b,c))
    def panel(self,pts,col,mat,ref=None,detail=False,k=1.,colors=None):
        # Godot fronts are clockwise when seen from outside.
        n=unit(cross(delta(pts[2],pts[0]),delta(pts[1],pts[0])))
        if dot(n,n)<.9:return
        if ref is not None and dot(n,ref)<0:
            pts=pts[::-1]; n=mul(n,-1)
            if colors is not None:colors=colors[::-1]
        colors=colors or [tint(col,mat,k)]*len(pts)
        ids=[self.v(p,n,c) for p,c in zip(pts,colors)]
        for i in range(1,len(ids)-1):
            m=cross(delta(pts[i+1],pts[0]),delta(pts[i],pts[0]))
            if dot(m,n)<-1e-7:
                # Concave chipped corners: preserve only outward facets.
                if ref is not None and dot(m,ref)<0:
                    self.tri(ids[0],ids[i+1],ids[i],detail)
                    continue
                self.panel([pts[0],pts[i],pts[i+1]],col,mat,ref,detail,k,colors=[colors[0],colors[i],colors[i+1]])
                continue
            self.tri(ids[0],ids[i],ids[i+1],detail)
    def save(self,f):
        verts=list(self.verts)
        if not self.near:raise ValueError(self.name)
        if self.far==self.near:self.far=[]
        count(f,len(self.name)); f.write(self.name.encode('ascii'))
        count(f,len(verts),len(self.near),len(self.far))
        for val in range(4 if self.name.startswith('Trace') else 3):
            np.asarray([v[val] for v in verts],dtype='<f4').tofile(f)
        np.asarray(self.near,dtype='<u4').tofile(f)
        np.asarray(self.far,dtype='<u4').tofile(f)
        print('%-23s %6d verts   %5d/%5d tris'%(self.name,len(verts),len(self.near)//3,len(self.far or self.near)//3))
def count(f,*args): f.write(struct.pack('<'+'I'*len(args),*args))
BATCHES={}
def batch(name):return BATCHES.setdefault(name,Batch(name))

def imprint_atlas():
    # Author a raised lip with crumbled edges around a recessed central last,
    # separated heel block and split V lugs. The crawler has steel grousers,
    # a separate centre pin and four staggered bites in the packed channel.
    rng=np.random.default_rng(411)
    z,x=np.mgrid[0:192,0:128]
    x=(x+.5)/128.-.5;z=(z+.5)/192.-.5
    noise=lambda d:gaussian_filter(rng.normal(size=x.shape),d)*d*3.
    fine=noise(.81)
    edge=noise(3.2)
    s=x+.010*fine+.015*edge+.009*noise(7.)
    t=z+.006*edge+.003*fine
    fore=np.power((np.abs((s+.015)/.302)**2.4+np.abs((t-.155)/.236)**2.4),1/2.4)-1.
    heel=np.power((np.abs((s-.012)/.266)**2.8+np.abs((t+.255)/.137)**2.8),1/2.8)-1.
    arch=np.maximum(np.abs(s-.074)/.173,np.abs(t+.077)/.151)-1.
    last=np.minimum.reduce([fore,heel,arch])
    cover=sat((.225-last)*8)
    lugs=sat((.026-np.abs((t-.193*np.abs(s)+.05)%.10-.05))*145.)
    comp=sat(-last*4.)*(.42+.47*lugs+.22*sat((.092-np.abs(t+.098))*75.))
    lip=np.exp(-((last-.053)/.139)**2)
    boot=.46-.43*comp+.29*lip*(.76+.17*edge)+fine*.056
    wheel=np.abs(s)-.335
    lane=sat(-wheel*34.)
    cut=np.abs((t+.129*np.abs(s)+.118)%.232-.116)
    grouser=sat((.067-cut)*65.)*sat((np.abs(s)-.045)*61.)
    pin=np.exp(-(s/.038)**2-(cut/.033)**2)
    ridge=np.exp(-((wheel-.033)/.039)**2)
    tread=.52-.14*lane-.218*lane*grouser-.11*pin+.21*ridge*(.81+.16*edge)+.052*fine
    cutout=sat((.095-wheel)*31.)*sat((.489-np.abs(t))*80.)
    def pack(a,cov):
        a=gaussian_filter(a,.92)
        dz,dx=np.gradient(gaussian_filter(a,1.22))
        return np.stack((a,.50-dx*2.9,.50-dz*2.9,gaussian_filter(cov,.55)),axis=-1)
    return np.uint8(sat(np.concatenate([pack(boot,cover),pack(tread,cutout)],axis=1))*255.+.5)

def clip(poly,a,b,w):
    # Clip XZ/UV to one terrain triangle's half-planes, preserving UVs.
    if not poly:return []
    out=[]; prev=poly[-1]; hprev=prev[0]*a+prev[1]*b-w
    for p in poly:
        h=p[0]*a+p[1]*b-w
        if (hprev<0)!=(h<0):out.append(lerp(prev,p,hprev/(hprev-h)))
        if h>=0:out.append(p)
        prev=p;hprev=h
    return out

STATS=collections.Counter()
def stamp(g,center,d,ax,az,strength,track=False,flip=False):
    x,z=center
    if min(hypot(x-a,z-b) for a,b in SITES)<1.24+hypot(ax,az)*.5:return
    if 5.0<=x<=11 and 4<=z<=10:return
    across=(d[1],-d[0])
    color=(across[0]*.5+.5,across[1]*.5+.5,strength,0. if flip else 1.)
    poly=[]
    for i,j in [(0,0),(1,0),(1,1),(0,1)]:
        p=plus(center,plus(mul(across,(i-.5)*ax),mul(d,(j-.5)*az)))
        poly.append((*p,(int(track)+.025+(1-i if flip else i)*.95)*.5,.008+.984*j))
    def tile(points):
        if len(points)<3:return
        h=.0034 if track else .0047
        pts=[floorpt(x,z,h) for x,z,*_ in points]
        ids=[g.v(p,Y,color,item[2:]) for p,item in zip(pts,points)]
        for k in range(1,len(points)-1):
            area=cross(delta(pts[k+1],pts[0]),delta(pts[k],pts[0]))[1]
            if area>.000001:g.tri(ids[0],ids[k],ids[k+1])
    corners=[*zip(*poly)]
    x0,z0=(floor(min(c)*2) for c in corners[:2])
    x1,z1=(ceil(max(c)*2) for c in corners[:2])
    if not np.any(F[z0+62:z1+63,x0+48:x1+49]):
        tile(poly)
    else:
        for i in range(x0,x1):
            for j in range(z0,z1):
                p=clip(clip(clip(clip(poly,1,0,.5*i),-1,0,-.5*(i+1)),0,1,.5*j),0,-1,-.5*(j+1))
                if not p:continue
                tile(clip(p,-1,-1,-.5*(i+j+1)))
                tile(clip(p,1,1,.5*(i+j+1)))
    STATS['crawler' if track else 'boot']+=1

def trail(g,pts,stride=.615,crawler=False):
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
    path=CubicSpline(dist,pts,bc_type='natural')
    length=dist[-1]; s=.16; feet=1.
    while s<length-.12:
        p=path(s);d=unit(path(s,1))
        power=u(.82,.99)*min(1.,.34+.48*min(s,length-s))
        if crawler:
            for side in (-1.,1.):
                x,z=plus(p,mul((d[1],-d[0]),.462*side))
                curvature=dot(path(s,2),(d[1],-d[0]))
                stretch=min(1.09,max(.80,1.-curvature*side*.462))
                stamp(g,(x,z),d,.285,.565*stretch,power,True)
            s+=.545
        else:
            c=plus(p,mul((d[1],-d[0]),u(.103,.158)*feet))
            stamp(g,c,turn(d,-feet*u(.063,.21)),.237,.401,power,flip=feet<0)
            s+=stride*u(.86,1.18); feet=-feet
def pathways():
    # The packed crawler approach is older: it peters out into the drift.
    # A single lighter trail cuts from the dock towards the bank; a small
    # loop branches between the station and the surveyor's measuring stake.
    a=batch('TraceSouth')
    trail(a,[(-12.89,4.39),(-11.5,4.41),(-8.5,4.55),(-7.58,4.66)],crawler=True)
    trail(a,[(-4.4,3.5),(-1.85,3.46),(.48,3.08),(3.8,2.41),(6.73,2.63),(9.82,2.99),(11.77,2.72)],crawler=True)
    trail(a,[(.09,9.6),(.33,7.63),(.57,6.),(.47,4.39),(.55,2.8),(.42,.2),(-.15,-3.9)])
    trail(a,[(-9.45,5.21),(-11.77,5.16),(-13.81,4.79),(-15.06,4.29)],.55)
    b=batch('TraceNorth')
    trail(b,[(.06,-4.31),(-.19,-5.75),(-.26,-6.8)])
    trail(b,[(-.51,-12.47),(-.32,-14.61)],.553)
    trail(b,[(-8.3,-13.02),(-9.03,-14.42),(-10.66,-15.97),(-12.2,-17.4)])
    trail(b,[(5.6,-7.42),(7.41,-6.92),(9.76,-7.15)])
    trail(b,[(14.41,-21.5),(15.75,-19.56),(16.48,-17.26)])
def save():
    with PATH.open('wb') as f:
        count(f,len(SAMPLES))
        np.asarray([floorpt(x,z) for x,z in SAMPLES],dtype='<f4').tofile(f)
        imprint_atlas().tofile(f)
        count(f,len(BATCHES))
        for b in BATCHES.values():b.save(f)
    print(STATS)
    print('faces',sum(len(b.near)//3 for b in BATCHES.values()))
# Fabrication helpers. All forms below are authored at real metre scale.
# The same axial sweeps handle the turned ceramic parts and bent hoses.
class Frame:
    def __init__(self,g,x,z,yaw=0.,lift=0.):
        self.g=g;self.o=floorpt(x,z,lift)
        self.x=(cos(yaw),0.,-sin(yaw));self.z=(sin(yaw),0.,cos(yaw))
    def p(self,x,y,z):return plus(self.o,plus(plus(mul(self.x,x),mul(self.z,z)),mul(Y,y)))
    def panel(self,pts,col,mat,ref=None,detail=False,k=1.):
        self.g.panel([self.p(*p) for p in pts],col,mat,ref,detail,k)
    def plate(self,p,size,col,mat=METAL,bevel=0.,detail=False,base=False):
        x,y,z=p; w,h,d=mul(size,.5); b=min(bevel,w*.95,d*.95)
        profile=[(-w,-d),(w,-d),(w,d),(-w,d)] if b<=.0001 else [
            (-w+b,-d),(w-b,-d),(w,-d+b),(w,d-b),(w-b,d),(-w+b,d),(-w,d-b),(-w,-d+b)]
        low=[self.p(x+i,y-h,z+j) for i,j in profile]
        high=[self.p(x+i,y+h,z+j) for i,j in profile]
        c=self.p(x,y,z)
        self.g.panel(high,col,mat,Y,detail,1.055)
        if not base:self.g.panel(low,col,mat,(0,-1,0),detail,.71)
        for i in range(len(profile)):
            r=delta(lerp(high[i],low[i-1],.5),c)
            self.g.panel([high[i-1],high[i],low[i],low[i-1]],col,mat,r,detail,.92 if i%2 else .98)
    def tube(self,pts,r,col,mat=METAL,n=7,detail=False,caps=True):
        sweep(self.g,[self.p(*p) for p in pts],r,col,mat,n,detail,caps)
    def bolt(self,x,y,z,r,out='front',col=SILV):
        if out=='front':target=(x,y,z+r*.64)
        elif out=='top':target=(x,y+r*.64,z)
        else:target=(x,y,z-r*.64)
        self.tube([(x,y,z),target],r,col,METAL,6,True,False)
        p=self.p(*target);v=self.z if out=='front' else (Y if out=='top' else mul(self.z,-1))
        zaxis=unit(cross(v,self.x))
        ring=[plus(p,plus(mul(self.x,r*cos(j*tau/6)),mul(zaxis,r*sin(j*tau/6)))) for j in range(6)]
        self.g.panel(ring,col,METAL,v,True,1.12)
def sweep(g,pts,r,col,mat=METAL,n=7,detail=False,caps=True):
    rings=[];ids=[];last=None
    for i,p in enumerate(pts):
        axis=unit(delta(pts[min(i+1,len(pts)-1)],pts[max(i-1,0)]))
        if last is None:last=X if abs(axis[0])<.7 else Z
        norm_b=unit(cross(axis,last));norm_a=unit(cross(norm_b,axis))
        last=norm_a
        circle=[plus(mul(norm_a,cos(tau*j/n)),mul(norm_b,sin(tau*j/n))) for j in range(n)]
        radius=r if isinstance(r,(int,float)) else r[i]
        points=[plus(p,mul(t,radius)) for t in circle]
        rings.append(points)
        tone=col if isinstance(col,str) else col[i]
        ids.append([g.v(pt,k,tint(tone,mat,.86+.18*max(0,k[1]))) for pt,k in zip(points,circle)])
        if i:
            for j in range(n):
                a,b,c,d=ids[i-1][j-1],ids[i-1][j],ids[i][j],ids[i][j-1]
                g.tri(a,c,b,detail);g.tri(a,d,c,detail)
        if caps and i in (0,len(pts)-1):
            g.panel(points,tone,mat,mul(axis,-1 if i==0 else 1),detail)
def lip(f,ax,bx,z,y,w,h,detail=True):
    # A scalloped cold-weather cornice hooked over an exposed edge.
    n=max(3,round((bx-ax)*5.))
    rows=[]
    for i in range(n+1):
        p=i/n;x=ax+(bx-ax)*p; k=(.38+.62*sin(pi*p))*u(.72,1.14)
        rows.append([f.p(x,y-.009,z-w*.63),f.p(x,y+h*k,z-w*.15),
                     f.p(x,y+h*.54*k,z+w*(.38+.25*k)),f.p(x,y-.012*k,z+w*.43)])
    for i in range(1,len(rows)):
        for j,c in enumerate([FROST,PEARL,'9fcbdc']):
            f.g.panel([rows[i-1][j],rows[i][j],rows[i][j+1],rows[i-1][j+1]],c,SNOW,Y if j<2 else f.z,detail)
    for i in (0,-1):f.g.panel(rows[i],FROST,SNOW,mul(f.x,-1 if i==0 else 1),detail)
def icicles(f,x,y,z,width,count=4):
    for i in range(count):
        xx=x+width*(i+u(.12,.87))/count
        r=u(.011,.025); h=r*u(3.2,8.6)
        tip=f.p(xx+.006,y-h,z+.002)
        ring=[f.p(xx+cos(tau*j/5)*r,y,z+sin(tau*j/5)*r) for j in range(5)]
        for j in range(5):
            n=delta(lerp(ring[j-1],ring[j],.5),f.p(xx,y,z))
            f.g.panel([ring[j-1],ring[j],tip],(FROST,GLASS,PEARL,'76aecb','d6edf0')[j],ICE,n,True)
        STATS['icicle']+=1

def skiff(g,x,z,length,width,lift,yaw=.424,detail=True):
    # Streaked spindrift, buried at both tips. Profile slopes towards the
    # lee (+X,+Z); edge segments never float above the sampled snowfield.
    rows=[];phase=u(-1,1)
    for i in range(6):
        s=i/5.; radius=max(.01,sin(pi*s))**.61
        row=[]
        for j,t in enumerate((-.56,-.075,.18,.52)):
            dx,dz=rotate((s-.5)*length,width*(radius*t+.113*sin(4*s+phase)),yaw)
            h=[-.032,lift*.84,lift,-.031][j]
            y=h*radius**.8*u(.89,1.13) if i not in (0,5) else -.02
            if j in (0,3):y=min(-.020,y)
            p=floorpt(x+dx,z+dz,y)
            a,b=rotate(-lift/length*cos(pi*s),(-.32,-.17,.12,.43)[j],yaw)
            n=unit((a,1,b))
            row.append(g.v(p,n,tint(('88aac2','b7d0db','d4e3e8','9bb8cb')[j],SNOW)))
        rows.append(row)
        if i:
            for j in range(3):
                a,b,c,d=rows[i-1][j],rows[i][j],rows[i][j+1],rows[i-1][j+1]
                g.tri(a,b,c,detail);g.tri(a,c,d,detail)
    STATS['wind lip']+=1
def windward(g,x,z,width,sc=1.,yaw=.42,count=3):
    for i in range(count):
        a,b=rotate(u(-.25,.25)*width,(i-.5*count)*.155*sc,yaw)
        skiff(g,x+a,z+b,width*u(.55,1.21),u(.188,.46)*sc,u(.021,.053)*sc,yaw+u(-.08,.08),i!=1)
def chip(g,x,z,r,mode,detail=False,tilt=None):
    # Oblique chisel fractures; an embedded stratum is a facet rather than
    # a duplicate floating crack. Fine fragments use only one cap.
    n=R.choice([4,5,6]) if r>.066 else 4
    a=u(.06,.72) if tilt is None else tilt
    caps={'slate':('465369','657688','98a9af'),'ice':('5489a4','82b1c2','c8e4ed'),
          'shale':('574f55','837477','c3b9ab'),'snow':('8aafbe','b1cedb','deecf2'),
          'slag':('343540','52494a','7c706d')}[mode]
    mat=ICE if mode=='ice' else (SNOW if mode=='snow' else STONE)
    cone=mode=='ice'
    scale=.6 if mode=='snow' else u(.58,1.06)
    level=height(x,z);slope=u(-.30,.30)
    direction=(cos(a),sin(a))
    base=[];cut=[];top=[];flat=u(.40,.79)
    for j in range(n):
        t=tau*(j+u(-.11,.11))/n
        x1,z1=r*cos(t)*u(.91,1.08),r*sin(t)*flat*u(.88,1.12)
        i,k=rotate(x1,z1,a)
        h=r*scale*(.48+.17*cos(t)+slope*sin(t))
        base.append(floorpt(x+i,z+k,-max(.02,r*.23)))
        cut.append((x+i*.89,level+h*.72,z+k*.91))
        top.append((x+i*.65+r*.18*direction[0],level+h*1.50,z+k*.73+r*.18*direction[1]))
    mid=(x,level,z);paint=u(.88,1.1)
    for j in range(n):
        side=delta(lerp(base[j-1],base[j],.5),mid)
        if r>.066:
            g.panel([base[j-1],base[j],cut[j],cut[j-1]],caps[0],mat,side,detail,paint*u(.82,1.02))
            g.panel([cut[j-1],cut[j],top[j],top[j-1]],caps[1],mat,side,detail,paint*u(.87,1.22))
        else:
            g.panel([base[j-1],base[j],top[j],top[j-1]],caps[1],mat,side,detail,paint*u(.83,1.1))
    coat=R.random()<.30 and r>.07
    g.panel(top,'d1e4eb' if coat else caps[2],SNOW if coat else mat,Y,detail,paint)
    STATS[mode]+=1
def moraine(g,x,z,span,kind='slate',yaw=.32,count=8,scale=1.):
    for j in range(count):
        i,k=rotate(u(-.5,.5)*span,u(-.22,.22)*min(span,1.6),yaw)
        r=(u(.079,.145) if j==0 else u(.024,.068))*scale
        m=kind if j==0 or R.random()>.25 else R.choice(['snow','ice'])
        chip(g,x+i,z+k,r,m,j>1,yaw+u(-.41,.4))
def tuft(g,x,z,scale=1.):
    # Isolated cushion sedge with bleached tips; no billboard planes.
    for j in range(R.randint(9,14)):
        t=j*2.39; d=u(.02,.13)*scale
        x0=x+cos(t)*d;z0=z+sin(t)*d
        base=floorpt(x0,z0,-.015)
        h=u(.077,.197)*scale
        lean=(h*(.53+.66*cos(t)),h,h*(.28+.58*sin(t)))
        width=mul((-sin(t),0,cos(t)),u(.011,.022)*scale)
        a=plus(base,width);b=delta(base,width)
        c=plus(plus(base,mul(lean,.49)),(0,.122*h,0))
        left=plus(c,mul(width,.63));right=delta(c,mul(width,.63))
        tip=plus(base,lean)
        tone=R.choice(['848663','687257','b19f72','c49f66'])
        paint=[tint('514c3f',.72),tint('514c3f',.72),tint(tone,.855),tint(tone,.855)]
        for side in (-1.,1.):
            ref=mul(unit(cross(width,lean)),side)
            g.panel([a,b,right,left],tone,SNOW,ref,j%3!=0,colors=paint)
            g.panel([left,right,tip],tone,SNOW,ref,j%3!=0,colors=[paint[2],paint[3],tint('d9d4b8',1.)])
    STATS['tuft']+=1
def fill_natural():
    g=batch('SouthMoraine')
    moraine(g,-3.72,6.64,1.29,'slate',.24,10)
    moraine(g,-5.37,8.69,1.85,'shale',.33,8,1.3)
    moraine(g,-3.52,9.91,1.53,'snow',.21,7)
    moraine(g,-7.87,9.13,1.41,'ice',-.13,6,1.28)
    windward(g,-4.32,6.82,1.61,1.4)
    windward(g,-3.37,10.89,1.03,.89)
    tuft(g,-4.06,6.94,1.22);tuft(g,-3.92,6.83,.81);tuft(g,-5.46,8.82,.85)
    g=batch('PressureShelf')
    moraine(g,4.69,5.15,1.16,'ice',-.24,8)
    moraine(g,4.16,7.53,1.09,'shale',-.63,7)
    moraine(g,6.17,10.48,1.22,'slate',.33,7)
    moraine(g,11.52,7.38,1.55,'ice',-1.1,8)
    windward(g,4.18,8.34,1.,.92)
    windward(g,7.14,3.74,1.8,.90,.28)
    tuft(g,4.14,7.91,1.3);tuft(g,4.08,7.72,.8)
    g=batch('StationFoothill')
    moraine(g,-10.11,3.42,.85,'slag',.14,7,.68)
    moraine(g,-12.64,3.53,.85,'snow',.17,7,.76)
    moraine(g,-19.61,3.56,.81,'shale',.33,5,.82)
    windward(g,-11.26,3.38,1.28,1.04,.07)
    windward(g,-19.77,3.24,1.66,1.15,.13)
    windward(g,-12.80,3.30,1.03,1.05,.35)
    windward(g,-16.9,2.97,.90,.94,.16)
    windward(g,-8.65,-1.6,.92,1.2,.86)
    tuft(g,-10.08,3.32);tuft(g,-19.98,3.47)
    g=batch('GlacierFringe')
    moraine(g,11.12,1.85,1.27,'ice',.09,8,1.39)
    moraine(g,14.67,1.66,1.04,'slate',.33,8,.93)
    moraine(g,18.12,3.38,1.56,'ice',-.33,5,1.2)
    windward(g,10.13,1.63,1.69,1.2,.31)
    windward(g,14.88,1.85,1.32,.94,.21)
    tuft(g,18.82,3.42,.69)
    g=batch('Crossing')
    moraine(g,-4.18,-2.28,1.30,'shale',.57,7,.92)
    moraine(g,3.61,.73,1.08,'snow',.21,5)
    moraine(g,4.20,-5.93,1.62,'slate',.33,6,.86)
    windward(g,-3.62,-2.23,1.87,1.14,.42)
    windward(g,3.49,.51,1.28,1.07,.53)
    windward(g,-4.7,-6.11,1.42,1.05,.28)
    tuft(g,-4.33,-2.2,1.09)
    g=batch('BackSill')
    moraine(g,-19.47,-7.28,1.44,'slag',.08,8)
    moraine(g,-9.14,-6.28,1.5,'slate',.21,6)
    moraine(g,-12.25,-12.87,1.29,'ice',1.1,7,1.28)
    windward(g,-18.83,-6.98,1.83,1.1,.31)
    windward(g,-9.43,-6.06,1.4,1.1,.21)
    tuft(g,-18.77,-7.1,.91);tuft(g,-18.62,-7.10,.65)
    g=batch('NorthApproach')
    moraine(g,-14.05,-18.71,.95,'snow',.14,6,.9)
    moraine(g,-10.44,-18.72,.76,'ice',.78,5,.92)
    windward(g,-10.27,-18.54,1.19,.96,.33)
    windward(g,-14.55,-19.17,1.08,1.1,.44)
    windward(g,-15.31,-22.48,1.23,.86,.59)
    tuft(g,-10.13,-18.58,.94)
    g=batch('ArchiveSill')
    moraine(g,-3.36,-14.96,1.31,'slate',.06,7,.87)
    moraine(g,3.84,-14.46,1.18,'ice',.29,7)
    windward(g,3.67,-14.9,1.94,1.3,.12)
    windward(g,-3.01,-15.07,1.36,1.11,.19)
    windward(g,5.06,-10.93,1.57,.89,.42)
    g=batch('PolarRim')
    moraine(g,15.57,-21.53,2.04,'ice',.83,11,1.35)
    moraine(g,14.59,-17.67,1.74,'slate',-.43,7)
    moraine(g,8.59,-23.7,1.88,'shale',.66,6)
    windward(g,15.83,-21.16,1.78,1.31,.31)
    windward(g,9.06,-24.08,1.91,1.5,.48)
    tuft(g,8.06,-23.75,1.15);tuft(g,8.27,-23.67,.73)
def signs():
    # Hand-set, bespoke to the five authored signboards. Snow sits above
    # their brass line; all cleats and retainers face away from label ink.
    for tag,x,z,angle,trim in [
      ('SouthMoraine',-3.10,5.08,-.22,BRASS),('PressureShelf',3.30,4.52,.24,GLASS),
      ('Crossing',3.4,-1.70,pi,BRASS),('ArchiveSill',-3.9,-13.6,-.30,BRASS),
      ('ArchiveSill',2.26,-15.,.14,GLASS)]:
        f=Frame(batch(tag),x,z,angle)
        close=x==-3.9
        f.plate((0,.144,0),(.32,.070,.32),IRON,METAL,.047,False,True)
        f.plate((0,.241,-.056),(.18,.155,.18),TIN,METAL,.015)
        f.plate((0,.327,-.056),(.186,.040,.19),trim,ENAMEL)
        f.plate((0,.85,-.056),(.149,.045,.147),SILV,METAL,detail=True)
        for side in (-1.,1.):
            f.bolt(.116*side,.178,.10,.019,'top')
            if close and side>0:continue
            f.plate((.695*side,1.247,-.064),(.052,.47,.023),trim,METAL,detail=True)
            f.panel([(.789*side,1.064,.058),(.817*side,1.064,.058),(.817*side,1.414,.058),(.789*side,1.414,.058)],trim,METAL,f.z,True)
        for yy in (1.114,1.395):
            f.plate((0,yy,-.076),(1.142 if close else 1.49,.045,.047),DARK,METAL)
            for xx in ((-.51,.51) if close else (-.69,.69)):f.bolt(xx,yy,-.097,.019,'back')
        f.plate((0,1.221,-.104),(.127,.450,.034),TIN,METAL)
        # Tram-line flanges on the rear, a pair of blizzard reflectors.
        for sign in (-1,1):
            f.panel([(.14*sign,1.234,-.058),(.57*sign,1.234,-.058),(.57*sign,1.270,-.058),(.14*sign,1.270,-.058)],trim,ENAMEL,mul(f.z,-1))
        lip(f,-.82,.55 if close else .82,.007,1.514,.121,.062,False)
        icicles(f,-.80,1.524,.048,.24,3)
        STATS['sign metalwork']+=1

def foundation(f,wide=.71,depth=.48):
    # Compact spalled fixing on weathered precast concrete.
    f.plate((0,.015,0),(wide,.16,depth),'646b74',STONE,.057,False,True)
    f.plate((0,.096,0),(wide*.84,.043,depth*.8),TIN,METAL,.05,True)
    for x in (-wide*.32,wide*.32):
        f.bolt(x,.116,depth*.265,.023,'top',IRON)
    for i in range(4):
        x=wide*u(-.32,.32);d=u(.017,.055);z=depth*.5+.0017
        f.panel([(x,.096,z),(x+d,.096,z),(x+d*.3,.096-d,z)],'414450',STONE,f.z,True)
def case(f,side=PAINT,tool=False):
    # Insulated survey case. Three gaskets, recessed folding bail, sled
    # skids, two toggle clasps, raised handles and sheared-off stencil.
    f.plate((0,.135,0),(.749,.305,.445),side,ENAMEL,.059,False,True)
    f.plate((0,.049,0),(.76,.084,.465),IRON,METAL,.06,False,True)
    f.plate((0,.276,0),(.76,.03,.46),BLACK,COAL,.044)
    f.plate((0,.324,0),(.751,.074,.451),side,ENAMEL,.052)
    for s in (-1.,1.):
        x=.247*s
        f.plate((x,.356,0),(.049,.036,.446),TIN,METAL,detail=True)
        f.plate((x,.207,.23),(.09,.182,.024),DARK,METAL)
        f.plate((x,.27,.249),(.064,.088,.016),SILV,METAL,detail=True)
        f.bolt(x,.155,.242,.014,'front',BRASS)
        f.plate((x,.271,-.236),(.125,.092,.022),IRON,METAL,detail=True)
        f.plate((.368*s,.191,0),(.034,.085,.245),BLACK,COAL,detail=True)
        f.tube([(.37*s,.204,-.085),(.41*s,.216,-.069),(.41*s,.216,.069),(.37*s,.204,.085)],.015,TIN,METAL,5,True,False)
        f.plate((.314*s,.186,.201),(.049,.278,.061),IRON,METAL,.011)
    f.plate((0,.193,.228),(.306,.105,.019),BLACK,COAL)
    f.tube([(-.114,.208,.232),(-.099,.176,.263),(.099,.176,.263),(.114,.208,.232)],.016,SILV,METAL,5,True,False)
    f.panel([(-.163,.358,-.16),(.14,.358,-.16),(.14,.358,-.03),(-.163,.358,-.03)],BONE,ENAMEL,Y,True)
    for x in (-.188,-.147,-.106):
        f.panel([(x,.302,.228),(x+.018,.302,.228),(x+.049,.349,.228),(x+.031,.349,.228)],BONE,ENAMEL,f.z,True)
    lip(f,-.363,.257,-.143,.362,.178,.066,False)
    if tool:
        # Long-handled old chip brush: turned ash handle, copper socket,
        # slant-cut mixed bristles. Fixed to the lid, never an action target.
        f.tube([(-.276,.390,.091),(-.04,.392,.104),(.122,.388,.114)],[.020,.022,.028],'815233',COAL,7)
        f.plate((.123,.388,.113),(.066,.055,.093),BRASS,METAL)
        f.plate((.201,.385,.113),(.096,.047,.105),'c49c73',COAL,.009)
        for i in range(5):
            z=.078+.016*i
            f.tube([(.184,.402,z),(.25+u(-.016,.03),.403,z)],.005,'836045',COAL,4,True,False)
        STATS['brush']+=1
    STATS['case']+=1
def ceramic(f,x,y,z):
    # Stacked-glaze suspension with a weathered threaded head.
    f.tube([(x,y,z),(x,y+.214,z)],.034,TIN,METAL,7)
    for i in range(3):
        h=y+.011+i*.053
        f.tube([(x,h,z),(x,h+.016,z),(x,h+.042,z)],[.065,.065,.037],['8da5b1',PEARL,'b1c9d4'],ENAMEL,8,i==1,False)
    f.tube([(x,y+.182,z),(x,y+.209,z)],.048,BRASS,METAL,6,True)
    STATS['ceramic']+=1
def feeder(f):
    foundation(f)
    f.plate((0,.179,0),(.339,.183,.238),DARK,METAL,.035)
    f.plate((0,.258,0),(.442,.046,.265),PAINT,ENAMEL,.025)
    ceramic(f,-.124,.28,0);ceramic(f,.124,.28,0)
    lip(f,-.14,.21,.087,.279,.114,.042)
    icicles(f,-.166,.284,.122,.21,3)
    f.plate((0,.162,.13),(.17,.047,.018),GOLD,ENAMEL,detail=True)
def buried(g,pts,r=.036,col=BLACK,detail=False):
    # Run exposed, partly buried cable along the exact surface. Intermediate
    # anchors keep the line flush over the valley's half-metre pitch.
    line=[]
    for (x,z,y),(a,b,c) in zip(pts,pts[1:]):
        n=max(1,ceil(hypot(x-a,z-b)/.23))
        for i in range(n):
            u=i/n;line.append(floorpt(x+(a-x)*u,z+(b-z)*u,y+(c-y)*u))
    x,z,y=pts[-1];line.append(floorpt(x,z,y))
    # Short circular transitions keep the buried line from taking the
    # kinked polygonal profile of the service routing coordinates.
    softened=[line[0]]
    for i in range(1,len(line)-1):
        softened.extend([lerp(line[i-1],line[i],.75),lerp(line[i],line[i+1],.25)])
    softened.append(line[-1])
    sweep(g,softened,r,col,COAL,6,detail,False)
    STATS['feeder']+=1
def pole(f,short=False):
    # Metric snow-depth witness fixed outside paths, not an action button.
    h=.43 if short else .82
    f.plate((0,.03,0),(.218,.177,.168),DARK,METAL,.018,False,True)
    f.plate((0,h*.5,0),(.084,h,.06),PAINT,ENAMEL)
    for i in range(2 if short else 4):
        y=h-.102-.161*i
        f.plate((0,y,0),(.086,.072,.062),BONE,ENAMEL)
        for j in range(2):
            f.plate((-.026,y+j*.023,.034),(.036,.011,.006),BLACK,COAL,detail=True)
    f.plate((0,h+.014,0),(.127,.069,.106),IRON,METAL,.015)
    f.bolt(0,h+.013,.052,.014)
    lip(f,-.06,.062,0,h+.046,.108,.029)
    STATS['stake']+=1
def bollard(g,x,z,yaw):
    f=Frame(g,x,z,yaw)
    foundation(f,.43,.38)
    f.plate((0,.25,0),(.191,.31,.162),IRON,METAL,.034)
    f.plate((0,.27,0),(.199,.073,.17),GOLD,ENAMEL,.02)
    f.tube([(0,.384,0),(0,.432,0),(0,.47,0)],[.133,.13,.073],SILV,METAL,8)
    f.plate((0,.486,0),(.211,.046,.139),TIN,METAL,.029)
    lip(f,-.093,.101,0,.509,.129,.034)
    STATS['bollard']+=1
def rack(g,x,z,yaw,span):
    # Two bent return rails. Install only against a buried sill,
    # never across an approach or an inspectable wall.
    f=Frame(g,x,z,yaw);h=.48
    for i in (-1,1):
        at=span*.5*i
        f.plate((at,.06,0),(.202,.26,.185),DARK,METAL,.023,False,True)
        f.plate((at,.24,0),(.086,.49,.082),PAINT,ENAMEL)
        f.plate((at,.335,0),(.09,.054,.086),BONE,ENAMEL)
        f.bolt(at,.1,.094,.022)
    f.tube([(-span*.5,h,0),(-span*.42,h+.065,0),(span*.42,h+.065,0),(span*.5,h,0)],.044,GOLD,ENAMEL)
    f.tube([(-span*.49,.246,0),(span*.49,.246,0)],.022,DARK,METAL,6)
    lip(f,-span*.39,span*.36,.019,h+.104,.077,.046,False)
    icicles(f,-span*.4,h+.105,.03,.46)
    STATS['rail']+=1
def technical():
    signs()
    # The dock has two dissimilar repairs: linked ceramics in the west,
    # a partially buried mooring bollard and shallow copper hose to the east.
    g=batch('SouthMoraine')
    feeder(Frame(g,-3.30,11.47,pi-.16))
    buried(g,[(-1.76,11.25,.126),(-2.26,11.14,.027),(-2.52,11.04,.021),(-2.85,11.16,.103),(-3.075,11.31,.384),(-3.178,11.49,.471)],.033,IRON)
    buried(g,[(-1.77,11.37,.105),(-2.11,11.45,.034),(-2.56,11.82,.02),(-3.01,11.93,.027),(-3.34,11.78,.154),(-3.418,11.601,.412),(-3.422,11.45,.471)],.026,BRASS,True)
    g=batch('PressureShelf')
    bollard(g,3.67,11.74,2.97)
    buried(g,[(1.77,11.19,.17),(2.22,10.99,.045),(2.66,11.04,.028),(2.96,11.39,.016),(3.4,11.52,.044),(3.67,11.74,.18)],.041,RUST)
    pole(Frame(g,4.48,5.64,-.48),True)
    g=batch('StationFoothill')
    case(Frame(g,-11.94,3.303,-.051),TEAL,True)
    rack(g,-19.84,3.31,-.032,.98)
    g=batch('GlacierFringe')
    pole(Frame(g,11.45,1.94,-.71))
    pole(Frame(g,14.51,1.67,.03),True)
    g=batch('BackSill')
    feeder(Frame(g,-9.75,-6.42,2.78))
    buried(g,[(-9.866,-6.464,.473),(-9.99,-6.77,.12),(-10.27,-6.89,.021),(-10.74,-6.48,.016),(-11.64,-6.24,-.075)],.032,BLACK)
    g=batch('NorthApproach')
    case(Frame(g,-10.38,-19.35,.291),'a96931')
    pole(Frame(g,-14.47,-19.78,-.43),True)
    g=batch('ArchiveSill')
    rack(g,3.9,-15.026,-.03,1.09)
    g=batch('PolarRim')
    pole(Frame(g,14.49,-17.94,2.88))
