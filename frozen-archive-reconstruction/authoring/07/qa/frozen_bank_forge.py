#!/usr/bin/env python3
"""Offline, editable source of the FBA1 castings. No third-party artwork.
Run with Python + NumPy from the review project or point arg 1 to an atlas.
Each part is a draw, independent of the number of shaped castings / fasteners.
"""
from pathlib import Path
from math import *
import struct, zlib, random, sys
from contextlib import contextmanager
import numpy as np
rng = random.Random(2907)
# Lit PBR class, by UV2.y: rubber, blued steel, copper, anodised ice,
# frosted glaze, snow, enamel, lamps, indicators, luminous samples.
paints = {
"seal":("0b1828",.02),"ebon":("17273a",.09),"carbon":("23364b",.35),
"blue":("2d5168",.48),"marine":("11616e",.40),"petrol":("27858b",.27),
"tin":("527789",.69),"reed":("85a6b0",.64),"steel":("bacfd3",.61),
"white":("dce5dc",.28),"gold":("edb274",.67),"brass":("bd784a",.68),
"rust":("9c5437",.51),"umber":("56362f",.37),"chest":("876153",.36),
"ice":("527aa4",1.24),"azure":("3b92b9",1.40),"glacier":("87bfd3",1.61),
"snow":("e0f0f3",1.96),"frost":("b6dae4",1.81),"slush":("6595b6",1.75),
"glass":("77dbf2",2.05),"mint":("69e5d7",2.14),
"candle":("ffe2aa",2.78),"amber":("ffa45e",2.85),"cyan":("75eff1",2.81),
"cap":("8efbd6",3.03),"signal":("7effc6",3.24),"line":("48cce6",2.63),
"iris":("b393fa",2.79),"rose":("ff8a86",2.68),"pearl":("ffece4",2.80),
"mist":("91daf4",2.48),"holo":("58c2ca",2.53),"photon":("79b7ff",3.56)}
def colour(k):
    if isinstance(k,str): k=paints[k]
    if isinstance(k[0],str): return (*[c/255 for c in bytes.fromhex(k[0])],k[1])
    return k
def shade(k,d):
    r,g,b,t=colour(k)
    return (min(r*d,1),min(g*d,1),min(b*d,1),t)
X,Y,Z,O=(1.,0.,0.),(0.,1.,0.),(0.,0.,1.),(0.,0.,0.)
def add(p,q): return (p[0]+q[0],p[1]+q[1],p[2]+q[2])
def sub(p,q): return (p[0]-q[0],p[1]-q[1],p[2]-q[2])
def mul(v,k): return (k*v[0],k*v[1],k*v[2])
def mix(p,q,t): return add(p,mul(sub(q,p),t))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def norm(a): return mul(a,1/max(1e-10,sqrt(dot(a,a))))
def pivot(p,a):
    c,s=cos(a),sin(a)
    return (p[0]*c+p[2]*s,p[1],p[2]*c-p[0]*s)
def mean(v): return tuple(sum(axis)/len(v) for axis in zip(*v))
def tangent(n,guide=None):
    if not guide: guide=Z if abs(n[2])<.98 else X
    x=norm(cross(n,guide)); return x,cross(n,x)
def cp(p,x,y,a,b):return add(p,add(mul(x,a),mul(y,b)))
def ringpt(p,x,y,r,t): return cp(p,x,y,r*cos(t),r*sin(t))
class Part:
    def __init__(self,id):
        self.id=id
        self.v=[]; self.mapping={}; self.i=[]; self.lo=[]
    def face(self,points,key,away=None,smooth=None):
        pts=[add(offset,pivot(v,turn)) for v in points]
        n=norm(cross(sub(pts[1],pts[0]),sub(pts[2],pts[0])))
        if dot(n,n)<.9: return
        reverse=away is not None and dot(n,pivot(sub(mean(points),away),turn))<0
        if reverse: n=mul(n,-1)
        color=colour(key)
        vi=[]
        for j,p in enumerate(pts):
            normal=pivot(smooth[j],turn) if smooth else n
            row=(*p,*normal,*color)
            if self.id.startswith("Glass"): row=(*p,*normal, *( ((0,0),(1,0),(1,1),(0,1))[j%4] ),0.,0.)
            if row not in self.mapping:
                self.mapping[row]=len(self.v); self.v.append(row)
            vi.append(self.mapping[row])
        # Godot front faces use clockwise winding.
        if reverse: vi.reverse()
        for j in range(1,len(vi)-1):
            t=(vi[0],vi[j+1],vi[j])
            self.i.extend(t)
            if not fine: self.lo.extend(t)
    def dump(self):
        b=self.id.encode('ascii')
        r=np.array(self.v,dtype='<f4')
        u=np.abs(r[:,0]);r[:,0]=np.sign(r[:,0])*(np.minimum(5.43,u)+np.maximum(u-5.43,0)*.775)
        if len(self.i)==len(self.lo): self.lo.clear()
        if self.id in ("Glacier","Frontage","Housing","WeatheredShell"):
            r[:,2]=np.minimum(-15.12,r[:,2])+.50*np.maximum(0,r[:,2]+15.12)
        # Millimetre quantisation of casting normals, with precise positions.
        r[:,3:6]=np.round(r[:,3:6],4)
        r[:,6:9]=np.round(r[:,6:9]*255)/255
        return (struct.pack('<B',len(b))+b+struct.pack('<III',len(r),len(self.i),len(self.lo))+
                r[:,:3].tobytes()+r[:,3:6].tobytes()+r[:,6:8].tobytes()+
                r[:,8:10].tobytes()+np.array(self.i+self.lo,dtype='<i4').tobytes())
parts={}
deck=2.86
fine=False
offset=O;turn=0
def group(name):
    global active
    active=parts.setdefault(name,Part(name))
@contextmanager
def local(p=O,a=0,detail=False,part=None):
    global offset,turn,fine,active
    save=(offset,turn,fine,active)
    offset=add(offset,pivot(p,turn));turn+=a;fine=detail or fine
    if part is not None:group(part)
    yield
    offset,turn,fine,active=save
def face(pts,c,away=None,smooth=None):active.face(pts,c,away,smooth)
def extrude(a,b,c,cap=True,bottom=None):
    centre=mix(mean(a),mean(b),.5)
    if cap:
        face(a,c if bottom is None else bottom,centre)
        face(b,c,centre)
    for i in range(len(a)):
        face([a[i-1],a[i],b[i],b[i-1]],c,centre)
def polygon(p,points,h,c,plane='xy',r=1.,cap=True):
    # octagonal, tapered armour castings, front or top outline
    def vertex(x,y,d):return add(p,(x,y,d) if plane=='xy' else (x,d,y) if plane=='xz' else (d,x,y))
    a=[vertex(x,y,-h*.5) for x,y in points]
    b=[vertex(x*r,y*r,h*.5) for x,y in points]
    extrude(a,b,c,cap)
def box(p,d,c,k=0.,plane='xy',r=1.):
    x,y,z=d
    x,y,h=(x,y,z) if plane=='xy' else (x,z,y) if plane=='xz' else (y,z,x)
    x*=.5;y*=.5
    k=min(k,x*.97,y*.97)
    pts=[(-x,-y),(x,-y),(x,y),(-x,y)] if k<.0005 else [(-x+k,-y),(x-k,-y),(x,-y+k),(x,y-k),(x-k,y),(-x+k,y),(-x,y-k),(-x,-y+k)]
    polygon(p,pts,h,c,plane,r)
def beam(a,b,w,d,c,guide=None):
    u=norm(sub(b,a)); x,y=tangent(u,guide)
    def rectangle(p):return [cp(p,x,y,i*w*.5,j*d*.5) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    extrude(rectangle(a),rectangle(b),c)
def pipe(a,b,r,c,n=8,r2=None,cap=True):
    u=norm(sub(b,a)); x,y=tangent(u)
    if r2 is None:r2=r
    v=[add(mul(x,cos(i*tau/n)),mul(y,sin(i*tau/n))) for i in range(n)]
    p=[add(a,mul(t,r)) for t in v];q=[add(b,mul(t,r2)) for t in v]
    mid=mix(a,b,.5)
    if cap:face(p,c,mid);face(q,c,mid)
    for i in range(n):
        face([p[i-1],p[i],q[i],q[i-1]],c,mid,[v[i-1],v[i],v[i],v[i-1]] if n>=8 and r==r2 else None)
def hose(pts,r,c,n=7):
    curves=[]
    axis=Z if abs(dot(norm(sub(pts[1],pts[0])),Z))<.96 else X
    for i,p in enumerate(pts):
        u=norm(sub(pts[min(i+1,len(pts)-1)],pts[max(i-1,0)]))
        x,y=tangent(u,axis)
        axis=mul(y,-1)
        curves.append([ringpt(p,x,y,r,j*tau/n) for j in range(n)])
    for i in range(1,len(curves)):extrude(curves[i-1],curves[i],c,False)
def arc(p,inside,outside,h,c,axis=Y,n=32,start=0,end=tau,caps=True):
    # Radial sectors with a real inside wall; no duplicate coincident faces.
    x,y=(X,Y) if axis==Z else ((X,Z) if axis==Y else (Z,Y))
    def row(t):
        return [add(ringpt(p,x,y,r,t),mul(axis,e*h)) for r,e in [(inside,-.5),(outside,-.5),(outside,.5),(inside,.5)]]
    a=row(start)
    for i in range(n):
        b=row(start+(end-start)*(i+1)/n)
        extrude(a,b,c,False)
        if caps and end-start<tau-.00001:
            if i==0:face(a,c,mean(b))
            if i==n-1:face(b,c,mean(a))
        a=b
def nail(p,c="brass",r=.025,axis=Z):
    pipe(p,add(p,mul(axis,r*.6)),r,c,6)
def cornerbolts(p,w,h,r=.025,c="gold"):
    with local(detail=True):
        for i in [-1,1]:
            for j in [-1,1]:
                nail(add(p,(i*w/2,j*h/2,0)),c,r)
def trimline(points,width,deep,c,guide=Z):
    for a,b in zip(points,points[1:]):beam(a,b,width,deep,c,guide)
def glaze(p,c,r,h,n=6,sweep=0):
    # A skewed three-tier optical seed; close-up facets remain legible.
    rings=[]
    for f,y,phi,ox in ((.53,-.42,-.22,-.13),(1.,-.12,0,0),(.68,.27,.15,.09)):
        rings.append([add(p,(r*(f*cos(tau*i/n+phi)+ox)+sweep*y,h*y,r*f*sin(tau*i/n+phi))) for i in range(n)])
    top=[add(p,(-sweep*.5,-h*.56,0)),add(p,(sweep*.54+r*.1,h*.54,0))]
    for i in range(n):
        for j,a in enumerate((rings[0],rings[2])):
            face([a[i-1],a[i],top[j]],shade(c,.78+.33*rng.random()),p)
        for j in (0,1):
            a,b=rings[j],rings[j+1]
            face([a[i-1],a[i],b[i]],shade(c,.87+.27*rng.random()),p)
            face([a[i-1],b[i],b[i-1]],shade(c,.68+.35*rng.random()),p)
def make_grain():
    # Tileable glazed frost, rolled steel and gradients, compiled offline.
    g=np.random.default_rng(2929)
    freq=np.fft.fftfreq(128)*128
    f=np.hypot(freq[None,:],freq[:,None]);f[0,0]=1.
    def layer(alpha):
        t=np.fft.ifft2(np.fft.fft2(g.normal(size=(128,128)))/f**alpha).real
        return (t-t.mean())/t.std()
    sheet=.46*layer(1.37)+.33*layer(.12)+.21*layer(.97)
    rough=layer(.85)
    a=np.stack([sheet,rough,np.roll(sheet,-1,0)-sheet,np.roll(sheet,-1,1)-sheet],axis=-1)
    return np.uint8(np.clip(128+53*a,0,255)).tobytes()
def save():
    block=make_grain()+struct.pack('<H',len(parts))
    for name,p in parts.items():
        assert p.i,name
        block+=p.dump()
        print('%18s  %6d verts  %6d/%6d tris'%(name,len(p.v),len(p.i)//3,len(p.lo)//3 or len(p.i)//3))
    src=Path(sys.argv[1]) if len(sys.argv)>1 else Path('qa/frozen_bank_atlas.bin')
    src.write_bytes(b'FBA1'+struct.pack('<I',len(block))+zlib.compress(block,9))
    print(sum(len(p.i)//3 for p in parts.values()),'triangles',len(block),'->',src.stat().st_size)
def structures():
    group("Housing")
    # Wide lower hall, polygonal voussoirs wrapping a double-glazed vault.
    box((0,-.105,-21.95),(11.74,.244,12.76),"seal")
    box((0,2.38,-28.11),(11.79,4.85,.445),"carbon")
    for s in (-1,1):
        box((s*5.68,2.13,-21.94),(.45,4.49,12.62),"blue")
        box((s*3.59,2.14,-15.99),(4.1,4.53,.81),"carbon")
        box((s*5.56,4.05,-21.94),(.68,.39,12.57),"ebon")
        box((s*5.69,.32,-21.94),(.53,.69,12.54),"tin")
        box((s*5.75,.71,-21.94),(.47,.13,12.59),"brass")
        for j in range(6):
            z=-16.72-j*2.045
            box((5.907*s,2.5,z),(.07,3.38,1.99),shade("tin",.79+.04*(j%3)),.16,"yz")
            box((5.953*s,2.62,z),(.064,1.92,1.42),"blue",.17,"yz")
            box((5.982*s,2.32,z),(.032,.16,1.42),"brass")
            if j in (0,1,2):
                for i in range(3):box((5.995*s,2.24+.16*i,z),(.018,.049,.65),"amber" if i==1 else "ebon")
            box((5.922*s,2.05,z-.97),(.151,3.72,.096),"reed")
            box((s*(.95+1.85*(j%3)),2.37,-28.344),(1.78,4.25,.056),"tin" if j<3 else "blue",.22) if j<3 else None
    box((0,3.77,-15.93),(3.27,1.18,.79),"blue")
    roof=[(-5.71,4.04),(-4.96,5.08),(-3.05,6.12),(-1.48,6.49),(1.48,6.49),(3.05,6.12),(4.96,5.08),(5.71,4.04)]
    for j in range(7):
        a,b=roof[j],roof[j+1]
        beam((*a,-21.92),(*b,-21.92),.183,12.73,"blue" if j%2==0 else "carbon",Z)
    for z in (-28.08,-15.82):
        polygon((0,0,z),roof,.52,"carbon")
    group("Frontage")
    # Forced-perspective four-step reveal, cast copper bookbinding emblem.
    for s in (-1,1):
        for j,x in enumerate((1.69,2.09,4.78,5.40)):
            h=[3.04,3.38,3.87,4.12][j]
            w=[.31,.29,.45,.61][j]
            z=[-15.72,-15.53,-15.63,-15.74][j]
            box((s*x,h*.5,z),(w,h,.80),"tin" if j%2 else "blue",.075,"xz")
            box((s*x,h*.5,z+.408),(.098,h*.90,.046),"gold" if j in (1,3) else "reed")
            box((s*x,h*.53,z+.434),(.035,h*.45,.024),"amber" if j<2 else "line")
            for y in (.22,h-.14):
                box((s*x,y,z),(w+.126,.30,.904),"ebon",.063,"xz")
                box((s*x,y+.117,z),(w+.15,.064,.95),"brass",.079,"xz")
            with local(detail=True):
                for y in (.28,h-.07):nail((s*x,y,z+.458),"steel",.036)
        # Triple-paned mask windows reveal heat exchange fins.
        box((s*3.37,1.87,-15.55),(2.21,3.35,.245),"tin",.286)
        box((s*3.37,1.87,-15.387),(2.04,3.09,.12),"seal",.24)
        for j in range(4):
            x=s*(2.715+j*.443)
            h=1.27+.26*sin(pi*(j+.5)/4)
            box((x,2.11,-15.309),(.363,h,.057),("ad633d",2.57),.086)
            box((x,2.18,-15.277),(.169,h-.206,.026),"amber",.075)
            box((x,2.17,-15.244),(.062,h*.80,.045),"candle")
            box((x,2.04,-15.216),(.374,.075,.075),"ebon")
            with local(detail=True):
                for y in [1.71,2.59]:box((x,y,-15.204),(.385,.041,.045),"gold")
        for j in range(5):
            box((s*3.37,.535+.129*j,-15.272),(1.58+.04*j,.079,.13),"reed" if j==4 else "blue")
        for y in (1.21,3.04):
            box((s*3.37,y,-15.267),(1.91,.132,.137),"brass",.043)
        cornerbolts((s*3.37,1.87,-15.208),1.67,2.54,.035)
        # Copper traces climb toward the great seal.
        points=[(s*5.31,4.03,-15.35),(s*4.62,4.91,-15.35),(s*2.81,5.90,-15.35),(s*.93,6.26,-15.35)]
        trimline(points,.381,.46,"tin")
        trimline([(x,y,z+.248) for x,y,z in points],.126,.074,"brass")
        trimline([(x,y,z+.291) for x,y,z in points],.043,.036,"amber")
        for j in range(6):
            x=1.54+j*.429
            h=1.85-j*.229
            box((s*x,4.04+h*.5,-15.51),(.311,h,.123),"blue" if j%2==0 else "tin")
            box((s*x,4.2+h*.394,-15.434),(.055,h*.67,.061),"gold")
        pts=[(s*1.50,0,-15.71),(s*1.50,2.56,-15.71),(s*1.13,3.02,-15.71),(0,3.02,-15.71)]
        trimline(pts,.095,1.28,"steel")
        trimline([(x*.955,y*.98,z+.463) for x,y,z in pts],.052,.107,"cyan")
        # Interior entrance side, same entrance accents facing the reverse trip.
        with local((s*3.20,0,-16.416),pi):
            box((0,1.47,0),(2.65,2.86,.115),"blue",.314)
            for x in (-.87,.0,.87):
                box((x,1.58,.083),(.754,2.38,.074),"tin",.12)
                box((x,1.74,.128),(.621,1.42,.065),"carbon",.08)
                box((x,1.19,.175),(.355,.047,.03),"amber")
                for i in range(4):box((x,1.8+i*.127,.178),(.467,.05,.077),"steel")
                cornerbolts((x,1.56,.163),.541,2.055,.031)
            box((0,2.95,.126),(2.48,.10,.079),"candle")
        box((1.61*s,1.6,-16.38),(.16,3.2,.27),"brass",.046)
        box((1.614*s,1.41,-16.528),(.046,1.83,.032),"amber")
    for y,h,c,z,w in ((3.66,1.10,"brass",-15.43,4.81),(3.68,.884,"ebon",-15.282,4.63),(3.68,.635,"blue",-15.178,4.31)):
        box((0,y,z),(w,h,.112),c,h*.26)
    for y in (3.297,4.061):
        box((0,y,-15.161),(3.78,.036,.057),"gold")
    for s in [-1,1]:
        nail((s*2.196,3.68,-15.2),"amber",.061)
        trimline([(s*1.63,2.55,-15.53),(s*1.22,3.10,-15.53),(s*.5,3.10,-15.53)],.18,.9,"carbon")
    pipe((0,5.22,-15.68),(0,5.22,-15.33),1.15,"blue",12,.972)
    for r,w,z,c in ((1.094,.088,-15.34,"tin"),(.982,.050,-15.25,"gold"),(.86,.033,-15.22,"line")):
        arc((0,5.22,z),r-w,r,.089,c,Z,24)
    crest((0,5.22,-15.22),1.)
    # Broad weather seals and lintel on the exit side.
    box((0,3.49,-16.39),(3.40,.61,.20),"ebon",.118)
    for s in (-1,1):box((s*1.20,3.45,-16.513),(.653,.051,.056),"amber")
    group("Glacier")
    # Hand-cut overburden: multiple offset strata and uneven snow cornices.
    rows=[]
    for j in range(12):
        row=[]
        for i,(x,y) in enumerate(roof):
            z=-15.43-j*1.158+rng.uniform(-.135,.13)
            extra=(.27+rng.uniform(0,.19))*(.74+.44*j/11)
            x+=rng.uniform(-.095,.095)
            if i in (0,7):x=5.942*(1 if i else -1)
            y+=.13+extra+.36*j/11
            if j==0 and abs(x)<2:y=max(y,6.56)
            row.append((x,y,z))
        rows.append(row)
    for j in range(11):
        for i in range(7):
            a,b,c,d=rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i]
            cent=add(mean([a,b,c,d]),(0,-2.46,0))
            face([a,b,c],shade("snow",rng.uniform(.90,1.01)),cent)
            face([a,c,d],shade("snow",rng.uniform(.86,1.00)),cent)
    for side in (-1,1):
        row=[r[0 if side==-1 else -1] for r in rows]
        last=row
        flicker=rng.uniform(-.15,.15)
        for k in range(4):
            b=[]
            for j,p in enumerate(row):
                t=(.13+.80*j/11)
                h=[.28,.68,1.04+1.32*t,1.30+3.3*t][k] +rng.uniform(-.07,.15)
                x=side*([5.989,5.997,5.974,5.826][k]-rng.uniform(0,.017))
                b.append((x,p[1]-h,p[2]+.062*sin(j*.92+k)))
                if j>0:
                    cent=(0,b[j][1],b[j][2])
                    face([last[j-1],last[j],b[j]],shade(("frost","glacier","ice","azure")[k],rng.uniform(.82,1.05)),cent)
                    face([last[j-1],b[j],b[j-1]],shade(("snow","slush","azure","ice")[k],rng.uniform(.90,1.04)),cent)
            last=b
    for j in [0,-1]:
        row=rows[j]
        b=[(p[0],p[1]-rng.uniform(.74,1.06),-15.6 if j==0 else -28.15) for p in row]
        for i in range(7):
            face([row[i],row[i+1],b[i+1]],"frost",(0.,5.,-22.))
            face([row[i],b[i+1],b[i]],"glacier",(0.,5.,-22.))
    for s in (-1,1):
        for i in range(8):
            x=1.62+.482*i
            h=6.34-.18*(x-1.6)-.30*max(x-2.85,0)-.59*max(x-4.60,0)
            p=(s*x,h,-15.14)
            box(p,(.53,.173+rng.random()*.15,.35),"snow",.085,'xz',.82)
            for j in range(2):
                t=add(p,(rng.uniform(-.23,.23),-.037,rng.uniform(-.018,.14)))
                pipe(t,add(t,(s*.041,-rng.uniform(.203,.74),0)),rng.uniform(.034,.091),"glacier" if j else "frost",5,.007)
def crest(p,f):
    with local(p):
        for s in (-1,1):
            for i in range(3):
                pts=[(s*.038*f,(-.54+.164*i)*f,.025),(s*(.31+.048*i)*f,(-.35+.19*i)*f,.025),(s*(.54+.048*i)*f,(-.26+.23*i)*f,.025)]
                trimline(pts,.062*f,.059,"candle" if i==1 else "gold")
        pts=[(0,-.15*f,.02),(.16*f,.28*f,.02),(0,.66*f,.02),(-.16*f,.28*f,.02),(0,-.15*f,.02)]
        trimline(pts,.044*f,.055,"cyan")
        beam((0,-.58*f,.019),(0,-.15*f,.019),.073*f,.06,"gold",Z)
def floor_quad(x,y,z,w,d,c):
    face([(x-w/2,y,z-d/2),(x-w/2,y,z+d/2),(x+w/2,y,z+d/2),(x+w/2,y,z-d/2)],c)
def rail(a,b,n,thick=False):
    for i in range(n+1):
        p=mix(a,b,i/n)
        box(add(p,(0,.47,0)),(.088,.997,.088),"reed")
        box(add(p,(0,.12,0)),(.141,.212,.141),"carbon",.036,"xz")
        box(add(p,(0,.833,0)),(.103,.13,.103),"brass")
        if i%2==0:box(add(p,(0,.922,0)),(.112,.044,.112),"candle")
    for y,r,c in ((.97,.049,"gold"),(.46,.018,"reed"),(.215,.018,"reed")):
        pipe(add(a,(0,y,0)),add(b,(0,y,0)),r,c,8 if y>.5 else 5)
    if thick:
        box(add(mix(a,b,.5),(0,.148,0)),(abs(b[0]-a[0])+.024,.21,abs(b[2]-a[2])+.055),"blue")
def gallery():
    group("Nave")
    for i in range(-5,5):
        for j in range(12):
            x=(i+.5)*1.07;z=-16-j*1.028
            if j>1 and abs(x)>3.41:continue
            base="tin" if abs(i+.5)<1 else ("carbon" if i in [-2,1] else "blue")
            floor_quad(x,.024,z,1.056,1.014,shade(base,rng.uniform(.85,1.09)))
            if abs(x)<1.02:
                with local(detail=True):
                    for s in (-1,1):
                        for t in (-1,1):
                            floor_quad(x+.472*s,.0254,z+.44*t,.043,.039,"seal")
            if i in (-2,1):
                for f in range(6):
                    floor_quad(x,.0255,z-.354+.14*f,.194,.058,"seal")
    for s in [-1,1]:
        floor_quad(s*3.296,.023,-23.104,.218,9.295,"blue")
        floor_quad(s*1.11,.031,-21.5,.051,11.99,"gold")
        floor_quad(s*1.187,.029,-21.5,.031,11.99,"brass")
        for i in range(7):
            floor_quad(s*1.03,.026,-16.37-i*1.56,.048,.52,"cap")
        for y,c in ((5.765,"blue"),(5.576,"brass"),(5.357,"steel")):
            x=s*(2.87+(5.765-y)*1.7)
            pipe((x,y,-16.21),(x,y,-27.86),.119 if y>5.7 else .074,c,10)
            for j in range(5):
                z=-16.98-j*2.39
                pipe((x,y,z),(x,y,z+.13),.139 if y>5.7 else .096,"tin",8)
        # Recessed strip diffusers running along the roof ridge.
        for j in range(6):
            z=-17.12-j*1.886
            box((.98*s,6.32,z),(.64,.226,1.819),"tin",.119,"xz")
            box((.98*s,6.203,z),(.439,.055,1.592),"candle",.117,"xz")
            box((.98*s,6.156,z),(.066,.065,1.665),"brass")
            with local(detail=True):
                for f in (-.43,.43):box((.98*s,6.166,z+f),(.518,.052,.045),"carbon")
        # Double-depth ribs, cyan trim and cast brackets on the springers.
        for z in (-16.925,-19.75,-22.68,-25.13,-27.61):
            p=[(s*5.36,0,z),(s*5.36,4.14,z),(s*4.68,5.04,z),
               (s*2.86,5.93,z),(s*1.39,6.225,z),(0,6.225,z)]
            trimline(p,.231,.243,"tin")
            p1=[(x*.975,y*.971,z) for x,y,z in p]
            trimline(p1,.108,.122,"brass")
            trimline([(x*.988,y*.992,z+.04) for x,y,z in p1[1:]],.027,.058,"candle")
            box((s*5.30,3.951,z),(.324,.38,.42),"carbon",.081,"xz")
            box((s*5.13,3.951,z),(.079,.193,.18),"line",.028,"yz")
        for j in range(5):
            z=-17.80-2.21*j
            with local((5.332*s,0,z),-s*pi*.5):
                box((0,2.13,0),(2.174,3.83,.142),"blue",.18)
                box((0,2.54,.088),(1.991,2.55,.107),"carbon",.16)
                for k in (-1,0,1):
                    box((k*.562,2.67,.147),(.452,1.826,.056),"tin" if abs(k) else "marine",.11)
                    box((k*.562,2.78,.183),(.251,1.366,.054),"ebon",.061)
                    box((k*.562,2.78,.214),(.082,1.16,.045),"amber" if k else "candle")
                box((0,3.76,.141),(1.79,.084,.093),"gold")
                with local(detail=True):
                    for k in range(6):
                        box((0,1.02+.075*k,.151),(1.64,.034,.048),"steel")
    # Rising chain of copper inlays marks the suspended loom's axis.
    p=(0,.039,-22.72)
    for r,w,c in ((1.584,.082,"brass"),(1.37,.036,"line"),(1.24,.148,"marine"),(.81,.021,"gold"),(.36,.162,"blue")):
        arc(p,r-w,r,.009,c,Y,32)
    for i in range(24):
        with local(p,tau*i/24):
            floor_quad(0,.009,1.174,.038,.19 if i%3==0 else .094,"gold" if i%3==0 else "tin")
            if i%3==0:floor_quad(0,.006,.56,.035,.43,"gold")
    group("Landing")
    box((0,2.699,-25.83),(6.75,.254,1.93),"carbon",.066)
    for j in range(12):
        box((-3.1075+.565*j,2.827,-25.83),(.546,.067,1.909),"tin" if j%2 else "blue")
    for z in (-26.734,-24.94):
        box((0,2.704,z),(6.85,.277,.162),"tin")
        box((0,2.696,z+.103),(6.83,.073,.064),"brass")
        box((0,2.555,z),(6.83,.076,.107),"amber")
    for j in range(5):
        box((-2.52+j*1.26,2.553,-25.83),(.236,.083,1.644),"reed",.065,"xz")
        box((-2.52+j*1.26,2.503,-25.83),(.135,.021,1.352),"candle")
    rail((-3.39,deck,-24.91),(3.39,deck,-24.91),6)
    rail((-5.054,deck,-26.74),(5.054,deck,-26.74),10)
    # Backlit directory below the crossing. 1.905 m headroom.
    box((0,2.14,-24.964),(2.837,.466,.226),"brass",.14)
    box((0,2.14,-24.839),(2.749,.391,.061),"ebon",.126)
    for s in (-1,1):
        box((s*1.07,2.416,-24.933),(.064,.42,.099),"gold")
        box((s*4.35,2.70,-24.637),(2.03,.24,4.32),"carbon")
        for j in range(8):
            box((s*4.35,2.83,-22.76-.537*j),(2.02,.06,.52),"blue" if j%2 else "tin")
        for x in (3.53,4.884):
            box((x*s,2.866,-23.74),(.063,.015,2.47),"gold")
        # Sixteen textured metal steps over a single continuous ramp.
        rise=(deck-.024)/16
        for i in range(16):
            z=-17.85-i*.3
            y=.024+rise*(i+1)
            box((s*4.31,y-.125,z),(1.86,.236,.297),"carbon")
            box((s*4.31,y-.016,z),(1.873,.042,.293),"tin")
            box((s*4.31,y-.042,z+.144),(1.88,.065,.044),"gold" if i%4==0 else "reed")
            if i%2==0:
                box((s*4.31,y-.091,z+.153),(.511,.052,.023),"amber")
            with local(detail=True):
                for d in (-.07,.05):
                    floor_quad(s*4.31,y+.008,z+d,1.10,.028,"seal")
        for x in (3.36,5.053):
            beam((s*x,-.084,-17.71),(s*x,deck-.103,-22.52),.24,.151,"blue",X)
            beam((s*x,-.126,-17.71),(s*x,deck-.148,-22.52),.05,.17,"brass",X)
        # Backplate under the staircase seals the service space.
        pts=[(.03,-17.74),(.03,-22.55),(deck-.05,-22.55)]
        polygon((s*3.48,0,0),pts,.16,"blue","yz")
        rail((s*3.39,.075,-17.73),(s*3.39,deck,-22.47),5)
        rail((s*3.39,deck,-22.48),(s*3.39,deck,-24.91),2)
        rail((s*5.03,deck,-22.5),(s*5.03,deck,-26.74),4)
        pipe((s*5.00,1.030,-17.73),(s*5.00,deck+.952,-22.5),.05,"gold")
        for j in (0,1,2,3):
            p=mix((s*5.00,1.01,-17.73),(s*5.00,deck+.95,-22.5),j/3)
            pipe(p,add(p,(s*.309,0,0)),.037,"brass",6)
def bioseed(kind):
    # Four museum specimens: branching copper bloom, prism crystal fan,
    # Helix leaves and a suspended polygonal star relic.
    if kind==0:
        pipe((0,.776,.01),(0,1.228,0),.043,"brass",7,.019)
        for i in range(7):
            a=i*tau/7
            t=(cos(a)*.225,1.45+.158*sin(2*a),sin(a)*.218)
            q=(cos(a)*.08,1.24+.03*sin(a),sin(a)*.06)
            pipe((0,1.07,0),q,.019,"gold",5,.013)
            pipe(q,t,.015,"amber",5,.008)
            glaze(t,"candle" if i%2 else "rose",.057,.154,5,t[0]*.37)
        glaze((0,1.532,0),"amber",.096,.42,7)
    if kind==1:
        for i in range(6):
            a=i*tau/6
            with local((0,0,0),a):
                glaze((.138,1.167,-.008),["holo","photon","line"][i%3],.092,.43+.089*(i%3),5,.146)
        glaze((0,1.297,0),"cap",.152,.921,7,-.02)
        glaze((.029,1.73,.014),"iris",.066,.15,5)
    if kind==2:
        for s in (-1,1):
            t=[(s*.156*cos(i*.49),.752+.083*i,s*.156*sin(i*.49)) for i in range(13)]
            hose(t,.029,"iris" if s<0 else "line",5)
            if s==1:
                for i,p in enumerate(t):
                    if i%2:pipe(p,(-p[0],p[1],-p[2]),.019,"pearl",5)
    if kind==3:
        for i in range(5):
            phi=.42+i*tau/5
            v=(cos(phi),sin(phi),.11*sin(i))
            a=add((0,1.244,0),mul(v,.158))
            b=add((0,1.244,0),mul(v,.346))
            pipe(a,b,.071,"gold" if i%2 else "candle",5,.015)
        glaze((0,1.26,0),"rose",.192,.38,6)
def viewing(part,points):
    with local(part=part):
        for a,b in zip(points,points[1:]):
            x,z=a; u,v=b
            face([(x,.742,z),(u,.742,v),(u,1.853,v),(x,1.853,z)],"glass")
def instrument(p,double=False):
    with local(p):
        box((0,0,0),(.461,.241,.077),"seal",.039)
        box((0,.017,.041),(.407,.139,.032),"marine",.017)
        for i in range(7):
            h=.042+.051*abs(sin(i*.94))
            box(((i-3)*.045,-.038+.5*h,.064),(.024,h,.016),"amber" if i>4 else "cap" if double else "cyan")
        for i in range(3):box(((i-1)*.056,-.086,.041),(.029,.013,.013),"gold")
def upright(right):
    segment="signal" if right else "amber"
    # The moving leaves retract into the saddle; the fixed gaskets meet the
    # cover along facets rather than a chain of unconnected floating rings.
    box((0,.171,0),(1.317,.321,1.323),"ebon",.195,"xz",.94)
    box((0,.421,0),(1.136,.247,1.164),"blue",.142,"xz")
    box((0,1.35,-.466),(1.194,2.126,.336),"carbon",.136)
    box((0,1.309,-.282),(.991,1.357,.071),"marine",.173)
    for y,c,w,h in [(.601,"steel",1.276,.179),(.711,"seal",1.168,.069),(1.884,"seal",1.16,.068),(1.962,"reed",1.257,.118),(2.085,"blue",1.213,.162),(2.252,"tin",1.02,.198)]:
        box((0,y,0),(w,h,w*.958),c,.198,"xz")
    for y in (.595,1.968):
        box((0,y,.617),(.78,.069,.059),"brass",.023)
        with local(detail=True):
            for x in (-.33,.33):nail((x,y,.649),"steel")
    for s in (-1,1):
        x=.476*s
        pipe((x,.68,-.102),(x,1.909,-.102),.079,"steel")
        pipe((x,.79,-.015),(x,1.81,-.015),.031,"cap" if right else "amber",7)
        for y in (.796,1.765):
            pipe((x,y,-.102),(x,y+.068,-.102),.096,"brass")
        pipe((s*.334,.11,.627),(s*.334,.46,.627),.063,"tin",8)
        box((s*.34,.341,.655),(.101,.137,.051),segment,.021)
        hose([(s*.406,2.089,-.161),(s*.576,2.26,-.188),(s*.591,2.33,-.286),
              (s*.59,2.33,-.455),(s*.59,2.217,-.515),(s*.548,.368,-.518)],.062,"brass",8)
        # Clear split leaves with independent latching bars and optics.
        hand="R" if s>0 else "L"
        path=[(s*.005,.546),(s*.313,.506),(s*.459,.336),(s*.495,.018)]
        viewing("Glass"+hand if right else "GlassCells",path)
        with local(part="Door"+hand if right else "Cells"):
            box((.008*s,1.294,.554),(.019,1.094,.019),"reed")
            box((.31*s,1.292,.513),(.036,1.111,.048),"steel")
            box((.47*s,1.292,.337),(.058,1.106,.054),"blue")
            for y in (.79,1.808):
                trimline([(x,y,z) for x,z in path],.036,.047,"gold" if y>1.0 else "steel",Y)
                box((s*.309,y,.528),(.103,.078,.081),"blue",.025)
                if right:nail((s*.309,y,.567),"gold",.023)
            box((s*.314,1.228,.557),(.068,.27,.055),"seal",.024)
            box((s*.314,1.252,.594),(.031,.153,.022),segment)
        # Body fins, service channels and pressure sensors.
        with local(detail=True):
            for i in range(5):box((s*.576,1.07+i*.116,-.246),(.044,.045,.36),"tin")
            for y in (.734,1.928):
                box((s*.559,y,.34),(.114,.162,.13),"steel",.036)
                nail((s*.559,y,.412),"brass",.029)
    box((0,2.235,.66),(.988,.211,.106),"ebon",.069)
    box((0,2.114,.557),(.89,.043,.073),segment)
    if not right:instrument((0,2.244,.73),True)
    with local(part="Latch" if right else "Cells"):
        box((0,1.87,.55),(.386,.112,.105),"brass",.04)
        box((0,1.866,.618),(.282,.058,.031),segment)
    with local(part="Receiver" if right else "Cells"):
        pipe((0,.734,0),(0,.816,0),.326,"blue",12,.362)
        pipe((0,.818,0),(0,.844,0),.319,segment,12)
        pipe((0,.843,0),(0,.858,0),.257,"ebon",10)
    with local(part="Specimen" if right else "Cells"):bioseed(1 if right else 0)
    # Lower pressure gauge, opening indicator and grounded power return.
    instrument((0,.357,.604),right)
    box((0,.118,.673),(.489,.069,.024),"brass",.013)
    pipe((0,2.31,-.34),(0,2.516,-.34),.141,"brass",8,.098)
    hose([(0,2.491,-.341),(0,2.626,-.344),(.0,2.762,-.464),(.0,2.796,-.66),(.0,2.87,-1.03),(.0,2.99,-1.17),(.0,3.813,-1.17)],.074,"reed",8)
def subcell(index,s):
    shell="brass" if index==0 else "tin"
    box((0,1.247,-.39),(1.914,2.464,1.26),"ebon",.138)
    box((0,1.273,.229),(1.75,2.147,.22),shell,.269)
    box((0,1.256,.349),(1.532,1.975,.071),"carbon",.255)
    for x in (-.683,.683):
        box((x,1.27,.421),(.064,1.232,.057),"line" if index==0 else "amber")
        for y in (.443,2.073):
            nail((x*.71,y,.396),"gold",.038)
    if index==0:
        # Flat pressure glazing set into a deep square chamber.
        box((0,1.27,.414),(1.074,1.423,.081),"marine",.12)
        box((0,1.819,.638),(1.114,.084,.524),"steel",.049)
        box((0,.724,.638),(1.114,.084,.524),"steel",.049)
        for x in (-.526,.526):
            box((x,1.273,.628),(.071,1.14,.525),"blue")
        viewing("GlassCells",[(-.516,.892),(.516,.892)])
        with local((0,0,.659)):bioseed(2 if s<0 else 3)
    else:
        for j in range(4):
            y=.668+j*.38
            box((0,y,.546),(1.137,.342,.32),"tin" if j!=2 else "rust",.065)
            box((0,y,.73),(.714,.168,.044),"carbon",.041)
            box((0,y,.768),(.508,.066,.059),"steel",.021)
            box((-.459,y,.722),(.102,.063,.029),"candle" if j!=2 else "cyan")
            with local(detail=True):
                for x in (-.489,.489):nail((x,y+.086,.709),"brass",.021)
    for y in (.142,2.381):
        box((0,y,.472),(1.725,.201,.928),"blue",.084,"xz")
        box((0,y,.953),(.792,.048,.045),"amber")
def cells():
    group("Cells")
    for s in (-1,1):
        with local((s*2.65,0,-21.133)):upright(s>0)
        for j in range(2):
            with local((4.36*s,0,-23.595-j*1.989),-s*pi/2):subcell(j,s)
        # Fixed low-level coolant trunk crosses the stair's closed cheek.
        for y,c in [(.244,"brass"),(.516,"reed")]:
            pipe((s*3.302,y,-18.96),(s*3.302,y,-22.77),.065,c)
            for i in range(4):
                z=-19.061-i*1.168
                pipe((s*3.302,y,z),(s*3.302,y,z-.09),.088,"carbon")
            hose([(s*3.31,y,-18.966),(s*3.35,y,-18.846),(s*3.485,y,-18.777)],.067,c)
        # Suspended service spine: two insulated returns from the optical loom.
        for z,r,c in [(-22.303,.119,"brass"),(-22.631,.074,"steel")]:
            hose([(2.65*s,3.774,z),(2.65*s,4.729,z),(2.566*s,4.84,z),
                  (2.43*s,4.926,z),(1.36*s,4.926,z)],r,c,8)
            for y in (3.753,4.489,4.562):pipe((s*2.65,y,z),(s*2.65,y+.070,z),r+.028,"carbon")
        box((s*2.65,3.832,-22.47),(.39,.375,.652),"blue",.087)
        box((s*2.65,3.835,-22.113),(.18,.086,.073),"cyan")
def vault():
    group("Stacks")
    # The rear iris has a solid backing, twelve interlocked facets and six
    # dog clamps. A real pressure hatch: *not* another traversal portal.
    box((0,1.353,-27.758),(3.80,2.638,.361),"blue",.31)
    p=(0,1.33,-27.487)
    pipe((0,1.33,-27.657),p,1.293,"ebon",24)
    for r,w,d,c in [(1.26,.126,.136,"tin"),(1.111,.048,.118,"gold"),(.951,.034,.07,"line"),(.88,.101,.108,"blue")]:
        arc(p,r-w,r,d,c,Z,24)
    for i in range(12):
        t=tau*i/12
        pos=add(p,(0,0,.03))
        a,b=[ringpt(pos,X,Y,.767,t+f) for f in (.019,.505)]
        u,v=[ringpt(pos,X,Y,.241,t+f+.422) for f in (.019,.505)]
        face([a,b,v,u],"reed" if i%2==0 else "tin")
        beam(u,a,.027,.039,"brass",Z)
        if i%2==0:
            x,y,z=ringpt(p,X,Y,1.078,t)
            arc((0,1.33,z+.079),.819,1.197,.141,"brass",Z,3,t-.107,t+.107)
            nail((x,y,z+.155),"steel",.06)
        else:
            arc((0,1.33,p[2]+.062),1.166,1.201,.05,"amber",Z,3,t-.181,t+.181)
    pipe(p,add(p,(0,0,.162)),.237,"ebon",10,.286)
    crest(add(p,(0,0,.18)),.354)
    for s in (-1,1):
        for x in (1.417,1.623):
            pipe((x*s,.129,-27.463),(x*s,2.506,-27.463),.063,"brass" if x>1.5 else "steel")
            for y in (.282,1.083,1.953):
                box((x*s,y,-27.451),(.16,.094,.185),"ebon")
        box((s*2.56,1.432,-27.739),(1.60,2.814,.25),"carbon",.113)
        box((s*2.525,1.38,-27.571),(1.437,2.637,.141),"tin",.119)
        box((s*2.516,1.406,-27.458),(1.266,2.438,.098),"seal",.123)
        for k in (-1,1):
            box((s*2.513+k*.526,1.339,-27.317),(.098,2.276,.176),"brass")
        # Upper chart reserve: three sealed book niches.
        for j in range(3):
            x=s*(.772+j*1.516)
            box((x,4.114,-27.725),(1.472,2.33,.291),"tin" if j%2==0 else "blue",.142)
            box((x,4.128,-27.529),(1.32,2.032,.121),"ebon",.141)
            for k in range(4):
                y=3.485+.453*k
                box((x,y,-27.463),(1.149,.382,.181),"blue" if k%2==0 else "carbon",.073)
                box((x-.338,y,-27.366),(.231,.078,.034),"steel")
                box((x+.38,y,-27.354),(.13,.059,.046),["amber","candle","line","rose"][(j+k)%4])
                with local(detail=True):
                    for t in range(4):
                        box((x-.131+t*.069,y,-27.355),(.036,.122,.035),"tin")
                box((x,y-.138,-27.334),(.761,.044,.086),"brass")
            pipe((x-.536,3.085,-27.413),(x+.536,3.085,-27.413),.045,"candle")
        box((s*4.48,1.33,-27.43),(2.12,2.7,.746),"blue",.211)
    # Anchor both lifting jaws to the twin guides; moving platform carries
    # an encapsulated reserve. This mechanism is for freight, not the player.
    box((2.515,.21,-27.271),(1.383,.29,.45),"brass",.064)
    box((2.516,2.537,-27.271),(1.381,.222,.421),"blue",.058)
    with local((2.515,0,-27.24),part="Shuttle"):
        box((0,.389,.036),(1.15,.107,.415),"steel",.067,"xz")
        for s in [-1,1]:
            box((s*.519,.521,-.052),(.21,.291,.294),"carbon",.05,"xz")
            box((s*.519,.535,.104),(.11,.072,.054),"amber")
        box((0,.69,.038),(.742,.551,.391),"blue",.091)
        box((0,.702,.238),(.598,.372,.033),"tin",.082)
        box((0,.706,.267),(.337,.162,.042),"ebon",.048)
        box((0,.702,.295),(.246,.066,.023),"line")
        for s in [-1,1]:box((s*.226,.698,.26),(.068,.517,.068),"gold")
    # Reader. A channel carries the cassette into the recessed control panel.
    with local((-2.35,0,-26.95)):
        box((0,.182,0),(.934,.337,.57),"blue",.086,"xz")
        box((0,.674,0),(.622,.879,.425),"tin",.084,"xz")
        box((0,.542,.214),(.483,.454,.073),"carbon",.063)
        for i in range(5):box((0,.433+i*.06,.264),(.368,.024,.054),"steel")
        box((0,1.143,-.04),(.892,.751,.529),"brass",.082)
        box((0,1.171,.199),(.831,.651,.081),"ebon",.082)
        box((0,1.193,.236),(.671,.125,.043),"holo",.031)
        box((0,1.18,.275),(.537,.067,.067),"seal",.02)
        for i in range(4):
            box((.15+.05*i,.994,.273),(.028,.073,.043),"cyan" if i<2 else "steel")
        box((-.197,.999,.256),(.187,.119,.039),"rust",.027)
        box((-.197,.999,.284),(.130,.044,.036),"amber")
        cornerbolts((0,1.177,.239),.718,.451,.017)
        hose([(-.32,.819,.015),(-.535,.792,.016),(-.598,.621,-.124),(-.598,.506,-.415)],.059,"brass",7)
        hose([(.33,.85,.047),(.482,.79,.026),(.53,.69,-.07),(.53,.42,-.33),(.53,.417,-.468)],.036,"blue",7)
        with local((-.15,1.996,-.356)):instrument((0,0,0),True)
    # Twin return vents on the exit gable. One slow belt-driven fan.
    box((0,4.899,-16.256),(2.24,2.069,.328),"tin",.597)
    pipe((0,4.93,-16.398),(0,4.93,-16.504),.922,"seal",20)
    arc((0,4.93,-16.535),.751,.868,.151,"brass",Z,24)
    for s in (-1,1):
        for y in (4.248,4.929,5.63):
            nail((s*.849,y,-16.46),"steel",.055,(0,0,-1))
        box((s*2.021,4.447,-16.341),(1.373,1.28,.157),"carbon",.112)
        for j in range(8):
            box((s*2.021,4.0+.125*j,-16.45),(1.114,.061,.123),"tin")
    with local(part="Fan"):
        for j in range(8):
            a=tau*j/8
            points=[(.111,a),(.223,a+.585),(.702,a+.83),(.725,a+.344),(.274,a+.141)]
            polygon((0,0,0),[(r*cos(t),r*sin(t)) for r,t in points],.05,"reed")
        pipe((0,0,.028),(0,0,-.077),.175,"brass",12,.131)
        pipe((0,0,-.077),(0,0,-.114),.096,"amber",10)
def loom():
    group("LoomFrame")
    # Twisted optical memory loom: a conical concert of light-bearing strands
    # under two nested octagonal weaving combs. The machinery is not a reactor.
    with local((0,0,-22.72)):
        for y,r,t,c in [(6.12,1.36,.196,"tin"),(5.96,1.188,.113,"gold"),(5.85,.961,.11,"ebon"),(5.686,.56,.149,"reed"),(5.296,.392,.67,"blue"),(5.104,1.42,.144,"brass"),(4.962,1.581,.192,"blue"),(4.82,1.467,.115,"steel"),(4.744,1.328,.045,"cyan")]:
            pipe((0,y-t*.5,0),(0,y+t*.5,0),r,c,8)
        for j in range(8):
            with local(a=tau*j/8):
                beam((.985,5.851,0),(1.298,5.17,0),.16,.183,"tin",Z)
                beam((1.069,5.817,0),(1.337,5.24,0),.071,.11,"amber",Z)
                pipe((.776,5.85,0),(.776,5.068,0),.06,"brass",6)
                box((1.476,4.957,.0),(.224,.286,.245),"steel",.063)
                box((1.588,4.946,0),(.038,.106,.129),"candle")
                # Small atmospheric sumps hang beneath the pick heads.
                box((1.212,4.756,.0),(.176,.279,.184),"ebon",.043)
                pipe((1.212,4.626,0),(1.212,4.546,0),.078,"gold",8,.043)
        for s in [-1,1]:
            for z in (.396,.06):
                box((1.377*s,4.938,z),(.34,.306,.311),"brass",.077)
    group("Loom")
    glaze((0,3.648,0),"photon",.324,2.226,8)
    for j in range(10):
        a=tau*j/10
        with local(a=a):
            top=(1.174,4.721,0)
            k=.37+.129*sin(j*2.5)
            t=(.764,3.941,.328)
            bottom=(.311,2.644,.211)
            pipe(top,t,.026,"gold",6)
            pipe(t,bottom,.019,"brass",6)
            pipe(bottom,(0,2.437,0),.026,"gold",5)
            glaze(t,"candle" if j%2 else "rose",.082,.222,5,-.029)
            glaze((.561,3.355,.297),"iris" if j%2 else "holo",.143,.715+.26*sin(j*3),5,-.222)
            glaze(bottom,"cyan",.063,.151,5)
            # Fine leads run in the opposite helical direction.
            f=[(1.08,4.743,-.124),(.953,4.344,-.36),(.674,3.752,-.492),(.52,3.362,-.473),(.328,2.972,-.359),(.074,2.521,-.166)]
            for a,b in zip(f,f[1:]):pipe(a,b,.012,"photon",4,None,False)
            # Each information strand is made of suspended glazed lamellae.
            with local(detail=True):
                for i in range(5):
                    p=mix(f[i],f[i+1],.46+.15*cos(i*.5+j))
                    box(p,(.055,.128,.045),"cyan" if i%2 else "pearl",.017)
        if j%2==0:
            with local(a=tau*j/10+.18):
                pipe((1.208,4.758,0),(1.208,3.828,0),.018,"gold",6)
                glaze((1.208,3.727,0),"iris",.096,.414,5)
    pipe((0,2.413,0),(0,2.522,0),.13,"brass",8,.204)
    glaze((0,2.295,0),"pearl",.121,.26,6)
def skirts():
    group("WeatheredShell")
    for s in (-1,1):
        # The return of the access-passage, insulated exchanger hoods,
        # inspection panels and the heated copper de-icing circuit.
        for j in range(6):
            z=-16.72-j*2.045
            with local((5.985*s,0,z),s*pi*.5):
                if j%3!=2:
                    for k in range(4):
                        beam((-.48,1.68+.107*k,.006),(.48,1.68+.107*k,.006),.058,.056,
                             "tin" if k else "steel",Z)
                    box((0.,2.83,.012),(1.05,.42,.041),"tin",.046)
                    for k in range(3):box(((k-1)*.272,2.833,.036),(.218,.149,.032),
                             "ebon" if k!=1 else "amber",.033)
                else:
                    pipe((0,2.497,.035),(0,2.497,.083),.505,"ebon",12,.423)
                    arc((0,2.501,.09),.34,.414,.038,"brass",Z,12)
                    for k in range(5):box((0,2.27+.11*k,.118),(.594-.044*abs(k-2),.061,.026),"reed")
                for x in (-.744,.744):
                    box((x,2.268,-.041),(.067,2.60,.103),"brass")
                    for y in (1.42,3.01):box((x,y,-.021),(.123,.14,.12),"tin",.027)
                for k in range(3):
                    box((.165*(k-1),1.103,.012),(.112,.064,.053),"amber" if k<2 else "steel")
        with local((2.946*s,0,-28.343),pi):
            for j in range(6):
                x=(j-2.5)*.873
                box((x,2.55,.006),(.717,2.827,.096),"carbon",.171)
                box((x,2.653,.061),(.493,2.151,.071),"tin",.101)
                box((x,3.136,.119),(.225,.633,.041),"amber" if j%2==0 else "blue",.073)
                box((x,1.749,.113),(.361,.136,.047),"brass")
            pipe((-2.75,.72,.034),(2.75,.72,.034),.089,"brass")
        # A fat sill on the ground joins the windswept bank behind the vault.
        box((s*2.907,.33,-28.311),(5.807,.763,.196),"blue",.061)
        box((s*2.907,.771,-28.318),(5.822,.15,.229),"frost",.069)
    group("Glacier")
    for s in (-1,1):
        # Broken spans instead of a clipped rectangular snow edge.
        for j in range(6):
            z=-16.706-j*2.047
            for k in range(3):
                x=s*(5.877+.08*sin(j*.557+k))
                h=.444+.093*(j%3)+rng.uniform(.09,.351)
                t=(x,4.076+rng.uniform(-.173,.327),z+(k-1)*.57)
                box(t,(.228,h,.78),"glacier" if j%2 else "frost",.087,"yz",.72)
                if j%2==0 and k!=1:
                    tip=add(t,(s*.08,-h*.35,.267))
                    pipe(tip,add(tip,(s*.012,-.339-rng.random()*.246,.02)),.06,"frost",5,.006)
        for j in range(8):
            x=1.62+.482*j
            h=6.34-.18*(x-1.6)-.30*max(x-2.85,0)-.59*max(x-4.60,0)
            # Bridge every cornice into the sculpted roof bank.
            box((s*x,h-.071,-15.513),(.541,.197,.846),"frost",.077,"xz",.862)
if __name__=="__main__":
    structures()
    gallery()
    cells()
    vault()
    loom()
    skirts()
    save()
